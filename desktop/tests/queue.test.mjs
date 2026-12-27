import {test} from 'node:test';
import assert from 'node:assert/strict';
import {EventEmitter} from 'node:events';
import {Theme,defaults} from '../src/bridge.mjs';
import {setImmediate as turn} from 'node:timers/promises';
test('100,000 rapid updates with a blocked renderer retain one pending state',async()=>{
  const pipe=new EventEmitter(),ctl=new Theme(pipe,{...defaults,media:true});
  const page={id:1,s:'qa',ctx:9,mask:3,latest:null,busy:false};
  ctl.targets.set(1,page);ctl.pages.set('qa',page);
  let release;const blocked=new Promise(resolve=>release=resolve);
  const calls=[];
  pipe.call=async(method,params)=>{calls.push(params);await blocked;return {result:{value:null}}};
  ctl.push({media:{artwork:'cover1',title:'mock',position:0}});
  for(let i=1;i<=100000;i++){
    ctl.push({media:{position:i,...(i===20?{artwork:'cover2'}:{})}});
    ctl.push({stats:{cpu:i%100}});
  }
  assert.equal(calls.length,1);
  assert.deepEqual(page.latest,{media:{artwork:'cover2',position:100000},stats:{cpu:0}});
  release();await turn();
  assert.equal(calls.length,2);
  assert.equal(page.busy,false);
  assert.equal(page.latest,null);
  ctl.push({media:{position:100001}});await turn();assert(!JSON.stringify(calls.at(-1)).includes('cover2'));
  ctl.drop(1);ctl.close();
});
