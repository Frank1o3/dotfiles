# ------------------------------------------------------------------ bindings
function __veyra_clear_all
    printf '\033[H\033[2J\033[3J'
    commandline -f repaint
end

set -l __veyra_fish_major (string split . -- $version)[1]
if test $__veyra_fish_major -ge 4
    bind alt-l __veyra_clear_all
else
    bind \el __veyra_clear_all
end
