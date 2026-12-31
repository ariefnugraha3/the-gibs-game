// robot: servo, kaki baja, suara elektronik, dan mesin pembuatnya.
// tiga kelas biasa dibedakan ukuran: c kecil & lincah, b sedang, a berat.
const servo = (t, at, f0, f1, dur, amp) => t.tone({ at, amp: amp * 0.5, a: dur * 0.2, h: dur * 0.4, d: dur * 0.5, f: x => f0 + (f1 - f0) * Math.min(1, x / dur), wave: 'saw', vib: 0.012, vr: 31 })
    .noise({ at, amp: amp * 0.3, a: dur * 0.2, h: dur * 0.4, d: dur * 0.5, type: 'bp', f: (f0 + f1) * 1.6, q: 3 });
const step = (sz) => ({ make(t, R) {
    const k = R.j(0.06) / sz;
    t.tone({ amp: 0.75 * sz, d: 0.12 * sz, f: 150 * k, f1: 48 * k + 12, ft: 0.018 * sz }); t.noise({ amp: 1, d: 0.045 * sz, f: 3400 * k, f1: 500, ft: 0.01 });
    t.modes([[300 * k, 0.6, 0.12 * sz], [690 * k, 0.45, 0.1 * sz], [1240 * k, 0.3, 0.08], [2260 * k, 0.18, 0.05]], { amp: 0.85, det: 0.05 });
    t.modes([[430 * k, 0.4, 0.07], [980 * k, 0.3, 0.05]], { at: 0.05 * sz, amp: 0.55 }); servo(t, 0.07 * sz, 240 * k, 410 * k, 0.12 * sz, 0.2); t.drive(1.5);
} });
// suku kata elektronik: nada fm yang dipotong-potong
const chirp = (t, at, f, f1, d, amp, fm = 1.5, i = 0.8) => t.tone({ at, amp, a: 0.004, h: d * 0.6, d: d * 0.5, f, f1, ft: d * 0.5, fm, fmi: i, am: x => (Math.sin(x * 2 * Math.PI * 58) > -0.4 ? 1 : 0.35) });

export const ROBOTS = {
    stepC: { sec: 0.4, n: 5, lufs: -24, ...step(0.8) },
    stepB: { sec: 0.5, n: 5, lufs: -22, ...step(1.05) },
    stepA: { sec: 0.65, n: 5, lufs: -19, ...step(1.5) },
    // langkah boss
    stompHeavy: { sec: 1.7, n: 3, lufs: -11, make(t, R) {
        t.blast(0, 3.4, 1); t.tone({ amp: 1.9, d: 0.55, f: 84 * R.j(0.05), f1: 27, ft: 0.06 }); t.noise({ amp: 1.6, d: 0.24, f: 2400, f1: 200, ft: 0.05 });
        t.modes([[92, 0.8, 0.9], [187, 0.6, 0.75], [331, 0.4, 0.6], [612, 0.24, 0.4], [1180, 0.12, 0.25]], { at: 0.004, amp: 0.8, det: 0.05 }); t.drive(2.4); t.noise({ at: 0.004, amp: 1.5, a: 0.004, d: 0.7, type: 'bp', f: 420, f1: 200, ft: 0.2, q: 0.5 });
        t.grains({ at: 0.06, dur: 0.9, count: 34, f: [300, 1800], d: [0.008, 0.03], amp: 0.13, tonal: 0.1 }); servo(t, 0.3, 90, 150, 0.4, 0.09); t.echo([[96, 0.12, 500]]);
    } },
    // melihat pemain: sinyal pendek, tiap robot beda nada
    alert: { sec: 0.55, n: 6, lufs: -23, make(t, R) {
        const f = R.r(420, 760); chirp(t, 0, f, f * 1.5, 0.07, 0.7); chirp(t, 0.11, f * 1.5, f * 0.9, 0.09, 0.7, 2, 0.6); if (R.n() < 0.6) chirp(t, 0.24, f * 2, f * 1.2, 0.13, 0.55, 0.5, 1.4);
        t.noise({ amp: 0.1, d: 0.35, type: 'bp', f: 2400, q: 2 }); t.eq('bp', 1500, 0.5); t.drive(1.8);
    } },
    // ancang-ancang cakar: servo menegang
    windup: { sec: 0.5, n: 4, lufs: -25, make(t, R) { const k = R.j(0.1); servo(t, 0, 190 * k, 520 * k, 0.36, 0.8); t.modes([[1500 * k, 0.3, 0.05], [2700 * k, 0.2, 0.03]], { at: 0.3, amp: 0.4 }); } },
    // cakar menyapu
    claw: { sec: 0.45, n: 5, lufs: -18, make(t, R) {
        const p = R.r(0.04, 0.06); t.noise({ amp: 1, a: p, d: 0.16, type: 'bp', f: x => 480 + 2300 * Math.exp(-Math.pow((x - p) / 0.04, 2)), q: 1.2 });
        for (let i = 0; i < 3; i++) t.modes([[R.r(2300, 3900), 0.5, 0.1], [R.r(4200, 6400), 0.3, 0.07]], { at: p + i * 0.012, amp: 0.13, a: 0.01 });
        t.tone({ amp: 0.4, a: p, d: 0.12, f: 170, f1: 85 }); servo(t, 0.02, 520, 210, 0.16, 0.22); t.drive(1.4);
    } },
    // mati: daya turun, percikan, badan logam ambruk
    death: { sec: 1.5, n: 6, lufs: -15, make(t, R) {
        const k = R.j(0.12); t.noise({ amp: 0.8, d: 0.04, f: 5200, f1: 900, ft: 0.01 }); t.modes([[340 * k, 0.6, 0.2], [820 * k, 0.5, 0.16], [1610 * k, 0.3, 0.12]], { amp: 0.6 });
        t.tone({ at: 0.03, amp: 0.42, a: 0.01, h: 0.1, d: 0.75, f: 720 * k, f1: 48, ft: 0.24, wave: 'saw', fm: 0.5, fmi: 0.5, am: x => (Math.sin(x * 120 + Math.sin(x * 37) * 3) > -0.2 ? 1 : 0.3) });
        t.noise({ at: 0.05, amp: 0.4, a: 0.01, d: 0.4, type: 'hp', f: 3800, am: () => (R.n() < 0.02 ? 5 : 0.12) });
        const at = R.r(0.34, 0.46); t.tone({ at, amp: 1, d: 0.18, f: 130, f1: 48 }); t.noise({ at, amp: 0.7, d: 0.07, f: 2200, f1: 400 });
        for (const [d, g] of [[0, 1], [0.07, 0.6], [0.16, 0.5], [0.3, 0.25]]) t.modes([[R.r(240, 420), 0.7, 0.26], [R.r(560, 900), 0.5, 0.2], [R.r(1300, 2100), 0.3, 0.14]], { at: at + d, amp: g * 0.55 });
        t.grains({ at: at + 0.02, dur: 0.6, count: 16, f: [700, 3600], amp: 0.2, tonal: 0.8 }); t.eq('lp', 9000); t.drive(1.8);
    } },
    // hancur oleh ledakan: hanya serpihannya, ledakannya sudah berbunyi sendiri
    shatter: { sec: 1.2, n: 4, lufs: -18, make(t, R) {
        for (let i = 0; i < 6; i++) t.modes([[R.r(260, 700), 0.7, 0.3], [R.r(900, 1700), 0.5, 0.22], [R.r(2200, 3800), 0.3, 0.14]], { at: 0.04 + Math.pow(R.n(), 1.4) * 0.7, amp: R.r(0.3, 0.9) });
        t.grains({ dur: 0.95, count: 40, f: [900, 5600], amp: 0.4, tonal: 0.75 }); t.noise({ amp: 0.2, d: 0.35, type: 'hp', f: 4200, am: () => (R.n() < 0.03 ? 5 : 0.1) });
    } },
    // terbelah pisau: logam teriris panas
    sliced: { sec: 0.9, n: 3, lufs: -16, make(t, R) {
        t.noise({ amp: 0.8, a: 0.004, d: 0.22, type: 'bp', f: 5200, f1: 1900, ft: 0.08, q: 2.6, am: x => 0.6 + 0.4 * Math.sin(x * 1300) }); t.modes([[1220 * R.j(0.05), 0.5, 0.4], [2710, 0.4, 0.34], [4130, 0.3, 0.25]], { amp: 0.5 });
        t.tone({ at: 0.05, amp: 0.4, d: 0.5, f: 540, f1: 40, ft: 0.14, wave: 'saw' }); t.noise({ at: 0.04, amp: 0.3, d: 0.5, type: 'hp', f: 3600, am: () => (R.n() < 0.03 ? 5 : 0.1) }); t.tone({ at: 0.42, amp: 0.8, d: 0.14, f: 140, f1: 52 }); t.modes([[330, 0.7, 0.2], [760, 0.4, 0.15]], { at: 0.42, amp: 0.7 }); t.drive(1.7);
    } },
    // robot keluar dari mesin: kunci lepas, tekanan udara, kaki mendarat, sistem menyala
    spawn: { sec: 1.5, n: 3, lufs: -17, make(t, R) {
        t.modes([[420, 0.6, 0.1], [1010, 0.4, 0.08]], { amp: 0.7 }); t.noise({ at: 0.04, amp: 0.55, a: 0.02, h: 0.12, d: 0.45, type: 'bp', f: 3600, f1: 1900, ft: 0.3, q: 0.6 }); servo(t, 0.15, 120, 360 * R.j(0.1), 0.45, 0.4);
        t.tone({ at: 0.68, amp: 1, d: 0.2, f: 120, f1: 46 }); t.modes([[270, 0.7, 0.24], [640, 0.5, 0.18], [1480, 0.3, 0.12]], { at: 0.68, amp: 0.8 }); t.noise({ at: 0.68, amp: 0.6, d: 0.05, f: 2600 });
        chirp(t, 0.86, 300, 900, 0.16, 0.35, 2, 0.7); chirp(t, 1.05, 900, 1250, 0.1, 0.3); t.drive(1.6);
    } },
    // unit besar mendarat dari udara (warden, mesin yang diturunkan)
    landing: { sec: 2.2, n: 2, lufs: -10, make(t, R) {
        t.blast(0, 4, 1.3); t.tone({ amp: 2, d: 0.8, f: 76, f1: 24, ft: 0.08 }); t.noise({ amp: 1, d: 0.3, f: 2200, f1: 170, ft: 0.06 });
        for (const d of [0, 0.045, 0.11]) t.modes([[74 * R.j(0.1), 0.9, 1.1], [158, 0.7, 0.9], [349, 0.4, 0.6], [780, 0.2, 0.4]], { at: d, amp: 0.6 }); t.drive(2.6); t.noise({ at: 0.004, amp: 1.9, a: 0.004, d: 1.2, type: 'bp', f: 520, f1: 210, ft: 0.3, q: 0.45 });
        t.grains({ at: 0.08, dur: 1.5, count: 60, f: [240, 2200], amp: 0.14, tonal: 0.25 }); t.noise({ at: 0.5, amp: 0.16, a: 0.05, h: 0.2, d: 0.8, type: 'bp', f: 2600, q: 0.6 }); servo(t, 0.55, 80, 210, 0.7, 0.14); t.echo([[130, 0.14, 420]]);
    } },
    // mesin pencetak mengunci di tempatnya
    clamp: { sec: 0.9, n: 2, lufs: -14, make(t) {
        servo(t, 0, 140, 70, 0.2, 0.4); t.tone({ at: 0.2, amp: 1.3, d: 0.22, f: 118, f1: 40 }); t.noise({ at: 0.2, amp: 0.8, d: 0.06, f: 3000, f1: 500 }); t.modes([[196, 0.8, 0.4], [421, 0.6, 0.32], [933, 0.35, 0.2], [1720, 0.2, 0.12]], { at: 0.2, amp: 0.7 });
        t.noise({ at: 0.32, amp: 0.3, a: 0.01, d: 0.45, type: 'hp', f: 3200 }); t.drive(1.8);
    } },
    // mesin menyala: muatan naik
    powerUp: { sec: 1.6, n: 2, lufs: -17, make(t) {
        t.tone({ amp: 0.6, a: 0.05, h: 0.9, d: 0.5, f: x => 60 + 340 * Math.pow(Math.min(1, x / 1.1), 2), wave: 'saw', vib: 0.01, vr: 13 }); t.tone({ amp: 0.35, a: 0.3, h: 0.7, d: 0.5, f: x => 240 + 1500 * Math.pow(Math.min(1, x / 1.1), 2) });
        t.noise({ amp: 0.3, a: 0.6, h: 0.4, d: 0.5, type: 'bp', f: x => 500 + 2600 * Math.min(1, x / 1.1), q: 1.4 }); t.eq('lp', 5200); t.modes([[520, 0.6, 0.18], [1170, 0.4, 0.14]], { at: 1.08, amp: 0.7 }); t.drive(1.7);
    } },
    // raungan mesin boss saat bangkit / pindah fase
    roar: { sec: 2.4, n: 2, lufs: -11.5, make(t, R) {
        const g = x => (x < 0.35 ? 58 + 90 * x / 0.35 : 148 * Math.exp(-(x - 0.35) * 0.55));
        for (const [k, a] of [[1, 1], [1.503, 0.6], [2.01, 0.5], [2.97, 0.25]]) t.tone({ amp: a * 0.6, a: 0.12, h: 0.8, d: 1.3, f: x => g(x) * k * (1 + 0.012 * Math.sin(x * 53 * k)), wave: 'saw', am: x => 0.72 + 0.28 * Math.sin(x * 2 * Math.PI * 27) });
        t.noise({ amp: 0.6, a: 0.15, h: 0.6, d: 1.2, type: 'bp', f: x => g(x) * 9, q: 1.1, am: x => 0.6 + 0.4 * Math.sin(x * 2 * Math.PI * 27) }); t.eq('lp', 3400); t.drive(2.8); t.echo([[140, 0.18, 700], [310, 0.1, 420]]);
    } },
    // sengatan listrik
    zap: { sec: 0.7, n: 5, lufs: -16, make(t, R) {
        t.noise({ amp: 1, a: 0.0002, d: 0.3, type: 'hp', f: 1800, am: () => (R.n() < 0.05 ? 4 : 0.25) }); t.tone({ amp: 0.8, d: 0.32, f: 100, wave: 'saw', fm: 3.01, fmi: 1.4, am: x => (Math.sin(x * 2 * Math.PI * 100) > 0 ? 1 : 0.3) });
        t.noise({ amp: 0.9, a: 0.0001, d: 0.025, f: 7800 }); t.eq('lp', 9500); t.drive(2.4);
    } },
};
