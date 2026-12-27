import childProcess from 'node:child_process';
import os from 'node:os';
import {isAbsolute, join} from 'node:path';

const SAMPLE_MS = 3000;
const MAX_ART = 1024 * 1024; // Base64 characters. Never forward arbitrary URLs.
const limit = (value, max) => Number.isFinite(value) ? Math.max(0, Math.min(value, max)) : 0;
const percent = (ratio) => Number.isFinite(ratio) && ratio >= 0 && ratio <= 1
  ? Math.round(ratio * 1000) / 10 : null;
const label = (v) => typeof v === 'string'
  ? v.slice(0, 240).replace(/[\u0000-\u001f\u007f]/g, ' ').trim() : '';

// Ignore an oversized record up to its newline, then resume with the next one.
function jsonLines(stdout, max, receive) {
  let line = '', skip = false;
  stdout.setEncoding('utf8');
  stdout.on('data', chunk => {
    let start = 0;
    while (start < chunk.length) {
      const nl = chunk.indexOf('\n', start);
      const end = nl < 0 ? chunk.length : nl;
      if (line.length + end - start > max) { line = ''; skip = true; }
      if (!skip) line += chunk.slice(start, end);
      if (nl < 0) break;
      let record;
      if (!skip && line) {
        try { record = JSON.parse(line); } catch { /* partial or malformed */ }
      }
      skip = false;
      line = '';
      start = end + 1;
      if (record && typeof record === 'object' && !Array.isArray(record)) receive(record);
    }
  });
}

function cpuTimes() {
  let total = 0, idle = 0;
  for (const {times} of os.cpus()) {
    idle += times.idle;
    total += times.idle + times.user + times.nice + times.sys + times.irq;
  }
  return {total, idle};
}

function startStats(run, publish, signal) {
  let deadline;
  const fallback = () => {
    clearTimeout(deadline);
    let previous;
    const sample = () => {
      const current = cpuTimes();
      const cpu = previous && current.total > previous.total
        ? percent(1 - (current.idle - previous.idle) / (current.total - previous.total)) : null;
      previous = current;
      publish({cpu, gpu: null, ram: percent(1 - os.freemem() / os.totalmem())});
    };
    const timer = setInterval(sample, SAMPLE_MS);
    signal.addEventListener('abort', () => clearInterval(timer), {once: true});
    sample();
  };
  run('macmon', ['pipe', '-i', String(SAMPLE_MS)], (stdout, stop) => {
    // A hung or incompatible binary falls back once. Do not spawn retry loops.
    deadline = setTimeout(stop, 4 * SAMPLE_MS);
    signal.addEventListener('abort', () => clearTimeout(deadline), {once: true});
    jsonLines(stdout, 64 * 1024, m => {
      const cpu = percent(m.cpu_active_ratio);
      const gpu = percent(m.gpu_active_ratio);
      const {ram_total, ram_usage} = m.memory ?? {};
      const ram = ram_total > 0 ? percent(ram_usage / ram_total) : null;
      if (cpu == null && gpu == null && ram == null) return;
      deadline.refresh();
      publish({cpu, gpu, ram});
    });
  }, fallback);
}

function cover(data, type) {
  if (typeof data !== 'string' || !data.length || data.length > MAX_ART) return null;
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(type)) return null;
  const b64 = data.replace(/[\r\n]/g, '');
  if (b64.length % 4 || !/^[a-zA-Z0-9+/]+={0,2}$/.test(b64)) return null;
  const head = Buffer.from(b64.slice(0, 32), 'base64');
  if (type === 'image/png' && head.toString('hex', 0, 8) !== '89504e470d0a1a0a') return null;
  if (type === 'image/jpeg' && head.toString('hex', 0, 3) !== 'ffd8ff') return null;
  if (type === 'image/webp' && (head.toString('ascii', 0, 4) !== 'RIFF' ||
      head.toString('ascii', 8, 12) !== 'WEBP')) return null;
  return 'data:' + type + ';base64,' + b64;
}

function startMedia(run, publish) {
  const empty = {title: '', artist: '', playing: false, position: 0, duration: 0};
  let state = {...empty}, rate = 1, stamp = Date.now(), art, raw, mime;
  function positionAt(now) {
    const delta = state.playing ? Math.max(0, now - stamp) * rate / 1000 : 0;
    return limit(state.position + delta, state.duration || Number.MAX_SAFE_INTEGER);
  }
  run('media-control/bin/media-control', ['stream', '--debounce=350'], stdout => {
    jsonLines(stdout, MAX_ART * 4, m => {
      if (m.type !== 'data') return;
      const p = m.payload ?? {};
      const reset = !m.diff || m.payload == null;
      const now = Date.now();
      if (reset) { state = {...empty}; rate = 1; stamp = now; }
      if (Object.hasOwn(p, 'title')) state.title = label(p.title);
      if (Object.hasOwn(p, 'artist')) state.artist = label(p.artist);
      if (Object.hasOwn(p, 'duration')) state.duration = limit(p.duration, Number.MAX_SAFE_INTEGER);
      if (Object.hasOwn(p, 'elapsedTime')) {
        state.position = limit(p.elapsedTime, Number.MAX_SAFE_INTEGER);
        const time = typeof p.timestamp === 'string' ? Date.parse(p.timestamp) : NaN;
        stamp = Number.isFinite(time) ? time : now;
      } else if (Object.hasOwn(p, 'playing') || Object.hasOwn(p, 'playbackRate')) {
        state.position = positionAt(now);
        stamp = now;
      }
      if (Object.hasOwn(p, 'playing')) state.playing = p.playing === true;
      if (Object.hasOwn(p, 'playbackRate')) rate = limit(p.playbackRate, 16) || 1;
      const next = {...state, position: positionAt(now)};
      if (reset || Object.hasOwn(p, 'artworkData') || Object.hasOwn(p, 'artworkMimeType')) {
        if (reset || Object.hasOwn(p, 'artworkData')) {
          raw = typeof p.artworkData === 'string' && p.artworkData.length <= MAX_ART ? p.artworkData : null;
        }
        if (reset || Object.hasOwn(p, 'artworkMimeType')) mime = label(p.artworkMimeType);
        const image = cover(raw, mime);
        if (image !== art) next.artwork = art = image;
      }
      publish(next);
    });
  }, () => publish({...empty, artwork: null}));
}

// 8 kHz mono PCM16. One Hann-windowed spectrum per 200 ms, 24 bands
// (narrower at low frequencies). Keep one fixed buffer, no PCM history.
function startAudio(run, publish) {
  const n = 256;
  const pcm = Buffer.alloc(3200);
  const samples = new Float64Array(n);
  const hann = Float64Array.from(samples, (_, i) => .5 - .5 * Math.cos(2 * Math.PI * i / n));
  const coeff = Float64Array.from({length: n / 2}, (_, k) => 2 * Math.cos(2 * Math.PI * k / n));
  const edges = Array.from({length: 25}, (_, i) => i + 1 + Math.round(103 * (i / 24) ** 2));
  let filled = 0, previous;
  function analyse() {
    for (let i = 0; i < n; ++i) {
      samples[i] = pcm.readInt16LE(pcm.length - 2 * (n - i)) / 32768 * hann[i];
    }
    const bands = Array(24).fill(0);
    for (let b = 0; b < bands.length; b++) {
      let peak = 0;
      for (let k = edges[b]; k < edges[b + 1]; k++) {
        // Goertzel recurrence, power at bin k.
        const c = coeff[k];
        let a = 0, z = 0;
        for (let i = 0; i < n; i++) {
          const v = samples[i] + c * a - z;
          z = a;
          a = v;
        }
        peak = Math.max(peak, a*a + z*z - c*a*z);
      }
      const db = 10 * Math.log10(peak / ((n / 4) ** 2));
      bands[b] = Math.round(limit(1 + db / 64, 1) * 100) / 100;
    }
    if (!previous || bands.some((value, i) => value !== previous[i])) {
      previous = bands;
      publish(bands);
    }
  }
  run('audiotee', ['--sample-rate', '8000', '--chunk-duration', '0.2'], stdout => {
    stdout.on('data', chunk => {
      for (let i = 0; i < chunk.length;) {
        const count = Math.min(chunk.length - i, pcm.length - filled);
        chunk.copy(pcm, filled, i, i + count);
        filled += count;
        i += count;
        if (filled === pcm.length) { filled = 0; analyse(); }
      }
    });
  }, () => publish(Array(24).fill(0)));
}

function runner(deps, signal) {
  return (name, args, attach, failed) => {
    let child;
    try {
      if (!deps || !isAbsolute(deps)) return failed();
      child = childProcess.spawn(join(deps, name), args, {stdio: ['ignore', 'pipe', 'ignore']});
    } catch { return failed(); }
    let done = false, killTimer;
    function finish() {
      if (done) return;
      done = true;
      signal.removeEventListener('abort', finish);
      child.stdout.destroy();
      if (child.pid && child.exitCode === null && child.signalCode === null) {
        killTimer = setTimeout(() => child.kill('SIGKILL'), 1200).unref();
        child.kill('SIGTERM');
      }
      if (!signal.aborted) failed();
    }
    signal.addEventListener('abort', finish, {once: true});
    child.on('error', finish);
    child.once('close', () => { clearTimeout(killTimer); finish(); });
    child.stdout.once('error', finish);
    attach(child.stdout, finish);
  };
}

export function createSensors({deps, emit}) {
  const active = new Map();
  const sources = {stats: startStats, media: startMedia, audio: startAudio};
  let closed = false;
  function update(flags = {}) {
    if (closed) return;
    for (const [key, start] of Object.entries(sources)) {
      if ((flags[key] === true) === active.has(key)) continue;
      if (active.has(key)) {
        active.get(key).abort();
        active.delete(key);
      } else {
        const controller = new AbortController();
        active.set(key, controller);
        const {signal} = controller;
        start(runner(deps, signal), data => {
          if (!closed && !signal.aborted) emit({[key]: data});
        }, signal);
      }
    }
  }
  function close() {
    closed = true;
    for (const controller of active.values()) controller.abort();
    active.clear();
  }
  return {update, close};
}
