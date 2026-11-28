#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

bundle_dir="target/$TARGET/release/bundle/$BUNDLE"
temp_dir=$(mktemp -d)
case "$BUNDLE" in
  nsis)
    files=( "$bundle_dir"/*.exe )
    [[ ${#files[@]} == 1 ]]
    7z x -y "-o$(cygpath -w "$temp_dir")" "${files[0]}" > /dev/null
    core=$(find "$temp_dir" -name clash-rs.exe -type f)
    [[ -f "$core" && -f "$(dirname "$core")/clash-verge.exe" ]]
    cmp "$core" "src-tauri/sidecar/clash-rs-$TARGET.exe"
    "$core" --help | grep -- '--controller-pipe-sddl' > /dev/null
    ;;
  dmg)
    files=( "$bundle_dir"/*.dmg )
    [[ ${#files[@]} == 1 ]]
    hdiutil attach "${files[0]}" -readonly -nobrowse -mountpoint "$temp_dir"
    trap 'hdiutil detach "$temp_dir"' EXIT
    apps=( "$temp_dir"/*.app )
    [[ ${#apps[@]} == 1 ]]
    macos="${apps[0]}/Contents/MacOS"
    executable=$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "${apps[0]}/Contents/Info.plist")
    core="$macos/clash-rs"
    [[ -x "$macos/$executable" && -x "$core" ]]
    lipo "$core" -verify_arch arm64
    ;;
  deb)
    files=( "$bundle_dir"/*.deb )
    [[ ${#files[@]} == 1 ]]
    dpkg-deb -x "${files[0]}" "$temp_dir"
    core="$temp_dir/usr/bin/clash-rs"
    [[ -x "$temp_dir/usr/bin/clash-verge" && -x "$core" ]]
    cmp "$core" "src-tauri/sidecar/clash-rs-$TARGET"
    ;;
  *) exit 1 ;;
esac

"$core" -v
"$core" --help | grep -- '--compatibility' > /dev/null
mkdir -p release-assets
cp "${files[0]}" "release-assets/Clash.Verge-$VERSION-$TARGET.${files[0]##*.}"
