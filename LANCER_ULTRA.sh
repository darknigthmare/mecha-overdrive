#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
engine="${GODOT:-godot}"
"$engine" --headless --path godot --import
exec "$engine" --path godot --rendering-method forward_plus --rendering-driver vulkan
