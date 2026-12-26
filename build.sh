#!/bin/zsh
# Builds build/Glasshopper.app from app/. Needs only Apple's Command Line Tools.
# ./build.sh install also puts it into Applications and opens it.
# SIGN: the name of a certificate of yours. Without it the signature is "ad hoc", and macOS asks for the permissions again after every rebuild.
set -e
cd "${0:h}"
c=build/Glasshopper.app/Contents; mkdir -p $c/MacOS $c/Resources build/icon.iconset; log=build/log.txt

goals=(0.86 0.91 0.95 1); [[ $1 == install ]] || goals=(0.9 0.95 1)
source ./scene.sh; scene_open                                                    # how it looks in Terminal, and "step"

step "Building the app" swiftc -O -swift-version 5 app/*.swift -o $c/MacOS/Glasshopper
cat > $c/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Glasshopper</string>
<key>CFBundleIdentifier</key><string>io.github.des-works-dev.glasshopper</string>
<key>CFBundleName</key><string>Glasshopper</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
icons() { local n k px from; for n in 16 32 128 256 512; do for k in 1 2; do   # small.png is drawn heavier, for 64 pixels and less
  px=$((n * k)) from=large; (( px <= 64 )) && from=small
  sips -z $px $px app/icon/$from.png --out build/icon.iconset/icon_${n}x$n$([[ $k == 2 ]] && echo @2x).png || return 1
done; done; iconutil -c icns build/icon.iconset -o $c/Resources/icon.icns && cp app/icon/menu-*.png $c/Resources/; }
step "Drawing the icon" icons
step "Signing it for this Mac" codesign --force --timestamp=none -s "${SIGN:--}" build/Glasshopper.app
[[ $1 == install ]] || { scene_ready build/Glasshopper.app; exit 0; }

id=io.github.des-works-dev.glasshopper; to=/Applications; [[ -w $to ]] || { to=~/Applications; mkdir -p $to; }; a=$to/Glasshopper.app
if [[ -e $a ]]; then
  if [[ $(defaults read $a/Contents/Info CFBundleIdentifier 2>/dev/null) != $id ]]; then scene_leave 7; print "\n  There is another app called Glasshopper in $to, so nothing was replaced.\n  The new one is here: build/Glasshopper.app\n"; exit 1; fi
  pkill -f "^$a/Contents/MacOS/Glasshopper" || true
  mv $a ~/.Trash/"Glasshopper $(date +%Y-%m-%d-%H%M%S).app"                      # the old version goes to the Trash
  [[ -n $SIGN ]] || { tccutil reset Accessibility $id; tccutil reset ScreenCapture $id; } >/dev/null 2>&1 || true   # without a certificate macOS takes the new version for another app: its old switches would stay on and do nothing
fi
step "Putting it into Applications" ditto build/Glasshopper.app $a
open $a
scene_keys
