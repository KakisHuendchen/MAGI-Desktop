import assert from 'node:assert/strict';
import childProcess from 'node:child_process';
import {EventEmitter} from 'node:events';
import {PassThrough} from 'node:stream';
import {test} from 'node:test';
import {createSensors} from '../src/sensors.mjs';

// Never execute a helper or open a real capture device.
function harness(t) {
  const children = [], events = [];
  t.mock.method(childProcess, 'spawn', (path, args) => {
    const child = Object.assign(new EventEmitter(), {
      stdout: new PassThrough(), pid: 999, exitCode: null, signalCode: null, path, args,
      kills: [], kill(signal) {
        this.kills.push(signal);
        this.signalCode = signal;
        this.emit('close', null, signal);
      },
      line(record) { this.stdout.write(JSON.stringify(record) + '\n'); },
    });
    children.push(child);
    return child;
  });
  const sensors = createSensors({deps: '/fake/deps', emit: part => events.push(part)});
  t.after(sensors.close);
  return {...sensors, children, events};
}

test('disabled initially, transitions only, idempotent teardown', t => {
  const h = harness(t);
  h.update({});
  assert.equal(h.children.length, 0);
  const all = {stats:true, media:true, audio:true};
  for (let i = 0; i < 100; ++i) h.update(all);
  const [stats, media, audio] = h.children;
  assert.equal(h.children.length, 3);
  assert.equal(stats.path, '/fake/deps/macmon');
  assert.equal(media.path, '/fake/deps/media-control/bin/media-control');
  assert.equal(audio.path, '/fake/deps/audiotee');
  h.update({...all, audio:false});
  assert.deepEqual(audio.kills, ['SIGTERM']);
  assert.deepEqual(stats.kills, []);
  h.update(all);
  h.close();
  h.close();
  h.update(all);
  assert.equal(h.children.length, 4);
  for (const child of h.children) assert.deepEqual(child.kills, ['SIGTERM']);
  assert.deepEqual(h.events, []);
});

test('stats decode ratios, skip oversized or invalid lines and switch to OS fallback once', t => {
  const h = harness(t);
  h.update({stats:true});
  const child = h.children[0];
  child.stdout.write('not json\n' + 'x'.repeat(70000));
  child.stdout.write('\n{"cpu_active_ratio":0.');
  child.stdout.write('075,"gpu_active_ratio":0.875,"memory":{"ram_usage":3,"ram_total":4}}\n');
  child.line({cpu_active_ratio:2, gpu_active_ratio:0, memory:{ram_total:0}});
  assert.deepEqual(h.events, [
    {stats:{cpu:7.5, gpu:87.5, ram:75}},
    {stats:{cpu:null, gpu:0, ram:null}},
  ]);
  child.exitCode = 1;
  child.emit('close', 1);
  child.emit('error', Error('duplicate failure'));
  h.update({stats:true});
  assert.equal(h.children.length, 1);
  assert.equal(h.events.length, 3);
  assert.equal(h.events[2].stats.gpu, null);
  assert.ok(h.events[2].stats.ram >= 0 && h.events[2].stats.ram <= 100);
});

test('media updates carry artwork only on change and ignore unrelated fields', t => {
  const h = harness(t);
  h.update({media:true});
  const child = h.children[0];
  const art = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';
  const payload = {artist:'测试', title:'曲目', elapsedTime:1, duration:240, playing:false,
    artworkData:art, artworkMimeType:'image/png', unused:'discard'};
  const data = Buffer.from(JSON.stringify({type:'data', payload}) + '\n');
  const i = data.indexOf('试') + 1;
  child.stdout.write(data.subarray(0, i));
  child.stdout.write(data.subarray(i));
  assert.deepEqual(h.events[0], {media: {artist:'测试', title:'曲目', playing:false,
    position:1, duration:240, artwork:'data:image/png;base64,' + art}});
  child.line({type:'data', payload});
  for (let i = 2; i < 200; ++i) {
    child.line({type:'data', diff:true, payload:{elapsedTime:i}});
  }
  assert.equal(h.events.at(-1).media.position, 199);
  assert.equal(h.events.at(-1).media.title, '曲目');
  assert.equal(h.events.filter(e => 'artwork' in e.media).length, 1);
  child.line({type:'data', diff:true, payload:{artworkData:null}});
  assert.equal(h.events.at(-1).media.artwork, null);
  child.line({type:'data', payload});
  child.line({type:'data', payload:{...payload, artworkMimeType:'image/svg+xml'}});
  assert.equal(h.events.at(-1).media.artwork, null);
  child.line({type:'data', payload});
  child.line({type:'data', payload:{...payload, artworkData:art + 'A'.repeat(1024 * 1024)}});
  assert.equal(h.events.at(-1).media.artwork, null);
  child.line({type:'data', diff:true, payload:null});
  assert.equal(h.events.at(-1).media.title, '');
});

test('fragmented PCM yields 24 real frequency bands and identical silence stays quiet', t => {
  const h = harness(t);
  h.update({audio:true});
  const child = h.children[0];
  child.stdout.write(Buffer.alloc(3200 * 3));
  assert.deepEqual(h.events, [{audio:Array(24).fill(0)}]);
  const peaks = [250, 2500].map(freq => {
    const pcm = Buffer.alloc(3200);
    for (let i = 0; i < 1600; i++) {
      pcm.writeInt16LE(Math.round(30000 * Math.sin(2 * Math.PI * i * freq / 8000)), i * 2);
    }
    child.stdout.write(pcm.subarray(0, 1001));
    child.stdout.write(pcm.subarray(1001));
    const levels = h.events.at(-1).audio;
    assert.equal(levels.length, 24);
    assert.ok(levels.every(n => n >= 0 && n <= 1));
    assert.ok(Math.max(...levels) > .9);
    return levels.indexOf(Math.max(...levels));
  });
  assert.ok(peaks[0] < peaks[1]);
});

test('no reconnect loop after missing helpers or denied access', t => {
  const h = harness(t);
  const flags = {audio:true, media:true};
  h.update(flags);
  for (const child of h.children) {
    child.pid = undefined;
    child.emit('error', Error('permission denied'));
    child.emit('close', 1);
  }
  for (let i = 0; i < 100; ++i) h.update(flags);
  assert.equal(h.children.length, 2);
  assert.deepEqual(h.events, [
    {media:{title:'', artist:'', playing:false, duration:0, position:0, artwork:null}},
    {audio:Array(24).fill(0)},
  ]);
});
