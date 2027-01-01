# The window that opens with the DMG. Read by dmgbuild; see make.sh. The icons lie on background.svg, so the two change together.
import os.path

app = defines["app"]  # noqa: F821 (dmgbuild provides it)
files = [app]
symlinks = {"Applications": "/Applications"}
format = "ULMO"
filesystem = "HFS+"
background = defines["background"]  # noqa: F821
window_rect = ((200, 160), (640, 400))
default_view = "icon-view"
show_status_bar = show_tab_view = show_toolbar = show_pathbar = show_sidebar = False
icon_size = 128
text_size = 13
icon_locations = {os.path.basename(app): (160, 220), "Applications": (480, 220)}
