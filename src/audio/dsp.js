// alat sintesis bunyi. murni hitungan (tanpa dom/web audio) supaya resep yang sama
// jalan di worker, di thread utama, dan di node saat diuji.
export const TAU = Math.PI * 2;

export class Rng {
    constructor(seed) { this.s = (seed >>> 0) || 1; }
    n() {
        this.s = (this.s + 0x6d2b79f5) | 0;
        let t = Math.imul(this.s ^ (this.s >>> 15), 1 | this.s);
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    }
    r(a, b) { return a + (b - a) * this.n(); }
    // pengali acak di sekitar 1
    j(k) { return 1 + (this.n() * 2 - 1) * k; }
}
export function hash(s) {
    let h = 2166136261;
    for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
    return h >>> 0;
}

// filter state variable tpt; f boleh fungsi detik -> hz. passes 2 = keadaan tunak (loop)
export function svf(x, type, f, q, sr, passes = 1) {
    const n = x.length, out = new Float32Array(n), fn = typeof f === 'function' ? f : null, k = 1 / q;
    let a = 0, b = 0, g = 0, a1 = 0, a2 = 0, a3 = 0;
    const set = hz => {
        g = Math.tan(Math.PI * Math.min(0.46, Math.max(4, hz) / sr));
        a1 = 1 / (1 + g * (g + k)); a2 = g * a1; a3 = g * a2;
    };
    if (!fn) set(f);
    for (let p = 0; p < passes; p++) {
        const keep = p === passes - 1;
        for (let i = 0; i < n; i++) {
            if (fn && !(i & 15)) set(fn(i / sr));
            const v0 = x[i], v3 = v0 - b, v1 = a1 * a + a2 * v3, v2 = b + a2 * a + a3 * v3;
            a = 2 * v1 - a; b = 2 * v2 - b;
            if (keep) out[i] = type === 'lp' ? v2 : type === 'bp' ? v1 * k : type === 'hp' ? v0 - k * v1 - v2 : v0 - k * v1;
        }
    }
    return out;
}

function fillNoise(out, rng, color) {
    const n = out.length;
    if (color === 'p') {
        let b0 = 0, b1 = 0, b2 = 0;
        for (let i = 0; i < n; i++) {
            const w = rng.n() * 2 - 1;
            b0 = 0.99765 * b0 + w * 0.099046; b1 = 0.963 * b1 + w * 0.2965164; b2 = 0.57 * b2 + w * 1.0526913;
            out[i] = (b0 + b1 + b2 + w * 0.1848) * 0.32;
        }
    } else if (color === 'b') {
        let b = 0;
        for (let i = 0; i < n; i++) { b = b * 0.985 + (rng.n() * 2 - 1) * 0.16; out[i] = b; }
    } else for (let i = 0; i < n; i++) out[i] = rng.n() * 2 - 1;
    return out;
}

const WAVES = {
    sin: p => Math.sin(p * TAU),
    tri: p => 1 - 4 * Math.abs(((p % 1) + 1) % 1 - 0.5),
    saw: p => 2 * (((p % 1) + 1) % 1) - 1,
    sqr: p => (((p % 1) + 1) % 1 < 0.5 ? 1 : -1),
};
// f meluncur dari f ke f1 dengan tetapan waktu ft
const glide = (f, f1, ft) => f1 == null || f1 === f ? f : t => f1 + (f - f1) * Math.exp(-t / ft);
const at0 = (v, t) => typeof v === 'function' ? v(t) : v;

// satu bunyi sekali putar, disusun dari lapisan
export class Track {
    constructor(sec, sr, seed) {
        this.sr = sr; this.sec = sec; this.d = new Float32Array(Math.ceil(sec * sr)); this.rng = new Rng(seed);
    }
    // naik a detik, tahan h, lalu susut 60 db dalam d
    _env(a, h, d) {
        const k = 6.908 / Math.max(1e-4, d);
        return t => t < a ? t / a : t < a + h ? 1 : Math.exp(-(t - a - h) * k);
    }
    add(x, at = 0, g = 1) {
        const o = Math.round(at * this.sr), n = Math.min(x.length, this.d.length - o);
        for (let i = Math.max(0, -o); i < n; i++) this.d[i + o] += x[i] * g;
        return this;
    }
    noise({ at = 0, amp = 1, a = 0.0005, h = 0, d = 0.2, type = 'lp', f = 8000, f1, ft = 0.05, q = 0.7, color = 'w', am = null, hp = 0, drive = 0 }) {
        const sr = this.sr, n = Math.min(Math.ceil((a + h + d * 1.15) * sr), this.d.length - Math.round(at * sr));
        if (n < 2) return this;
        let x = fillNoise(new Float32Array(n), this.rng, color);
        x = svf(x, type, glide(f, f1, ft), q, sr);
        if (hp) x = svf(x, 'hp', hp, 0.7, sr);
        const env = this._env(a, h, d);
        for (let i = 0; i < n; i++) { const t = i / sr; x[i] *= env(t) * (am ? am(t) : 1); }
        if (drive) for (let i = 0; i < n; i++) x[i] = Math.tanh(x[i] * drive) / Math.tanh(drive);
        return this.add(x, at, amp);
    }
    tone({ at = 0, amp = 1, a = 0.001, h = 0, d = 0.2, f = 440, f1, ft = 0.05, wave = 'sin', fm = 0, fmi = 0, fmd = 0, vib = 0, vr = 6, am = null, ph = 0, drive = 0 }) {
        const sr = this.sr, o = Math.round(at * sr), n = Math.min(Math.ceil((a + h + d * 1.15) * sr), this.d.length - o);
        const env = this._env(a, h, d), hz = glide(f, f1, ft), w = WAVES[wave], D = this.d, nd = drive ? 1 / Math.tanh(drive) : 1;
        let p = ph, m = 0;
        for (let i = Math.max(0, -o); i < n; i++) {
            const t = i / sr; let k = at0(hz, t);
            if (vib) k *= 1 + vib * Math.sin(TAU * vr * t);
            p += k / sr;
            let v;
            if (fm) { m += k * fm / sr; v = w(p + Math.sin(m * TAU) * fmi * (fmd ? Math.exp(-t / fmd) : 1)); } else v = w(p);
            if (drive) v = Math.tanh(v * drive) * nd;
            D[i + o] += v * env(t) * amp * (am ? am(t) : 1);
        }
        return this;
    }
    // benda padat yang dipukul: kumpulan mode [hz, amplitudo, detik susut 60 db]
    modes(list, { at = 0, amp = 1, det = 0.01, a = 0.0004 } = {}) {
        const sr = this.sr, o = Math.round(at * sr);
        for (const [f0, g, d] of list) {
            const f = f0 * this.rng.j(det); if (f > sr * 0.45) continue;
            const n = Math.min(Math.ceil(d * 1.1 * sr), this.d.length - o), w = TAU * f / sr, r = Math.exp(-6.908 / (d * sr)), c = 2 * r * Math.cos(w), r2 = r * r;
            let y1 = 0, y2 = -Math.sin(w) / r, na = a * sr;
            // resonator dua kutub berfase nol: y = r^n sin(wn)
            for (let i = 0; i < n; i++) {
                const y = c * y1 - r2 * y2; y2 = y1; y1 = y;
                if (i + o >= 0) this.d[i + o] += y * g * amp * (i < na ? i / na : 1);
            }
        }
        return this;
    }
    // gelombang ledak friedlander: tekanan melonjak lalu melewati nol
    blast(at, ms, amp = 1) {
        const sr = this.sr, o = Math.round(at * sr), T = ms * 0.001 * sr, n = Math.min(Math.ceil(T * 7), this.d.length - o);
        for (let i = 0; i < n; i++) { const u = i / T; this.d[i + o] += (1 - u) * Math.exp(-u) * amp * Math.min(1, i / 3); }
        return this;
    }
    // serpihan: butir pendek acak, padat di awal lalu makin jarang
    grains({ at = 0, dur = 1, count = 40, f = [800, 4000], d = [0.01, 0.05], amp = 1, skew = 2, q = 6, tonal = 0.5, fall = 1.5 }) {
        const R = this.rng;
        for (let i = 0; i < count; i++) {
            const u = Math.pow(R.n(), skew), t = at + u * dur, hz = f[0] * Math.pow(f[1] / f[0], R.n()), g = amp * Math.pow(R.n(), 1.6) * Math.pow(1 - u, fall), dd = R.r(d[0], d[1]);
            if (R.n() < tonal) this.modes([[hz, 0.6, dd * 2], [hz * 1.71, 0.3, dd * 1.4], [hz * 2.63, 0.16, dd]], { at: t, amp: g });
            else this.noise({ at: t, amp: g * 1.6, a: 0.0004, d: dd, type: 'bp', f: hz, q: q * 0.3 });
        }
        return this;
    }
    // pantulan diskret [ms, gain, lp hz]
    echo(list) {
        const src = this.d.slice();
        for (const [ms, g, lp] of list) this.add(lp ? svf(src, 'lp', lp, 0.6, this.sr) : src, ms * 0.001, g);
        return this;
    }
    eq(type, f, q = 0.7, mix = 1) {
        const y = svf(this.d, type, f, q, this.sr), D = this.d;
        for (let i = 0; i < D.length; i++) D[i] = mix === 1 ? y[i] : D[i] + y[i] * mix;
        return this;
    }
    drive(k) {
        const D = this.d; let pk = 0;
        for (let i = 0; i < D.length; i++) pk = Math.max(pk, Math.abs(D[i]));
        if (pk < 1e-9) return this;
        const g = k / pk, m = 1 / Math.tanh(k);
        for (let i = 0; i < D.length; i++) D[i] = Math.tanh(D[i] * g) * m;
        return this;
    }
    fade(sec) {
        const D = this.d, n = Math.min(D.length, Math.round(sec * this.sr));
        for (let i = 0; i < n; i++) D[D.length - 1 - i] *= i / n;
        return this;
    }
}

// bunyi menyambung. semua lapisan periodik sepanjang loop, jadi sambungannya mulus
// tanpa crossfade: nada dibulatkan ke jumlah putaran utuh, derau diulang, dan
// filter dijalankan dua putaran supaya keadaannya sudah tunak.
export class Loop {
    constructor(sec, sr, seed) {
        this.sr = sr; this.sec = sec; this.N = Math.round(sec * sr); this.d = new Float32Array(this.N); this.rng = new Rng(seed);
        this.T = this.N / sr;
    }
    // frekuensi terdekat yang genap dalam satu loop
    hz(f) { return Math.max(1, Math.round(f * this.T)) / this.T; }
    mixIn(x, g = 1) { const D = this.d; for (let i = 0; i < this.N; i++) D[i] += x[i] * g; return this; }
    noise({ amp = 1, type = 'lp', f = 1000, q = 0.7, color = 'w', am = null, hp = 0 }) {
        // derau berwarna punya ingatan, jadi ujungnya dilebur ke awal
        const m = color === 'w' ? 0 : Math.min(this.N >> 2, 2048), raw = fillNoise(new Float32Array(this.N + m), this.rng, color);
        let x = raw.slice(0, this.N);
        for (let i = 0; i < m; i++) { const u = i / m; x[i] = raw[i] * u + raw[this.N + i] * (1 - u); }
        x = svf(x, type, f, q, this.sr, 2);
        if (hp) x = svf(x, 'hp', hp, 0.7, this.sr, 2);
        if (am) for (let i = 0; i < this.N; i++) x[i] *= am(i / this.sr);
        return this.mixIn(x, amp);
    }
    tone({ f, amp = 1, wave = 'sin', harm = null, am = null, vib = 0, vr = 1, ph = 0 }) {
        const w = WAVES[wave], k = this.hz(f), v = this.hz(vr), D = this.d;
        for (let i = 0; i < this.N; i++) {
            const t = i / this.sr, p = ph + k * t + (vib ? vib * Math.sin(TAU * v * t) : 0);
            let y = harm ? 0 : w(p);
            if (harm) for (let h = 0; h < harm.length; h++) y += harm[h] * Math.sin(TAU * p * (h + 1));
            D[i] += y * amp * (am ? am(t) : 1);
        }
        return this;
    }
    // tempel bunyi sekali putar pada detik t; ekornya melingkar ke awal
    hit(x, t, g = 1) {
        const o = Math.round((((t % this.T) + this.T) % this.T) * this.sr), n = this.N, D = this.d;
        for (let i = 0; i < x.length; i++) D[(o + i) % n] += x[i] * g;
        return this;
    }
    // mesin torak. satu siklus = dua putaran poros; tiap silinder meletup sekali
    engine({ rpm, cyl, amp = 1, fire = null, rough = 0.12, even = 0.1, ms = 3, pipe = [[90, 1, 3], [180, 0.7, 3], [340, 0.4, 4]], lp = 1400, tick = 0, tickF = 3200, noisy = 0.5 }) {
        const n = this.N, sr = this.sr, R = this.rng, K = Math.max(1, Math.round(this.T * rpm / 120)), x = new Float32Array(n), y = new Float32Array(n);
        const cg = []; for (let c = 0; c < cyl; c++) cg.push(R.j(even));
        const tau = ms * 0.001 * sr, len = Math.ceil(tau * 6);
        for (let k = 0; k < K; k++) for (let c = 0; c < cyl; c++) {
            const u = fire ? fire[c] : c / cyl, o = Math.round(((k + u) / K) * n + (R.n() - 0.5) * rough * sr * 0.002), g = cg[c] * R.j(rough);
            for (let i = 0; i < len; i++) x[(o + i + n) % n] += g * Math.exp(-i / tau) * (1 - noisy + noisy * (R.n() * 2 - 1)) * Math.min(1, i / 4);
            if (tick) { const m = Math.ceil(sr * 0.004), s = o + Math.round(R.r(0.2, 0.5) * n / K / cyl); for (let i = 0; i < m; i++) y[(s + i) % n] += (R.n() * 2 - 1) * Math.exp(-i / (sr * 0.0008)) * R.j(0.5); }
        }
        const out = svf(x, 'lp', lp, 0.6, sr, 2), D = this.d;
        for (let i = 0; i < n; i++) D[i] += out[i] * amp * 0.5;
        for (const [f, g, q] of pipe) this.mixIn(svf(x, 'bp', f, q, sr, 2), g * amp);
        if (tick) this.mixIn(svf(y, 'bp', tickF, 1.2, sr, 2), tick);
        return this;
    }
    // baling-baling: denyut tekanan rendah + desau yang terpotong tiap bilah lewat
    rotor({ bpf, blades = 4, thump = 1, chop = 0.6, f = 500, q = 0.6, sharp = 4, width = 0.012, uneven = 0.12 }) {
        const n = this.N, sr = this.sr, K = Math.max(blades, Math.round(this.T * bpf / blades) * blades), hzb = K / this.T, x = new Float32Array(n), g = [];
        for (let b = 0; b < blades; b++) g.push(this.rng.j(uneven));
        const w = width * sr, L = Math.ceil(w * 4);
        for (let k = 0; k < K; k++) { const o = Math.round(k / K * n); for (let i = -L; i < L; i++) { const u = i / w; x[(o + i + n) % n] += -u * Math.exp(-u * u * 0.5) * 1.65 * g[k % blades]; } }
        this.mixIn(x, thump);
        return this.noise({ amp: chop, type: 'bp', f, q, color: 'p', am: t => { const p = t * hzb; return (0.18 + 0.82 * Math.pow(0.5 + 0.5 * Math.cos(TAU * p), sharp)) * g[Math.round(p) % blades]; } });
    }
    eq(type, f, q = 0.7, mix = 1) {
        const y = svf(this.d, type, f, q, this.sr, 2), D = this.d;
        for (let i = 0; i < this.N; i++) D[i] = mix === 1 ? y[i] : D[i] + y[i] * mix;
        return this;
    }
    drive(k) { return Track.prototype.drive.call(this, k); }
}

// kerasnya bunyi menurut telinga: bobot k, jendela 200 ms terkeras, dalam db
export function loudness(x, sr) {
    let y = svf(x, 'hp', 60, 0.6, sr);
    const hi = svf(y, 'hp', 1700, 0.7, sr);
    for (let i = 0; i < y.length; i++) y[i] += hi[i] * 0.58;
    const w = Math.round(0.2 * sr), h = w >> 2; let best = 1e-12;
    for (let o = 0; o === 0 || o + (w >> 1) < y.length; o += h) { let s = 0; const e = Math.min(y.length, o + w); for (let i = o; i < e; i++) s += y[i] * y[i]; best = Math.max(best, s / w); }
    return 10 * Math.log10(best);
}
// buang dc, samakan kerasnya ke target, dan jaga puncak
export function finish(x, sr, lufs, peak = 0.98, loop = false) {
    let m = 0; for (let i = 0; i < x.length; i++) m += x[i]; m /= x.length;
    if (loop) for (let i = 0; i < x.length; i++) x[i] -= m;
    else { let p = 0, q = 0; const c = 1 - TAU * 18 / sr; for (let i = 0; i < x.length; i++) { const v = x[i]; q = v - p + c * q; p = v; x[i] = q; } }
    const g = Math.pow(10, (lufs - loudness(x, sr)) / 20); let pk = 0;
    for (let i = 0; i < x.length; i++) { x[i] *= g; pk = Math.max(pk, Math.abs(x[i])); }
    // puncak yang kelewat ditekan halus, bukan dipotong
    if (pk > peak) for (let i = 0; i < x.length; i++) { const v = x[i], s = Math.abs(v); if (s > peak * 0.6) { const k = peak * 0.6, r = peak - k; x[i] = Math.sign(v) * (k + r * Math.tanh((s - k) / r)); } }
    return x;
}
