// ledakan dan benturan besar. pembeda tiap jenis: ukuran sub, warna bola api,
// dan apa yang berjatuhan sesudahnya.
const boom = (t, R, { ms = 2, f0 = 90, f1 = 30, sub = 1.6, subD = 0.6, hot = 6500, cool = 160, ft = 0.12, body = 0.9, tail = 1.4, tailAmp = 0.6, bright = 0.6, k = 3, mid = 2.6 }) => {
    t.noise({ amp: bright, a: 0.0001, d: 0.03, type: 'hp', f: 1800 }); t.blast(0, ms, 1.8);
    t.noise({ amp: 1.4, h: 0.015, d: body, f: hot, f1: cool, ft, q: 0.55 });
    t.tone({ amp: sub, d: subD, f: f0 * R.j(0.05), f1, ft: 0.09 }); t.tone({ at: 0.012, amp: sub * 0.5, d: subD * 0.7, f: f0 * 1.9, f1: f1 * 1.7, ft: 0.06 });
    // gemuruh bergulung: derau rendah yang naik turun tak teratur
    const a = R.r(5, 8), b = R.r(11, 17);
    t.noise({ at: 0.04, amp: tailAmp, a: 0.05, d: tail, f: 700, f1: 85, ft: tail * 0.25, color: 'b', am: x => 0.7 + 0.3 * Math.sin(x * a * 6.28) * Math.sin(x * b * 6.28 + 1) });
    t.drive(k);
    // badan dan ekor di pita tengah, ditambahkan sesudah saturasi
    t.noise({ at: 0.006, amp: mid, a: 0.006, d: tail * 0.95, type: 'bp', f: 460, f1: 190, ft: tail * 0.2, q: 0.45, am: x => 0.75 + 0.25 * Math.sin(x * a * 5 + 2) });
    t.noise({ at: 0.003, amp: mid * 0.6, a: 0.002, d: body * 0.75, type: 'bp', f: 1700, f1: 620, ft: body * 0.3, q: 0.45 });
};
const metalFall = (t, R, at, amp, list) => { for (const [dt, f, g] of list) t.modes([[f, 0.7, 0.5], [f * 1.62, 0.5, 0.42], [f * 2.41, 0.36, 0.34], [f * 3.83, 0.2, 0.22]], { at: at + dt * R.j(0.15), amp: amp * g, det: 0.05 }); };

export const BLASTS = {
    grenade: { sec: 2.1, n: 4, lufs: -10, make(t, R) {
        boom(t, R, { ms: 1.6, f0: 105, f1: 36, sub: 1.5, subD: 0.45, ft: 0.08, body: 0.55, tail: 1.2, bright: 0.9, k: 3.2 });
        t.grains({ at: 0.09, dur: 1.5, count: 60, f: [900, 5200], d: [0.006, 0.03], amp: 0.13, tonal: 0.35 }); t.echo([[74, 0.12, 900], [170, 0.07, 500]]);
    } },
    // roket: lebih panas dan lebih berdesis
    rocketBlast: { sec: 2.4, n: 3, lufs: -9, make(t, R) {
        boom(t, R, { ms: 2.1, f0: 92, f1: 31, sub: 1.8, subD: 0.6, hot: 8200, cool: 210, ft: 0.13, body: 0.8, tail: 1.6, bright: 1.1, k: 3.6 });
        t.noise({ at: 0.03, amp: 0.13, a: 0.03, d: 0.9, type: 'bp', f: 3400, f1: 1200, ft: 0.4, q: 0.7 });
        t.grains({ at: 0.08, dur: 1.7, count: 70, f: [700, 4600], d: [0.008, 0.04], amp: 0.13, tonal: 0.5 }); t.echo([[92, 0.13, 800], [205, 0.08, 460]]);
    } },
    // barel bahan bakar: "whoomp" bola api lalu tong besi terpental
    barrel: { sec: 2.6, n: 3, lufs: -9.5, make(t, R) {
        boom(t, R, { ms: 2.8, f0: 84, f1: 29, sub: 1.8, subD: 0.7, hot: 3600, cool: 190, ft: 0.2, body: 1, tail: 1.8, tailAmp: 0.8, bright: 0.5, k: 2.8 });
        t.noise({ at: 0.05, amp: 0.34, a: 0.12, d: 1.3, type: 'bp', f: 520, f1: 210, ft: 0.5, q: 0.6, color: 'p', am: x => 0.7 + 0.3 * Math.sin(x * 58 + Math.sin(x * 23) * 2) });
        metalFall(t, R, 0, 0.16, [[0.01, 236, 1.4], [0.42, 244, 0.8], [0.7, 251, 0.55], [0.86, 247, 0.35], [0.95, 249, 0.22]]);
        t.grains({ at: 0.1, dur: 1.6, count: 36, f: [600, 3200], amp: 0.1, tonal: 0.7 }); t.echo([[88, 0.11, 700]]);
    } },
    // peluru meriam/mortir menghantam tanah: tanah dan aspal beterbangan
    shell: { sec: 2.6, n: 4, lufs: -8.5, make(t, R) {
        boom(t, R, { ms: 2.6, f0: 82, f1: 27, sub: 2, subD: 0.7, hot: 5200, cool: 130, ft: 0.1, body: 0.75, tail: 1.9, tailAmp: 0.75, bright: 0.8, k: 3.6 });
        t.noise({ at: 0.18, amp: 0.1, a: 0.15, d: 1.4, type: 'bp', f: 1900, q: 0.5, am: () => (R.n() < 0.08 ? 3.2 : 0.4) });
        t.grains({ at: 0.22, dur: 1.9, count: 90, f: [220, 1800], d: [0.008, 0.035], amp: 0.17, tonal: 0.1, skew: 1.3 }); t.echo([[105, 0.13, 640], [240, 0.08, 380]]);
    } },
    // kendaraan hancur: ledakan, kaca, lalu bodi jatuh
    vehicle: { sec: 3.0, n: 3, lufs: -8, make(t, R) {
        boom(t, R, { ms: 3, f0: 78, f1: 26, sub: 2, subD: 0.85, hot: 6000, cool: 150, ft: 0.16, body: 1, tail: 2.2, tailAmp: 0.8, bright: 0.8, k: 3.4 });
        t.grains({ at: 0.05, dur: 1, count: 70, f: [3200, 9000], d: [0.01, 0.05], amp: 0.12, tonal: 0.9 });
        metalFall(t, R, 0.02, 0.15, [[0, 163, 1.4], [0.5, 142, 1.2], [0.66, 318, 0.8], [0.93, 204, 0.8], [1.2, 402, 0.45], [1.42, 288, 0.35]]);
        t.noise({ at: 0.52, amp: 0.3, d: 0.18, f: 900, f1: 200 }); t.grains({ at: 0.5, dur: 1.8, count: 50, f: [400, 2800], amp: 0.12, tonal: 0.75 }); t.echo([[120, 0.12, 620], [280, 0.07, 360]]);
    } },
    // boss tumbang: dua lapis ledakan dan gemuruh panjang
    mega: { sec: 4.4, n: 2, lufs: -7, make(t, R) {
        boom(t, R, { ms: 4.5, f0: 66, f1: 22, sub: 2.4, subD: 1.5, hot: 7200, cool: 105, ft: 0.22, body: 1.5, tail: 3.6, tailAmp: 1, bright: 1, k: 3.8 });
        t.noise({ at: 0.34, amp: 0.8, a: 0.004, d: 0.7, f: 3600, f1: 160, ft: 0.12 }); t.tone({ at: 0.34, amp: 0.9, d: 0.8, f: 74, f1: 27 });
        metalFall(t, R, 0.1, 0.14, [[0, 88, 1.6], [0.7, 121, 1.2], [1.1, 97, 1.1], [1.6, 214, 0.7], [2.1, 156, 0.6]]);
        t.grains({ at: 0.2, dur: 3.4, count: 130, f: [260, 4200], amp: 0.12, tonal: 0.55, skew: 1.4 }); t.echo([[160, 0.15, 500], [370, 0.1, 300]]);
    } },
    // meletus di udara: tanpa tanah, tanpa puing berat
    air: { sec: 1.3, n: 4, lufs: -15, make(t, R) {
        boom(t, R, { ms: 1.3, f0: 120, f1: 48, sub: 1.1, subD: 0.3, hot: 5200, cool: 320, ft: 0.07, body: 0.4, tail: 0.85, tailAmp: 0.5, bright: 0.5, k: 2.4 });
        t.grains({ at: 0.05, dur: 0.8, count: 26, f: [1200, 5200], amp: 0.09, tonal: 0.7 });
    } },
    // bom pesawat stage 10: menyapu seluruh layar
    bomb: { sec: 3.4, n: 1, lufs: -8, make(t, R) {
        boom(t, R, { ms: 4, f0: 70, f1: 24, sub: 2.3, subD: 1.2, hot: 9000, cool: 120, ft: 0.26, body: 1.4, tail: 2.8, tailAmp: 0.95, bright: 1, k: 3.4 });
        t.noise({ at: 0.02, amp: 0.35, a: 0.3, d: 1.5, type: 'bp', f: 420, f1: 1500, ft: 0.8, q: 0.8 }); t.echo([[180, 0.14, 500]]);
    } },
    // bangunan rubuh: beton patah lalu longsor
    collapse: { sec: 3.6, n: 2, lufs: -10, make(t, R) {
        for (const [at, g] of [[0, 1], [0.16, 0.7], [0.43, 0.9], [0.85, 0.5]]) { t.noise({ at, amp: g, a: 0.002, d: 0.16, f: 2600, f1: 300, ft: 0.03 }); t.tone({ at, amp: g, d: 0.35, f: 74, f1: 30 }); }
        t.noise({ at: 0.1, amp: 0.95, a: 0.4, h: 0.5, d: 2.3, f: 520, f1: 130, ft: 1.2, color: 'b' }); t.noise({ at: 0.2, amp: 0.25, a: 0.5, h: 0.4, d: 2, type: 'bp', f: 1400, f1: 600, ft: 1, q: 0.5, am: () => (R.n() < 0.12 ? 2.4 : 0.6) });
        t.grains({ at: 0.1, dur: 3, count: 190, f: [160, 1700], d: [0.01, 0.05], amp: 0.26, tonal: 0.12, skew: 1.1, fall: 1 }); t.drive(2.4); t.noise({ at: 0.05, amp: 1.5, a: 0.3, h: 0.3, d: 2.4, type: 'bp', f: 780, f1: 380, ft: 1, q: 0.45, am: () => (R.n() < 0.1 ? 1.8 : 0.8) });
    } },
    // hantaman logam sangat berat ke aspal (turet jatuh)
    slam: { sec: 2.0, n: 2, lufs: -9.5, make(t, R) {
        t.blast(0, 3.4, 1.4); t.tone({ amp: 1.8, d: 0.5, f: 92, f1: 31, ft: 0.05 }); t.noise({ amp: 1, d: 0.12, f: 3600, f1: 300, ft: 0.03 });
        metalFall(t, R, 0, 0.4, [[0, 131, 1.5], [0, 277, 1], [0.21, 143, 0.6], [0.33, 291, 0.35]]); t.drive(2.6); t.noise({ at: 0.003, amp: 1.8, a: 0.003, d: 0.7, type: 'bp', f: 620, f1: 260, ft: 0.2, q: 0.45 }); t.grains({ at: 0.05, dur: 1.2, count: 40, f: [400, 2600], amp: 0.14, tonal: 0.3 }); t.echo([[90, 0.12, 700]]);
    } },
    // peti pecah: papan komposit retak dan isinya tumpah
    crate: { sec: 0.9, n: 4, lufs: -16, make(t, R) {
        for (const at of [0, 0.021, 0.055]) { t.noise({ at, amp: 1, d: 0.035, type: 'bp', f: R.r(900, 1700), q: 1.1 }); t.modes([[R.r(210, 290), 0.8, 0.09], [R.r(520, 700), 0.5, 0.06]], { at, amp: 0.8 }); }
        t.tone({ amp: 0.7, d: 0.12, f: 150, f1: 70 }); t.grains({ at: 0.05, dur: 0.6, count: 34, f: [500, 3400], d: [0.008, 0.035], amp: 0.4, tonal: 0.55 }); t.drive(1.7);
    } },
    // peluru mengenai dunia
    hitConcrete: { sec: 0.35, n: 5, lufs: -26, make(t, R) {
        t.noise({ amp: 1, a: 0.0001, d: 0.02, type: 'bp', f: R.r(2200, 3400), q: 0.8 }); t.tone({ amp: 0.6, d: 0.04, f: 420, f1: 160, ft: 0.01 }); t.grains({ at: 0.012, dur: 0.24, count: 12, f: [1600, 6000], d: [0.003, 0.012], amp: 0.4, tonal: 0.05 });
    } },
    hitMetal: { sec: 0.5, n: 6, lufs: -22, make(t, R) {
        const f = R.r(850, 1500); t.noise({ amp: 0.9, a: 0.0001, d: 0.012, type: 'hp', f: 2600 }); t.tone({ amp: 0.8, d: 0.06, f: 300, f1: 110, ft: 0.012 });
        t.modes([[f, 0.5, 0.12], [f * 1.61, 0.45, 0.14], [f * 2.57, 0.4, 0.11], [f * 3.91, 0.28, 0.08], [f * 5.3, 0.14, 0.05]], { amp: 0.65, det: 0.04 }); t.drive(1.5);
    } },
};
