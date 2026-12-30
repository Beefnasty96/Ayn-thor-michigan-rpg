#!/bin/bash
# build.sh [linux] [android]
# Builds the game's C++ library (native/src) into game/native/bin. Without arguments: for Linux, where the tests run.
# The first time takes about 3 minutes for each kind of machine (Godot's C++ bindings are built too), after that seconds.
# Needs g++ and scons (pip install scons). For Android also the NDK below under $ANDROID_HOME/ndk.
set -euo pipefail
cd "$(dirname "$0")"
BINDINGS=7d69bf214ce5f4bd2a75ce9047f606bdd536e679      # godot-cpp for Godot 4.8-stable
NDK=28.1.13356709                                      # the one Godot 4.8 itself is built with
if [ "$(git -C godot-cpp rev-parse HEAD 2>/dev/null)" != "$BINDINGS" ]; then
	rm -rf godot-cpp
	git init -q godot-cpp
	git -C godot-cpp fetch -q --depth 1 https://github.com/godotengine/godot-cpp "$BINDINGS"
	git -C godot-cpp checkout -q FETCH_HEAD
fi
JOBS=${JOBS:-$(nproc)}
for WHAT in "${@:-linux}"; do
	case "$WHAT" in
		linux) scons -s -j"$JOBS" platform=linux arch=x86_64 target=template_release api_version=4.8 ;;
		android) scons -s -j"$JOBS" platform=android arch=arm64 target=template_release api_version=4.8 ndk_version=$NDK ;;
		*) echo "linux or android, not $WHAT"; exit 1 ;;
	esac
done
ls -la ../game/native/bin
