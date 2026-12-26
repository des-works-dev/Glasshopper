#!/bin/zsh
# Builds build/Glasshopper.app from app/. Needs only Apple's Command Line Tools.
# SIGN: the name of a certificate of yours. Without it the signature is "ad hoc", and macOS asks for the permissions again after every rebuild.
set -e
cd "${0:h}"
c=build/Glasshopper.app/Contents; mkdir -p $c/MacOS $c/Resources build/icon.iconset
swiftc -O -swift-version 5 app/*.swift -o $c/MacOS/Glasshopper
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
for n in 16 32 128 256 512; do for k in 1 2; do   # small.png is drawn heavier, for 64 pixels and less
  px=$((n * k)) from=large; (( px <= 64 )) && from=small
  sips -z $px $px app/icon/$from.png --out build/icon.iconset/icon_${n}x$n$([[ $k == 2 ]] && echo @2x).png >/dev/null
done; done
iconutil -c icns build/icon.iconset -o $c/Resources/icon.icns; cp app/icon/menu-*.png $c/Resources/
codesign --force --timestamp=none -s "${SIGN:--}" build/Glasshopper.app
echo "built: build/Glasshopper.app"
