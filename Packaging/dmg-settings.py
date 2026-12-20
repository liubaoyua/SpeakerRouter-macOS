"""Finder layout, loaded by dmgbuild with -D stage=..."""
from pathlib import Path

stage = Path(defines["stage"])
format = "UDZO"
filesystem = "HFS+"
size = "48M"
files = [str(stage / "SpeakerRouter.app")]
symlinks = {"Applications": "/Applications"}
icon = "Assets/SpeakerRouter.icns"
background = str(stage / "install.png")
window_rect = ((180, 150), (660, 400))
icon_size = 108
text_size = 13
icon_locations = {"SpeakerRouter.app": (157, 208), "Applications": (503, 208)}
