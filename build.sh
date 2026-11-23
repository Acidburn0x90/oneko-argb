#!/bin/sh
# Build the ARGB-patched oneko.
#
# Why: oneko draws its sprite on an override-redirect X11 window and makes the
# surroundings transparent with the X11 SHAPE extension.  Hyprland (0.57.x,
# XWayland) clips the *drawing* to that shape but composites the whole window
# as an opaque quad, so the sprite sits inside a black 32x32 square.  The
# patch below renders on a 32-bit ARGB visual instead: pixels outside the
# sprite carry alpha 0, which every compositor honours.
#
#   ./build.sh            build ./oneko
#   ./build.sh --install  build and copy to ~/.local/bin/oneko
set -eu

here=$(cd "$(dirname "$0")" && pwd)
src="$here/src"
out="$here/oneko"

# The source is K&R C: keep gnu89 semantics and demote the diagnostics that
# GCC 14+ made errors (implicit int, implicit declarations, pointer sign).
cc -O2 -std=gnu89 -DSHAPE \
   -Wno-implicit-int -Wno-implicit-function-declaration \
   -Wno-incompatible-pointer-types -Wno-pointer-sign -Wno-endif-labels \
   -o "$out" "$src/oneko.c" -lX11 -lXext -lm

echo "built $out"

if [ "${1:-}" = "--install" ]; then
    install -Dm755 "$out" "$HOME/.local/bin/oneko"
    echo "installed $HOME/.local/bin/oneko"
fi
