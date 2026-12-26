#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$ROOT/dist"
rm -rf "$OUT" build
mkdir -p "$OUT/debs" build
: > "$OUT/Packages"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
CFLAGS=(-arch arm64e -miphoneos-version-min=16.0 -isysroot "$SDK" -fobjc-arc -O2 -I"$SDK/usr/include" -F"$SDK/System/Library/Frameworks")

build_dylib() {
  local name="$1" src="$2"
  mkdir -p "build/$name"
  xcrun --sdk iphoneos clang "${CFLAGS[@]}" -dynamiclib -framework Foundation -framework UIKit -framework QuartzCore \
    "$src" -o "build/$name/$name.dylib"
}

package() {
  local id="$1" name="$2" version="$3" desc="$4" payload="$5" compression="${6:-gz}"
  local icon="puzzlepiece.extension.fill"
  case "$id" in
    com.hvrizxn.anims) icon="hare.fill" ;;
    com.hvrizxn.noiconflyin) icon="airplane" ;;
    com.hvrizxn.hidelabels) icon="tag.slash.fill" ;;
    com.hvrizxn.hidenewdots) icon="circle.dashed" ;;
    com.hvrizxn.statuspill) icon="capsule.fill" ;;
  esac
  local pkgdir="build/deb-$id"
  rm -rf "$pkgdir"
  mkdir -p "$pkgdir/DEBIAN" "$pkgdir/root"
  cat > "$pkgdir/DEBIAN/control" <<CTRL
Package: $id
Name: $name
Version: $version
Architecture: iphoneos-arm64
Description: $desc
Maintainer: Hvrizxn <dev@hvrizxn.local>
Author: Hvrizxn
Section: Tweaks
Depends: firmware (>= 17.0)
X-TweakCore-Icon: $icon
X-TweakCore-Native: false
CTRL
  cp -R "$payload"/. "$pkgdir/root/"
  (cd "$pkgdir" && tar -czf control.tar.gz -C DEBIAN .)
  if [ "$compression" = "xz" ]; then
    (cd "$pkgdir/root" && tar -cJf "../data.tar.xz" .)
    data="data.tar.xz"
  else
    (cd "$pkgdir/root" && tar -czf "../data.tar.gz" .)
    data="data.tar.gz"
  fi
  printf '2.0\n' > "$pkgdir/debian-binary"
  local debname="${id}_${version}_iphoneos-arm64.deb"
  local debpath="$OUT/debs/$debname"
  python3 - "$pkgdir" "$debpath" "$data" <<'PYAR'
import sys, os
pkgdir, outpath, data_name = sys.argv[1], sys.argv[2], sys.argv[3]
members = [("debian-binary", os.path.join(pkgdir, "debian-binary")),
           ("control.tar.gz", os.path.join(pkgdir, "control.tar.gz")),
           (data_name, os.path.join(pkgdir, data_name))]
buf = bytearray(b"!<arch>\n")
for name, path in members:
    payload = open(path, "rb").read()
    header = f"{name:<16}{0:<12}{0:<6}{0:<6}{'100644':<8}{len(payload):<10}`\n".encode("ascii")
    assert len(header) == 60
    buf += header + payload
    if len(payload) % 2:
        buf += b"\n"
open(outpath, "wb").write(buf)
PYAR
  {
    cat "$pkgdir/DEBIAN/control"
    printf 'Filename: debs/%s\nSize: %s\nMD5sum: %s\nSHA256: %s\n\n' \
      "$debname" "$(stat -c%s "$debpath" 2>/dev/null || stat -f%z "$debpath")" \
      "$(md5 -q "$debpath" 2>/dev/null || md5sum "$debpath" | cut -d' ' -f1)" \
      "$(shasum -a 256 "$debpath" 2>/dev/null | cut -d' ' -f1 || sha256sum "$debpath" | cut -d' ' -f1)"
  } >> "$OUT/Packages"
  echo "Built $id"
}

# 1. Anims
build_dylib Anims Tweaks/Anims/Anims.m
mkdir -p build/payload-anims/var/jb/Library/MobileSubstrate/DynamicLibraries
cp build/Anims/Anims.dylib build/payload-anims/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.anims.dylib
cat > build/payload-anims/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.anims.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Filter</key><dict/></dict></plist>
PL
mkdir -p build/Anims.bundle build/payload-anims/var/jb/Library/PreferenceBundles build/payload-anims/var/jb/Library/PreferenceLoader/Preferences
cp Tweaks/Anims/Anims.bundle-Info.plist build/Anims.bundle/Info.plist
xcrun --sdk iphoneos clang "${CFLAGS[@]}" -bundle -framework Foundation -framework UIKit -undefined dynamic_lookup \
  Tweaks/Anims/AnimsSettings.m -o build/Anims.bundle/Anims
cp -R build/Anims.bundle build/payload-anims/var/jb/Library/PreferenceBundles/Anims.bundle
cp Tweaks/Anims/Anims.prefplist build/payload-anims/var/jb/Library/PreferenceLoader/Preferences/Anims.plist
package com.hvrizxn.anims Anims 1.0.0 "Adjust SpringBoard and app animation speed globally. Settings → Hvrizxn → Anims." build/payload-anims xz

# 2. NoIconFlyIn
build_dylib NoIconFlyIn Tweaks/NoIconFlyIn/NoIconFlyIn.m
mkdir -p build/payload-flyin/var/jb/Library/MobileSubstrate/DynamicLibraries
cp build/NoIconFlyIn/NoIconFlyIn.dylib build/payload-flyin/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.noiconflyin.dylib
cat > build/payload-flyin/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.noiconflyin.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Filter</key><dict><key>Bundles</key><array><string>com.apple.springboard</string></array></dict></dict></plist>
PL
package com.hvrizxn.noiconflyin NoIconFlyIn 1.0.0 "Disables the cover-sheet icon fly-in animation on SpringBoard." build/payload-flyin

# 3. HideLabels
build_dylib HideLabels Tweaks/HideLabels/HideLabels.m
mkdir -p build/payload-labels/var/jb/Library/MobileSubstrate/DynamicLibraries
cp build/HideLabels/HideLabels.dylib build/payload-labels/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.hidelabels.dylib
cat > build/payload-labels/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.hidelabels.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Filter</key><dict><key>Bundles</key><array><string>com.apple.springboard</string></array></dict></dict></plist>
PL
package com.hvrizxn.hidelabels HideLabels 1.0.0 "Hides home screen and folder icon labels on SpringBoard." build/payload-labels

# 4. HideNewDots
build_dylib HideNewDots Tweaks/HideNewDots/HideNewDots.m
mkdir -p build/payload-dots/var/jb/Library/MobileSubstrate/DynamicLibraries
cp build/HideNewDots/HideNewDots.dylib build/payload-dots/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.hidenewdots.dylib
cat > build/payload-dots/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.hidenewdots.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Filter</key><dict><key>Bundles</key><array><string>com.apple.springboard</string></array></dict></dict></plist>
PL
package com.hvrizxn.hidenewdots HideNewDots 1.0.0 "Hides newly installed and recently updated app dot badges." build/payload-dots

# 5. StatusPill
build_dylib StatusPill Tweaks/StatusPill/StatusPill.m
mkdir -p build/payload-pill/var/jb/Library/MobileSubstrate/DynamicLibraries
cp build/StatusPill/StatusPill.dylib build/payload-pill/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.statuspill.dylib
cat > build/payload-pill/var/jb/Library/MobileSubstrate/DynamicLibraries/com.hvrizxn.statuspill.plist <<'PL'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Filter</key><dict><key>Bundles</key><array><string>com.apple.springboard</string></array></dict></dict></plist>
PL
package com.hvrizxn.statuspill StatusPill 1.0.0 "Shows a compact Hvrizxn system overlay pill at the top of SpringBoard." build/payload-pill

# Packages index was appended while building each package.
gzip -kf "$OUT/Packages"
echo "Built $(ls "$OUT/debs"/*.deb 2>/dev/null | wc -l | tr -d ' ') packages in $OUT"
