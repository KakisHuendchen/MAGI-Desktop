import {test} from 'node:test';
import assert from 'node:assert/strict';
import {EventEmitter} from 'node:events';
import {Theme,defaults} from '../src/bridge.mjs';

test('only visible windows keep enabled instruments running', t => {
  const bridge = new Theme(new EventEmitter(), defaults);
  t.after(() => bridge.close());
  const changes = [], network = [];
  bridge.sensors.update = data => changes.push(data);
  bridge.net = enabled => network.push(enabled);
  const pages = [1,2].map(id => {
    const page = {id, s: String(id), ctx: id, mask: 0, revision: 0};
    bridge.pages.set(page.s, page);
    bridge.targets.set(page.id, page);
    return page;
  });
  const notify = (page, mask, context = page.ctx) => bridge.event({
    sessionId:page.s, method:'Runtime.bindingCalled',
    params:{name:'magiVisibility11', executionContextId:context, payload:String(mask)}
  });
  notify(pages[0], 9, 999);
  notify(pages[0], 16);
  assert.equal(changes.length, 0);
  notify(pages[0], 15);
  notify(pages[1], 9);
  notify(pages[0], 0);
  assert.deepEqual(changes, [{stats:true,media:false,audio:false}]);
  assert.deepEqual(network, [true]);
  bridge.drop(pages[1].id);
  assert.equal(bridge.mask, 0);
  assert.deepEqual(changes.at(-1), {stats:false,media:false,audio:false});
  assert.deepEqual(network, [true,false]);
});

test('ordinary web pages and non-page targets are ignored', t => {
  const theme = new Theme(new EventEmitter(), defaults);
  t.after(() => theme.close());
  const attached = [];
  theme.attach = id => attached.push(id);
  for (const [targetId, type, url] of [
    [1, 'page', 'https://example.org/index.html'],
    [2, 'page', 'app://other/index.html'],
    [3, 'worker', 'app://-/index.html'],
    [4, 'page', 'app://-/settings.html'],
    [5, 'page', 'app://-/index.html?launch=1']
  ]) theme.event({method:'Target.targetCreated',params:{targetInfo:{targetId,type,url}}});
  assert.deepEqual(attached, [5]);
});
