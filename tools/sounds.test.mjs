// Uji mesin suara: semua resep dirender sungguhan (tanpa browser), lalu pemutarnya
// dijalankan di atas AudioContext tiruan. Jalankan: node tools/sounds.test.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..').replace(/\\/g, '/');
const read = f => fs.readFileSync(ROOT + '/' + f, 'utf8');
let pass = 0, fail = 0;
const T = (name, ok) => { if (ok) pass++; else { fail++; console.log('FAIL: ' + name); } };
const walk = d => fs.readdirSync(ROOT + '/' + d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(d + '/' + e.name) : [d + '/' + e.name]);

// ----- berkas: hanya empat lagu latar yang tersisa -----
const MUSIC = ['bg-music-boss-fight.mp3', 'bg-music-in-game-2.mp3', 'bg-music-in-game.mp3', 'bg-music-main-menu.mp3'];
T('berkas: assets/sounds hanya berisi empat lagu latar', JSON.stringify(walk('assets/sounds').map(f => f.replace('assets/sounds/', '')).sort()) === JSON.stringify(MUSIC));
const src = walk('src').filter(f => f.endsWith('.js'));
const stray = src.flatMap(f => [...read(f).matchAll(/['"`][^'"`]*\/([\w-]+\.(?:mp3|wav|ogg))['"`]/g)].map(m => m[1])).filter(n => !MUSIC.includes(n));
T('berkas: kode tidak lagi menyebut berkas SFX' + (stray.length ? ' [' + stray + ']' : ''), stray.length === 0);

// ----- render semua resep -----
const guns = ['pistol', 'pistol3', 'rifle', 'rifle3', 'shotgun', 'shotgun3', 'launcher', 'rocket', 'boltB', 'boltA', 'turret', 'heavyMG', 'cannon', 'mortar', 'missile', 'chainMG', 'gunshipCannon', 'jetGun', 'orb', 'energyCannon', 'rail'].map(k => 'gun.' + k);
const motors = ['generator', 'tankIdle', 'tankMove', 'ltv', 'pickup', 'truck', 'chassis', 'train', 'loco', 'heli', 'gunship', 'fanIdle', 'fanThrust', 'jet', 'bomber', 'garuda', 'drone', 'pump', 'fabricator', 'elevator', 'warden', 'reactor'].map(k => 'engine.' + k);
const { LIBRARY, renderSound, variantsOf } = await import('../src/audio/library.js');
const bands = Array.from({ length: 21 }, (_, i) => 63 * Math.pow(2, i / 3)), beats = [1, 1.5, 2.5, 3.5, 5, 7, 10, 13, 17, 25, 31, 46, 60, 80];
// sidik bunyi: energi per sepertiga oktaf, bentuk keras-pelannya, dan denyutnya
function print({ data: all, sr }) {
    const data = all.subarray(0, Math.floor(sr * 2.6));
    const out = [];
    for (const f of bands) {
        if (f > sr * 0.45) { out.push(-60); continue; }
        const w = 2 * Math.PI * f / sr, q = 4, al = Math.sin(w) / (2 * q), a0 = 1 + al;
        let x1 = 0, x2 = 0, y1 = 0, y2 = 0, e = 0;
        for (const x of data) { const y = (al * x - al * x2 + 2 * Math.cos(w) * y1 - (1 - al) * y2) / a0; x2 = x1; x1 = x; y2 = y1; y1 = y; e += y * y; }
        out.push(10 * Math.log10(e / data.length + 1e-9));
    }
    const top = Math.max(...out), spec = out.map(v => Math.max(-36, v - top));
    const env = []; for (let k = 0; k < 6; k++) { const a = Math.floor(data.length * k / 6), b = Math.floor(data.length * (k + 1) / 6); let e = 0; for (let i = a; i < b; i++) e += data[i] * data[i]; env.push(10 * Math.log10(e / (b - a) + 1e-9)); }
    const step = Math.floor(sr / 200), slow = []; let lp = 0; const c = 1 - Math.exp(-2 * Math.PI * 90 / sr);
    for (let i = 0; i < data.length; i++) { lp += (Math.abs(data[i]) - lp) * c; if (i % step === 0) slow.push(lp); }
    const mean = slow.reduce((s, v) => s + v, 0) / slow.length, rate = sr / step;
    // denyut dicari di sekitar tiap laju, bukan tepat di satu angka
    const beat = beats.map(b => { let best = 0; for (const k of [0.88, 0.94, 1, 1.06, 1.12]) { let re = 0, im = 0; for (let i = 0; i < slow.length; i++) { const a = 2 * Math.PI * b * k * i / rate; re += (slow[i] - mean) * Math.cos(a); im += (slow[i] - mean) * Math.sin(a); } best = Math.max(best, Math.hypot(re, im) * 2 / slow.length / mean); } return best; });
    const et = Math.max(...env); return { beat, spec, env: env.map(v => Math.max(-36, v - et)), sec: data.length / sr };
}
const apart = (a, b) => Math.sqrt(a.spec.reduce((s, v, i) => s + (v - b.spec[i]) ** 2, 0) / bands.length) + 0.5 * Math.sqrt(a.env.reduce((s, v, i) => s + (v - b.env[i]) ** 2, 0) / 6) + (a.loop ? 0 : 6 * Math.abs(Math.log2(a.sec / b.sec))) + 14 * Math.sqrt(a.beat.reduce((s, v, i) => s + (v - b.beat[i]) ** 2, 0));
const compared = new Set([...guns, ...motors]);
const bad = [], quiet = [], seam = [], prints = {}; let bytes = 0;
for (const id of Object.keys(LIBRARY)) for (let v = 0; v < variantsOf(LIBRARY[id]); v++) {
    const r = renderSound(id, v); bytes += r.data.length * 4;
    let pk = 0, e = 0, ok = true; for (const x of r.data) { if (!Number.isFinite(x)) ok = false; pk = Math.max(pk, Math.abs(x)); e += x * x; }
    const rms = Math.sqrt(e / r.data.length);
    if (!ok || pk > 1) bad.push(id); if (rms < 0.004) quiet.push(id);
    if (LIBRARY[id].loop && Math.abs(r.data[0] - r.data[r.data.length - 1]) > Math.max(0.12, rms * 3)) seam.push(id);
    if (v === 0 && compared.has(id)) prints[id] = { ...print(r), loop: !!LIBRARY[id].loop };
}
T('resep: tidak ada nilai rusak dan tidak ada yang pecah [' + bad + ']', bad.length === 0);
T('resep: tidak ada yang nyaris senyap [' + quiet + ']', quiet.length === 0);
T('resep: loop bersambung tanpa lompatan [' + seam + ']', seam.length === 0);
T(`resep: total memori wajar untuk laptop kentang [${(bytes / 1e6).toFixed(1)} MB]`, bytes < 60e6);

// ----- tiap senjata dan tiap mesin terdengar berbeda -----
function twins(ids, min) { const out = []; for (let i = 0; i < ids.length; i++) for (let j = i + 1; j < ids.length; j++) { const d = apart(prints[ids[i]], prints[ids[j]]); if (d < min) out.push(`${ids[i]}~${ids[j]} ${d.toFixed(1)}`); } return out; }
if (process.argv.includes('--near')) { console.log(twins(motors, 9).sort((a, b) => a.split(' ')[1] - b.split(' ')[1]).slice(0, 24).join('\n')); console.log(twins(guns, 9).sort((a, b) => a.split(' ')[1] - b.split(' ')[1]).slice(0, 12).join('\n')); }
const tg = twins(guns, 5), tm = twins(motors, 5);
T('beda: setiap senjata punya letusan sendiri [' + tg + ']', tg.length === 0);
T('beda: setiap mesin punya suara sendiri [' + tm + ']', tm.length === 0);

// ----- katalog <-> resep -----
globalThis.Audio = class { constructor(s) { this.src = s; this.volume = 1; } play() { } pause() { } load() { } };
globalThis.localStorage = { getItem: () => null, setItem() { } };
const cat = read('src/utils/sfx.js'), used = new Set();
for (const m of cat.matchAll(/\b(gun|boom|bot|ui|body|motor)\('(\w+)'(?: \+ k)?/g)) {
    const pre = { gun: 'gun', boom: 'boom', bot: 'robot', ui: 'ui', body: 'ui', motor: 'engine' }[m[1]];
    if (/\+ k$/.test(m[0])) Object.keys(LIBRARY).filter(id => id.startsWith(`${pre}.${m[2]}`)).forEach(id => used.add(id)); else used.add(`${pre}.${m[2]}`);
}
const lost = [...used].filter(id => !LIBRARY[id]), idle = Object.keys(LIBRARY).filter(id => !used.has(id));
T('katalog: setiap bunyi punya resep [' + lost + ']', lost.length === 0);
T('katalog: tidak ada resep yang menganggur [' + idle + ']', idle.length === 0);
// setiap ekspor katalog dipakai di suatu tempat dalam permainan
const names = [...cat.split('// ----- MUSIK')[0].matchAll(/(?:export const |, )((?:sfx|eng)[A-Z]\w*) = /g)].map(m => m[1]);
const body = src.filter(f => f !== 'src/utils/sfx.js').map(read).join('\n'), dead = names.filter(n => !new RegExp('\\b' + n + '\\b').test(body) && (cat.match(new RegExp('\\b' + n + '\\b', 'g')) || []).length < 2);
T('katalog: setiap bunyi benar-benar dipakai permainan [' + dead + ']', names.length > 60 && dead.length === 0);

// ----- pemutar di atas AudioContext tiruan -----
const param = v => ({ value: v, setTargetAtTime(x) { this.value = x; }, cancelScheduledValues() { } });
const nodes = [];
const mk = o => { const n = { connect() { }, disconnect() { }, ...o }; nodes.push(n); return n; };
globalThis.AudioBuffer = class { constructor(o) { Object.assign(this, o); this.duration = o.length / o.sampleRate; } copyToChannel() { } getChannelData() { return new Float32Array(this.length); } };
globalThis.AudioContext = class {
    constructor() { this.currentTime = 0; this.sampleRate = 8000; this.state = 'running'; this.destination = {}; globalThis.fakeCtx = this; }
    resume() { return Promise.resolve(); }
    createGain() { return mk({ kind: 'gain', gain: param(1) }); }
    createStereoPanner() { return mk({ kind: 'pan', pan: param(0) }); }
    createBiquadFilter() { return mk({ kind: 'filter', frequency: param(0), Q: param(0) }); }
    createConvolver() { return mk({ kind: 'conv' }); }
    createDynamicsCompressor() { return mk({ kind: 'comp', threshold: param(0), knee: param(0), ratio: param(0), attack: param(0), release: param(0) }); }
    createBuffer(c, n, sr) { return new AudioBuffer({ length: n, numberOfChannels: c, sampleRate: sr }); }
    createBufferSource() { return mk({ kind: 'src', playbackRate: param(1), start() { this.started = true; }, stop() { this.stopped = true; } }); }
};
globalThis.window = { addEventListener() { } };
const crew = [];
globalThis.Worker = class { constructor() { crew.push(this); } postMessage(m) { this.jobs = m.jobs; } terminate() { this.gone = true; } };
const E = await import('../src/audio/engine.js');
E.primeSounds();
const all = crew.flatMap(w => w.jobs), wantJobs = Object.values(LIBRARY).reduce((n, d) => n + variantsOf(d), 0);
T('pemutar: sintesis dibagi ke worker, tiap bunyi tepat sekali', all.length === wantJobs && new Set(all.map(j => j.join())).size === wantJobs && E.soundsPending() === wantJobs);
T('pemutar: satu varian dari semua bunyi disiapkan sebelum variasinya', crew.every(w => w.jobs.every((j, i) => i === 0 || j[1] >= w.jobs[i - 1][1])));
for (const w of crew) { for (const [id, v] of w.jobs) w.onmessage({ data: { id, v, data: new Float32Array(200), sr: 22050 } }); w.onmessage({ data: { idle: true } }); }
T('pemutar: worker ditutup sesudah semua bunyi siap', E.soundsPending() === 0 && crew.every(w => w.gone));
const snd = { id: 'gun.rifle', src: 'synth:gun.rifle', reach: 200, gap: 0.05 }, eng = { id: 'engine.tankMove', src: 'synth:engine.tankMove', reach: 200 };
T('pemutar: sebelum ada konteks audio, bunyi diam tanpa galat', E.play(snd, 1).paused === true);
E.context(); E.setListener(0, 0, 1, 0, 1); const ctx = globalThis.fakeCtx;
T('pemutar: bunyi yang sama tidak bertumpuk dalam satu kejap', !E.play(snd, 1).paused && E.play(snd, 1).paused);
const near = E.place({ x: 30, z: 0 }, 200), far = E.place({ x: 700, z: 0 }, 200), left = E.place({ x: -200, z: 0 }, 200);
T('ruang: jauh lebih pelan dan lebih redup daripada dekat', near.g > 0.95 && far.g < 0.25 && far.lp < near.lp);
T('ruang: sumber di kiri/kanan terdengar dari sisinya, tanpa posisi tepat di tengah', left.pan < -0.5 && far.pan > 0.5 && E.place(null, 200).pan === 0);
const loops = () => E.audioDebug().loops.filter(l => l.on).length;
E.hum('a', eng, { x: 10, z: 0 }, 0.6, 1); E.tickLoops(0.016);
T('mesin: menyala saat dipanggil', loops() === 1);
for (let i = 0; i < 30; i++) { E.hum('a', eng, { x: 10, z: 0 }, 0.6, 1.4); E.tickLoops(0.016); }
T('mesin: dipanggil terus tetap SATU loop, putarannya mengikuti', loops() === 1 && nodes.filter(n => n.kind === 'src' && n.loop).length === 1 && nodes.find(n => n.kind === 'src' && n.loop).playbackRate.value === 1.4);
for (let i = 0; i < 20; i++) E.tickLoops(0.016);
T('mesin: padam sendiri begitu tidak dipanggil lagi', loops() === 0 && nodes.find(n => n.kind === 'src' && n.loop).stopped);
for (let k = 0; k < 40; k++) E.hum('k' + k, eng, { x: k, z: 0 }, 0.6, 1); E.tickLoops(0.016);
T('mesin: jumlah loop serentak dibatasi', loops() > 4 && loops() <= 12);
for (let i = 0; i < 60; i++) { ctx.currentTime += 0.001; E.play({ id: 'gun.rifle', src: 's' + i, reach: 200 }, 1); }
T('pemutar: jumlah suara serentak dibatasi', E.audioDebug().voices <= 60 && nodes.filter(n => n.kind === 'src' && !n.loop && !n.stopped).length <= 31);

console.log(`${pass} pass, ${fail} fail`);
process.exit(fail ? 1 : 0);
