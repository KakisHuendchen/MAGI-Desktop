#!/bin/bash
# Build a local, ad-hoc signed app. No package downloads, installers or launch agents.
set -euo pipefail
cd "$(dirname "$0")"
unset NODE_OPTIONS NODE_PATH NODE_V8_COVERAGE

die() { printf '%s\n' "$*" >&2; exit 1; }
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || die 'Use a native Apple Silicon macOS shell.'
[[ ! -L build ]] || die 'build/ must not be a symlink.'
mkdir -p build
out="$PWD/build/MAGI 1.1.app"
[[ ! -e "$out" && ! -L "$out" ]] || die "An app already exists at $out. Move it before rebuilding."
tmp="$(mktemp -d "$PWD/build/.magi.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
app="$tmp/MAGI 1.1.app"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res/deps" "$tmp/MAGI.iconset"
cp Info.plist "$app/Contents/"
/usr/bin/plutil -lint "$app/Contents/Info.plist"

# Homebrew's node executable uses relative paths to shared libraries. Keep
# it in place by default. Only bundle a standalone distribution on request.
node_bin="${NODE_BIN:-$(command -v node || true)}"
if [[ -n "${NODE_DIST:-}" ]]; then
  node_bin="$NODE_DIST/bin/node"
  [[ -f "$NODE_DIST/LICENSE" ]] || die 'NODE_DIST must include the matching Node.js LICENSE.'
fi
[[ "$node_bin" == /* && -x "$node_bin" && -f "$node_bin" ]] || die 'Provide an absolute NODE_BIN or NODE_DIST path.'
check_node() {
  "$1" --disable-sigusr1 -e 'if (process.arch !== "arm64" || process.versions.node.split(".")[0] !== "26") process.exit(1)' ||
    die 'A working Apple Silicon Node.js 26 runtime is required.'
}
check_node "$node_bin"
if [[ -n "${NODE_DIST:-}" ]]; then
  mkdir -p "$res/node/bin"
  /usr/bin/install -m 755 "$node_bin" "$res/node/bin/node"
  cp "$NODE_DIST/LICENSE" "$res/node/LICENSE"
  node_bin="$res/node/bin/node"
  check_node "$node_bin"
else
  printf '%s\n' "$node_bin" > "$res/node-path.txt"
fi

# Copy only explicitly supplied optional helpers. Preserve the framework
# layout of media-control. Never copy an existing MAGI profile or user data.
if [[ -n "${MAGI_DEPS:-}" ]]; then
  [[ "$MAGI_DEPS" == /* && -d "$MAGI_DEPS" ]] || die 'MAGI_DEPS must be an absolute directory.'
  for tool in macmon audiotee; do
    [[ -e "$MAGI_DEPS/$tool" ]] || continue
    [[ -x "$MAGI_DEPS/$tool" && -f "$MAGI_DEPS/$tool" ]] || die "Invalid helper: $tool"
    /usr/bin/install -m 755 "$MAGI_DEPS/$tool" "$res/deps/$tool"
  done
  if [[ -d "$MAGI_DEPS/media-control" ]]; then
    [[ -x "$MAGI_DEPS/media-control/bin/media-control" ]] || die 'Missing media-control/bin/media-control'
    /usr/bin/ditto "$MAGI_DEPS/media-control" "$res/deps/media-control"
  fi
fi

"$node_bin" --test tests/*.test.mjs
for file in src/*.js src/*.mjs; do "$node_bin" --check "$file"; done
cp src/{bridge.mjs,main.mjs,sensors.mjs,render.js,theme.css,hud.css,mark.svg,triad.svg,unit02.svg} "$res/"
/usr/bin/clang -std=c11 -O2 -Wall -Wextra -Werror src/network.c -o "$res/deps/magi-network"
swift_flags=(-nonlib-dependency-scanner -module-cache-path "$PWD/build/modules" -O)
/usr/bin/swiftc "${swift_flags[@]}" src/Launcher.swift -o "$app/Contents/MacOS/MAGILauncher"
/usr/bin/swiftc "${swift_flags[@]}" BuildIcon.swift -o "$tmp/BuildIcon"
"$tmp/BuildIcon" "$tmp/MAGI.iconset" "$PWD/src/mark.svg"
/usr/bin/iconutil -c icns "$tmp/MAGI.iconset" -o "$res/MAGI.icns"
/usr/bin/codesign --force --sign - --timestamp=none "$res/deps/magi-network"
/usr/bin/codesign --force --sign - --timestamp=none "$app"
/usr/bin/codesign --verify --strict --verbose=2 "$app"
mv -n "$app" "$out"
[[ ! -e "$app" ]] || die 'Another build finished first.'
printf 'Built %s\n' "$out"
