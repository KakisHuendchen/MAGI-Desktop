import {spawn,execFileSync} from 'node:child_process';
import {readFileSync,existsSync,realpathSync} from 'node:fs';
import {join,isAbsolute} from 'node:path';
import {homedir} from 'node:os';
import {EventEmitter} from 'node:events';
import {createSensors} from './sensors.mjs';
import {createInterface} from 'node:readline';
const ROOT=import.meta.dirname;
export const defaults={theme:true,logo:true,clock:true,triad:true,radar:true,media:false,audio:false,status:true,battle:true,background:true,watermark:true,composer:true,details:true,scrollbar:true,boot:false};
export function options(){
  const file=join(homedir(),'Library/Application Support/MAGI-Desktop/config/optimized.json');
  const config={...defaults};
  if(existsSync(file)){
    const data=JSON.parse(readFileSync(file,'utf8'));
    if(data.schema!==2) throw Error('设置版本不匹配');
    for(const k of Object.keys(config))if(typeof data.modules?.[k]==='boolean')config[k]=data.modules[k];
  }
  return config;
}
export function locate(){
  const choices=['/Applications/ChatGPT.app',join(homedir(),'Applications/ChatGPT.app'),'/Applications/Codex.app'];
  for(let app of choices){
    try{
      const portal=join(app,'Contents/Resources/real_app_path.txt');
      if(existsSync(portal))app=readFileSync(portal,'utf8').trim();
      if(!isAbsolute(app)||!app.endsWith('.app'))continue;
      app=realpathSync(app);
      const binary=execFileSync('/usr/libexec/PlistBuddy',['-c','Print :CFBundleExecutable',join(app,'Contents/Info.plist')],{encoding:'utf8',stdio:['ignore','pipe','ignore']}).trim();
      if(!['Codex','ChatGPT'].includes(binary))continue;
      const exe=join(app,'Contents/MacOS',binary);
      if(!existsSync(exe)||realpathSync(exe)!==exe)continue;
      execFileSync('/usr/bin/codesign',['--verify','--strict','-R=identifier "com.openai.codex" and anchor apple generic and certificate leaf[subject.OU] = "2DC432GLL2"',app],{stdio:'ignore',timeout:15000});
      return exe;
    }catch{}
  }
  throw Error('找不到签名有效的 ChatGPT。请确认 AppPorts 所在磁盘已连接，且客户端可以正常打开。');
}
const load=name=>readFileSync(join(ROOT,name),'utf8');
const renderer=load('render.js'),assets={theme:load('theme.css'),hud:load('hud.css'),unit:load('unit02.svg'),mark:load('mark.svg'),triad:load('triad.svg')};
export const installSource=cfg=>'('+renderer+')('+JSON.stringify(cfg)+','+JSON.stringify(assets)+')';
const WORLD='MAGI.desktop.1.1';
const local=url=>{try{const u=new URL(url);return u.protocol==='app:'&&u.host==='-'&&['/index.html','/'].includes(u.pathname)}catch{return false}};
export class Pipe extends EventEmitter{
  constructor(executable,extra=[],env=process.env){
    super();
    this.counter=0;this.waiting=new Map();
    const child=this.child=spawn(executable,[...extra,'--remote-debugging-pipe'],{
      env,cwd:homedir(),stdio:['ignore','ignore','ignore','pipe','pipe'],detached:true
    });
    const [, , ,tx,rx]=child.stdio;
    this.tx=tx;
    let buffer='';
    rx.setEncoding('utf8');
    rx.on('data',part=>{
      buffer+=part;
      let end;
      while((end=buffer.indexOf('\0'))>=0){
        const raw=buffer.slice(0,end);buffer=buffer.slice(end+1);
        let msg;try{msg=JSON.parse(raw)}catch{continue}
        if(msg.id){
          const p=this.waiting.get(msg.id);if(!p)continue;
          this.waiting.delete(msg.id);clearTimeout(p.timer);
          msg.error?p.reject(Error(msg.error.message)):p.resolve(msg.result);
        }else if(msg.method)this.emit('event',msg);
      }
      if(buffer.length>16*1024*1024)buffer='';
    });
    const failed=()=>{for(const p of this.waiting.values()){clearTimeout(p.timer);p.reject(Error('pipe closed'))}this.waiting.clear()};
    rx.on('error',failed);tx.on('error',failed);
    child.once('error',()=>this.emit('failed'));
    child.once('exit',code=>{failed();rx.destroy();tx.destroy();this.emit('exit',code)});
  }
  call(method,params={},sessionId,timeout=6000){
    return new Promise((resolve,reject)=>{
      if(!this.tx.writable||this.waiting.size>64||this.tx.writableLength>4*1024*1024)return reject(Error('pipe busy'));
      const id=++this.counter;
      const timer=setTimeout(()=>{this.waiting.delete(id);reject(Error('timeout: '+method))},timeout);
      this.waiting.set(id,{resolve,reject,timer});
      this.tx.write(JSON.stringify({method,params,sessionId,id})+'\0');
    });
  }
}
export function merge(dst,delta){
  if(delta.media)dst.media={...dst.media,...delta.media};
  for(const k of ['stats','network','audio'])if(delta[k])dst[k]=delta[k];
  return dst;
}
function netSource(publish){
  let child=null,active=false;
  return enabled=>{
    if(active===enabled)return;
    active=enabled;
    if(!enabled){child?.kill('SIGTERM');child=null;return}
    const proc=child=spawn(join(ROOT,'deps/magi-network'),[],{stdio:['ignore','pipe','ignore']});
    proc.on('error',()=>{});proc.stdout.on('error',()=>{});
    createInterface({input:proc.stdout}).on('line',line=>{
      if(child!==proc)return;
      try{const {rx,tx}=JSON.parse(line);if(Number.isFinite(rx)&&Number.isFinite(tx))publish({network:{rx,tx}})}catch{}
    });
  };
}
export class Theme extends EventEmitter {
  constructor(pipe,config){
    super();this.pipe=pipe;this.config=config;this.targets=new Map();this.pages=new Map();this.snap={};this.mask=0;
    this.sensors=createSensors({deps:join(ROOT,'deps'),emit:delta=>this.push(delta)});
    this.net=netSource(d=>this.push(d));
    this.listener=m=>this.event(m);pipe.on('event',this.listener);
    pipe.once('exit',()=>this.close());
  }
  async start(){
    await this.pipe.call('Target.setDiscoverTargets',{discover:true,filter:[{type:'page'}]},undefined,15000);
  }
  event({method,params:p,sessionId:s}){
    if(method==='Target.targetCreated'||method==='Target.targetInfoChanged'){
      const t=p.targetInfo;
      if(t.type==='page'&&local(t.url)&&!this.targets.has(t.targetId))this.attach(t.targetId);
      return;
    }
    if(method==='Target.targetDestroyed'){this.drop(p.targetId);return}
    if(method==='Target.detachedFromTarget'){this.drop(this.pages.get(p.sessionId)?.id);return}
    const a=this.pages.get(s);if(!a)return;
    if(method==='Page.frameNavigated'&&!p.frame.parentId){
      a.ctx=null; a.revision++;this.maskFor(a,0);
      if(local(p.frame.url))this.schedule(a,100);
    }
    if(method==='Page.domContentEventFired')this.schedule(a,0);
    if(method==='Runtime.bindingCalled'&&p.name==='magiVisibility11'&&p.executionContextId===a.ctx&&/^(?:[0-9]|1[0-5])$/.test(p.payload))this.maskFor(a,+p.payload);
  }
  async attach(id){
    this.targets.set(id,null);
    try{
      const {sessionId:s}=await this.pipe.call('Target.attachToTarget',{targetId:id,flatten:true});
      if(!this.targets.has(id))return;
      const a={id,s,ctx:null,revision:0,mask:0,timer:null,latest:null,busy:false};
      this.targets.set(id,a);this.pages.set(s,a);
      await this.pipe.call('Page.enable',{},s);
      a.ready=true;this.schedule(a,0);
    }catch{this.drop(id)}
  }
  schedule(a,delay,attempt=0){
    if(!a.ready||!this.pages.has(a.s))return;
    clearTimeout(a.timer);
    const rev=++a.revision;
    a.timer=setTimeout(async()=>{
      try{
        const {frameTree:{frame}}=await this.pipe.call('Page.getFrameTree',{},a.s);
        if(rev!==a.revision)return;
        // Keep settings usable across in-document routes, never transfer a
        // context to an unrelated document or a different origin.
        if(local(frame.url))a.loader=frame.loaderId;
        else if(!a.loader || a.loader!==frame.loaderId || !frame.url.startsWith('app://-/'))return;
        const {executionContextId:ctx}=await this.pipe.call('Page.createIsolatedWorld',{frameId:frame.id,worldName:WORLD},a.s);
        if(rev!==a.revision)return;
        await this.pipe.call('Runtime.addBinding',{name:'magiVisibility11',executionContextId:ctx},a.s);
        if(rev!==a.revision)return;
        a.ctx=ctx;
        const result=await this.evaluate(a,installSource(this.config));
        if(rev!==a.revision)return;
        if(!result)throw Error('renderer not ready');
        this.emit('installed',a);
      }catch(err){
        if(rev!==a.revision)return;
        if(attempt<4)this.schedule(a,200*(attempt+1),attempt+1);
        else this.emit('unavailable',err);
      }
    },delay);
  }
  async evaluate(a,expression){
    const answer=await this.pipe.call('Runtime.evaluate',{contextId:a.ctx,expression,returnByValue:true,awaitPromise:false},a.s);
    if(answer.exceptionDetails)throw Error(answer.exceptionDetails.exception?.description?.slice(0,220)||'renderer failed');
    return answer.result.value;
  }
  maskFor(a,mask){
    if(mask===a.mask)return;
    a.mask=mask;
    let total=0;for(const page of this.pages.values())total|=page.mask;
    const c=this.config;
    total&=c.theme?(+c.triad+2*c.media+4*c.audio+8*c.radar):0;
    if(total!==this.mask){
      this.mask=total;
      this.sensors.update({stats:!!(total&1),media:!!(total&2),audio:!!(total&4)});this.net(!!(total&8));
      for(const [k,n] of Object.entries({stats:1,media:2,audio:4,network:8}))if(!(total&n))delete this.snap[k];
    }
    if(!mask)a.latest=null;else this.send(a,this.snap);
  }
  push(d){merge(this.snap,d);for(const a of this.pages.values())if(a.mask)this.send(a,d)}
  async send(a,d){
    const filtered={};
    if(a.mask&1&&d.stats)filtered.stats=d.stats;
    if(a.mask&2&&d.media)filtered.media=d.media;
    if(a.mask&4&&d.audio)filtered.audio=d.audio;
    if(a.mask&8&&d.network)filtered.network=d.network;
    if(!Object.keys(filtered).length||!a.ctx)return;
    // One pending patch per page. Coalesce while Chromium is busy.
    a.latest=merge(a.latest||{},filtered);
    if(a.busy)return;
    a.busy=true;
    while(a.latest&&a.mask&&a.ctx&&this.pages.has(a.s)){
      const patch=a.latest;a.latest=null;
      try{
        const reply=await this.pipe.call('Runtime.callFunctionOn',{
          executionContextId:a.ctx,
          functionDeclaration:'function (data) { globalThis.__magi11?.feed(data) }',
          arguments:[{value:patch}],returnByValue:true
        },a.s);
        if(reply.exceptionDetails)throw Error('render');
      }
      catch{this.maskFor(a,0);break}
    }
    a.busy=false;
  }
  update(next){
    this.config=next;
    for(const a of this.pages.values()){this.maskFor(a,0);this.schedule(a,0)}
  }
  drop(id){
    const a=this.targets.get(id);
    if(a){clearTimeout(a.timer);a.revision++;this.pages.delete(a.s);this.maskFor(a,0)}
    this.targets.delete(id);
  }
  close(){
    this.pipe.off('event',this.listener);
    for(const id of this.targets.keys())this.drop(id);
    this.sensors.close();this.net(false);this.snap={};
  }
}
