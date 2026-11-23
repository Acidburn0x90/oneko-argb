# oneko-argb

Patched build of [oneko](http://www.daidouji.com/oneko/) (1.2.sakura.6 source)
that draws on a 32-bit ARGB visual instead of relying on the X11 SHAPE
extension, so the sprite is really transparent on Hyprland/XWayland.

## Problem

`oneko` paints each 32x32 sprite frame into an override-redirect X11 window and
uses `XShapeCombineMask` for transparency. Hyprland 0.57.1 (XWayland) applies a
window's bounding shape to *drawing only*, then composites the whole window
buffer as an opaque quad. Every pixel oneko never painted shows up as black, so
the cat/dog walks around inside a black square. Not dog-specific - `-neko`,
`-tora`, `-dog` all show it; `-dog` just looks worst because the dog artwork
fills the frame edge to edge and its dark markings merge with the box.

Reproducer (any 200x200 red window clipped to a diamond): transparent corners
with `override_redirect = False`, black square with `override_redirect = True`.

## Fix

`oneko-argb.patch` against `oneko.c`:

- pick a depth-32 TrueColor visual via `XMatchVisualInfo`, own colormap;
- compose each frame's tile pixmap as ARGB with `XPutImage`: mask pixels in the
  opaque background colour, sprite bits in the opaque foreground colour, every
  other pixel `0x00000000`;
- set the window background to transparent and disable SHAPE, because the whole
  window is repainted each frame anyway (leaves no stale pixels under either
  compositor behaviour);
- fall back to the original depth-24 + SHAPE path when no 32-bit visual exists.

`src/bitmaps/bsd/` and `src/bitmasks/bsd/` are regenerated: the upstream orig
tarball ships the `-bsd_daemon` bitmaps removed (BSD daemon copyright), but the
animal table still references them, so `bsd_daemon`, its 32 frames and
`bsd_cursor(.mask).xbm` were recovered byte-for-byte from the Arch `oneko`
binary using the `oneko-debug` symbol table.

## Build

    ./build.sh              # -> ./oneko
    ./build.sh --install    # -> ~/.local/bin/oneko (shadows /usr/bin/oneko)

Compiler flags matter: the code is K&R C, so use `-std=gnu89` and demote
`-Wimplicit-int`, `-Wimplicit-function-declaration`, `-Wincompatible-pointer-types`.

## Verify

    Xvfb :99 -screen 0 800x600x24 &
    DISPLAY=:99 ./oneko -dog &
    # window depth must be 32:
    xwininfo -root -tree -display :99 | grep oneko

On a compositing Wayland session the sprite must show the desktop through the
gaps (no black rectangle). On a plain X server without a compositor the gaps
are black - that is expected, alpha is not blended there.

## Notes

- `oneko -patchlevel` prints the level and then keeps running (upstream bug).
- The package version stays 1.2.5-6; this build lives outside pacman, and
  `~/.local/bin` precedes `/usr/bin` in PATH. Remove it with
  `rm ~/.local/bin/oneko` to fall back to the packaged binary.
