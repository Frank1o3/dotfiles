#!/usr/bin/env python3
"""Frankly Display: small Linux monitor/backlight control utility (v0.3).

External monitors:
    DDC/CI over the Linux i2c-dev interface (/dev/i2c-N), VCP feature 0x10.

Laptop/internal panels:
    Linux kernel backlight interface (/sys/class/backlight/*).

This first version intentionally avoids automatic bus discovery for DDC/CI.
Use `buses` to inspect the current I2C bus mapping, then pass --bus explicitly.
"""

from __future__ import annotations

import argparse
import errno
import fcntl
import json
import os
import re
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import NoReturn


# Linux UAPI: include/uapi/linux/i2c-dev.h
I2C_SLAVE = 0x0703

# DDC/CI constants (7-bit I2C address, not the shifted on-wire address).
DDCCI_ADDRESS = 0x37
HOST_ADDRESS = 0x51
PROTOCOL_FLAG = 0x80
GET_VCP_COMMAND = 0x01
GET_VCP_REPLY = 0x02
SET_VCP_COMMAND = 0x03
VCP_BRIGHTNESS = 0x10

# DDC/CI timing. The protocol requires a delay before reading a reply and a
# quiet interval between requests. These values are conservative defaults.
GET_REPLY_DELAY_SECONDS = 0.050
GET_VCP_REPLY_SIZE = 11  # 0x6E, 0x88, 8-byte VCP payload, checksum
MIN_REQUEST_INTERVAL_SECONDS = 0.050

# Some monitors reply with a DDC/CI NULL message while they are busy. When
# read as an 11-byte block, certain adapters repeat the 3-byte NULL packet
# (6E 80 BE) to fill the requested length. Wait and retry the whole Get VCP
# transaction rather than interpreting that as a malformed VCP reply.
DDC_NULL_PACKET = bytes((0x6E, 0x80, 0xBE))
NULL_REPLY_RETRY_DELAYS = (0.150, 0.300, 0.600, 1.000)
VERIFY_AFTER_SET_DELAY_SECONDS = 0.150

I2C_SYSFS = Path("/sys/bus/i2c/devices")
BACKLIGHT_SYSFS = Path("/sys/class/backlight")
DRM_SYSFS = Path("/sys/class/drm")


class DisplayError(RuntimeError):
    """A monitor or backlight operation failed."""


@dataclass(frozen=True)
class VCPValue:
    feature: int
    current: int
    maximum: int
    value_type: int

    @property
    def percent(self) -> float:
        if self.maximum <= 0:
            return 0.0
        return self.current * 100.0 / self.maximum


def xor_checksum(data: bytes | bytearray) -> int:
    checksum = 0
    for byte in data:
        checksum ^= byte
    return checksum


def read_exact(fd: int, size: int) -> bytes:
    """Read exactly size bytes from an I2C character device."""
    chunks: list[bytes] = []
    remaining = size
    while remaining:
        chunk = os.read(fd, remaining)
        if not chunk:
            raise DisplayError(
                f"I2C device returned an incomplete reply ({size - remaining}/{size} bytes)"
            )
        chunks.append(chunk)
        remaining -= len(chunk)
    return b"".join(chunks)


class DDCMonitor:
    """A persistent DDC/CI connection to one explicitly selected I2C bus."""

    def __init__(self, bus_number: int, *, strict_checksum: bool = False) -> None:
        if bus_number < 0:
            raise ValueError("I2C bus number must be non-negative")
        self.bus_number = bus_number
        self.device = Path(f"/dev/i2c-{bus_number}")
        self.strict_checksum = strict_checksum
        self._fd: int | None = None
        self._last_request_at = 0.0

    def __enter__(self) -> "DDCMonitor":
        try:
            self._fd = os.open(self.device, os.O_RDWR | os.O_CLOEXEC)
            fcntl.ioctl(self._fd, I2C_SLAVE, DDCCI_ADDRESS)
        except PermissionError as exc:
            self.close()
            raise DisplayError(
                f"permission denied opening {self.device}; add your user to the i2c group "
                "and start a new login session, or use sudo for this diagnostic"
            ) from exc
        except OSError as exc:
            self.close()
            raise DisplayError(f"cannot open {self.device}: {exc}") from exc
        return self

    def __exit__(self, exc_type, exc, traceback) -> bool:
        self.close()
        return False

    def close(self) -> None:
        if self._fd is not None:
            try:
                os.close(self._fd)
            finally:
                self._fd = None

    def _require_open(self) -> int:
        if self._fd is None:
            raise DisplayError("DDC connection is not open")
        return self._fd

    def _rate_limit(self) -> None:
        elapsed = time.monotonic() - self._last_request_at
        remaining = MIN_REQUEST_INTERVAL_SECONDS - elapsed
        if remaining > 0:
            time.sleep(remaining)

    def _send_request(self, payload: bytes) -> None:
        """Wrap a DDC/CI payload in its host address, length and checksum."""
        fd = self._require_open()
        if not 1 <= len(payload) <= 0x7F:
            raise ValueError("invalid DDC/CI payload length")

        length = PROTOCOL_FLAG | len(payload)
        packet_without_checksum = bytes((HOST_ADDRESS, length)) + payload
        checksum = xor_checksum(bytes((DDCCI_ADDRESS << 1,)) + packet_without_checksum)
        packet = packet_without_checksum + bytes((checksum,))

        self._rate_limit()
        try:
            written = os.write(fd, packet)
        except OSError as exc:
            raise DisplayError(
                f"DDC/CI write failed on {self.device}: {exc.strerror or exc} "
                f"(errno={exc.errno})"
            ) from exc
        if written != len(packet):
            raise DisplayError(
                f"short DDC/CI write on {self.device}: sent {written}/{len(packet)} bytes"
            )
        self._last_request_at = time.monotonic()

    @staticmethod
    def _is_repeated_null_reply(frame: bytes) -> bool:
        """Recognize the 3-byte DDC NULL packet, including repeated reads."""
        if len(frame) < len(DDC_NULL_PACKET):
            return False
        if frame[:3] != DDC_NULL_PACKET:
            return False
        return all(byte == DDC_NULL_PACKET[index % 3] for index, byte in enumerate(frame))

    def _read_vcp_frame(self) -> bytes:
        fd = self._require_open()
        try:
            # A normal Get VCP response is an 11-byte frame. Keep the read in
            # one I2C transaction; splitting it into multiple os.read() calls
            # can restart the monitor's reply stream on some adapters.
            return os.read(fd, GET_VCP_REPLY_SIZE)
        except OSError as exc:
            raise DisplayError(
                f"DDC/CI read failed on {self.device}: {exc.strerror or exc} "
                f"(errno={exc.errno})"
            ) from exc

    def get_vcp(self, feature: int = VCP_BRIGHTNESS) -> VCPValue:
        if not 0 <= feature <= 0xFF:
            raise ValueError("VCP feature must be between 0 and 255")

        frame = b""
        for attempt in range(len(NULL_REPLY_RETRY_DELAYS) + 1):
            self._send_request(bytes((GET_VCP_COMMAND, feature)))
            time.sleep(GET_REPLY_DELAY_SECONDS)
            frame = self._read_vcp_frame()

            if self._is_repeated_null_reply(frame):
                if attempt == len(NULL_REPLY_RETRY_DELAYS):
                    raise DisplayError(
                        f"monitor on {self.device} repeatedly returned a DDC/CI NULL "
                        f"message (6e 80 be); it may still be busy or the adapter may "
                        f"not be delivering a valid reply"
                    )
                time.sleep(NULL_REPLY_RETRY_DELAYS[attempt])
                continue
            break

        if len(frame) != GET_VCP_REPLY_SIZE:
            raise DisplayError(
                f"short DDC/CI reply on {self.device}: "
                f"received {len(frame)}/{GET_VCP_REPLY_SIZE} bytes; "
                f"raw={frame.hex(' ')}"
            )

        header, payload, received_checksum = frame[:2], frame[2:-1], frame[-1]
        source, encoded_length = header
        length = encoded_length & ~PROTOCOL_FLAG
        if source != 0x6E:
            raise DisplayError(
                f"unexpected DDC/CI reply source: 0x{source:02X}; raw={frame.hex(' ')}"
            )
        if length != 8:
            raise DisplayError(
                f"unexpected Get VCP reply length: {length}; raw={frame.hex(' ')}"
            )

        # VESA DDC/CI specifies the virtual host address 0x50 as the seed
        # for reply checksums, even though the physical I2C read occurs at
        # slave address 0x6F. The returned frame already contains source 0x6E.
        calculated_checksum = xor_checksum(bytes((0x50,)) + frame[:-1])
        if self.strict_checksum and received_checksum != calculated_checksum:
            raise DisplayError(
                "DDC/CI reply checksum mismatch: "
                f"received 0x{received_checksum:02X}, "
                f"calculated 0x{calculated_checksum:02X}"
            )

        if len(payload) != 8:
            raise DisplayError("truncated Get VCP reply")

        reply_code = payload[0]
        result_code = payload[1]
        returned_feature = payload[2]
        value_type = payload[3]
        maximum = int.from_bytes(payload[4:6], "big")
        current = int.from_bytes(payload[6:8], "big")

        if reply_code != GET_VCP_REPLY:
            raise DisplayError(f"unexpected DDC/CI reply opcode: 0x{reply_code:02X}")
        if returned_feature != feature:
            raise DisplayError(
                f"monitor replied for VCP 0x{returned_feature:02X}, "
                f"but 0x{feature:02X} was requested"
            )
        if result_code != 0:
            if result_code == 1:
                raise DisplayError(f"monitor does not support VCP feature 0x{feature:02X}")
            raise DisplayError(f"monitor returned VCP result code {result_code}")

        return VCPValue(feature, current, maximum, value_type)

    def set_vcp(self, value: int, feature: int = VCP_BRIGHTNESS) -> None:
        if not 0 <= feature <= 0xFF:
            raise ValueError("VCP feature must be between 0 and 255")
        if not 0 <= value <= 0xFFFF:
            raise ValueError("VCP value must be between 0 and 65535")

        payload = bytes(
            (
                SET_VCP_COMMAND,
                feature,
                (value >> 8) & 0xFF,
                value & 0xFF,
            )
        )
        self._send_request(payload)


def list_i2c_buses() -> int:
    """Print the available /dev/i2c-N devices and their kernel adapter names."""
    device_nodes = sorted(
        Path("/dev").glob("i2c-[0-9]*"),
        key=lambda path: int(path.name.split("-")[-1]),
    )
    if not device_nodes:
        print("No /dev/i2c-* devices found. Is the i2c-dev module loaded?")
        return 1

    for node in device_nodes:
        bus_number = int(node.name.split("-")[-1])
        name_file = I2C_SYSFS / f"i2c-{bus_number}" / "name"
        try:
            adapter_name = name_file.read_text(encoding="utf-8").strip()
        except OSError:
            adapter_name = "(adapter name unavailable)"
        print(f"bus {bus_number:>2}: {node}  {adapter_name}")
    return 0


def _read_int(path: Path) -> int | None:
    try:
        return int(path.read_text(encoding="ascii").strip())
    except (OSError, ValueError):
        return None


def list_backlights() -> int:
    """List kernel backlight devices, if the laptop exposes any."""
    if not BACKLIGHT_SYSFS.exists():
        print("This system does not expose /sys/class/backlight.")
        return 1

    devices = sorted(path for path in BACKLIGHT_SYSFS.iterdir() if path.is_dir())
    if not devices:
        print("No kernel backlight devices found under /sys/class/backlight.")
        return 1

    for device in devices:
        current = _read_int(device / "brightness")
        actual = _read_int(device / "actual_brightness")
        maximum = _read_int(device / "max_brightness")
        type_text = "unknown"
        try:
            type_text = (device / "type").read_text(encoding="ascii").strip()
        except OSError:
            pass
        print(
            f"{device.name}: brightness={current}, actual={actual}, "
            f"max={maximum}, type={type_text}"
        )
    return 0


def get_backlight(device_name: str) -> tuple[int, int, int | None]:
    device = _backlight_device_path(device_name)
    current = _read_int(device / "brightness")
    maximum = _read_int(device / "max_brightness")
    actual = _read_int(device / "actual_brightness")
    if current is None or maximum is None or maximum <= 0:
        raise DisplayError(f"cannot read brightness values for backlight {device_name!r}")
    return current, maximum, actual


def set_backlight_percent(device_name: str, percent: int) -> None:
    if not 0 <= percent <= 100:
        raise ValueError("percentage must be between 0 and 100")
    device = _backlight_device_path(device_name)
    maximum = _read_int(device / "max_brightness")
    if maximum is None or maximum <= 0:
        raise DisplayError(f"cannot read max_brightness for {device_name!r}")
    value = round(maximum * percent / 100)
    try:
        (device / "brightness").write_text(f"{value}\n", encoding="ascii")
    except PermissionError as exc:
        raise DisplayError(
            f"permission denied writing {device / 'brightness'}; check the device's udev/ACL rules"
        ) from exc
    except OSError as exc:
        raise DisplayError(f"failed to set backlight {device_name!r}: {exc}") from exc


def _backlight_device_path(device_name: str) -> Path:
    if not device_name or device_name in {".", ".."} or "/" in device_name:
        raise ValueError("backlight device must be a device name, not a path")
    path = BACKLIGHT_SYSFS / device_name
    if not path.is_dir():
        raise DisplayError(f"backlight device {device_name!r} does not exist")
    return path


def discover_brightness() -> tuple[str, str, int, int]:
    """Find the first usable connected DDC monitor, then a kernel backlight."""
    seen_buses: set[int] = set()
    connectors = sorted(DRM_SYSFS.glob("card*-*/ddc"))
    for ddc_link in connectors:
        try:
            match = re.search(r"i2c-(\d+)", str(ddc_link.resolve()))
            if not match:
                continue
            bus = int(match.group(1))
            if bus in seen_buses or not Path(f"/dev/i2c-{bus}").exists():
                continue
            seen_buses.add(bus)
            with DDCMonitor(bus) as monitor:
                value = monitor.get_vcp(VCP_BRIGHTNESS)
            if value.maximum > 0:
                return "ddc", str(bus), value.current, value.maximum
        except (DisplayError, OSError):
            continue

    if BACKLIGHT_SYSFS.is_dir():
        for device in sorted(path for path in BACKLIGHT_SYSFS.iterdir() if path.is_dir()):
            current = _read_int(device / "brightness")
            maximum = _read_int(device / "max_brightness")
            if current is not None and maximum is not None and maximum > 0:
                return "backlight", device.name, current, maximum
    raise DisplayError("no usable DDC monitor or kernel backlight was detected")


def auto_get() -> int:
    kind, device, current, maximum = discover_brightness()
    print(json.dumps({"available": True, "kind": kind, "device": device,
                      "percent": round(current * 100 / maximum)}))
    return 0


def auto_set(percent: int) -> int:
    if not 0 <= percent <= 100:
        raise ValueError("percentage must be between 0 and 100")
    kind, device, _current, maximum = discover_brightness()
    value = round(maximum * percent / 100)
    if kind == "ddc":
        with DDCMonitor(int(device)) as monitor:
            monitor.set_vcp(value)
    else:
        set_backlight_percent(device, percent)
    print(json.dumps({"available": True, "kind": kind, "device": device,
                      "percent": percent}))
    return 0


def discover_devices() -> list[dict[str, str | int]]:
    """Return every usable connected DDC monitor and kernel backlight."""
    devices: list[dict[str, str | int]] = []
    seen_buses: set[int] = set()
    for ddc_link in sorted(DRM_SYSFS.glob("card*-*/ddc")):
        try:
            match = re.search(r"i2c-(\d+)", str(ddc_link.resolve()))
            if not match:
                continue
            bus = int(match.group(1))
            if bus in seen_buses or not Path(f"/dev/i2c-{bus}").exists():
                continue
            seen_buses.add(bus)
            with DDCMonitor(bus) as monitor:
                value = monitor.get_vcp(VCP_BRIGHTNESS)
            if value.maximum <= 0:
                continue
            connector = ddc_link.parent.name.removeprefix("card")
            label = connector.split("-", 1)[-1]
            devices.append({"id": f"ddc:{bus}", "kind": "ddc", "device": str(bus),
                            "label": label, "percent": round(value.percent),
                            "maximum": value.maximum})
        except (DisplayError, OSError):
            continue

    if BACKLIGHT_SYSFS.is_dir():
        for path in sorted(item for item in BACKLIGHT_SYSFS.iterdir() if item.is_dir()):
            current = _read_int(path / "brightness")
            maximum = _read_int(path / "max_brightness")
            if current is None or maximum is None or maximum <= 0:
                continue
            devices.append({"id": f"backlight:{path.name}", "kind": "backlight",
                            "device": path.name, "label": path.name,
                            "percent": round(current * 100 / maximum), "maximum": maximum})
    return devices


def _emit_daemon_state(kind: str, devices: list[dict[str, str | int]], **extra) -> None:
    percents = [int(device["percent"]) for device in devices]
    print(json.dumps({"type": kind, "available": bool(devices), "devices": devices,
                      "percent": round(sum(percents) / len(percents)) if percents else 0,
                      **extra}), flush=True)


def brightness_daemon() -> int:
    """Serve cached brightness devices over a line-oriented JSON stdin/stdout API."""
    devices = discover_devices()
    monitors: dict[str, DDCMonitor] = {}
    usable_devices = []
    for device in devices:
        if device["kind"] != "ddc":
            usable_devices.append(device)
            continue
        try:
            monitor = DDCMonitor(int(device["device"]))
            monitor.__enter__()
            monitors[str(device["id"])] = monitor
            usable_devices.append(device)
        except (DisplayError, OSError):
            continue
    devices = usable_devices
    _emit_daemon_state("devices", devices)
    for line in sys.stdin:
        try:
            request = json.loads(line)
            operation = request.get("op")
            if operation == "rescan":
                for monitor in monitors.values():
                    monitor.close()
                monitors.clear()
                devices = discover_devices()
                usable_devices = []
                for device in devices:
                    if device["kind"] != "ddc":
                        usable_devices.append(device)
                        continue
                    try:
                        monitor = DDCMonitor(int(device["device"]))
                        monitor.__enter__()
                        monitors[str(device["id"])] = monitor
                        usable_devices.append(device)
                    except (DisplayError, OSError):
                        continue
                devices = usable_devices
                _emit_daemon_state("devices", devices)
                continue
            if operation not in {"set-all", "set-device"}:
                raise ValueError("unknown brightness operation")
            percent = int(request["percent"])
            if not 0 <= percent <= 100:
                raise ValueError("percentage must be between 0 and 100")
            selected = devices if operation == "set-all" else [
                device for device in devices if device["id"] == request.get("id")
            ]
            errors = []
            for device in selected:
                try:
                    if device["kind"] == "ddc":
                        monitor = monitors[str(device["id"])]
                        monitor.set_vcp(round(int(device["maximum"]) * percent / 100))
                    else:
                        set_backlight_percent(str(device["device"]), percent)
                    device["percent"] = percent
                except (DisplayError, OSError, ValueError) as exc:
                    errors.append(f"{device['label']}: {exc}")
            _emit_daemon_state("done", devices, errors=errors)
        except (KeyError, TypeError, ValueError, json.JSONDecodeError) as exc:
            _emit_daemon_state("error", devices, error=str(exc))
    for monitor in monitors.values():
        monitor.close()
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="frankly-display",
        description="Control Linux laptop backlights and external monitors over DDC/CI.",
        formatter_class=argparse.ArgumentDefaultsHelpFormatter,
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    subparsers.add_parser("buses", help="list available I2C buses")
    subparsers.add_parser("backlights", help="list laptop/internal backlight devices")

    subparsers.add_parser("auto-get", help="detect and read display brightness")
    auto_set_parser = subparsers.add_parser("auto-set", help="detect and set display brightness")
    auto_set_parser.add_argument("percent", type=int, help="brightness percentage, 0-100")
    subparsers.add_parser("serve", help="run the persistent brightness controller")

    get_parser = subparsers.add_parser("get", help="read an external monitor VCP value")
    get_parser.add_argument("--bus", type=int, required=True, help="I2C bus number, e.g. 7")
    get_parser.add_argument(
        "--feature", type=lambda value: int(value, 0), default=VCP_BRIGHTNESS,
        help="VCP feature code (default: 0x10 brightness)",
    )
    get_parser.add_argument("--strict-checksum", action="store_true")

    set_parser = subparsers.add_parser("set", help="send an external monitor VCP brightness value")
    set_parser.add_argument("--bus", type=int, required=True, help="I2C bus number, e.g. 7")
    set_parser.add_argument(
        "value", type=int,
        help="raw VCP brightness value (the Dell monitors here normally use 0-100)",
    )
    set_parser.add_argument("--verify", action="store_true", help="read brightness back after setting")
    set_parser.add_argument("--strict-checksum", action="store_true")

    backlight_get = subparsers.add_parser("backlight-get", help="read an internal backlight")
    backlight_get.add_argument("device", help="device name shown by `backlights`")

    backlight_set = subparsers.add_parser("backlight-set", help="set an internal backlight")
    backlight_set.add_argument("device", help="device name shown by `backlights`")
    backlight_set.add_argument("percent", type=int, help="brightness percentage, 0-100")

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    try:
        if args.command == "buses":
            return list_i2c_buses()

        if args.command == "backlights":
            return list_backlights()

        if args.command == "auto-get":
            return auto_get()

        if args.command == "auto-set":
            return auto_set(args.percent)

        if args.command == "serve":
            return brightness_daemon()

        if args.command == "backlight-get":
            current, maximum, actual = get_backlight(args.device)
            percent = current * 100.0 / maximum
            actual_text = "unavailable" if actual is None else str(actual)
            print(
                f"{args.device}: {percent:.1f}% "
                f"(raw={current}/{maximum}, actual={actual_text})"
            )
            return 0

        if args.command == "backlight-set":
            set_backlight_percent(args.device, args.percent)
            print(f"{args.device}: requested {args.percent}%")
            return 0

        if args.command == "get":
            with DDCMonitor(args.bus, strict_checksum=args.strict_checksum) as monitor:
                value = monitor.get_vcp(args.feature)
            print(
                f"bus {args.bus}, VCP 0x{value.feature:02X}: "
                f"{value.current}/{value.maximum} ({value.percent:.1f}%)"
            )
            return 0

        if args.command == "set":
            if not 0 <= args.value <= 0xFFFF:
                parser.error("value must be between 0 and 65535")
            with DDCMonitor(args.bus, strict_checksum=args.strict_checksum) as monitor:
                # A Set VCP command is write-only. Do not read the monitor first:
                # that would add a full Get VCP round-trip to every slider update.
                monitor.set_vcp(args.value, VCP_BRIGHTNESS)
                print(
                    f"bus {args.bus}: sent brightness request with raw VCP value {args.value}"
                )
                if args.verify:
                    # Give the monitor additional time to apply the Set VCP
                    # operation before asking for a read-back.
                    time.sleep(VERIFY_AFTER_SET_DELAY_SECONDS)
                    verified = monitor.get_vcp(VCP_BRIGHTNESS)
                    print(
                        f"read-back: {verified.current}/{verified.maximum} "
                        f"({verified.percent:.1f}%)"
                    )
            return 0

        parser.error("unknown command")
    except (DisplayError, OSError, ValueError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
