#!/bin/sh
# Builds "Surfd Rust.app" in target/macos from a release build of the client.
# Usage: tools/macos-bundle.sh [--universal]
set -eu
cd "$(dirname "$0")/.."

version=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)
out=target/macos
app="$out/Surfd Rust.app"

if [ "${1:-}" = "--universal" ]; then
    rustup target add aarch64-apple-darwin x86_64-apple-darwin
    cargo build --release --locked --target aarch64-apple-darwin
    cargo build --release --locked --target x86_64-apple-darwin
    mkdir -p "$out"
    lipo -create -output "$out/bevy-surf" \
        target/aarch64-apple-darwin/release/bevy-surf \
        target/x86_64-apple-darwin/release/bevy-surf
    binary="$out/bevy-surf"
else
    cargo build --release --locked
    binary=target/release/bevy-surf
fi

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/bevy-surf"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Surfd Rust</string>
    <key>CFBundleDisplayName</key><string>Surfd Rust</string>
    <key>CFBundleIdentifier</key><string>io.github.surfd-rust</string>
    <key>CFBundleExecutable</key><string>bevy-surf</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict>
</plist>
PLIST
# Ad-hoc signature so Gatekeeper and the Keychain can identify the app on this Mac.
codesign --force --deep --sign - "$app"
echo "Built $app"
