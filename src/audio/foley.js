// tubuh pemain, barang, pintu, dan layar.
const surf = (o) => ({ sec: 0.34, n: 6, lufs: o.lufs, make(t, R) {
    const k = R.j(0.08);
    t.tone({ amp: o.thud, d: 0.07, f: 150 * k, f1: 62, ft: 0.014 }); o.heel(t, R, 0, 1, k); const at = R.r(0.055, 0.085); o.heel(t, R, at, 0.5, k * 1.15); o.scuff(t, R, at * 0.6);
} });
const click = (t, at, f, a, d) => t.modes([[f, 0.7, d], [f * 1.94, 0.3, d * 0.6]], { at, amp: a, det: 0.02 });
// suara manusia: pita suara lewat tiga forman
const voice = (t, R, { at = 0, f0 = 118, f1 = 84, d = 0.22, a = 0.012, amp = 1, form = [[610, 1, 6], [1130, 0.55, 8], [2350, 0.22, 10]], breath = 0.35 }) => {
    const n = Math.ceil((a + d * 1.2) * t.sr), x = new Float32Array(n); let p = 0;
    for (let i = 0; i < n; i++) { const s = i / t.sr; p += (f1 + (f0 - f1) * Math.exp(-s / (d * 0.45))) * (1 + 0.018 * Math.sin(s * 170) + 0.012 * (R.n() - 0.5)) / t.sr; const u = p % 1; x[i] = ((u < 0.6 ? Math.sin(Math.PI * u / 0.6) ** 2 * (u / 0.6) : 0) - 0.2) + (R.n() * 2 - 1) * breath; x[i] *= s < a ? s / a : Math.exp(-(s - a) * 5.2 / d); }
    const V = t.constructor, tmp = new V(n / t.sr, t.sr, 1);
    for (const [f, g, q] of form) { tmp.d = x.slice(); tmp.eq('bp', f, q); t.add(tmp.d, at, g * amp); }
    return t;
};

export const FOLEY = {
    // ===== langkah kaki per permukaan =====
    stepConcrete: surf({ lufs: -27, thud: 0.42, heel(t, R, at, g, k) { t.noise({ at, amp: g * 0.8, a: 0.0006, d: 0.018, type: 'bp', f: 1500 * k, q: 0.9 }); t.modes([[210 * k, 0.6, 0.04], [820 * k, 0.4, 0.022]], { at, amp: g * 0.8 }); }, scuff(t, R, at) { t.noise({ at, amp: 0.16, a: 0.02, d: 0.07, type: 'bp', f: 3400, q: 0.7 }); t.grains({ at, dur: 0.1, count: 7, f: [2600, 7000], d: [0.002, 0.006], amp: 0.22, tonal: 0 }); } }),
    stepAsphalt: surf({ lufs: -28, thud: 0.4, heel(t, R, at, g, k) { t.noise({ at, amp: g * 0.7, a: 0.001, d: 0.024, type: 'bp', f: 1050 * k, q: 0.7 }); t.modes([[180 * k, 0.6, 0.035]], { at, amp: g * 0.8 }); }, scuff(t, R, at) { t.noise({ at, amp: 0.2, a: 0.015, d: 0.08, type: 'bp', f: 2600, q: 0.6 }); t.grains({ at, dur: 0.14, count: 14, f: [1800, 6200], d: [0.002, 0.007], amp: 0.3, tonal: 0 }); } }),
    stepGrass: surf({ lufs: -30, thud: 0.4, heel(t, R, at, g, k) { t.noise({ at, amp: g * 0.5, a: 0.006, d: 0.06, type: 'bp', f: 2300 * k, q: 0.6, am: () => (R.n() < 0.2 ? 2.2 : 0.5) }); }, scuff(t, R, at) { t.noise({ at, amp: 0.34, a: 0.03, d: 0.13, type: 'hp', f: 2900, am: () => (R.n() < 0.12 ? 2.6 : 0.4) }); } }),
    stepDirt: surf({ lufs: -29, thud: 0.6, heel(t, R, at, g, k) { t.noise({ at, amp: g * 0.7, a: 0.003, d: 0.04, type: 'bp', f: 620 * k, q: 0.6 }); }, scuff(t, R, at) { t.grains({ at, dur: 0.16, count: 20, f: [700, 3600], d: [0.003, 0.012], amp: 0.34, tonal: 0 }); t.noise({ at, amp: 0.2, a: 0.03, d: 0.1, type: 'hp', f: 3200, am: () => (R.n() < 0.1 ? 2.6 : 0.3) }); } }),
    stepMetal: surf({ lufs: -26, thud: 0.4, heel(t, R, at, g, k) { t.noise({ at, amp: g * 0.5, a: 0.0004, d: 0.01, type: 'hp', f: 2200 }); t.modes([[168 * k, 0.8, 0.2], [387 * k, 0.55, 0.17], [742 * k, 0.4, 0.13], [1310 * k, 0.24, 0.09], [2280 * k, 0.12, 0.05]], { at, amp: g * 0.7, det: 0.04 }); }, scuff(t, R, at) { t.noise({ at, amp: 0.1, a: 0.02, d: 0.05, type: 'bp', f: 3800, q: 1.4 }); } }),
    // berguling: kain, perlengkapan, lalu bahu menyentuh lantai
    roll: { sec: 0.7, n: 3, lufs: -21, make(t, R) {
        t.noise({ amp: 0.8, a: 0.05, d: 0.26, type: 'bp', f: 780, f1: 1500, ft: 0.15, q: 0.7, color: 'p', am: x => 0.7 + 0.3 * Math.sin(x * 47) }); t.tone({ at: 0.13, amp: 1, d: 0.13, f: 120, f1: 52 }); t.noise({ at: 0.13, amp: 0.5, d: 0.06, f: 900 });
        t.noise({ at: 0.18, amp: 0.4, a: 0.04, d: 0.2, type: 'bp', f: 1900, q: 0.6 }); t.grains({ at: 0.1, dur: 0.4, count: 10, f: [1300, 4200], amp: 0.2, tonal: 0.7 }); t.tone({ at: 0.36, amp: 0.7, d: 0.08, f: 140, f1: 65 });
    } },
    land: { sec: 0.4, n: 3, lufs: -22, make(t, R) { t.tone({ amp: 0.7, d: 0.13, f: 135 * R.j(0.05), f1: 50, ft: 0.02 }); t.noise({ amp: 1.1, d: 0.06, f: 1900, f1: 400 }); t.noise({ at: 0.03, amp: 0.25, a: 0.02, d: 0.12, type: 'bp', f: 2600, q: 0.6 }); t.grains({ at: 0.02, dur: 0.2, count: 8, f: [1500, 4600], amp: 0.2, tonal: 0.5 }); } },
    // ===== pemain terluka =====
    hurt: { sec: 0.6, n: 6, lufs: -15, make(t, R) {
        t.tone({ amp: 0.6, d: 0.12, f: 150, f1: 55, ft: 0.02 }); t.noise({ amp: 0.9, d: 0.05, f: 3200, f1: 600, ft: 0.014 }); const o = R.r(0.9, 1.1), open = R.n() < 0.5;
        voice(t, R, { at: 0.035, f0: R.r(128, 158), f1: R.r(84, 98), d: R.r(0.16, 0.28), amp: 5, form: open ? [[690 * o, 1, 5], [1190 * o, 0.6, 7], [2450, 0.25, 9]] : [[520 * o, 1, 5], [980 * o, 0.5, 7], [2280, 0.2, 9]] }); t.drive(1.6);
    } },
    // zirah menahan: pelat berdentang, tanpa erangan
    armorHit: { sec: 0.55, n: 5, lufs: -16, make(t, R) {
        const k = R.j(0.08); t.noise({ amp: 0.9, a: 0.0002, d: 0.018, f: 6400 }); t.tone({ amp: 1.1, d: 0.1, f: 190, f1: 68, ft: 0.015 });
        t.modes([[470 * k, 0.7, 0.18], [1120 * k, 0.5, 0.2], [1930 * k, 0.4, 0.15], [3240 * k, 0.25, 0.1]], { amp: 0.7 }); t.noise({ at: 0.02, amp: 0.2, a: 0.01, d: 0.09, type: 'bp', f: 1500, q: 0.6 }); t.drive(1.7);
    } },
    armorBreak: { sec: 1.2, n: 2, lufs: -13, make(t, R) {
        t.noise({ amp: 1.1, a: 0.0001, d: 0.05, f: 8200, f1: 1500 }); t.tone({ amp: 1.2, d: 0.2, f: 170, f1: 50 }); for (const at of [0, 0.03, 0.075]) t.modes([[R.r(380, 620), 0.8, 0.3], [R.r(1000, 1600), 0.6, 0.26], [R.r(2300, 3600), 0.4, 0.2]], { at, amp: 0.8 });
        t.grains({ at: 0.05, dur: 0.95, count: 42, f: [900, 5200], d: [0.015, 0.06], amp: 0.5, tonal: 0.95 }); t.drive(2);
    } },
    // hentakan saat waktu melambat di awal kematian
    deathHit: { sec: 1.8, n: 1, lufs: -13, make(t) { t.tone({ amp: 1.1, d: 0.9, f: 130, f1: 38, ft: 0.16, wave: 'tri' }); t.noise({ amp: 1.2, d: 0.3, f: 1500, f1: 160, ft: 0.08 }); t.noise({ at: 0.02, amp: 1.1, a: 0.02, d: 1.5, type: 'bp', f: 1400, f1: 180, ft: 0.4, q: 1.5 }); t.tone({ at: 0.45, amp: 0.7, d: 0.5, f: 62, f1: 32 }); t.drive(1.8); } },
    deathVoice: { sec: 0.9, n: 2, lufs: -17, make(t, R) { voice(t, R, { f0: 142, f1: 70, d: 0.62, a: 0.03, amp: 2, form: [[640, 1, 5], [1080, 0.55, 7], [2350, 0.2, 9]], breath: 0.5 }); t.noise({ at: 0.45, amp: 0.12, a: 0.1, d: 0.3, type: 'bp', f: 1100, q: 0.8 }); } },
    // badan jatuh lengkap dengan senjata dan rompi
    bodyFall: { sec: 1.1, n: 2, lufs: -14, make(t, R) {
        for (const [at, g] of [[0, 1], [0.13, 0.6], [0.26, 0.35]]) { t.tone({ at, amp: g * 1.2, d: 0.17, f: 112, f1: 42 }); t.noise({ at, amp: g * 0.7, d: 0.08, f: 1100, f1: 260 }); }
        t.modes([[380, 0.6, 0.12], [910, 0.5, 0.1], [2050, 0.3, 0.07]], { at: 0.19, amp: 0.7 }); t.modes([[430, 0.5, 0.1], [1190, 0.4, 0.08]], { at: 0.34, amp: 0.45 }); t.noise({ at: 0.05, amp: 0.25, a: 0.05, d: 0.4, type: 'bp', f: 1700, q: 0.6, color: 'p' }); t.grains({ at: 0.15, dur: 0.7, count: 14, f: [1500, 5200], amp: 0.2, tonal: 0.7 });
    } },
    heal: { sec: 1.25, n: 1, lufs: -19, make(t) {
        t.noise({ amp: 0.5, a: 0.01, d: 0.12, type: 'bp', f: 2600, q: 1, am: x => (Math.sin(x * 560) > 0 ? 1 : 0.3) }); click(t, 0.16, 1700, 0.7, 0.03); t.noise({ at: 0.2, amp: 0.6, a: 0.01, h: 0.1, d: 0.3, type: 'hp', f: 4200 }); click(t, 0.46, 1200, 0.5, 0.03);
        for (const [i, f] of [523.25, 659.25, 783.99].entries()) t.tone({ at: 0.36 + i * 0.09, amp: 0.3, a: 0.03, d: 0.6, f, fm: 2, fmi: 0.12 }); t.noise({ at: 0.5, amp: 0.13, a: 0.12, d: 0.4, type: 'bp', f: 900, q: 0.8 });
    } },
    // ===== layar akhir =====
    heart: { sec: 0.6, n: 1, lufs: -16, make(t) { for (const [at, g, f] of [[0, 1, 78], [0.21, 0.72, 92]]) { t.tone({ at, amp: 1.2 * g, a: 0.006, d: 0.15, f, f1: f * 0.6, ft: 0.05, wave: 'tri' }); t.tone({ at, amp: 0.4 * g, a: 0.005, d: 0.08, f: f * 2.4, f1: f * 1.3, ft: 0.03 }); t.noise({ at, amp: 0.5 * g, a: 0.003, d: 0.05, f: 320 }); } } },
    flatline: { sec: 2.1, n: 1, lufs: -27, make(t) { t.tone({ amp: 0.6, a: 0.015, h: 1.1, d: 0.7, f: 932 }); t.tone({ amp: 0.14, a: 0.015, h: 1.1, d: 0.6, f: 1864 }); t.noise({ amp: 0.03, a: 0.02, h: 1, d: 0.6, type: 'bp', f: 3200, q: 0.8 }); t.eq('lp', 2600); } },
    // papan baja jatuh lalu tertahan rantainya
    signDrop: { sec: 1.7, n: 2, lufs: -14, make(t, R) {
        t.grains({ dur: 0.16, count: 16, f: [1300, 3800], d: [0.01, 0.03], amp: 0.35, tonal: 1 }); const at = 0.05; t.tone({ at, amp: 1.1, d: 0.2, f: 128, f1: 48 }); t.noise({ at, amp: 0.8, a: 0.0004, d: 0.05, f: 4200, f1: 700 });
        t.modes([[97, 0.8, 0.55], [186 * R.j(0.03), 0.9, 0.6], [291, 0.7, 0.5], [463 * R.j(0.03), 0.6, 0.42], [748, 0.4, 0.32], [1220, 0.3, 0.22], [2060, 0.18, 0.13]], { at, amp: 0.9 });
        t.modes([[205, 0.6, 0.3], [512, 0.5, 0.24], [930, 0.3, 0.16]], { at: at + 0.24, amp: 0.45 }); t.grains({ at: 0.12, dur: 1.1, count: 34, f: [1500, 4600], d: [0.012, 0.045], amp: 0.3, tonal: 1 }); t.drive(1.4);
    } },
    // sakelar besar, lampu tersendat, lalu menyala penuh
    signOn: { sec: 2.2, n: 1, lufs: -18, make(t, R) {
        click(t, 0, 620, 1.1, 0.06); t.tone({ amp: 0.8, d: 0.08, f: 150, f1: 70 }); for (const [at, d] of [[0.05, 0.05], [0.17, 0.04], [0.3, 0.08]]) { t.noise({ at, amp: 0.7, a: 0.002, d, type: 'bp', f: 2700, q: 1.2, am: x => (Math.sin(x * 628) > 0 ? 1 : 0.15) }); click(t, at, 1900 * R.j(0.1), 0.5, 0.02); }
        t.tone({ at: 0.42, amp: 0.3, a: 0.08, h: 0.5, d: 0.9, f: 100, wave: 'saw' }); for (const [i, f] of [196, 293.66, 392, 587.33].entries()) t.tone({ at: 0.42 + i * 0.05, amp: 0.26, a: 0.12, h: 0.3, d: 1, f, fm: 2, fmi: 0.2 }); t.noise({ at: 0.42, amp: 0.12, a: 0.2, d: 0.9, type: 'bp', f: 1500, q: 0.6 });
    } },
    // lampu sekarat: arus tersendat dan tak pernah menyala penuh
    signDead: { sec: 1.9, n: 1, lufs: -20, make(t, R) { let at = 0; while (at < 1.35) { const d = R.r(0.02, 0.11); t.noise({ at, amp: R.r(0.4, 1), a: 0.002, d, type: 'bp', f: R.r(1700, 3300), q: 1.3, am: x => (Math.sin(x * 628) > 0 ? 1 : 0.1) }); t.tone({ at, amp: 0.45, a: 0.004, d: d * 1.2, f: 100, wave: 'saw' }); at += d + R.r(0.03, 0.2); } t.tone({ at: 1.3, amp: 0.5, a: 0.02, d: 0.5, f: 104, f1: 38, ft: 0.2, wave: 'saw' }); t.eq('lp', 5200); } },
    lampOn: { sec: 0.7, n: 1, lufs: -20, make(t) { click(t, 0, 1500, 0.9, 0.03); t.tone({ at: 0.02, amp: 0.5, a: 0.01, d: 0.45, f: 587.33, fm: 2, fmi: 0.25 }); t.tone({ at: 0.09, amp: 0.5, a: 0.01, d: 0.5, f: 880, fm: 2, fmi: 0.25 }); } },
    tally: { sec: 0.09, n: 2, lufs: -27, make(t, R) { click(t, 0, 1250 * R.j(0.05), 1, 0.012); t.noise({ amp: 0.35, a: 0.0003, d: 0.01, type: 'bp', f: 3400, q: 1 }); } },
    // ===== barang =====
    ammo: { sec: 0.4, n: 3, lufs: -20, make(t, R) { t.modes([[540 * R.j(0.05), 0.7, 0.05], [1270, 0.6, 0.045], [2460, 0.4, 0.03]], { amp: 0.8 }); t.noise({ amp: 0.4, d: 0.02, type: 'bp', f: 2300, q: 0.8 }); t.grains({ at: 0.02, dur: 0.16, count: 9, f: [2600, 5400], d: [0.01, 0.03], amp: 0.35, tonal: 1 }); click(t, 0.15, 1900, 0.9, 0.03); click(t, 0.165, 2900, 0.5, 0.02); } },
    // keping uang digital: dua nada naik, bernada acak per keping supaya tak monoton
    coin: { sec: 0.42, n: 6, lufs: -24, make(t, R) { const f = [1318.5, 1396.9, 1480, 1568, 1661.2, 1760][Math.floor(R.n() * 6)]; click(t, 0, 3100, 0.3, 0.02); t.modes([[f, 0.7, 0.16], [f * 2.76, 0.2, 0.08]], { at: 0.004, amp: 0.7 }); t.modes([[f * 1.5, 0.8, 0.26], [f * 4.1, 0.16, 0.09]], { at: 0.062, amp: 0.7 }); } },
    medkit: { sec: 0.5, n: 1, lufs: -20, make(t) { t.noise({ amp: 0.6, a: 0.01, d: 0.09, type: 'bp', f: 1300, q: 0.7, color: 'p' }); click(t, 0.05, 1050, 0.7, 0.04); t.tone({ at: 0.11, amp: 0.4, a: 0.008, d: 0.16, f: 880 }); t.tone({ at: 0.2, amp: 0.4, a: 0.008, d: 0.22, f: 1174.7 }); } },
    bombPickup: { sec: 0.6, n: 1, lufs: -19, make(t) { t.modes([[260, 0.8, 0.16], [590, 0.6, 0.13], [1340, 0.3, 0.08]], { amp: 0.8 }); click(t, 0.13, 1500, 0.8, 0.04); for (const [i, f] of [587.3, 880].entries()) t.tone({ at: 0.18 + i * 0.09, amp: 0.4, a: 0.006, d: 0.24, f, wave: 'tri' }); } },
    // ===== pintu geser: segel lepas, motor, daun berhenti di kusen =====
    doorOpen: { sec: 0.95, n: 3, lufs: -20, make(t, R) {
        const k = R.j(0.05); click(t, 0, 620, 0.8, 0.05); t.noise({ at: 0.01, amp: 0.8, a: 0.008, d: 0.24, type: 'bp', f: 4300, f1: 2100, ft: 0.1, q: 0.6 });
        t.tone({ at: 0.05, amp: 0.4, a: 0.06, h: 0.3, d: 0.16, f: x => (92 + 68 * Math.min(1, x / 0.2)) * k, wave: 'saw' }); t.noise({ at: 0.05, amp: 0.6, a: 0.06, h: 0.3, d: 0.14, type: 'bp', f: 520, q: 0.8, color: 'p', am: x => 0.8 + 0.2 * Math.sin(x * 190) }); t.eq('lp', 7000);
        t.tone({ at: 0.46, amp: 0.8, d: 0.1, f: 125, f1: 58 }); t.modes([[240 * k, 0.6, 0.1], [566, 0.4, 0.08], [1190, 0.2, 0.05]], { at: 0.46, amp: 0.7 });
    } },
    doorClose: { sec: 0.7, n: 3, lufs: -19, make(t, R) {
        const k = R.j(0.05); t.tone({ amp: 1.2, d: 0.16, f: 122, f1: 46 }); t.noise({ amp: 0.7, d: 0.04, f: 2700, f1: 500 }); t.modes([[205 * k, 0.8, 0.17], [478 * k, 0.55, 0.13], [1040, 0.3, 0.08]], { amp: 0.9 });
        click(t, 0.09, 1250, 0.6, 0.035); t.noise({ at: 0.11, amp: 0.4, a: 0.01, d: 0.3, type: 'bp', f: 3600, f1: 5200, ft: 0.1, q: 0.7 });
    } },
    // ===== antarmuka =====
    uiHover: { sec: 0.06, n: 1, lufs: -36, make(t) { click(t, 0, 2300, 0.6, 0.018); } },
    uiClick: { sec: 0.16, n: 1, lufs: -27, make(t) { click(t, 0, 1150, 0.8, 0.03); click(t, 0.022, 1900, 0.6, 0.03); t.tone({ amp: 0.4, d: 0.03, f: 210, f1: 120 }); } },
    uiBack: { sec: 0.18, n: 1, lufs: -28, make(t) { click(t, 0, 1500, 0.7, 0.03); click(t, 0.035, 900, 0.7, 0.04); } },
    // ubin/chip/kabel di layar puzzle
    tile: { sec: 0.16, n: 4, lufs: -26, make(t, R) { click(t, 0, 1700 * R.j(0.06), 0.8, 0.03); t.noise({ amp: 0.3, d: 0.012, type: 'bp', f: 3600, q: 1 }); t.tone({ at: 0.02, amp: 0.14, a: 0.003, d: 0.07, f: 620 }); } },
    link: { sec: 0.4, n: 2, lufs: -23, make(t) { click(t, 0, 980, 0.8, 0.05); t.noise({ at: 0.012, amp: 0.4, d: 0.05, type: 'hp', f: 4600 }); t.tone({ at: 0.04, amp: 0.4, a: 0.005, d: 0.2, f: 740 }); t.tone({ at: 0.1, amp: 0.4, a: 0.005, d: 0.22, f: 988 }); } },
    reject: { sec: 0.36, n: 1, lufs: -22, make(t) { t.tone({ amp: 0.6, a: 0.004, h: 0.06, d: 0.05, f: 196, wave: 'sqr' }); t.tone({ at: 0.13, amp: 0.6, a: 0.004, h: 0.08, d: 0.07, f: 147, wave: 'sqr' }); t.eq('lp', 1800); } },
    success: { sec: 1.15, n: 1, lufs: -19, make(t) { for (const [i, f] of [523.25, 659.25, 783.99, 1046.5].entries()) { t.tone({ at: i * 0.075, amp: 0.4, a: 0.006, d: 0.6, f, fm: 2, fmi: 0.25, fmd: 0.12 }); click(t, i * 0.075, 2600, 0.1, 0.02); } t.noise({ at: 0.22, amp: 0.05, a: 0.1, d: 0.5, type: 'hp', f: 5200 }); } },
    alarm: { sec: 1.5, n: 1, lufs: -15, make(t) { for (let i = 0; i < 3; i++) t.tone({ at: i * 0.46, amp: 0.8, a: 0.012, h: 0.3, d: 0.08, f: x => 520 + 330 * Math.min(1, x / 0.3), wave: 'saw', fm: 0.5, fmi: 0.2 }); t.eq('bp', 1100, 0.6); t.drive(2.2); t.echo([[88, 0.16, 1500], [190, 0.09, 900]]); } },
    purchase: { sec: 0.7, n: 1, lufs: -19, make(t) { t.modes([[430, 0.7, 0.07], [1020, 0.5, 0.05]], { amp: 0.8 }); t.noise({ amp: 0.3, d: 0.03, type: 'bp', f: 2600, q: 1 }); click(t, 0.07, 1750, 0.8, 0.03); for (const [i, f] of [1046.5, 1568].entries()) t.modes([[f, 0.6, 0.34], [f * 2.01, 0.2, 0.2], [f * 3.02, 0.1, 0.12]], { at: 0.12 + i * 0.085, amp: 0.55 }); } },
    // radio: tombol bicara ditekan / dilepas
    radioOn: { sec: 0.26, n: 2, lufs: -27, make(t, R) { click(t, 0, 1500, 0.7, 0.02); t.noise({ at: 0.015, amp: 0.7, a: 0.003, h: 0.04, d: 0.08, type: 'bp', f: 2100, q: 0.9, am: () => (R.n() < 0.3 ? 1.6 : 0.6) }); t.tone({ at: 0.03, amp: 0.25, a: 0.004, h: 0.04, d: 0.03, f: 1240 }); t.eq('bp', 1900, 0.6); } },
    // ===== mesin sekali putar =====
    genStart: { sec: 2.7, n: 1, lufs: -14, make(t, R) {
        // motor starter memutar poros, lalu pembakaran menyambar dan putaran naik
        for (let i = 0; i < 6; i++) { const at = 0.05 + i * 0.17; t.tone({ at, amp: 0.7, a: 0.02, d: 0.16, f: 96, f1: 150, ft: 0.06, wave: 'saw' }); t.noise({ at, amp: 0.5, a: 0.03, d: 0.13, type: 'bp', f: 640, q: 0.9 }); }
        let at = 1.02, gap = 0.12; while (at < 2.5) { const g = Math.min(1, (at - 0.95) * 1.6) * (at > 2 ? (2.5 - at) * 2 : 1); t.noise({ at, amp: g, d: 0.05, f: 1300, f1: 240, ft: 0.012 }); t.tone({ at, amp: g * 1.2, d: 0.08, f: 120, f1: 58, ft: 0.015 }); gap = Math.max(0.0133, gap * 0.86); at += gap * R.j(0.06); }
        t.eq('lp', 4200); t.drive(2.2); t.fade(0.3);
    } },
    turbineStart: { sec: 2.8, n: 1, lufs: -16, make(t) {
        const u = x => Math.pow(Math.min(1, x / 2.2), 1.6); t.modes([[380, 0.7, 0.12], [900, 0.4, 0.08]], { amp: 0.8 }); t.tone({ amp: 0.35, a: 0.3, h: 2, d: 0.4, f: x => 140 + 1650 * u(x) }); t.tone({ amp: 0.16, a: 0.5, h: 1.8, d: 0.4, f: x => 213 + 2510 * u(x) });
        t.noise({ amp: 0.7, a: 1, h: 1.2, d: 0.5, type: 'bp', f: x => 260 + 1400 * u(x), q: 0.7, color: 'p' }); t.noise({ at: 0.9, amp: 0.8, a: 0.05, d: 0.5, f: 520, color: 'b' }); t.fade(0.3);
    } },
    // katup rem angin truk / tekanan hidrolik lepas
    airBrake: { sec: 0.8, n: 2, lufs: -21, make(t, R) { click(t, 0, 700, 0.6, 0.05); t.noise({ amp: 1, a: 0.006, h: 0.05, d: 0.5, type: 'bp', f: 3900 * R.j(0.08), f1: 2100, ft: 0.25, q: 0.5 }); } },
    // logam bergeser berat: ramp, pagar turun, rantai
    ramp: { sec: 1.6, n: 2, lufs: -16, make(t, R) { t.noise({ amp: 0.7, a: 0.08, h: 0.7, d: 0.3, type: 'bp', f: 420, q: 0.8, color: 'p', am: x => 0.6 + 0.4 * Math.sin(x * 2 * Math.PI * 23) }); t.tone({ amp: 0.4, a: 0.1, h: 0.7, d: 0.2, f: x => 74 + 20 * x, wave: 'saw' }); t.eq('lp', 3000); t.grains({ dur: 0.9, count: 26, f: [500, 2200], amp: 0.3, tonal: 0.9, skew: 1, fall: 0 }); t.tone({ at: 1, amp: 1.4, d: 0.24, f: 98, f1: 36 }); t.modes([[133, 0.9, 0.5], [287, 0.6, 0.42], [640, 0.35, 0.28], [1310, 0.2, 0.16]], { at: 1, amp: 0.8 }); t.noise({ at: 1, amp: 0.6, d: 0.06, f: 2400 }); t.drive(1.7); } },
    horn: { sec: 1.9, n: 1, lufs: -13, make(t) { for (const [f, g] of [[277.2, 1], [329.6, 0.9], [415.3, 0.8]]) t.tone({ amp: g * 0.4, a: 0.06, h: 1.2, d: 0.35, f, wave: 'saw', vib: 0.003, vr: 5 }); t.noise({ amp: 0.12, a: 0.05, h: 1.2, d: 0.3, type: 'bp', f: 1200, q: 0.6 }); t.eq('lp', 2300); t.drive(2); t.echo([[210, 0.2, 900], [430, 0.12, 600]]); } },
};
