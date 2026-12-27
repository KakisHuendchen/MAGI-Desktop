function installMAGI(mod, assets) {
  'use strict';
  if (location.protocol !== 'app:' || location.host !== '-' || window !== top || !document.body) return false;
  globalThis.__magi11?.dispose();
  if (!mod.theme) return true;
  const html=document.documentElement;
  const flags=['','-composer','-scrollbar','-details'].filter(k=>!k || mod[k.slice(1)]);
  for(const k of flags)html.setAttribute('data-magi11'+k,'');
  const style=document.createElement('style');
  style.id='magi-theme-11';style.textContent=assets.theme;
  document.head.append(style);
  const host=document.createElement('div');
  host.id='magi-hud-11';host.setAttribute('aria-hidden','true');
  const root=host.attachShadow({mode:'closed'});
  // Only bundled, static SVG and style assets enter this template.
  root.innerHTML=`<style>${assets.hud}</style>
  <div id="stage" hidden>
    <div id="grid">
      <svg viewBox="0 0 1000 760" preserveAspectRatio="none" fill="none" stroke="#99412f" stroke-width="1">
        <path d="M0 198H123L197 272H388L490 170H740L816 246H1000 M0 620H82L192 510H328L386 568H585L653 500H1000 M220 0V70L264 114 M730 0V92L785 147"/>
        <path d="M404 330l32-55h64l32 55-32 55h-64z M504 388l32-55h64l32 55-32 55h-64z M404 446l32-55h64l32 55-32 55h-64z"/>
        <circle cx="490" cy="170" r="5"/><circle cx="653" cy="500" r="5"/>
      </svg>
    </div>
    <div id="unit">${assets.unit}</div>
    <div id="stamp"><div id="seal">${assets.mark}</div><div id="name">MAGI<small>NERV / EVA-02</small></div></div>
    <div id="left">
      <div id="clock"><div id="time"></div><div id="date"><span id="ymd"></span><span id="dow"></span></div></div>
      <div id="sys"><span>SYS.02 / LINK</span><span id="online"></span></div>
      <div id="net">
        <svg viewBox="0 0 50 50" fill="none" stroke="#a76a4d">
          <circle cx="25" cy="25" r="22"/><circle cx="25" cy="25" r="14" stroke-dasharray="2 3"/><path d="M25 0v50M0 25h50M25 25L40 9"/>
          <circle cx="35" cy="14" r="2.5" fill="#c3d58a" stroke="none"/>
        </svg>
        <div id="rates"><span>↓ RX</span><span id="rx">—</span><span>↑ TX</span><span id="tx">—</span></div>
      </div>
      <div id="media"><img id="art" hidden alt=""><div id="track"><div id="title">NO MEDIA</div><div id="artist"></div><div id="rail"><div id="elapsed"></div></div></div></div>
      <div id="audio"><svg viewBox="0 0 144 30" preserveAspectRatio="none" id="bands"><path stroke="#b7c083" stroke-width="4" id="wave"/></svg></div>
    </div>
    <div id="right"><div id="triad">${assets.triad}</div><div id="state"><span>OPERATION</span><b id="mode">STANDBY</b></div></div>
  </div>`;
  document.body.append(host);
  const $=s=>root.getElementById(s);
  const text=(n,v)=>{if(n.textContent!==v)n.textContent=v};
  const show=(id,v)=>{if($(id).hidden===!!v)$(id).hidden=!v};
  const stage=$('stage'),events=new AbortController();
  const on=(el,k,fn)=>el?.addEventListener(k,fn,{signal:events.signal});
  const cells=['ram','cpu','gpu'].map(k=>[k,root.querySelector('[data-value="'+k+'"]'),root.querySelector('[data-bar="'+k+'"]')]);
  let clock=0,frame=0,last='',dead=false,playing=null,first=true;
  let editor,pane,place,footer;
  const selector='[data-composer-body],[class*="ComposerLayoutBody-"]';
  const skip='[data-app-shell-active-page="false"],[data-app-shell-focus-area="right-panel"],[data-app-shell-docked-side-chat="true"],[inert],[aria-hidden="true"],[role=dialog]';
  function publish(mask){
    if(mask===last)return;
    last=mask;
    globalThis.magiVisibility11?.(mask);
  }
  function tick(){
    if(dead || document.hidden || stage.hidden)return;
    if(!$('clock').hidden){
      const now=new Date(),two=n=>String(n).padStart(2,'0');
      text($('time'),[now.getHours(),now.getMinutes(),now.getSeconds()].map(two).join(':'));
      text($('ymd'),[now.getFullYear(),two(now.getMonth()+1),two(now.getDate())].join('.'));
      text($('dow'),['SUN','MON','TUE','WED','THU','FRI','SAT'][now.getDay()]);
    }
    if(playing && !$('media').hidden){
      const p=playing.position+(playing.playing?(performance.now()-playing.at)/1000:0);
      $('elapsed').style.transform='scaleX('+(playing.duration?Math.min(1,p/playing.duration):0)+')';
    }
  }
  function stop(){
    show('stage',false); clearInterval(clock);clock=0;publish('0');
  }
  function state(){
    if(!mod.battle || !editor || !editor.isConnected || $('state').hidden)return;
    const busy=!!(footer||editor).querySelector('[data-testid="stop-button"],[data-testid="composer-stop-button"],button:is([aria-label="Stop"],[aria-label="Stop generating"],[aria-label="停止"],[aria-label="停止生成"],[aria-label="停止流式传输"])');
    text($('mode'),busy?'ACTIVE':'STANDBY');
    $('state').classList.toggle('active',busy);
  }
  const actions=new MutationObserver(state);
  const layoutObserver=new ResizeObserver(schedule);
  const structure=new MutationObserver(records=>{
    if(!editor?.isConnected || records.some(r=>r.type==='attributes'))schedule();
  });
  const seeking=new MutationObserver(records=>{
    // Only watch while there is no editor. Skip message and syntax highlighting churn.
    for(const r of records){
      if(r.type==='attributes'){schedule();return}
      if(!r.addedNodes.length || r.target.closest?.('[data-chatgpt-conversation-turn],.thread-scroll-container,pre,code'))continue;
      for(const el of r.addedNodes)if(el.nodeType===1&&(el.matches(selector)||el.querySelector(selector))){schedule();return}
    }
  });
  function bind(next,area,placement){
    if(editor===next && pane===area && place===placement && editor?.isConnected)return;
    seeking.disconnect();layoutObserver.disconnect();structure.disconnect();actions.disconnect();
    editor=next; pane=area;place=placement;footer=null;
    if(!editor){
      seeking.observe(document.body,{subtree:true,childList:true,attributes:true,attributeFilter:['data-composer-placement','data-app-shell-active-page']});
      return;
    }
    layoutObserver.observe(editor);
    if(pane)layoutObserver.observe(pane);
    for(let el=editor;el && el!==document.body;el=el.parentElement){
      structure.observe(el,{childList:true,attributes:true,attributeFilter:['data-composer-placement','data-app-shell-active-page','aria-hidden','inert']});
    }
    if(mod.battle){
      footer=editor.querySelector('[data-composer-trailing-controls],[class*="ComposerLayoutFooter-"]') || editor;
      actions.observe(footer,{childList:true,subtree:true,attributes:true,attributeFilter:['aria-label','data-testid']});
    }
  }
  function layout(){
    frame=0;
    if(dead || document.hidden || document.fullscreenElement){stop();return}
    let el,box;
    for(const candidate of document.querySelectorAll(selector)){
      if(candidate.closest(skip))continue;
      const r=candidate.getBoundingClientRect();
      if(r.width>145&&r.height>16&&r.top>0&&r.top<innerHeight&&r.right>0&&r.left<innerWidth){el=candidate;box=r;break}
    }
    if(!el){bind(null,null,null);stop();return}
    const area=el.closest('[data-app-shell-pane-content-viewport],[data-app-shell-main-pane],main[data-app-shell-main-surface],main');
    const placement=el.closest('[data-composer-placement]')?.dataset.composerPlacement;
    bind(el,area,placement);
    if(!area){stop();return}
    const a=area.getBoundingClientRect();
    const left=Math.max(0,a.left),right=Math.min(innerWidth,a.right),top=Math.max(66,a.top+10);
    const w=right-left,h=Math.min(innerHeight,a.bottom)-top-16;
    const home=placement==='home'||(!placement&&!!el.closest('[class*="HomePage-"]'));
    const gap=Math.min(box.left-left,right-box.right);
    // Only occupy real gutters. In a conversation, reserve a wide reading column
    // even when the composer happens to be narrower than the response.
    const gutter=home?gap:Math.min(gap,(w-880)/2);
    const wings=gutter>=204;
    const above=Math.floor(box.top-top-115);
    if(w<380 || h<110 || (!wings&&(!home||above<45))){stop();return}
    const width=Math.floor(Math.min(254,wings?gutter-34:Math.min((w-238)/2-24,(above-14)*1.21)));
    const room=wings?h:above;
    const decks=width>=148 && room>=100;
    const stamp=mod.logo&&home&&above>=45;
    stage.style.cssText='left:'+Math.round(left)+'px;top:'+Math.round(top)+'px;width:'+Math.round(w)+'px;height:'+Math.floor(h)+'px;--w:'+Math.max(0,width)+'px';
    stage.classList.toggle('short',above<91);
    show('stamp',stamp);show('grid',mod.background&&home);show('unit',mod.watermark&&home);
    show('triad',mod.triad&&decks&&width*.81+10<=room);
    show('state',mod.battle&&decks&&($('triad').hidden||width*.81+43<=room));
    let space=room-12;
    for(const [id,cost] of [['clock',width*.22+32],['media',62],['sys',39],['audio',47],['net',width*.23+16]]){
      const key={sys:'status',net:'radar'}[id]||id;
      const enabled=decks&&mod[key]&&space>=cost;
      show(id,enabled);if(enabled)space-=cost;
    }
    show('stage',true);
    if(mod.boot&&first)stage.classList.add('enter');
    first=false;
    text($('online'),navigator.onLine?'ONLINE':'OFFLINE');state();tick();
    const timed=!$('clock').hidden||!$('media').hidden;
    if(timed&&!clock)clock=setInterval(tick,1000);
    if(!timed&&clock){clearInterval(clock);clock=0}
    const mask=Number(!$('triad').hidden)+2*Number(!$('media').hidden)+4*Number(!$('audio').hidden)+8*Number(!$('net').hidden);
    publish(String(mask));
  }
  function schedule(){if(!dead && !frame && !document.hidden)frame=requestAnimationFrame(layout)}
  on(document,'focusin',ev=>{if(!editor&&ev.target.closest?.(selector))schedule()});
  on(window,'resize',schedule);on(window,'pageshow',schedule);on(window,'online',schedule);on(window,'offline',schedule);
  on(window,'pagehide',stop);on(document,'fullscreenchange',schedule);
  on(window.navigation,'currententrychange',schedule);on(window,'popstate',schedule);
  on(document,'visibilitychange',()=>{if(document.hidden){cancelAnimationFrame(frame);frame=0;stop()}else schedule()});
  function feed({stats,network,media,audio}){
    if(dead || stage.hidden || document.hidden)return;
    if(stats && !$('triad').hidden){
      let live=false;
      for(const [key,value,bar] of cells){
        const n=Number.isFinite(stats[key])?Math.round(stats[key]):null;
        if(n!==null)live=true;
        const label=n==null?'—':n+'%';
        if(value.textContent===label)continue;
        text(value,label);bar.setAttribute('width',String((n||0)*(key==='ram'?.84:.78)));
        value.dataset.level=bar.dataset.level=n==null?'unknown':n>=90?'high':n>=70?'medium':'normal';
      }
      text(root.querySelector('[data-system-status]'),live?'SYSTEM ONLINE':'STANDBY');
    }
    if(network && !$('net').hidden){
      const format=n=>!Number.isFinite(n)?'—':n>=1048576?(n/1048576).toFixed(1)+' MB/s':Math.round(n/1024)+' KB/s';
      text($('rx'),format(network.rx));text($('tx'),format(network.tx));
    }
    if(media && !$('media').hidden){
      if('artwork' in media){
        if(media.artwork)$('art').src=media.artwork;else $('art').removeAttribute('src');
        show('art',!!media.artwork);
      }
      text($('title'),media.title||'NO MEDIA');text($('artist'),media.artist||'');
      playing={position:media.position,duration:media.duration,playing:media.playing,at:performance.now()};tick();
    }
    if(audio && !$('audio').hidden)$('wave').setAttribute('d',audio.map((v,i)=>'M'+(3+i*6)+' 30v-'+(1+Math.round(v*28))).join(''));
  }
  function dispose(){
    dead=true; stop();events.abort();cancelAnimationFrame(frame);
    for(const o of [seeking,actions,layoutObserver,structure])o.disconnect();
    for(const k of flags)html.removeAttribute('data-magi11'+k);
    style.remove(); host.remove();delete globalThis.__magi11;
  }
  globalThis.__magi11={feed,dispose,layout};
  layout();return true;
}
