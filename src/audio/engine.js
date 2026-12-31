// pemutar: bank buffer hasil sintesis, suara sekali putar, loop, posisi stereo,
// gema ruangan, dan batas jumlah suara. tidak tahu apa pun soal stage.
import { LIBRARY, renderSound, variantsOf } from './library.js';
import { Rng, svf } from './dsp.js';

const bank = new Map();          // id -> AudioBuffer[]
let ctx = null, bus = null, muffle = null, wet = null, conv = null, priming = false, pending = 0;
const listener = { x: 0, z: 0, rx: 1, rz: 0, scale: 1 };
const MAX_VOICES = 30, MAX_LOOPS = 12;
const voices = [], emitters = new Map(), lastPlay = new Map(), lastVariant = new Map();
const stats = { plays: 0, dropped: 0, missing: 0 };

// ===== menyiapkan bunyi =====
function store(id, v, data, sr) {
    if (typeof AudioBuffer !== 'function') return;
    const buf = new AudioBuffer({ length: data.length, numberOfChannels: 1, sampleRate: sr });
    buf.copyToChannel(data, 0);
    if (!bank.has(id)) bank.set(id, []);
    bank.get(id)[v] = buf;
}
// satu varian dari SEMUA bunyi dulu, variasinya menyusul: yang terburu-buru masuk
// permainan tetap mendengar semuanya.
function jobList() {
    const jobs = [];
    for (let v = 0; v < 8; v++) for (const id of Object.keys(LIBRARY)) if (v < variantsOf(LIBRARY[id])) jobs.push([id, v]);
    return jobs;
}
function renderHere(jobs) {
    const step = () => {
        const t0 = performance.now();
        while (jobs.length && performance.now() - t0 < 10) { const [id, v] = jobs.shift(); if (!bank.get(id)?.[v]) { const r = renderSound(id, v); store(id, v, r.data, r.sr); pending--; } }
        if (jobs.length) setTimeout(step, 24);
    };
    step();
}
export function primeSounds() {
    if (priming || typeof AudioBuffer !== 'function') return false;
    priming = true;
    const jobs = jobList(), n = (globalThis.navigator?.hardwareConcurrency || 2) >= 4 ? 2 : 1; pending = jobs.length;
    for (let k = 0; k < n; k++) {
        const mine = jobs.filter((_, i) => i % n === k);
        try {
            const w = new Worker(new URL('./worker.js', import.meta.url), { type: 'module' });
            w.onmessage = e => { const m = e.data; if (m.data) { store(m.id, m.v, m.data, m.sr); pending--; } else if (m.idle) w.terminate(); };
            w.onerror = () => { w.terminate(); renderHere(mine.slice()); };
            w.postMessage({ jobs: mine });
        } catch (e) { renderHere(mine.slice()); }
    }
    for (const ev of ['pointerdown', 'keydown']) window.addEventListener(ev, wake, { capture: true });
    return true;
}
export const soundsPending = () => pending;

// ===== graf =====
// browser baru mengizinkan suara sesudah ada klik/tombol
function wake() { const c = context(); if (c && c.state === 'suspended') c.resume().catch(() => { }); }
export function context() {
    if (ctx) return ctx;
    const AC = globalThis.AudioContext || globalThis.webkitAudioContext;
    if (!AC) return null;
    try { ctx = new AC({ latencyHint: 'interactive' }); } catch (e) { return null; }
    const comp = ctx.createDynamicsCompressor();
    comp.threshold.value = -15; comp.knee.value = 10; comp.ratio.value = 5; comp.attack.value = 0.004; comp.release.value = 0.16;
    muffle = ctx.createBiquadFilter(); muffle.type = 'lowpass'; muffle.frequency.value = 20000; muffle.Q.value = 0.4;
    bus = ctx.createGain(); bus.gain.value = 1;
    bus.connect(muffle); muffle.connect(comp); comp.connect(ctx.destination);
    wet = ctx.createGain(); wet.gain.value = 0; conv = ctx.createConvolver(); conv.normalize = true;
    wet.connect(conv); conv.connect(bus);
    if (room) applyRoom();
    return ctx;
}

// ===== gema tempat =====
// [detik, db susut awal, hz redup, porsi basah, pantulan jarang?]
const ROOMS = { dry: [0.25, 2600, 0, 0], room: [0.55, 4200, 0.2, 0], hall: [1.5, 3600, 0.24, 0], bunker: [1.9, 2300, 0.3, 0], car: [0.28, 3200, 0.16, 0], street: [1.3, 2400, 0.15, 1], open: [1.7, 1500, 0.1, 1], forest: [1.1, 2100, 0.1, 1] };
let room = null; const irs = new Map();
function impulse(name) {
    if (irs.has(name)) return irs.get(name);
    const [sec, hz, , sparse] = ROOMS[name], sr = ctx.sampleRate, n = Math.ceil(sec * sr), buf = ctx.createBuffer(2, n, sr);
    for (let c = 0; c < 2; c++) {
        const R = new Rng(77 + c * 31 + name.length * 7); let x = new Float32Array(n);
        if (sparse) for (let k = 0; k < 90; k++) { const t = 0.03 + Math.pow(R.n(), 1.5) * (sec - 0.05), o = Math.floor(t * sr), g = (R.n() < 0.5 ? -1 : 1) * Math.exp(-t * 3.4 / sec) * R.r(0.4, 1); for (let i = 0; i < 60 && o + i < n; i++) x[o + i] += (R.n() * 2 - 1) * g * Math.exp(-i / 14); }
        for (let i = 0; i < n; i++) { const t = i / sr; x[i] += (R.n() * 2 - 1) * Math.exp(-6.9 * t / sec) * (sparse ? 0.13 * Math.min(1, t / 0.08) : Math.min(1, t / 0.004)); }
        x = svf(x, 'lp', t => hz * (0.35 + 0.65 * Math.exp(-t * 3 / sec)), 0.6, sr); x = svf(x, 'hp', 140, 0.6, sr);
        buf.copyToChannel(x, c);
    }
    irs.set(name, buf); return buf;
}
function applyRoom() { if (!ctx) return; conv.buffer = impulse(room); wet.gain.setTargetAtTime(ROOMS[room][2], ctx.currentTime, 0.1); }
export function setRoom(name) { if (!ROOMS[name] || name === room) return; room = name; applyRoom(); }

// telinga = titik yang sedang dilihat kamera; rx/rz = arah kanan layar
export function setListener(x, z, rx, rz, scale = 1) { listener.x = x; listener.z = z; listener.rx = rx; listener.rz = rz; listener.scale = scale; }
export function setMuffle(k) { if (ctx) muffle.frequency.setTargetAtTime(20000 * Math.pow(0.035, k), ctx.currentTime, 0.08); }

// jarak -> keras, kiri/kanan, dan redup nada tinggi. reach = jarak saat tinggal setengah
export function place(at, reach) {
    if (!at) return { g: 1, pan: 0, lp: 20000 };
    const dx = at.x - listener.x, dz = at.z - listener.z, d = Math.hypot(dx, dz) / listener.scale;
    const over = Math.max(0, d - 55) / reach, g = d > 1500 ? 0 : 1 / (1 + over + over * over * 0.35);
    return { g, pan: Math.max(-0.8, Math.min(0.8, (dx * listener.rx + dz * listener.rz) / (190 * listener.scale))), lp: Math.max(900, 20000 * Math.exp(-over * 0.62)) };
}
const reachOf = snd => snd.reach || 150;

// ===== suara sekali putar =====
export const silentVoice = (src, volume, loop = false) => ({ src, volume, loop, playbackRate: 1, currentTime: 0, paused: true, pause() { } });
function pick(id) {
    const list = bank.get(id); if (!list) return null;
    const ready = list.filter(Boolean); if (!ready.length) return null;
    let i = Math.floor(Math.random() * ready.length);
    if (ready.length > 1 && i === lastVariant.get(id)) i = (i + 1) % ready.length;
    lastVariant.set(id, i); return ready[i];
}
function chain(node, vol, p, send) {
    const gain = ctx.createGain(); gain.gain.value = vol * p.g; let head = node;
    if (p.lp < 15000) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = p.lp; f.Q.value = 0.3; head.connect(f); head = f; }
    head.connect(gain); let out = gain, pan = null;
    if (ctx.createStereoPanner) { pan = ctx.createStereoPanner(); pan.pan.value = p.pan; gain.connect(pan); out = pan; }
    out.connect(bus); if (send > 0) { const s = ctx.createGain(); s.gain.value = send; out.connect(s); s.connect(wet); }
    return { gain, pan, filter: head === node ? null : head };
}
function voiceHandle(src, node, g, vol, base) {
    const v = {
        src, node, paused: false, currentTime: 0, loop: node.loop, level: vol * base, t: ctx.currentTime,
        get volume() { return vol; },
        set volume(x) { vol = Math.max(0, Math.min(1, x)); v.level = vol * base; if (!v.paused) g.gain.gain.setTargetAtTime(vol * base, ctx.currentTime, 0.03); },
        get playbackRate() { return node.playbackRate.value; },
        set playbackRate(r) { node.playbackRate.setTargetAtTime(r, ctx.currentTime, 0.05); },
        pause(sec = 0.05) { if (v.paused) return; v.paused = true; const t = ctx.currentTime; g.gain.gain.setTargetAtTime(0, t, sec / 3); try { node.stop(t + sec * 1.6); } catch (e) { } },
    };
    node.onended = () => { const i = voices.indexOf(v); if (i >= 0) voices.splice(i, 1); v.paused = true; g.gain.disconnect(); if (g.pan) g.pan.disconnect(); };
    return v;
}
export function play(snd, vol, at, rate = 1) {
    const src = snd.src;
    if (!ctx || ctx.state !== 'running' || vol <= 0) return silentVoice(src, vol);
    const now = ctx.currentTime, gap = snd.gap ?? 0.03;
    // bunyi yang sama beruntun dalam sekejap tidak menambah apa-apa selain pecah
    if (now - (lastPlay.get(src) ?? -9) < gap) { stats.dropped++; return silentVoice(src, vol); }
    const p = place(at, reachOf(snd)); if (p.g * vol < 0.012) return silentVoice(src, vol);
    const buf = pick(snd.id); if (!buf) { stats.missing++; return silentVoice(src, vol); }
    if (voices.length >= MAX_VOICES) {
        let q = null; for (const v of voices) { const s = v.level * Math.exp(-(now - v.t) * 2); if (!q || s < q.s) q = { v, s }; }
        if (q.s > vol * p.g) { stats.dropped++; return silentVoice(src, vol); }
        q.v.pause(0.02); voices.splice(voices.indexOf(q.v), 1);
    }
    lastPlay.set(src, now); stats.plays++;
    const node = ctx.createBufferSource(); node.buffer = buf; node.playbackRate.value = rate * (1 + (Math.random() * 2 - 1) * (snd.jit ?? 0.035));
    const g = chain(node, vol, p, snd.send ?? 1), v = voiceHandle(src, node, g, vol, p.g);
    node.start(); voices.push(v); return v;
}

// ===== loop yang dipegang pemanggil =====
export function playLoop(snd, vol) {
    const buf = ctx && bank.get(snd.id)?.[0]; if (!buf) return silentVoice(snd.src, vol, true);
    const node = ctx.createBufferSource(); node.buffer = buf; node.loop = true;
    const g = chain(node, 0, { g: 1, pan: 0, lp: 20000 }, 0.4), v = voiceHandle(snd.src, node, g, vol, 1);
    v.volume = vol; node.start(0, Math.random() * buf.duration); return v;
}

// ===== mesin: cukup dipanggil tiap frame selama hidup. berhenti dipanggil = padam =====
// jeda, ganti stage, dan kematian jadi tidak perlu mematikan apa pun dengan tangan.
export function hum(key, snd, at, vol, rate = 1) {
    let e = emitters.get(key); if (!e) { e = { key, voice: null, g: 0 }; emitters.set(key, e); }
    e.snd = snd; e.x = at ? at.x : null; e.z = at ? at.z : null; e.vol = vol; e.rate = rate; e.age = 0;
}
export function tickLoops(dt) {
    const live = [];
    for (const [key, e] of emitters) {
        e.age += dt;
        if (e.age > 0.22) { if (e.voice) stopEmitter(e, 0.35); emitters.delete(key); continue; }
        e.p = place(e.x == null ? null : e, reachOf(e.snd)); e.want = e.vol * e.p.g; live.push(e);
    }
    if (!ctx || ctx.state !== 'running') return;
    if (live.length > MAX_LOOPS) live.sort((a, b) => b.want - a.want);
    live.forEach((e, i) => {
        const on = i < MAX_LOOPS && e.want > 0.006;
        if (!on || (e.voice && e.voice.src !== e.snd.src)) { if (e.voice) stopEmitter(e, 0.25); if (!on) return; }
        if (!e.voice) {
            const buf = bank.get(e.snd.id)?.[0]; if (!buf) return;
            const node = ctx.createBufferSource(); node.buffer = buf; node.loop = true; node.playbackRate.value = e.rate;
            const f = ctx.createBiquadFilter(), gain = ctx.createGain(), pan = ctx.createStereoPanner ? ctx.createStereoPanner() : ctx.createGain(); f.type = 'lowpass'; f.Q.value = 0.3; f.frequency.value = e.p.lp; gain.gain.value = 0; if (pan.pan) pan.pan.value = e.p.pan;
            node.connect(f); f.connect(gain); gain.connect(pan); pan.connect(bus);
            node.start(0, Math.random() * buf.duration); e.voice = { node, f, gain, pan, src: e.snd.src };
        }
        const t = ctx.currentTime, v = e.voice;
        v.gain.gain.setTargetAtTime(e.want, t, 0.07); v.node.playbackRate.setTargetAtTime(e.rate, t, 0.08); v.f.frequency.setTargetAtTime(e.p.lp, t, 0.1); if (v.pan.pan) v.pan.pan.setTargetAtTime(e.p.pan, t, 0.08);
    });
}
function stopEmitter(e, sec) {
    const v = e.voice; e.voice = null; const t = ctx.currentTime;
    v.gain.gain.cancelScheduledValues(t); v.gain.gain.setTargetAtTime(0, t, sec / 3); v.node.onended = () => v.pan.disconnect(); try { v.node.stop(t + sec * 1.6); } catch (x) { }
}
export const audioDebug = () => ({
    state: ctx ? ctx.state : 'none', pending, ready: [...bank.values()].reduce((n, l) => n + l.filter(Boolean).length, 0),
    mb: [...bank.values()].flat().reduce((n, b) => n + (b ? b.length * 4 : 0), 0) / 1e6,
    voices: voices.length, room, ...stats, loops: [...emitters.values()].map(e => ({ key: String(e.key?.uuid || e.key), src: e.snd.src, want: +(e.want || 0).toFixed(3), rate: +e.rate.toFixed(2), on: !!e.voice })),
});
