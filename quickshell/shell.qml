//@ pragma UseQApplication

import Quickshell
import QtQuick
import qs.config
import qs.modules.bar
import qs.modules.launcher
import qs.modules.notifications
import qs.modules.osd
import qs.modules.wallpaper
import qs.modules.powermenu
import qs.modules.dashboard
import qs.modules.apps
import qs.modules.cheatsheet
import qs.modules.polkit
import qs.modules.lockscreen
import qs.modules.emoji

ShellRoot {
    Bar {}
    ControlCenterApp {}
    AppWindowHost {}
    AppearanceApp {}
    Launcher {}
    Toasts {}
    Osd {}
    WallpaperPicker {}
    PowerMenu {}
    Cheatsheet {}
    PolkitDialog {}
    LockScreen {}
    EmojiPicker {}
}
