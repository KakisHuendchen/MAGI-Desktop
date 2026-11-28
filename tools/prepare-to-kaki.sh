#!/bin/bash
set -euo pipefail

MODE="${1:-prepare}"
REPO="shazhudao1412/MAGI-Desktop"
TAP="shazhudao1412/homebrew-tap"
TAG="to-kaki-v0.5.4"
NAME="to kaki"

die(){ echo "ERROR: $*" >&2; exit 1; }

if [ "$MODE" = publish ]; then
  DMG="${2:-}"
  [ -f "$DMG" ] || die "DMG not found"
  [ "$(basename "$DMG")" = to-kaki.dmg ] || die "Expected to-kaki.dmg"
  [ "${TO_KAKI_ARTWORK_OK:-}" = YES ] || die "Confirm redistribution rights for all bundled artwork and code before public release."
  command -v gh >/dev/null || die "GitHub CLI (gh) is required"
  gh auth status
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  SHA="$(shasum -a 256 "$DMG" | awk '{print $1}')"
  if ! gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
    gh release create "$TAG" "$DMG" --repo "$REPO" --target to-kaki --prerelease --title "$NAME" --notes "$NAME"
  fi
  gh release download "$TAG" --repo "$REPO" --pattern to-kaki.dmg --dir "$TMP"
  [ "$(shasum -a 256 "$TMP/to-kaki.dmg" | awk '{print $1}')" = "$SHA" ] || die "Published asset differs from the local build; not modifying tap."
  cat > "$TMP/to-kaki.rb" <<EOF
cask "to-kaki" do
  version "0.5.4"
  sha256 "$SHA"
  url "https://github.com/$REPO/releases/download/$TAG/to-kaki.dmg"
  name "to kaki"
  desc "to kaki"
  homepage "https://github.com/$REPO/tree/to-kaki"
  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on maximum_macos: :tahoe
  app "to kaki.app"
  caveats <<~EOS
    Experimental, ad-hoc signed, not notarized. Requires official ChatGPT.
    Quit ChatGPT before launch; quit it again to restore the normal appearance.
    Local CDP is accessible to other local processes. Do not expose its port.
    Runtime compatibility and independent installation remain unverified.
    Do not disable Gatekeeper globally.
  EOS
end
EOF
  if gh api "repos/$TAP/contents/Casks/to-kaki.rb?ref=main" >/dev/null 2>&1; then
    die "Cask already exists; review it instead of overwriting."
  fi
  B64="$(base64 < "$TMP/to-kaki.rb" | tr -d '\n')"
  gh api --method PUT "repos/$TAP/contents/Casks/to-kaki.rb" -f message="to kaki" -f content="$B64" -f branch=main >/dev/null
  echo "PUBLISHED: https://github.com/$REPO/releases/tag/$TAG"
  echo "brew install --cask shazhudao1412/tap/to-kaki"
  exit 0
fi

[ "$MODE" = prepare ] || die "Usage: prepare SOURCE DOWNLOAD_DIR or publish DMG"
[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] || die "Run on an Apple Silicon Mac."
ROOT="${2:?Source project directory required}"
OUT="${3:?Download directory required}"
[ -d "$ROOT" ] && [ -d "$OUT" ] || die "Source or download directory missing."
NODE="$(command -v node || true)"
[ -n "$NODE" ] || NODE=/opt/homebrew/bin/node
[ -x "$NODE" ] || die "Existing Node runtime not found."
cd "$ROOT"
[ -f theme/contrast-v051.js ] && [ -f engine/startup-theme-v050.mjs ] && [ -f engine/boot-v050.mjs ] || die "Unexpected source version."
echo "===== Performance / startup patch ====="
"$NODE" --input-type=module <<'JS'
import fs from 'node:fs';
import {execFileSync} from 'node:child_process';
const stamp=Date.now();
const changes=new Map();
function read(p){return changes.get(p)??fs.readFileSync(p,'utf8')}
function replace(s,a,b){if(!s.includes(a))throw Error('Missing expected source: '+a.slice(0,100));return s.replace(a,b)}
const contrast='theme/contrast-v051.js';
let s=read(contrast);
if(!s.includes('PURIN_PERF_052')){
  s=replace(s,"  let running=false;","  let running=false;\n  let idle052=0;\n  // PURIN_PERF_052");
  s=replace(s,'r.bottom<=0||r.top>=innerHeight||','r.bottom<=-600||r.top>=innerHeight+600||');
  s=replace(s,'!excluded(e)&&\n          !disabled(e)&&','!list.has(e)&&\n          !excluded(e)&&\n          !disabled(e)&&');
  s=replace(s,"'pointerover','focusin','click',\n    'scroll','resize','visibilitychange'","'focusin','click',\n    'scrollend','resize','visibilitychange'");
  s=replace(s,"'class','style','hidden',","'class','hidden',");
  s=replace(s,'if(dead||timer)return;','if(dead||timer||idle052)return;');
  s=replace(s,'if(!dead)scan();','if(dead)return;\n      if(window.requestIdleCallback){\n        idle052=requestIdleCallback(()=>{idle052=0;if(!dead)scan();},{timeout:250});\n      }else scan();');
  s=replace(s,'clearTimeout(timer);','clearTimeout(timer);\n      if(idle052&&window.cancelIdleCallback)cancelIdleCallback(idle052);');
  s=replace(s,'running=true;','running=true;\n    const scanStarted052=performance.now();');
  s=replace(s,'api.report=report;','report.scanMs=Math.round(performance.now()-scanStarted052);\n      api.report=report;');
  changes.set(contrast,s);
}
for(const name of fs.readdirSync('theme')){
  if(!/^(refine-v0(?:31|38|39)|chart-v033|special-v034|svg-image-v035|code-v036|composer-v041|work-v040)\.js$/.test(name))continue;
  const p='theme/'+name;
  const old=read(p);
  const next=old.replace(/((?:window|document)\.(?:add|remove)EventListener\(\s*['"])scroll(['"]\s*,)/g,'$1scrollend$2');
  if(next!==old)changes.set(p,next);
}
const boot='engine/boot-v050.mjs';
let b=read(boot);
if(!b.includes('PURIN_BOOT_READY_052')){
  b=replace(b,'let themeResult050=null;','let themeResult050=null;\nlet themeChild050=null;\n// PURIN_BOOT_READY_052');
  b=replace(b,"env:process.env,\n      stdio:'inherit'","env:process.env,\n      stdio:['ignore','pipe','inherit']");
  b=replace(b,"  child.once('error',()=>{","  themeChild050=child;\n  let tail052='';\n  child.stdout.on('data',chunk=>{\n    process.stdout.write(chunk);\n    tail052=(tail052+chunk.toString()).slice(-8192);\n    if(tail052.includes('PURIN_LIVE_COLORS_OK'))themeResult050=true;\n  });\n  child.once('error',()=>{");
  b=replace(b,'themeResult050=code===0;','if(themeResult050!==true)themeResult050=false;');
  b=replace(b,'    connection050.close();\n  }\n}',"    connection050.close();\n  }\n  if(themeChild050&&themeChild050.exitCode===null&&themeResult050!==null)themeChild050.kill('SIGTERM');\n}");
  changes.set(boot,b);
}
const staged=[];
for(const [p,source] of changes){
  const suffix=p.endsWith('.mjs')?'.mjs':'.js';
  const tmp=p+'.perf052.tmp'+suffix;
  fs.writeFileSync(tmp,source);
  execFileSync(process.execPath,['--check',tmp],{stdio:'inherit'});
  staged.push([p,tmp]);
}
for(const [p,tmp] of staged){
  fs.copyFileSync(p,p+'.backup-perf052-'+stamp);
  fs.renameSync(tmp,p);
  console.log('PATCHED',p);
}
console.log('PURIN_PERF_052_READY',staged.length);
JS

echo "===== Prepare pet and local easter egg ====="
[ -f theme/pet-easter-egg.js ] && [ -f engine/pet-easter-egg.mjs ] || die "Missing tested local easter egg module."
PET_SRC="${CODEX_HOME:-$HOME/.codex}/pets/purin-desktop"
[ -f "$PET_SRC/pet.json" ] && [ -f "$PET_SRC/spritesheet.webp" ] || die "Installed purin-desktop pet files not found."
"$NODE" -e 'const p=require(process.argv[1]);if(p.id!=="purin-desktop"||p.spritesheetPath!=="spritesheet.webp")process.exit(1)' "$PET_SRC/pet.json"
"$NODE" --check theme/pet-easter-egg.js
"$NODE" --check engine/pet-easter-egg.mjs

echo "===== Build to kaki.app ====="
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/dmg/$NAME.app"
RES="$APP/Contents/Resources"
PAY="$RES/payload"
mkdir -p "$APP/Contents/MacOS" "$PAY/engine" "$PAY/theme" "$PAY/assets/private" "$RES/node/bin"
for f in engine/boot-v050.mjs engine/startup-theme-v050.mjs engine/hot-reload.mjs engine/theme.js engine/pet-easter-egg.mjs; do
  if [ -f "$f" ]; then cp "$f" "$PAY/engine/"; fi
done
for f in theme/*.js theme/*.css; do
  [ -f "$f" ] || continue
  cp "$f" "$PAY/theme/"
done
for f in purin.png friend1.gif friend2.gif friend3.gif friend4.gif; do
  [ -f "assets/private/$f" ] || die "Missing required art: $f"
  cp "assets/private/$f" "$PAY/assets/private/"
done
mkdir -p "$PAY/pet/purin-desktop"
cp "$PET_SRC/pet.json" "$PET_SRC/spritesheet.webp" "$PAY/pet/purin-desktop/"
# Use the tested local egg source, never publish its message in the build script.
"$NODE" --input-type=module - "$PAY" <<'EGG'
import fs from 'node:fs';
import path from 'node:path';
const dir=process.argv[2];
const file=path.join(dir,'engine/pet-easter-egg.mjs');
const source=fs.readFileSync(file,'utf8');
// The mascot may change after the overlay appears; do not bind the click
// handler to the animation asset that happened to be active at startup.
const eggFile=path.join(dir,'theme/pet-easter-egg.js');
const egg=fs.readFileSync(eggFile,'utf8');
const oldGate=/if\s*\(\s*getComputedStyle\(sprite\)\.backgroundImage\s*!==originalArt\s*\)return null;/;
if(!oldGate.test(egg))throw Error('Missing expected tested egg artwork gate');
fs.writeFileSync(eggFile,egg.replace(oldGate,'/* Follow the active native mascot. */').replace('// 更换其他宠物后，不再触发本彩蛋','// Follow the currently selected pet.'));
const anchor='const eggSource=';
const at=source.indexOf(anchor);
if(at<0)throw Error('Missing tested egg connection prefix');
const loop=String.raw`
const eggSource=await fs.readFile(path.join(root,'theme/pet-easter-egg.js'),'utf8');
const pause=ms=>new Promise(r=>setTimeout(r,ms));
let lastMessage='';
let lastScan='';
console.log('PET_WATCH_STARTED');
while(true){
  try{
    if(listener()!==pid)break;
    const targets=await fetch('http://127.0.0.1:'+port+'/json/list',{signal:AbortSignal.timeout(3000)}).then(r=>r.json());
    const matches=[];
    for(const t of targets){
      if(t.type!=='page')continue;
      let u;try{u=new URL(t.webSocketDebuggerUrl)}catch{continue}
      if(u.protocol!=='ws:'||u.hostname!=='127.0.0.1'||u.port!==String(port)||!u.pathname.startsWith('/devtools/page/'))continue;
      if(listener()!==pid)throw Error('Client changed');
      let c;
      try{
        c=await connect(u.href);
        const info=await ev(c,'({origin:location.origin,compact:document.documentElement.classList.contains("compact-window"),sprite:!!document.querySelector("[data-testid=avatar-mascot-button] .codex-avatar-root"),main:!!document.querySelector("aside.app-shell-left-panel"),installed:!!window.__purinPetEgg})');
        if(info?.origin==='app://-'&&info.compact&&info.sprite&&!info.main)matches.push({url:u.href,installed:info.installed});
      }catch{}finally{c?.close()}
    }
    const scan=JSON.stringify({matches:matches.length,installed:matches.length===1&&!!matches[0].installed});
    if(scan!==lastScan){console.log('PET_WATCH_SCAN',scan);lastScan=scan;}
    if(matches.length===1&&!matches[0].installed){
      if(listener()!==pid)break;
      const c=await connect(matches[0].url);
      try{
        const result=await ev(c,'('+eggSource+')()');
        if(result?.installed)console.log('PURIN_PET_EGG_READY');
      }finally{c.close()}
    }
  }catch(e){
    try{if(listener()!==pid)break}catch{break}
    const msg=String(e.message||e);
    if(msg!==lastMessage){console.log('PET_WATCH_RETRY',msg);lastMessage=msg;}
  }
  await pause(5000);
}
`;
fs.writeFileSync(path.join(dir,'engine/pet-watch-v053.mjs'),source.slice(0,at)+loop);
EGG
cp "启动布丁狗V05.command" "$PAY/launch.command"
chmod +x "$PAY/launch.command"
# Do not include logs, backups, user preferences, local pet, account files or browser data.
# Reject common user-specific paths and credential patterns in the code.
if grep -RIlE '/Users/makoto|/Volumes/TTTTTTTT7|sk-(proj-|live-)?[A-Za-z0-9_-]{25,}|gh[pousr]_[A-Za-z0-9]{25,}' "$PAY/engine" "$PAY/theme" "$PAY/launch.command"; then
  die "Possible private path or credential detected in source. Review listed files before distributing."
fi
for f in "$PAY"/engine/*.mjs "$PAY"/engine/*.js "$PAY"/theme/*.js; do
  [ -f "$f" ] || continue
  "$NODE" --check "$f"
done
VER="$("$NODE" -p 'process.version')"
case "$VER" in v[0-9]*.[0-9]*.[0-9]*) ;; *) die "Unrecognized Node version: $VER";; esac
DIST="node-$VER-darwin-arm64"
curl -fL --retry 2 "https://nodejs.org/dist/$VER/$DIST.tar.gz" -o "$STAGE/$DIST.tar.gz"
curl -fL --retry 2 "https://nodejs.org/dist/$VER/SHASUMS256.txt" -o "$STAGE/SHASUMS256.txt"
(cd "$STAGE"; awk -v file="$DIST.tar.gz" '$2==file' SHASUMS256.txt > expected.sha; test -s expected.sha; shasum -a 256 -c expected.sha; tar -xzf "$DIST.tar.gz")
cp "$STAGE/$DIST/bin/node" "$RES/node/bin/"
cp "$STAGE/$DIST/LICENSE" "$RES/node/"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>to-kaki-launch</string>
<key>CFBundleIdentifier</key><string>com.mykaki.to-kaki</string>
<key>CFBundleName</key><string>to kaki</string>
<key>CFBundleDisplayName</key><string>to kaki</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.5.4</string>
<key>CFBundleVersion</key><string>54</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
cat > "$APP/Contents/MacOS/to-kaki-launch" <<'LAUNCH'
#!/bin/bash
set -euo pipefail
RES="$(cd "$(dirname "$0")/../Resources" && pwd -P)"
SUPPORT="$HOME/Library/Application Support/to kaki"
LOGDIR="$HOME/Library/Logs/to kaki"
mkdir -p "$SUPPORT" "$LOGDIR"
export PATH="$RES/node/bin:/usr/bin:/bin:/usr/sbin:/sbin"
# Writable, isolated per-launch copy; signed app bundle stays read-only.
RUNTIME="$(mktemp -d "$SUPPORT/runtime.XXXXXXXX")"
WATCH=""
BOOT=""
cleanup(){
  if [ -n "$WATCH" ]; then kill "$WATCH" 2>/dev/null || true; wait "$WATCH" 2>/dev/null || true; fi
  if [ -n "$BOOT" ]; then kill "$BOOT" 2>/dev/null || true; wait "$BOOT" 2>/dev/null || true; fi
  rm -rf "$RUNTIME"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
ditto "$RES/payload" "$RUNTIME"
mkdir -p "$RUNTIME/diagnostics"
# Install the bundled pet only if no existing entry uses this ID.
PET_HOME="${CODEX_HOME:-$HOME/.codex}/pets"
mkdir -p "$PET_HOME"
if mkdir "$PET_HOME/purin-desktop" 2>/dev/null; then
  cp "$RUNTIME/pet/purin-desktop/pet.json" "$RUNTIME/pet/purin-desktop/spritesheet.webp" "$PET_HOME/purin-desktop/"
fi
alert(){
  /usr/bin/osascript -e 'display alert "to kaki" message "请先完全退出 ChatGPT，再重新打开 to kaki。详细信息见 Library/Logs/to kaki/launch.log。"'
}
if /usr/bin/pgrep -x ChatGPT >/dev/null 2>&1 || /usr/sbin/lsof -nP -iTCP:57350 -sTCP:LISTEN >/dev/null 2>&1; then
  alert
  exit 1
fi
export PURIN_ROOT="$RUNTIME"
# The existing boot launcher may stay alive. Start the pet watcher independently.
echo "TO_KAKI_V054_LAUNCH $(date)" >>"$LOGDIR/launch.log"
/bin/bash "$RUNTIME/launch.command" >>"$LOGDIR/launch.log" 2>&1 &
BOOT=$!
READY=0
for i in $(seq 1 90); do
  if /usr/bin/curl --noproxy '*' -fsS --max-time 1 http://127.0.0.1:57350/json/list >/dev/null 2>&1; then
    READY=1
    break
  fi
  if [ -n "$BOOT" ] && ! kill -0 "$BOOT" 2>/dev/null; then
    if ! wait "$BOOT"; then BOOT=""; alert; exit 1; fi
    BOOT=""
  fi
  sleep 1
done
if [ "$READY" -ne 1 ]; then
  echo "PET_WATCH_PORT_TIMEOUT" >>"$LOGDIR/launch.log"
  alert
  exit 1
fi
# The watcher reuses the established signed-process and loopback checks.
# Retry if the CDP service is not yet fully initialized.
(
  CHILD=""
  stop_child(){
    if [ -n "$CHILD" ]; then kill "$CHILD" 2>/dev/null || true; wait "$CHILD" 2>/dev/null || true; fi
    exit 0
  }
  trap stop_child TERM INT
  for attempt in 1 2 3 4 5; do
    /usr/bin/curl --noproxy '*' -fsS --max-time 1 http://127.0.0.1:57350/json/list >/dev/null 2>&1 || exit 0
    "$RES/node/bin/node" "$RUNTIME/engine/pet-watch-v053.mjs" &
    CHILD=$!
    if wait "$CHILD"; then exit 0; fi
    CHILD=""
    sleep 3
  done
) >>"$LOGDIR/launch.log" 2>&1 &
WATCH=$!
if [ -n "$BOOT" ]; then
  if ! wait "$BOOT"; then BOOT=""; alert; exit 1; fi
  BOOT=""
fi
wait "$WATCH" || true
WATCH=""
LAUNCH
chmod +x "$APP/Contents/MacOS/to-kaki-launch"
plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - "$RES/node/bin/node"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
ln -s /Applications "$STAGE/dmg/Applications"
hdiutil create -size 1g -volname "$NAME" -srcfolder "$STAGE/dmg" -format UDZO "$STAGE/to-kaki.dmg"
hdiutil verify "$STAGE/to-kaki.dmg"
if [ -e "$OUT/to-kaki.dmg" ]; then
  mv "$OUT/to-kaki.dmg" "$OUT/to-kaki.dmg.backup-$(date +%Y%m%d-%H%M%S)"
fi
mv "$STAGE/to-kaki.dmg" "$OUT/to-kaki.dmg"
(cd "$OUT"; shasum -a 256 to-kaki.dmg > to-kaki.dmg.sha256)
echo "LOCAL_DMG_READY $OUT/to-kaki.dmg"
echo "Public release has NOT been uploaded. Review artwork permissions and test locally first."
