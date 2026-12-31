// Langkah berbasis TAPAK, dipakai player dan semua robot. Tapak yang menginjak
// bergerak mundur persis secepat tanah lewat di bawah badan, jadi tidak
// tergelincir; pinggul, lutut, dan pergelangan lalu dicari dari letak tapaknya.
// Murni angka: tidak menyentuh THREE.
const TAU = Math.PI * 2;
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const sm = (t) => { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); };
const mix = (a, b, k) => a + (b - a) * k;

// letak pergelangan sepanjang ayunan: s = searah gerak, y = angkat, p = ungkit telapak
const AT = [0, 0.2, 0.45, 0.7, 0.88, 1];
const WALK = { s: [-0.5, -0.12, 0.34, 0.55], y: [0.6, 0.55, 0.3, 0.16], p: [0.62, 0.34, 0.02, -0.12] };

export function makeGait(legs, run) {
    return {
        legs, run, duty: 0.3, len: 5, hz: 1.5, fwd: 1, k: 1,
        s: [0, 0, 0, 0, 0, 0], y: [0, 0, 0, 0, 0, 0], p: [0, 0, 0, 0, 0, 0],
    };
}

// v = laju di ruang rig (unit/dtk), hz = siklus/dtk, k = 0 jalan .. 1 lari penuh,
// fwd = searah hadap kaki (1) .. menyamping (0) .. mundur (-1)
export function setStride(g, v, hz, k, fwd = 1) {
    const R = g.run, reach = mix(R.walkReach, R.reach, k);
    g.hz = hz; g.k = k; g.fwd = fwd;
    g.duty = v > 0.01 ? clamp(reach * hz / v, R.minDuty, 0.62) : 0.62;
    g.len = Math.min(reach * 1.1, v * g.duty / hz);
    const drive = k * Math.max(0, fwd);
    const front = g.len * 0.5 + R.ahead, back = front - g.len;
    const off = fwd > 0 ? R.toeOff * mix(0.45, 1, k) * fwd : 0.12 * fwd;
    const hit = fwd > 0 ? -0.2 * mix(1, 0.4, k) * fwd : -0.3 * fwd;
    for (let i = 0; i < 4; i++) {
        g.s[i + 1] = mix(WALK.s[i] * g.len, R.s[i], drive);
        g.y[i + 1] = mix(WALK.y[i] * R.lift, R.y[i], drive);
        g.p[i + 1] = mix(WALK.p[i] * Math.max(0, fwd), R.p[i], drive);
    }
    g.front = front; g.back = back; g.off = off; g.hit = hit;
    return g;
}

// tapak berputar di bola kaki saat tumit naik dan di tumit saat ujungnya naik
export function ankleAt(L, pitch, o) {
    const c = Math.cos(pitch), s = Math.sin(pitch);
    if (pitch >= 0) { o.y = L.ankle * c + L.ball * s; o.dz = L.ball - L.ball * c + L.ankle * s; }
    else { o.y = L.ankle * c - L.heel * s; o.dz = -L.heel + L.ankle * s + L.heel * c; }
}

const _a = { y: 0, dz: 0 };
// c = 0..1 sejak tapak ini mendarat. Hasil: s (searah gerak), dz (sumbu telapak),
// y (tinggi pergelangan dari lantai), pitch (ungkit telapak), down (menginjak)
export function footAt(g, c, o) {
    const L = g.legs, d = g.duty;
    c -= Math.floor(c);
    if (c < d) {
        const u = c / d;
        o.pitch = g.hit * (1 - sm(u / 0.22)) + g.off * sm((u - 0.42) / 0.58);
        ankleAt(L, o.pitch, _a);
        o.s = g.front - g.len * u; o.dz = _a.dz; o.y = _a.y; o.down = true;
        return o;
    }
    const u = (c - d) / (1 - d);
    ankleAt(L, g.off, _a);
    const dz0 = _a.dz;
    g.s[0] = g.back; g.y[0] = _a.y - L.ankle; g.p[0] = g.off;
    ankleAt(L, g.hit, _a);
    const dz1 = _a.dz;
    g.s[5] = g.front; g.y[5] = _a.y - L.ankle; g.p[5] = g.hit;
    // di kedua ujung ayunan tapak masih/lagi bergerak mundur bersama tanah
    const m = -Math.min(g.len / d * (1 - d), g.run.trail);
    o.s = curve(g.s, u, m, m * 0.7);
    o.y = Math.max(0, curve(g.y, u, 0, 0)) + L.ankle;
    o.pitch = curve(g.p, u, 0, 0);
    o.dz = mix(dz0, dz1, sm(u));
    o.down = false;
    return o;
}

function curve(v, u, m0, m1) {
    let i = 0;
    while (i < 4 && u > AT[i + 1]) i++;
    const h = AT[i + 1] - AT[i], t = (u - AT[i]) / h, t2 = t * t, t3 = t2 * t;
    const a = i === 0 ? m0 : (v[i + 1] - v[i - 1]) / (AT[i + 1] - AT[i - 1]);
    const b = i === 4 ? m1 : (v[i + 2] - v[i]) / (AT[i + 2] - AT[i]);
    return (2 * t3 - 3 * t2 + 1) * v[i] + (t3 - 2 * t2 + t) * h * a + (3 * t2 - 2 * t3) * v[i + 1] + (t3 - t2) * h * b;
}

// Dua ruas kaki dari pinggul ke pergelangan (x, y, z di ruang pinggul, y ke bawah negatif).
// Rotasi pinggul berurut X lalu Z; lutut hanya menekuk ke belakang.
export function solveLeg(L, x, y, z, o) {
    const a = L.thigh, b = L.shin, D = Math.hypot(x, y, z), max = (a + b) * 0.9985, min = Math.abs(a - b) + 0.35;
    const k = D > max ? max / D : D < min ? min / (D || 1) : 1;
    x *= k; y *= k; z *= k;
    const d2 = x * x + y * y + z * z;
    o.knee = Math.acos(clamp((d2 - a * a - b * b) / (2 * a * b), -1, 1));
    const A = a + b * Math.cos(o.knee), B = b * Math.sin(o.knee);
    o.hipZ = Math.asin(clamp(x / A, -0.8, 0.8));
    const t = Math.atan2(z, y) - Math.atan2(-B, -A * Math.cos(o.hipZ));
    o.hipX = t - TAU * Math.round(t / TAU);
    return o;
}
