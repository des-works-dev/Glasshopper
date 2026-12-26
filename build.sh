#!/bin/zsh
# Builds build/Glasshopper.app from app/. Needs only Apple's Command Line Tools.
# ./build.sh install also puts it into Applications and opens it.
# SIGN: the name of a certificate of yours. Without it the signature is "ad hoc", and macOS asks for the permissions again after every rebuild.
set -e
cd "${0:h}"
c=build/Glasshopper.app/Contents; mkdir -p $c/MacOS $c/Resources build/icon.iconset; log=build/log.txt

# How it looks in Terminal: one line a step. What the tools say goes to build/log.txt and is shown only if a step fails.
[[ -t 1 ]] && { G=$'\e[38;5;113m' L=$'\e[38;5;191m' D=$'\e[2m' B=$'\e[1m' N=$'\e[0m'; } || G= L= D= B= N=
step() { local say=$1 s=$SECONDS i=1 ok=0; shift; "$@" >$log 2>&1 & local job=$!
  if [[ -t 1 ]]; then local f=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏); printf '\e[?25l'
    while kill -0 $job 2>/dev/null; do printf '\r  %s %s %s' "$L$f[i]$N" "$say" "$D$((SECONDS - s)) s$N"; i=$((i % 10 + 1)); sleep 0.08; done; printf '\r\e[2K\e[?25h'; fi
  wait $job || ok=$?
  if (( ok )); then print "  ✕ $say\n"; cat $log; print "\n  It did not work. Is this macOS 26 with Apple's tools for it? If yes, please open an issue with the text above:\n  https://github.com/des-works-dev/Glasshopper/issues\n"; exit 1; fi
  print "  $G✓$N $say"; }
trap '[[ -t 1 ]] && printf "\e[?25h\e[0m"; kill %1 2>/dev/null; exit 130' INT TERM
print "\n  $G$B◢ Glasshopper$N  $D⌘Tab for windows, not apps$N\n"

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
[[ $1 == install ]] || { print "\n  ${B}Ready:$N build/Glasshopper.app\n"; exit 0; }

id=io.github.des-works-dev.glasshopper; to=/Applications; [[ -w $to ]] || { to=~/Applications; mkdir -p $to; }; a=$to/Glasshopper.app
if [[ -e $a ]]; then
  if [[ $(defaults read $a/Contents/Info CFBundleIdentifier 2>/dev/null) != $id ]]; then print "\n  There is another app called Glasshopper in $to, so nothing was replaced.\n  The new one is here: build/Glasshopper.app\n"; exit 1; fi
  pkill -f "^$a/Contents/MacOS/Glasshopper" || true
  mv $a ~/.Trash/"Glasshopper $(date +%Y-%m-%d-%H%M%S).app"                      # the old version goes to the Trash
  [[ -n $SIGN ]] || { tccutil reset Accessibility $id; tccutil reset ScreenCapture $id; } >/dev/null 2>&1 || true   # without a certificate macOS takes the new version for another app: its old switches would stay on and do nothing
fi
step "Putting it into Applications" ditto build/Glasshopper.app $a
open $a
print "\n  ${B}Done.$N Glasshopper is open. Allow the two things it asks for, click Restart,\n  then hold $G⌘ Tab$N.\n"
