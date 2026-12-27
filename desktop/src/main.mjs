import {Pipe,Theme,locate,options} from './bridge.mjs';
let theme,paused=false,config,started=false;
function apply(){
  if(!theme)return;
  theme.update({...config,boot:false,theme:!paused&&config.theme});
}
process.on('SIGHUP',()=>{try{config=options();apply()}catch{}});
process.stderr.on('error',()=>{});
process.on('SIGUSR2',()=>{paused=false;apply()});
// Closing Chromium's launch pipe can also close the client. Keep the pipe alive
// until its owner exits, including while the theme is disabled.
process.on('SIGTERM',()=>{paused=true;apply()});
process.on('SIGINT',()=>{paused=true;apply()});
try{
  config=options();
  const pipe=new Pipe(locate());
  pipe.once('failed',()=>{console.error('ChatGPT 未能启动，请检查应用位置。');process.exit(1)});
  pipe.once('exit',()=>{
    if(!started)console.error('未连接到新窗口。请确认 ChatGPT 已完全退出，再打开 MAGI。');
    theme?.close();process.exit(started?0:1);
  });
  theme=new Theme(pipe,paused?{...config,theme:false}:config);
  theme.on('installed',()=>{started=true});
  theme.on('unavailable',()=>console.error('未识别到可使用的主窗口，已保留原界面。'));
  theme.start().catch(()=>console.error('当前客户端未提供皮肤连接，已保留原界面。'));
}catch(e){console.error(e.message);process.exitCode=1}
