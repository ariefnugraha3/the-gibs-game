// mesin, kendaraan, dan suasana. semuanya loop tanpa sambungan.
// tiap mesin dibangun dari cara kerjanya: jumlah silinder dan urutan nyala,
// jumlah bilah, roda gigi, atau turbin — bukan satu loop yang diganti nadanya.
const whine = (l, f, amp, o = {}) => l.tone({ f, amp, harm: o.harm || [1, 0.32, 0.12], vib: o.vib || 0, vr: o.vr || 1, am: o.am || null });
const lfo = (l, f, d, ph = 0) => { const k = l.hz(f) * Math.PI * 2; return t => 1 - d * 0.5 + d * 0.5 * Math.sin(k * t + ph); };
// ketukan besi berulang (tapak rantai, sambungan rel, gerendel)
const clank = (l, n, { f, amp, jit = 0.15, d = 0.05, noise = 0.5 }) => {
    const T = l.T, sr = l.sr, R = l.rng;
    for (let i = 0; i < n; i++) {
        const len = Math.ceil(d * 1.6 * sr), x = new Float32Array(len), k = R.j(0.08), g = R.j(0.35), t = (i + (R.n() - 0.5) * jit) / n * T;
        const m = f.map(h => [h * k * R.j(0.03) * Math.PI * 2 / sr, R.j(0.3)]);
        for (let j = 0; j < len; j++) { const e = Math.exp(-j / (d * 0.3 * sr)); let v = 0; for (let q = 0; q < m.length; q++) v += Math.sin(m[q][0] * j) * m[q][1] / (q + 1); x[j] = (v * e + (R.n() * 2 - 1) * noise * Math.exp(-j / (0.004 * sr))) * g; }
        l.hit(x, t, amp);
    }
    return l;
};

export const ENGINES = {
    // ===== generator diesel: 1500 rpm tetap, 4 silinder, dengung listrik 50 hz =====
    generator: { sec: 4, loop: true, lufs: -20, make(l) {
        l.engine({ rpm: 1500, cyl: 4, amp: 0.8, rough: 0.08, even: 0.12, ms: 2.6, pipe: [[52, 1.2, 4], [104, 0.8, 4], [610, 1.5, 6], [1250, 0.9, 4]], lp: 2300, tick: 1.5, tickF: 3100 });
        l.tone({ f: 100, amp: 0.32, harm: [1, 0.9, 0.5, 0.5, 0.24, 0.3, 0.1, 0.16], am: lfo(l, 1.25, 0.12) }); l.noise({ amp: 0.1, type: 'bp', f: 1700, q: 0.8, color: 'p', am: lfo(l, 25, 0.5) }); l.drive(1.5);
    } },
    // ===== tank: v12 diesel berat, turbo, rantai baja =====
    tankIdle: { sec: 4, loop: true, lufs: -18, make(l) {
        l.engine({ rpm: 620, cyl: 12, amp: 1.4, rough: 0.4, even: 0.5, ms: 6, pipe: [[39, 2.4, 3], [78, 1.8, 3], [156, 1.5, 4], [330, 0.8, 3]], lp: 700, tick: 0.5, tickF: 1500 });
        whine(l, 620, 0.03, { vib: 0.15, vr: 0.5 }); clank(l, 5, { f: [190, 420], amp: 0.25, d: 0.09, jit: 0.9, noise: 0.2 }); l.noise({ amp: 0.22, type: 'bp', f: 190, q: 0.7, color: 'b' }); l.drive(1.8);
    } },
    tankMove: { sec: 4, loop: true, lufs: -14, make(l) {
        l.engine({ rpm: 1650, cyl: 12, amp: 0.8, rough: 0.26, even: 0.2, ms: 3.6, pipe: [[55, 1.6, 3], [165, 1.1, 3], [330, 0.5, 3]], lp: 900 });
        // rantai: sepatu baja memukul roda gigi, dua sisi tidak serempak
        clank(l, 50, { f: [873, 1490, 2620, 3890], amp: 1.1, d: 0.06, noise: 0.9 }); clank(l, 34, { f: [1130, 2070, 3300], amp: 0.7, d: 0.05, jit: 0.3, noise: 0.8 }); clank(l, 25, { f: [176, 388], amp: 0.7, d: 0.1, noise: 0.2 });
        l.noise({ amp: 0.7, type: 'bp', f: 2300, q: 0.7, am: lfo(l, 12.5, 1) }); l.noise({ amp: 0.5, f: 120, color: 'b' }); whine(l, 1180, 0.04, { vib: 0.12, vr: 0.75 }); l.drive(1.8);
    } },
    // motor turet: listrik + roda gigi lingkar
    turret: { sec: 2, loop: true, lufs: -20, make(l) {
        whine(l, 176, 0.5, { harm: [1, 0.7, 0.5, 0.3, 0.2, 0.12] }); whine(l, 704, 0.16, { harm: [1, 0.4, 0.2], am: lfo(l, 22, 0.5) }); clank(l, 44, { f: [1240, 2350], amp: 0.16, d: 0.014, jit: 0.04, noise: 0.6 }); l.noise({ amp: 0.35, type: 'bp', f: 900, q: 1, color: 'p', am: lfo(l, 22, 0.6) }); l.drive(1.5);
    } },
    // gatling lv3: motor berputar dan laras berayun
    gatlingSpin: { sec: 2, loop: true, lufs: -25, make(l) {
        whine(l, 410, 0.4, { harm: [1, 0.5, 0.3, 0.16] }); whine(l, 1640, 0.12, { harm: [1, 0.3] }); clank(l, 72, { f: [1900, 3300], amp: 0.22, d: 0.01, jit: 0.03, noise: 0.7 }); l.noise({ amp: 0.4, type: 'bp', f: 1500, q: 0.8, color: 'p', am: lfo(l, 36, 0.8) });
    } },
    // ===== grd ltv-45: mobil taktis hibrida, v8 diesel halus + motor listrik + ban lumpur =====
    ltv: { sec: 4, loop: true, lufs: -20, make(l) {
        l.engine({ rpm: 2100, cyl: 8, fire: [0, 0.11, 0.26, 0.375, 0.5, 0.63, 0.74, 0.875], amp: 0.8, rough: 0.12, even: 0.18, ms: 2.6, pipe: [[70, 1.7, 3], [140, 1.5, 5], [285, 0.5, 4]], lp: 800 });
        // motor listriknya bernyanyi di atas geraman v8, tapak ban lumpur mendengung
        whine(l, 932, 0.13, { harm: [1, 0.5, 0.36, 0.16] }); whine(l, 1398, 0.05, { harm: [1, 0.3] }); l.tone({ f: 236, amp: 0.24, harm: [1, 0.6, 0.3], am: lfo(l, 7, 0.6) }); l.noise({ amp: 0.4, type: 'bp', f: 520, q: 0.6, color: 'p', am: lfo(l, 3.5, 0.12) }); l.noise({ amp: 0.35, f: 95, color: 'b' }); l.drive(1.4);
    } },
    // pikap raven-k: bensin 6 silinder putaran tinggi, knalpot serak
    pickup: { sec: 3, loop: true, lufs: -20, make(l) {
        l.engine({ rpm: 3400, cyl: 6, amp: 0.9, rough: 0.16, even: 0.22, ms: 1.6, pipe: [[85, 1.1, 4], [170, 1.6, 5], [410, 1, 5], [980, 0.5, 4], [1900, 0.2, 3]], lp: 2600, noisy: 0.6 });
        l.noise({ amp: 0.5, type: 'bp', f: 900, q: 0.5, color: 'p' }); whine(l, 1510, 0.025); l.drive(2.4);
    } },
    // truk barel vulture-b: diesel 6 silinder besar, peluit turbo, muatan bergemerincing
    truck: { sec: 4, loop: true, lufs: -18, make(l) {
        l.engine({ rpm: 1050, cyl: 6, amp: 1.2, rough: 0.2, even: 0.3, ms: 4.6, pipe: [[53, 2, 4], [106, 1.5, 4], [270, 1.2, 4], [540, 1.2, 3], [1100, 0.7, 3]], lp: 1700, tick: 1, tickF: 2500 });
        whine(l, 2140, 0.09, { vib: 0.25, vr: 0.5, harm: [1, 0.2] }); clank(l, 13, { f: [236, 512, 1130, 1870], amp: 0.7, d: 0.16, jit: 0.9, noise: 0.3 }); l.noise({ amp: 0.4, f: 210, color: 'b' }); l.drive(1.8);
    } },
    // chassis 6x6 mahapatih: mesin berat + daya reaktor + enam ban raksasa
    chassis: { sec: 4, loop: true, lufs: -14, make(l) {
        l.engine({ rpm: 1150, cyl: 10, amp: 0.8, rough: 0.24, even: 0.22, ms: 4.6, pipe: [[48, 2, 3], [96, 1.4, 4], [190, 1.1, 4]], lp: 700 });
        // daya reaktor: dengung bertumpuk yang naik-turun, plus gemuruh ban raksasa
        l.tone({ f: 57, amp: 0.6, harm: [1, 0.7, 0.4, 0.6, 0.3, 0.5, 0.2, 0.4], am: lfo(l, 2.5, 0.6) }); whine(l, 870, 0.2, { vib: 0.2, vr: 0.5, harm: [1, 0.6, 0.5, 0.2] }); l.noise({ amp: 0.9, type: 'bp', f: 640, q: 0.6, color: 'p', am: lfo(l, 6, 0.8) }); clank(l, 14, { f: [330, 710, 1530], amp: 0.4, d: 0.12, jit: 0.8, noise: 0.3 }); l.drive(2);
    } },
    // ===== kereta: roda di sambungan rel, motor traksi, badan bergetar =====
    train: { sec: 6, loop: true, lufs: -19, make(l) {
        l.noise({ amp: 0.7, f: 190, color: 'b', am: lfo(l, 0.5, 0.2) }); l.noise({ amp: 0.8, type: 'bp', f: 520, q: 0.6, color: 'p', am: lfo(l, 1.5, 0.18) }); l.noise({ amp: 0.09, type: 'bp', f: 2900, q: 5, am: lfo(l, 1, 0.9) });
        whine(l, 312, 0.09, { harm: [1, 0.5, 0.34, 0.2], vib: 0.05, vr: 0.5 }); whine(l, 78, 0.16, { harm: [1, 0.4] });
        // dua gandar per bogie: duk-duk ... duk-duk
        const sr = l.sr, wheel = g => { const n = Math.ceil(0.22 * sr), x = new Float32Array(n), a = l.rng.j(0.08); for (let i = 0; i < n; i++) { const s = i / sr; x[i] = g * (Math.sin(2 * Math.PI * 88 * a * s) * Math.exp(-s * 26) + 0.5 * Math.sin(2 * Math.PI * 610 * a * s) * Math.exp(-s * 60) + 0.24 * Math.sin(2 * Math.PI * 1530 * a * s) * Math.exp(-s * 90) + (l.rng.n() * 2 - 1) * 0.4 * Math.exp(-s * 300)) * Math.min(1, i / 8); } return x; };
        for (let c = 0; c < 5; c++) for (const [o, g] of [[0, 1], [0.13, 0.85], [0.52, 0.55], [0.65, 0.5]]) l.hit(wheel(g), c * l.T / 5 + o, 2.6);
        l.drive(1.6);
    } },
    // lokomotif perang musuh: diesel dua tak v16 yang menggeram
    loco: { sec: 4, loop: true, lufs: -16, make(l) {
        // diesel dua tak: denyut rapat 3.5 kali per detik di atas geraman, peluit turbo panjang
        l.engine({ rpm: 1700, cyl: 16, amp: 1, rough: 0.2, even: 0.45, ms: 3.8, pipe: [[56, 1.8, 3], [113, 1.8, 4], [226, 1, 4]], lp: 700 }); whine(l, 1420, 0.17, { vib: 0.18, vr: 0.5, harm: [1, 0.5, 0.2] }); whine(l, 473, 0.1, { harm: [1, 0.5] });
        l.noise({ amp: 1, f: 150, color: 'b', am: lfo(l, 3.5, 0.9) }); l.noise({ amp: 0.3, type: 'bp', f: 2600, q: 1.4, am: lfo(l, 3.5, 0.9, 1) }); l.drive(2);
    } },
    // ===== helikopter angkut pembuka: empat bilah lebar, ekor berdengung =====
    heli: { sec: 4, loop: true, lufs: -17, make(l) {
        l.rotor({ bpf: 13, blades: 4, thump: 1.3, chop: 2.4, f: 330, q: 0.6, sharp: 6, width: 0.0034, uneven: 0.18 }); whine(l, 102, 0.12, { harm: [1, 0.8, 0.5, 0.3, 0.15], am: lfo(l, 13, 0.3) }); whine(l, 1860, 0.025, { harm: [1], vib: 0.05, vr: 0.5 }); l.noise({ amp: 0.2, type: 'bp', f: 700, q: 0.5, color: 'p' }); l.drive(1.7);
    } },
    // helikopter tempur stage 8: baling berselubung lima bilah, cepat dan bergerigi
    gunship: { sec: 4, loop: true, lufs: -16, make(l) {
        l.rotor({ bpf: 31, blades: 5, thump: 0.35, chop: 2, f: 1500, q: 0.9, sharp: 3, width: 0.0007, uneven: 0.1 }); l.tone({ f: 248, amp: 0.3, harm: [1, 0.9, 0.9, 0.8, 0.6, 0.5, 0.4, 0.3], am: lfo(l, 31, 0.7) }); whine(l, 2780, 0.14, { harm: [1, 0.25], vib: 0.05, vr: 0.5 }); whine(l, 3490, 0.08, { harm: [1] }); l.noise({ amp: 0.3, f: 170, color: 'b' }); l.drive(1.8);
    } },
    // ===== pesawat angkut stage 9: turbofan besar. diam dan lepas landas =====
    fanIdle: { sec: 4, loop: true, lufs: -21, make(l) { whine(l, 385, 0.34, { harm: [1, 0.5, 0.3, 0.1] }); whine(l, 1912, 0.16, { harm: [1, 0.3] }); whine(l, 1925, 0.1, { harm: [1] }); l.noise({ amp: 0.35, type: 'bp', f: 520, q: 0.5, color: 'p', am: lfo(l, 0.75, 0.14) }); l.noise({ amp: 0.3, type: 'bp', f: 3300, q: 0.8 }); l.noise({ amp: 0.25, f: 140, color: 'b' }); } },
    fanThrust: { sec: 4, loop: true, lufs: -14, make(l) {
        // gergaji kipas: nada bilah pada putaran penuh dengan harmonik pinggir
        l.tone({ f: 142, amp: 0.24, harm: [0.7, 1, 0.9, 0.7, 0.55, 0.5, 0.4, 0.34, 0.28, 0.24, 0.2] }); whine(l, 2280, 0.12); l.noise({ amp: 1.3, f: 900, color: 'p', am: lfo(l, 1.25, 0.12) }); l.noise({ amp: 1, f: 130, color: 'b', am: lfo(l, 2.75, 0.3) }); l.noise({ amp: 0.4, type: 'bp', f: 2600, q: 0.4 });
        // semburan pecah-pecah di ekornya
        const R = l.rng; let g = 0; l.noise({ amp: 0.9, type: 'bp', f: 1500, q: 0.5, am: () => { g = R.n() < 0.0016 ? R.r(0.4, 1.6) : g * 0.992; return g; } }); l.drive(1.7);
    } },
    // jet tempur pemain: turbin kecil, angin deras
    jet: { sec: 4, loop: true, lufs: -23, make(l) { l.noise({ amp: 0.8, type: 'bp', f: 1250, q: 0.45, color: 'p', am: lfo(l, 0.75, 0.16) }); l.noise({ amp: 0.4, f: 175, color: 'b' }); whine(l, 1460, 0.16, { harm: [1, 0.4, 0.2] }); whine(l, 2935, 0.13, { harm: [1] }); whine(l, 4870, 0.05, { harm: [1] }); l.noise({ amp: 0.3, type: 'hp', f: 4200, am: lfo(l, 1.25, 0.3) }); } },
    // pengebom raksasa: empat mesin yang nadanya saling mengganggu
    bomber: { sec: 6, loop: true, lufs: -16, make(l) {
        for (const [f, a] of [[91, 1], [92.4, 0.9], [94.2, 0.9], [89.6, 0.8]]) l.tone({ f, amp: a * 0.17, harm: [1, 0.9, 0.7, 0.5, 0.36, 0.26, 0.2, 0.14] }); whine(l, 744, 0.12, { vib: 0.04, vr: 0.5 }); whine(l, 751, 0.12); l.noise({ amp: 1, f: 210, color: 'b', am: lfo(l, 0.5, 0.25) }); l.noise({ amp: 0.4, type: 'bp', f: 620, q: 0.5, color: 'p' }); l.drive(2);
    } },
    // garuda tiltrotor siluman: jet angkat + desau teredam
    garuda: { sec: 4, loop: true, lufs: -16, make(l) { l.rotor({ bpf: 46, blades: 6, thump: 0.7, chop: 0.5, f: 300, q: 0.5, sharp: 1.6, width: 0.0018, uneven: 0.06 }); l.noise({ amp: 1.2, f: 170, color: 'b', am: lfo(l, 1.25, 0.4) }); l.noise({ amp: 0.35, type: 'bp', f: 2600, q: 0.5, color: 'p' }); l.tone({ f: 138, amp: 0.3, harm: [1, 0.2, 0.5, 0.1, 0.2] }); whine(l, 1108, 0.09, { harm: [1, 0.2] }); whine(l, 1663, 0.06); l.drive(1.5); } },
    // pesawat musuh kecil lewat
    drone: { sec: 3, loop: true, lufs: -24, make(l) { l.tone({ f: 168, amp: 0.3, harm: [0.6, 0.8, 1, 0.9, 0.8, 0.6, 0.6, 0.5, 0.3], am: lfo(l, 42, 0.9) }); whine(l, 1210, 0.12, { vib: 0.3, vr: 0.7 }); l.noise({ amp: 0.25, type: 'bp', f: 2200, q: 0.6, color: 'p' }); l.drive(1.7); } },
    // ===== mesin bangunan =====
    // pompa bahan bakar: motor sentrifugal + cairan di pipa
    pump: { sec: 4, loop: true, lufs: -20, make(l) { whine(l, 148, 0.34, { harm: [1, 0.6, 0.5, 0.2, 0.16] }); whine(l, 888, 0.08); clank(l, 24, { f: [310, 690], amp: 0.24, d: 0.05, jit: 0.05, noise: 0.4 }); l.noise({ amp: 0.6, type: 'bp', f: 480, q: 1.6, color: 'p', am: lfo(l, 6, 0.6) }); l.noise({ amp: 0.2, type: 'bp', f: 1600, q: 2, am: lfo(l, 2.25, 0.8) }); l.drive(1.4); } },
    // mesin pencetak robot: pres, busur las, sabuk
    fabricator: { sec: 4, loop: true, lufs: -21, make(l) {
        l.tone({ f: 66, amp: 0.45, harm: [1, 0.6, 0.5, 0.3, 0.2, 0.14], am: lfo(l, 0.5, 0.25) }); whine(l, 530, 0.12, { vib: 0.4, vr: 0.5 }); clank(l, 4, { f: [118, 262, 580, 1240], amp: 1.5, d: 0.26, jit: 0.02, noise: 0.5 }); clank(l, 32, { f: [1350, 2700], amp: 0.3, d: 0.012, jit: 0.05 });
        const R = l.rng, k = l.hz(0.5); l.noise({ amp: 0.32, type: 'hp', f: 3300, am: t => ((t * k) % 1 > 0.55 && (t * k) % 1 < 0.86 ? (R.n() < 0.05 ? 3.2 : 0.35) : 0.02) }); l.noise({ amp: 0.4, type: 'bp', f: 360, q: 0.7, color: 'p' }); l.drive(1.5);
    } },
    elevator: { sec: 3, loop: true, lufs: -22, make(l) { whine(l, 118, 0.4, { harm: [1, 0.5, 0.35, 0.15] }); whine(l, 472, 0.07, { am: lfo(l, 4, 0.3) }); l.noise({ amp: 0.45, f: 260, color: 'b' }); clank(l, 6, { f: [340, 910], amp: 0.2, d: 0.04, jit: 0.2 }); } },
    // peron derek/robotik: servo hidrolik
    hydraulic: { sec: 2, loop: true, lufs: -21, make(l) { whine(l, 208, 0.34, { harm: [1, 0.7, 0.3, 0.2] }); whine(l, 1248, 0.06); l.noise({ amp: 0.6, type: 'bp', f: 1700, q: 0.8, am: lfo(l, 13, 0.4) }); l.noise({ amp: 0.4, f: 200, color: 'b' }); } },
    // inti warden: medan listrik berdenyut
    warden: { sec: 4, loop: true, lufs: -19, make(l) { l.tone({ f: 49, amp: 0.6, harm: [1, 0.8, 0.5, 0.45, 0.3, 0.25, 0.16], am: lfo(l, 1.5, 0.5) }); whine(l, 392, 0.1, { vib: 0.35, vr: 0.75 }); whine(l, 587, 0.06, { vib: 0.35, vr: 1 }); const R = l.rng; l.noise({ amp: 0.2, type: 'hp', f: 3000, am: () => (R.n() < 0.012 ? 4 : 0.06) }); l.noise({ amp: 0.4, type: 'bp', f: 240, q: 1, color: 'b' }); l.drive(1.7); } },
    // pusaran bilah warden
    whirl: { sec: 2, loop: true, lufs: -13, make(l) { l.rotor({ bpf: 13, blades: 4, thump: 0.6, chop: 2.4, f: 1250, q: 0.8, sharp: 6, width: 0.0026, uneven: 0.2 }); l.noise({ amp: 0.4, type: 'bp', f: 420, q: 0.6, color: 'p' }); whine(l, 730, 0.08, { am: lfo(l, 13, 0.8) }); l.drive(2); } },
    // rangka mahapatih fase akhir: reaktor bergeram rendah
    reactor: { sec: 4, loop: true, lufs: -18, make(l) { l.tone({ f: 41, amp: 0.8, harm: [1, 0.9, 0.7, 0.5, 0.3, 0.3, 0.2], am: lfo(l, 0.75, 0.7) }); l.tone({ f: 123.5, amp: 0.4, harm: [1, 0.2, 0.8, 0.1, 0.5, 0.1, 0.3], am: lfo(l, 1.25, 0.8) }); whine(l, 1035, 0.16, { vib: 0.2, vr: 0.5, harm: [1, 0.1, 0.3] }); whine(l, 1552, 0.08, { vib: 0.2, vr: 0.75, harm: [1] }); l.noise({ amp: 0.5, type: 'bp', f: 420, q: 0.6, color: 'p', am: lfo(l, 5.5, 0.6) }); l.drive(1.6); } },
    // garis listrik bertegangan di lantai
    electric: { sec: 2, loop: true, lufs: -17, make(l) { l.tone({ f: 100, amp: 0.4, harm: [0.4, 1, 0.4, 0.8, 0.3, 0.6, 0.2, 0.5, 0.2, 0.3] }); const R = l.rng; let g = 0; l.noise({ amp: 0.8, type: 'hp', f: 2300, am: () => { g = R.n() < 0.004 ? 1.6 : g * 0.9965; return 0.08 + g; } }); l.drive(1.9); } },
    fire: { sec: 5, loop: true, lufs: -24, make(l) { const R = l.rng; let g = 0; l.noise({ amp: 0.8, f: 260, color: 'b', am: lfo(l, 1.8, 0.5) }); l.noise({ amp: 0.4, type: 'bp', f: 620, q: 0.5, color: 'p', am: lfo(l, 3.2, 0.6) }); l.noise({ amp: 0.9, type: 'bp', f: 2700, q: 0.8, am: () => { g = R.n() < 0.0009 ? R.r(0.5, 2.6) : g * 0.985; return g; } }); } },
    // ===== suasana tempat (pelan sekali, hanya mengisi keheningan) =====
    airInterior: { sec: 6, loop: true, lufs: -36, make(l) { l.noise({ amp: 1, f: 240, color: 'b', am: lfo(l, 0.33, 0.2) }); l.tone({ f: 100, amp: 0.05, harm: [1, 0.5, 0.3, 0.2] }); l.noise({ amp: 0.12, type: 'bp', f: 1900, q: 0.5, color: 'p' }); } },
    airServer: { sec: 5, loop: true, lufs: -33, make(l) { l.noise({ amp: 0.8, type: 'bp', f: 700, q: 0.5, color: 'p' }); whine(l, 236, 0.06); whine(l, 471, 0.04); whine(l, 1190, 0.012); l.noise({ amp: 0.6, f: 150, color: 'b' }); } },
    airCity: { sec: 7, loop: true, lufs: -36, make(l) { l.noise({ amp: 1, f: 330, color: 'b', am: lfo(l, 0.29, 0.5) }); l.noise({ amp: 0.25, type: 'bp', f: 800, q: 0.5, color: 'p', am: lfo(l, 0.43, 0.7, 1) }); l.tone({ f: 72, amp: 0.05, harm: [1, 0.6, 0.4], am: lfo(l, 0.29, 0.9) }); } },
    airWind: { sec: 7, loop: true, lufs: -33, make(l) { l.noise({ amp: 1, type: 'bp', f: 420, q: 0.7, color: 'p', am: lfo(l, 0.29, 0.8) }); l.noise({ amp: 0.4, type: 'bp', f: 1050, q: 1.6, color: 'p', am: lfo(l, 0.43, 1, 2) }); l.noise({ amp: 0.6, f: 160, color: 'b' }); } },
    // malam tropis: jangkrik berlapis dan katak
    airForest: { sec: 7, loop: true, lufs: -34, make(l) {
        const chir = (f, rate, duty, gate, g, ph) => { const r = l.hz(rate) * Math.PI * 2, s = l.hz(gate); l.tone({ f, amp: g, am: t => { const c = (t * s + ph) % 1; return c < duty ? Math.pow(Math.max(0, Math.sin(r * t)), 1.4) * Math.min(1, c * 40) * Math.min(1, (duty - c) * 40) : 0; } }); };
        chir(4180, 31, 0.5, 0.86, 0.1, 0); chir(4630, 27, 0.4, 0.57, 0.08, 0.3); chir(5240, 44, 0.9, 0.29, 0.03, 0.1); chir(3420, 19, 0.3, 1.14, 0.05, 0.6); chir(690, 23, 0.12, 0.57, 0.09, 0.2); chir(540, 19, 0.1, 0.43, 0.08, 0.7); l.noise({ amp: 0.4, type: 'bp', f: 520, q: 0.5, color: 'p', am: lfo(l, 0.29, 0.6) });
    } },
    // hujan malam di aspal: desis rapat + tetes besar dekat telinga
    airRain: { sec: 7, loop: true, lufs: -30, make(l) {
        l.noise({ amp: 0.5, type: 'bp', f: 3600, q: 0.45, am: lfo(l, 0.29, 0.2) }); l.noise({ amp: 0.7, type: 'bp', f: 900, q: 0.5, color: 'p' }); l.noise({ amp: 0.4, f: 170, color: 'b' });
        const R = l.rng, sr = l.sr; for (let i = 0; i < 230; i++) { const n = 420, f = R.r(900, 4200) * 6.283 / sr, x = new Float32Array(n); for (let k = 0; k < n; k++) x[k] = Math.sin(f * k * (1 + k / 1600)) * Math.exp(-k / R.r(30, 60)) * Math.min(1, k / 6); l.hit(x, R.n() * l.T, R.r(0.03, 0.2)); }
    } },
    airPort: { sec: 7, loop: true, lufs: -34, make(l) { l.noise({ amp: 0.8, type: 'bp', f: 460, q: 0.5, color: 'p', am: lfo(l, 0.29, 0.9) }); l.noise({ amp: 0.3, type: 'bp', f: 1500, q: 0.5, color: 'p', am: lfo(l, 0.29, 1, 1.2) }); l.noise({ amp: 0.6, f: 130, color: 'b' }); } },
};
