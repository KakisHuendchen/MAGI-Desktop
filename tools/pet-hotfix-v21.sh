#!/bin/bash
set -euo pipefail

[ "$(uname -s)" = Darwin ] || { echo "Run on the Mac, not an SSH server."; exit 1; }
APP="/Applications/to kaki.app/Contents/Resources"
LOCAL="/Volumes/TTTTTTTT7/PURIN_Desktop_v0.1"
if [ -f "$APP/payload/engine/pet-easter-egg.mjs" ]; then
  export PURIN_ROOT="$APP/payload"
  NODE="$APP/node/bin/node"
elif [ -f "$LOCAL/engine/pet-easter-egg.mjs" ]; then
  export PURIN_ROOT="$LOCAL"
  NODE="$(command -v node || true)"
  [ -n "$NODE" ] || NODE="/opt/homebrew/bin/node"
else
  echo "Install to kaki or locate the original project first."
  exit 1
fi
[ -x "$NODE" ] || { echo "Node runtime not found."; exit 1; }
export EGG_ACTION="${1:-install}"
case "$EGG_ACTION" in install|status) ;; *) echo "Use install or status"; exit 1;; esac
export EGG_TMP="$(mktemp -d)"
trap 'rm -rf "$EGG_TMP"' EXIT

cat > "$EGG_TMP/template.js" <<'PET'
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
PET

"$NODE" --check "$EGG_TMP/template.js"
"$NODE" --input-type=module <<'JS'
import fs from 'node:fs';
import path from 'node:path';
const root=process.env.PURIN_ROOT,tmp=process.env.EGG_TMP;
const existing=fs.readFileSync(path.join(root,'theme/pet-easter-egg.js'),'utf8');
const message=existing.match(/\bconst\s+MESSAGE\s*=\s*(['"])([^'"\r\n]+)\1\s*;/)?.[2];
if(!message)throw Error('Missing original local easter egg message');
const template=fs.readFileSync(path.join(tmp,'template.js'),'utf8').trim();
fs.writeFileSync(path.join(tmp,'egg.js'),'('+template+')('+JSON.stringify(message)+')');
const source=fs.readFileSync(path.join(root,'engine/pet-easter-egg.mjs'),'utf8');
const at=source.indexOf('const eggSource=');
if(at<0)throw Error('Missing known verified CDP connection prefix');
const runner=String.raw`
const eggSource=await fs.readFile(path.join(process.env.EGG_TMP,'egg.js'),'utf8');
const targets=await fetch('http://127.0.0.1:'+port+'/json/list',{signal:AbortSignal.timeout(3000)}).then(r=>r.json());
const matches=[];
for(const target of targets){
  if(target.type!=='page')continue;
  let u;try{u=new URL(target.webSocketDebuggerUrl)}catch{continue}
  if(u.protocol!=='ws:'||u.hostname!=='127.0.0.1'||u.port!==String(port)||!u.pathname.startsWith('/devtools/page/'))continue;
  if(listener()!==pid)throw Error('Client changed');
  const conn=await connect(u.href);
  try{
    const info=await ev(conn,'({origin:location.origin,compact:document.documentElement.classList.contains("compact-window"),sprite:!!document.querySelector("[data-testid=avatar-mascot-button] .codex-avatar-root"),main:!!document.querySelector("aside.app-shell-left-panel")})');
    if(info?.origin==='app://-'&&info.compact&&info.sprite&&!info.main)matches.push(u.href);
  }finally{conn.close()}
}
if(matches.length!==1)throw Error('Open the native desktop pet and keep it visible.');
if(listener()!==pid)throw Error('Client changed');
const conn=await connect(matches[0]);
try{
  const checking=process.env.EGG_ACTION==='status';
  const result=await ev(conn,checking?'window.__purinPetEgg?.status?.()||null':eggSource);
  if(!result?.installed)throw Error('Egg not installed');
  console.log(checking?'PET_STATUS':'PET_EGG_V21_READY',JSON.stringify(result));
}finally{conn.close()}
`;
fs.writeFileSync(path.join(tmp,'runner.mjs'),source.slice(0,at)+runner);
JS
"$NODE" --check "$EGG_TMP/egg.js"
"$NODE" --check "$EGG_TMP/runner.mjs"
"$NODE" "$EGG_TMP/runner.mjs"
