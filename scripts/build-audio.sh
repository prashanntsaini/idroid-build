#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later

# Builds the guest audio driver (guest/audio: a CoreAudio server plug-in, arm64e, iOS SDK)
# into build/guest-audio/iDroidAudio.driver, the bundle as it goes into the root's
# /Library/Audio/Plug-Ins/HAL (scripts/install-audio.sh puts it there).
set -e
cd "$(dirname "$0")/.."
O=build/guest-audio/iDroidAudio.driver
rm -rf "$O" && mkdir -p "$O"
# The iOS SDK's CoreAudio has no AudioServerPlugIn.h (the HAL plug-in interface ships with the
# macOS SDK only; on the phone the HAL still loads such plug-ins). The headers the iOS framework
# lacks are taken from the macOS SDK into an include directory searched before the framework;
# what the iOS SDK has stays as it is.
IOS_H="$(xcrun -sdk iphoneos --show-sdk-path)/System/Library/Frameworks/CoreAudio.framework/Headers"
MAC_H="$(xcrun -sdk macosx --show-sdk-path)/System/Library/Frameworks/CoreAudio.framework/Headers"
INC=build/guest-audio/include
rm -rf "$INC" && mkdir -p "$INC/CoreAudio"
for h in "$MAC_H"/*.h; do
  [ -e "$IOS_H/$(basename "$h")" ] || cp "$h" "$INC/CoreAudio/"
done
[ -f "$INC/CoreAudio/AudioServerPlugIn.h" ] || [ -f "$IOS_H/AudioServerPlugIn.h" ] || {
  echo "AudioServerPlugIn.h is in neither the iOS nor the macOS SDK" >&2; exit 1; }
xcrun -sdk iphoneos clang -arch arm64e -miphoneos-version-min=27.0 -O1 -g -Wall -Wno-unused-parameter -bundle -I "$INC" \
  -framework CoreFoundation -framework CoreAudio -lobjc guest/audio/idroid_audio.c -o "$O/iDroidAudio"
rm -rf "$O/iDroidAudio.dSYM"
# dyld loads nothing unsigned; any signature does (ad hoc, in the binary).
codesign -f -s - "$O/iDroidAudio" 2>/dev/null
cp guest/audio/Info.plist "$O/Info.plist"
ls -l "$O"
