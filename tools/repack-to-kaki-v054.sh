#!/bin/bash
set -euo pipefail
[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] || { echo "Apple Silicon macOS runner required"; exit 1; }
OUT="${1:?Output directory}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)"
[ ! -e "$OUT/to-kaki.dmg" ] || { echo "Refusing to overwrite an existing output"; exit 1; }
TMP="$(mktemp -d)"
MOUNT="$TMP/mount"
mkdir -p "$MOUNT" "$TMP/dmg"
mounted=0
cleanup(){
  if [ "$mounted" -eq 1 ]; then hdiutil detach "$MOUNT" || true; fi
  rm -rf "$TMP"
}
trap cleanup EXIT
curl -fL --retry 3 'https://github.com/shazhudao1412/MAGI-Desktop/releases/download/tokakitest/to-kaki.dmg' -o "$TMP/base.dmg"
echo '6c2cbba57b5462d0e8e5c92795f4a5a71cec261eb5e54e0d3bf0c3bf6ef18fb9  base.dmg' > "$TMP/base.sha256"
(cd "$TMP"; shasum -a 256 -c base.sha256)
hdiutil verify "$TMP/base.dmg"
hdiutil attach "$TMP/base.dmg" -readonly -nobrowse -mountpoint "$MOUNT"
mounted=1
ditto "$MOUNT/to kaki.app" "$TMP/dmg/to kaki.app"
hdiutil detach "$MOUNT"
mounted=0
APP="$TMP/dmg/to kaki.app"
RES="$APP/Contents/Resources"
PAY="$RES/payload"
NODE="$RES/node/bin/node"
[ -f "$PAY/engine/pet-easter-egg.mjs" ] && [ -f "$PAY/theme/pet-easter-egg.js" ] && [ -x "$NODE" ] || { echo "Base package incomplete"; exit 1; }
[ "$( /usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Contents/Info.plist")" = com.mykaki.to-kaki ]
codesign --verify --deep --strict "$APP"
chmod u+w "$APP/Contents/Info.plist" "$APP/Contents/MacOS/to-kaki-launch" "$PAY/theme/pet-easter-egg.js"
cat > "$PAY/theme/pet-egg-v21-template.js" <<'PET_V21'
function installPetEgg(message){
  const SELECTOR='[data-testid="avatar-mascot-button"]';
  const SPRITE='.codex-avatar-root';
  function currentPet(){
    const el=document.querySelector(SELECTOR);
    return el?.querySelector(SPRITE)?el:null;
  }
  if(!document.documentElement.classList.contains('compact-window')||!currentPet())throw Error('Native mascot not found');
  window.__purinPetEgg?.dispose?.();
  let stage=0, deadline=0, taps=[], accepted=0, triggers=0, events={}, matched=0;
  let lastCount=null, bubble=null, hideTimer=0, resetTimer=0, frame=0, motion=null, cooldown=0;
  const seen=new WeakSet();
  const types=['pointerdown','pointerup','mousedown','mouseup','click','dblclick'];
  document.getElementById('purin-pet-egg-style')?.remove();
  document.getElementById('purin-pet-secret')?.remove();
  const style=document.createElement('style');
  style.id='purin-pet-egg-style';
  style.textContent=`
    #purin-pet-secret {
      position:fixed; z-index:2147483647;
      pointer-events:none!important; box-sizing:border-box;
      width:max-content; max-width:min(330px,calc(100vw - 20px));
      background:#fff9ed; color:#79503c;
      border:1.5px solid #cda76c; border-radius:17px;
      padding:11px 17px; font:600 16px/1.65 -apple-system,"PingFang SC",sans-serif;
      text-align:center; box-shadow:0 5px 20px #79503c26;
      overflow-wrap:anywhere; white-space:pre-line;
      animation:purinEgg2Pop .35s ease-out both;
    }
    #purin-pet-secret::after {
      content:""; position:absolute; left:var(--tail-x,50%); bottom:-7px;
      width:12px; height:12px; background:#fff9ed;
      border-right:1.5px solid #cda76c; border-bottom:1.5px solid #cda76c;
      transform:translateX(-50%) rotate(45deg);
    }
    #purin-pet-secret[data-below="true"]::after { top:-7px; bottom:auto; transform:translateX(-50%) rotate(225deg); }
    #purin-pet-secret .purin-egg-heart { color:#de8b86; font-size:21px; line-height:1.4; animation:purinEgg2Heart .9s ease-in-out infinite alternate; }
    @keyframes purinEgg2Pop {0%{opacity:0;transform:translateY(12px) scale(.8)}75%{opacity:1;transform:translateY(-2px) scale(1.04)}100%{opacity:1;transform:translateY(0) scale(1)}}
    @keyframes purinEgg2Heart {from{transform:scale(.88)}to{transform:scale(1.12)}}
  `;
  document.head.append(style);
  function removeBubble(){
    clearTimeout(hideTimer);cancelAnimationFrame(frame);
    bubble?.remove();bubble=null;
  }
  function follow(){
    if(!bubble)return;
    const pet=currentPet();
    if(!pet){removeBubble();return}
    const r=pet.getBoundingClientRect(),w=bubble.offsetWidth,h=bubble.offsetHeight;
    const center=r.left+r.width/2;
    const x=Math.max(10,Math.min(innerWidth-w-10,center-w/2));
    const below=r.top<h+30&&r.bottom+h+20<innerHeight;
    const y=Math.max(10,Math.min(innerHeight-h-10,below?r.bottom+20:r.top-h-20));
    bubble.style.left=x+'px';bubble.style.top=y+'px';
    bubble.dataset.below=String(below);
    bubble.style.setProperty('--tail-x',Math.max(15,Math.min(w-15,center-x))+'px');
    frame=requestAnimationFrame(follow);
  }
  let motionReport={stage:0,frames:0,peak:0,finished:false,target:null};
  function move(which){
    motion?.cancel();
    const pet=currentPet();
    const sprite=pet?.querySelector(SPRITE);
    if(!sprite)return;
    // The sprite's own CSS animation is left untouched. Move its existing
    // visual wrapper, confirmed in the native desktop-pet renderer.
    const wrap=pet.parentElement;
    const target=wrap?.classList.contains('absolute')&&wrap.classList.contains('inset-0')?wrap:pet;
    const previous=target.style.getPropertyValue('transform');
    const priority=target.style.getPropertyPriority('transform');
    const computed=getComputedStyle(target).transform;
    const base=computed==='none'?'':computed+' ';
    const keys=which===1
      ?[[0,0,0],[0,-12,-12],[0,-5,13],[0,-9,-9],[0,0,5],[0,0,0]]
      :which===2
        ?[[0,0,0],[-13,0,-8],[13,0,8],[-11,0,-6],[11,0,6],[0,0,0]]
        :[[0,0,0],[0,-38,-5],[0,0,0],[0,-24,5],[0,0,0]];
    const duration=which===3?1150:950;
    const start=performance.now();
    let raf=0,stopped=false,assigned='';
    motionReport={stage:which,frames:0,peak:0,finished:false,target:target===pet?'mascot':'visual-wrapper'};
    function stop(){
      if(stopped)return;
      stopped=true;cancelAnimationFrame(raf);
      if(target.style.getPropertyValue('transform')===assigned){
        if(previous)target.style.setProperty('transform',previous,priority);
        else target.style.removeProperty('transform');
      }
      motionReport.finished=true;
    }
    motion={cancel:stop};
    function tick(now){
      if(stopped)return;
      if(!target.isConnected){stop();return}
      const progress=Math.min(1,(now-start)/duration);
      const n=progress*(keys.length-1);
      const i=Math.min(keys.length-2,Math.floor(n));
      const f=n-i;
      const ease=(1-Math.cos(Math.PI*f))/2;
      const [x,y,angle]=keys[i].map((v,j)=>v+(keys[i+1][j]-v)*ease);
      target.style.setProperty('transform',base+'translate3d('+x+'px,'+y+'px,0) rotate('+angle+'deg)','important');
      assigned=target.style.getPropertyValue('transform');
      motionReport.frames++;
      motionReport.peak=Math.max(motionReport.peak,Math.round(Math.max(Math.abs(x),Math.abs(y),Math.abs(angle))));
      if(progress<1)raf=requestAnimationFrame(tick);
      else stop();
    }
    raf=requestAnimationFrame(tick);
  }
  function show(which){
    removeBubble();
    bubble=document.createElement('div');bubble.id='purin-pet-secret';
    bubble.setAttribute('role','status');
    const text=document.createElement('div');
    text.textContent=which===1?'你干嘛':which===2?'不要吵我':'好吧好吧告诉你吧……\n'+message;
    bubble.append(text);
    if(which===3){const heart=document.createElement('div');heart.className='purin-egg-heart';heart.textContent='♥';bubble.append(heart)}
    document.body.append(bubble);follow();move(which);
    hideTimer=setTimeout(removeBubble,which===3?7500:3500);
  }
  function reset(){
    clearTimeout(resetTimer);stage=0;deadline=0;taps=[];
  }
  function next(now){
    const which=stage+1;
    taps=[];triggers++;show(which);
    clearTimeout(resetTimer);
    if(which===3){reset();cooldown=now+7500;return}
    stage=which;deadline=now+20000;
    resetTimer=setTimeout(reset,20000);
  }
  function handle(e){
    if(seen.has(e))return;seen.add(e);
    events[e.type]=(events[e.type]||0)+1;
    const el=currentPet();if(!el)return;
    const r=el.getBoundingClientRect();
    const inside=e.composedPath().includes(el)||(Number.isFinite(e.clientX)&&Number.isFinite(e.clientY)&&e.clientX>=r.left&&e.clientX<=r.right&&e.clientY>=r.top&&e.clientY<=r.bottom);
    if(!inside)return;matched++;
    if((typeof e.button==='number'&&e.button!==0)||e.type==='dblclick')return;
    const now=performance.now();
    const kind=e.type.endsWith('down')?'down':e.type.endsWith('up')?'up':'click';
    // Match the click counting method verified with five pointer events.
    if(lastCount){
      const elapsed=now-lastCount.time;
      if(kind===lastCount.kind&&e.type!==lastCount.type&&elapsed<100)return;
      if(kind==='up'&&lastCount.kind==='down'&&elapsed<650)return;
      if(kind==='click'&&lastCount.kind!=='click'&&elapsed<650)return;
    }
    lastCount={kind,type:e.type,time:now};
    if(now<cooldown)return;
    if(stage&&now>deadline)reset();
    accepted++;
    if(stage===0)taps=taps.filter(t=>now-t<=4000);
    taps.push(now);
    if(taps.length>=(stage===0?5:3))next(now);
  }
  for(const type of types){
    window.addEventListener(type,handle,true);
    document.addEventListener(type,handle,true);
  }
  window.__purinPetEgg={
    status(){return {version:'2.1',motion:motionReport,installed:true,stage,clicks:taps.length,remainingSeconds:stage?Math.max(0,Math.ceil((deadline-performance.now())/1000)):null,accepted,matched,events,triggers,bubble:!!bubble}},
    dispose(){
      reset();removeBubble();motion?.cancel();style.remove();
      for(const type of types){window.removeEventListener(type,handle,true);document.removeEventListener(type,handle,true)}
    }
  };
  return window.__purinPetEgg.status();
}
PET_V21
"$NODE" --input-type=module - "$PAY" <<'EGG'
import fs from 'node:fs';
import path from 'node:path';
const dir=process.argv[2];
const file=path.join(dir,'engine/pet-easter-egg.mjs');
const source=fs.readFileSync(file,'utf8');
const eggFile=path.join(dir,'theme/pet-easter-egg.js');
const egg=fs.readFileSync(eggFile,'utf8');
const message=egg.match(/\bconst\s+MESSAGE\s*=\s*(['"])([^'"\r\n]+)\1\s*;/)?.[2];
if(!message)throw Error('Missing local easter egg message');
const template=fs.readFileSync(path.join(dir,'theme/pet-egg-v21-template.js'),'utf8').trim();
const bundled='function installPetEgg(){\n const MESSAGE='+JSON.stringify(message)+';\n return ('+template+')(MESSAGE);\n}\n';
fs.writeFileSync(eggFile,bundled);
fs.unlinkSync(path.join(dir,'theme/pet-egg-v21-template.js'));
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
        const info=await ev(c,'({origin:location.origin,compact:document.documentElement.classList.contains("compact-window"),sprite:!!document.querySelector("[data-testid=avatar-mascot-button] .codex-avatar-root"),main:!!document.querySelector("aside.app-shell-left-panel"),installed:window.__purinPetEgg?.status?.()?.version==="2.1"})');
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
        if(result?.installed&&result.version==='2.1')console.log('PURIN_PET_EGG_V21_READY');
        else throw Error('Unexpected egg version');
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
echo "TO_KAKI_V054_V21_LAUNCH $(date)" >>"$LOGDIR/launch.log"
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
/usr/libexec/PlistBuddy -c 'Set :CFBundleShortVersionString 0.5.4' "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Set :CFBundleVersion 54' "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist"
bash -n "$APP/Contents/MacOS/to-kaki-launch"
"$NODE" --check "$PAY/theme/pet-easter-egg.js"
"$NODE" --check "$PAY/engine/pet-watch-v053.mjs"
# Validate the actual generated version, message wrapper, and startup wiring.
"$NODE" --input-type=module - "$PAY" <<'CHECK'
import fs from 'node:fs';
import path from 'node:path';
const root=process.argv[2];
const egg=fs.readFileSync(path.join(root,'theme/pet-easter-egg.js'),'utf8');
if(!egg.includes("version:'2.1'")||!egg.includes('stage===0?5:3')||!egg.includes('deadline=now+20000'))throw Error('Incorrect egg');
if(!fs.readFileSync(path.join(root,'engine/pet-watch-v053.mjs'),'utf8').includes('PURIN_PET_EGG_V21_READY'))throw Error('Incorrect watcher');
new Function('return ('+egg+')');
console.log('PACKAGED_PET_V21_OK');
CHECK
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
ln -s /Applications "$TMP/dmg/Applications"
hdiutil create -size 1g -volname 'to kaki' -srcfolder "$TMP/dmg" -format UDZO "$TMP/to-kaki.dmg"
hdiutil verify "$TMP/to-kaki.dmg"
mv "$TMP/to-kaki.dmg" "$OUT/to-kaki.dmg"
(cd "$OUT"; shasum -a 256 to-kaki.dmg > to-kaki.dmg.sha256)
cat "$OUT/to-kaki.dmg.sha256"
