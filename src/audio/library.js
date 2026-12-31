// satu pintu ke semua resep. render() dipakai worker, thread utama, dan node.
import { Track, Loop, finish, hash, svf } from './dsp.js';
import { WEAPONS } from './weapons.js';
import { BLASTS } from './blasts.js';
import { ROBOTS } from './robots.js';
import { FOLEY } from './foley.js';
import { ENGINES } from './engines.js';

// low = potongan bas (db) di bawah ~130 hz. dentum sinus murni terlalu mudah menguasai
// kerasnya bunyi, padahal pengeras laptop nyaris tak bisa memutarnya.
const group = (prefix, set, sr, low) => Object.fromEntries(Object.entries(set).map(([k, v]) => [prefix + '.' + k, { sr: v.loop ? 22050 : sr, low, ...v }]));
export const LIBRARY = { ...group('ui', FOLEY, 44100, -6), ...group('gun', WEAPONS, 44100, -7), ...group('boom', BLASTS, 32000, -6), ...group('robot', ROBOTS, 32000, -6), ...group('engine', ENGINES, 22050, -7) };
export const rateOf = def => def.sr;
export const variantsOf = def => def.n || 1;

function lowCut(x, sr, db, passes) {
    if (!db) return x;
    const y = svf(x, 'lp', 130, 0.6, sr, passes), k = Math.pow(10, db / 20) - 1;
    for (let i = 0; i < x.length; i++) x[i] += y[i] * k;
    return x;
}
// ekor yang sudah tak terdengar tidak perlu disimpan
function trim(x) {
    let pk = 0, i = x.length - 1; for (const v of x) pk = Math.max(pk, Math.abs(v));
    const h = pk * 0.0012; while (i > 256 && Math.abs(x[i]) < h) i--;
    const y = x.slice(0, i + 1), n = Math.min(400, i >> 1); for (let k = 0; k < n; k++) y[i - k] *= k / n;
    return y;
}

export function renderSound(id, v = 0) {
    const def = LIBRARY[id], sr = rateOf(def), seed = hash(id) + v * 7919;
    if (def.loop) {
        const l = new Loop(def.sec, sr, seed); def.make(l, l.rng);
        return { data: finish(lowCut(l.d, sr, def.low, 2), sr, def.lufs, 0.98, true), sr };
    }
    const t = new Track(def.sec, sr, seed); def.make(t, t.rng); t.fade(Math.min(0.06, def.sec * 0.2));
    return { data: trim(finish(lowCut(t.d, sr, def.low, 1), sr, def.lufs)), sr };
}
