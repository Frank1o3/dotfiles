//@ pragma UseQApplication

import Quickshell
import qs.modules.bar
import qs.modules.dashboard
import qs.modules.apps
import qs.modules.wallpaper

ShellRoot {
    Bar {}
    ControlCenterApp {}
    AppWindowHost {}
    AppearanceApp {}
    WallpaperPicker {}
}
