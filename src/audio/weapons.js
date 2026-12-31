// senjata: tiap laras punya resepnya sendiri. urutan lapisan satu letusan =
// retakan peluru, ledakan moncong, dentum dada, badan mekanis, gema.
const TAIL = (t, { at = 0.012, d = 0.6, f = 2600, f1 = 260, ft = 0.16, amp = 0.2, q = 0.5 }) =>
    t.noise({ at, amp, a: 0.012, d, f, f1, ft, q, color: 'p' });
// logam mekanis: kunci laras, magasin, pelatuk
const clack = (t, at, f, amp, d = 0.035) => {
    t.noise({ at, amp: amp * 0.8, a: 0.0002, d: 0.006, type: 'hp', f: f * 1.3 });
    return t.modes([[f, 0.7, d], [f * 1.53, 0.5, d * 0.8], [f * 2.31, 0.34, d * 0.6], [f * 3.4, 0.2, d * 0.4]], { at, amp, det: 0.03 });
};
// badan letusan di pita tengah: bagian yang benar-benar terdengar di pengeras laptop.
// ditambahkan sesudah saturasi supaya tidak ikut tergencet dentum rendahnya
const roarOf = (t, { f = 700, f1 = 380, d = 0.35, amp = 1.3, hi = 2600, hd = 0.14, ha = 0.8, at = 0.004 }) => t
    .noise({ at, amp, a: 0.004, d, type: 'bp', f, f1, ft: d * 0.4, q: 0.5 }).noise({ at, amp: ha, a: 0.001, d: hd, type: 'bp', f: hi, f1: hi * 0.5, ft: hd * 0.5, q: 0.5 });
const crack = (t, amp, f = 2600, d = 0.009) => t.noise({ amp, a: 0.0001, d, type: 'hp', f });

export const WEAPONS = {
    // ===== senjata pemain =====
    pistol: { sec: 0.62, n: 4, lufs: -13, make(t, R) {
        crack(t, 0.9, 2400); t.blast(0, 0.55, 1.1);
        t.noise({ amp: 1, d: 0.085, f: 9000, f1: 900, ft: 0.018, q: 0.6 });
        t.noise({ amp: 0.8, d: 0.07, type: 'bp', f: 1150 * R.j(0.06), q: 1.1 });
        t.tone({ amp: 0.9, d: 0.11, f: 260, f1: 92, ft: 0.022 });
        TAIL(t, { d: 0.42, f: 2300, amp: 0.24 }); t.drive(2.4); roarOf(t, { f: 1050 * R.j(0.05), f1: 520, d: 0.34, amp: 1.5, hi: 3400, hd: 0.11, ha: 1.3 });
        clack(t, 0.052, 2150, 0.1); clack(t, 0.086, 2900, 0.07);
        t.echo([[43, 0.09, 1800], [97, 0.05, 1100]]);
    } },
    // lv3: desert eagle
    pistol3: { sec: 1.15, n: 4, lufs: -10.5, make(t, R) {
        crack(t, 1, 1900, 0.013); t.blast(0, 1.15, 1.5);
        t.noise({ amp: 1.2, d: 0.16, f: 8000, f1: 480, ft: 0.03, q: 0.6 });
        t.noise({ amp: 0.9, d: 0.12, type: 'bp', f: 640 * R.j(0.05), q: 1 });
        t.tone({ amp: 1.4, d: 0.26, f: 190, f1: 54, ft: 0.04 });
        TAIL(t, { d: 0.95, f: 1900, f1: 160, ft: 0.25, amp: 0.34 }); t.drive(3.2); roarOf(t, { f: 560 * R.j(0.05), f1: 260, d: 0.8, amp: 2.4, hi: 2100, hd: 0.24, ha: 1.6 });
        clack(t, 0.07, 1350, 0.13, 0.06); clack(t, 0.118, 1900, 0.1, 0.05);
        t.echo([[58, 0.13, 1500], [131, 0.08, 800], [214, 0.05, 500]]);
    } },
    rifle: { sec: 0.5, n: 6, lufs: -13, make(t, R) {
        crack(t, 1.1, 3200, 0.007); t.blast(0, 0.42, 1);
        t.noise({ amp: 1, d: 0.06, f: 11000, f1: 1500, ft: 0.014, q: 0.6 });
        t.noise({ amp: 1, d: 0.05, type: 'bp', f: 1750 * R.j(0.05), q: 1.3 });
        t.tone({ amp: 0.85, d: 0.085, f: 310, f1: 118, ft: 0.016 });
        TAIL(t, { d: 0.3, f: 3000, f1: 420, ft: 0.09, amp: 0.2 }); t.drive(2.8); roarOf(t, { f: 1500 * R.j(0.05), f1: 700, d: 0.26, amp: 1.5, hi: 4600, hd: 0.09, ha: 1.4 });
        clack(t, 0.034, 2700, 0.11, 0.022); clack(t, 0.061, 3600, 0.06, 0.018);
        t.echo([[37, 0.08, 2200], [83, 0.045, 1200]]);
    } },
    // lv3: gatling. tiap peluru lebih kering dan rapat, motornya punya loop sendiri
    rifle3: { sec: 0.42, n: 6, lufs: -12, make(t, R) {
        crack(t, 0.9, 2700, 0.006); t.blast(0, 0.7, 1.3);
        t.noise({ amp: 1.1, d: 0.055, f: 7500, f1: 700, ft: 0.016, q: 0.7 });
        t.noise({ amp: 0.9, d: 0.06, type: 'bp', f: 820 * R.j(0.07), q: 1.2 });
        t.tone({ amp: 1.2, d: 0.1, f: 210, f1: 74, ft: 0.02 });
        t.modes([[410, 0.3, 0.09], [967, 0.22, 0.07], [1630, 0.14, 0.05]], { at: 0.004, amp: 0.4 });
        TAIL(t, { d: 0.26, f: 2000, f1: 300, ft: 0.08, amp: 0.2 }); t.drive(3.4); roarOf(t, { f: 760 * R.j(0.06), f1: 420, d: 0.24, amp: 1.9, hi: 2600, hd: 0.07, ha: 1.4 });
    } },
    shotgun: { sec: 1.0, n: 4, lufs: -11, make(t, R) {
        crack(t, 0.8, 1700, 0.012); t.blast(0, 1.3, 1.5);
        t.noise({ amp: 1.4, h: 0.012, d: 0.2, f: 5200, f1: 420, ft: 0.045, q: 0.6 });
        t.noise({ amp: 0.7, d: 0.14, type: 'bp', f: 480 * R.j(0.06), q: 0.9 });
        t.tone({ amp: 1.5, d: 0.24, f: 170, f1: 48, ft: 0.035 });
        TAIL(t, { d: 0.75, f: 1700, f1: 180, ft: 0.2, amp: 0.36 }); t.drive(3); roarOf(t, { f: 430 * R.j(0.05), f1: 260, d: 0.6, amp: 2.8, hi: 1700, hd: 0.26, ha: 2 });
        // pompa: tarik (berat) lalu dorong (tajam)
        t.noise({ at: 0.33, amp: 0.05, a: 0.03, d: 0.08, type: 'bp', f: 1500, q: 1.2 });
        clack(t, 0.36, 1050, 0.13, 0.06); clack(t, 0.375, 1700, 0.09, 0.04);
        t.noise({ at: 0.5, amp: 0.05, a: 0.03, d: 0.07, type: 'bp', f: 2100, q: 1.2 });
        clack(t, 0.535, 1450, 0.15, 0.06); clack(t, 0.548, 2350, 0.1, 0.04);
        t.echo([[61, 0.1, 1200], [139, 0.06, 700]]);
    } },
    // lv3: senapan tempur semi otomatis, aksi gas tanpa pompa
    shotgun3: { sec: 0.85, n: 4, lufs: -10.5, make(t, R) {
        crack(t, 1, 2100, 0.009); t.blast(0, 1, 1.6);
        t.noise({ amp: 1.5, d: 0.13, f: 6800, f1: 520, ft: 0.028, q: 0.7 });
        t.noise({ amp: 0.9, d: 0.1, type: 'bp', f: 700 * R.j(0.05), q: 1 });
        t.tone({ amp: 1.6, d: 0.2, f: 200, f1: 55, ft: 0.028 });
        TAIL(t, { d: 0.55, f: 2000, f1: 220, ft: 0.15, amp: 0.3 }); t.drive(3.8); roarOf(t, { f: 620 * R.j(0.05), f1: 330, d: 0.46, amp: 2.5, hi: 2700, hd: 0.16, ha: 1.9 });
        clack(t, 0.06, 1250, 0.16, 0.05); clack(t, 0.11, 1850, 0.13, 0.05);
        t.echo([[49, 0.1, 1500], [112, 0.06, 800]]);
    } },
    // pelontar granat: tabung kosong yang bergaung
    launcher: { sec: 0.8, n: 3, lufs: -13, make(t, R) {
        t.blast(0, 2.6, 1.2);
        t.tone({ amp: 1.3, d: 0.2, f: 330 * R.j(0.04), f1: 128, ft: 0.03 });
        t.modes([[172, 0.9, 0.24], [348, 0.4, 0.15], [531, 0.22, 0.1]], { amp: 0.9, det: 0.03 });
        t.noise({ amp: 0.55, d: 0.09, f: 2600, f1: 400, ft: 0.025 });
        t.noise({ at: 0.02, amp: 0.13, a: 0.02, d: 0.3, type: 'bp', f: 900, f1: 380, ft: 0.12, q: 0.8 }); t.drive(1.8); roarOf(t, { f: 480 * R.j(0.05), f1: 250, d: 0.3, amp: 1, hi: 1500, hd: 0.1, ha: 0.5 });
        clack(t, 0.2, 980, 0.07, 0.07); clack(t, 0.31, 1500, 0.09, 0.05);
        t.echo([[52, 0.1, 900], [118, 0.06, 600]]);
    } },
    // lv3: roket bahu. sentakan pendorong lalu motor menyala menjauh
    rocket: { sec: 1.7, n: 3, lufs: -11, make(t, R) {
        t.blast(0, 2.2, 1.6); crack(t, 0.5, 1500, 0.015);
        t.tone({ amp: 1.2, d: 0.3, f: 150, f1: 46, ft: 0.05 });
        t.noise({ amp: 1.1, h: 0.03, d: 0.35, f: 4200, f1: 700, ft: 0.09 });
        const wob = R.r(22, 31);
        t.noise({ at: 0.05, amp: 0.95, a: 0.05, h: 0.12, d: 1.35, type: 'bp', f: 1700, f1: 420, ft: 0.5, q: 0.55, am: x => 0.8 + 0.2 * Math.sin(x * wob * 6.283 + Math.sin(x * 47)) });
        t.noise({ at: 0.04, amp: 0.8, a: 0.04, h: 0.1, d: 1.1, f: 300, f1: 120, ft: 0.5, color: 'b' });
        t.noise({ at: 0.06, amp: 0.16, a: 0.03, d: 0.7, type: 'hp', f: 4500 }); t.drive(2.4);
        t.echo([[90, 0.12, 900], [190, 0.07, 500]]);
    } },
    // peluru habis
    dry: { sec: 0.14, n: 2, lufs: -26, make(t) { clack(t, 0, 2600, 0.6, 0.02); clack(t, 0.028, 3900, 0.4, 0.014); t.modes([[640, 0.2, 0.03]], { amp: 0.5 }); } },
    // selongsong jatuh
    shell: { sec: 0.55, n: 5, lufs: -34, make(t, R) {
        const f = R.r(3900, 5200); let at = 0, g = 1, gap = R.r(0.09, 0.13);
        for (let i = 0; i < 5; i++) { t.modes([[f, 0.6, 0.07], [f * 1.48, 0.45, 0.05], [f * 2.09, 0.3, 0.035]], { at, amp: g, det: 0.02 }); at += gap; gap *= R.r(0.55, 0.75); g *= 0.55; }
    } },
    shellBig: { sec: 0.6, n: 3, lufs: -31, make(t, R) {
        const f = R.r(1150, 1500); let at = 0, g = 1, gap = R.r(0.12, 0.16);
        for (let i = 0; i < 4; i++) { t.modes([[f, 0.6, 0.06], [f * 1.9, 0.35, 0.04]], { at, amp: g, det: 0.03 }); t.noise({ at, amp: g * 0.5, d: 0.012, type: 'bp', f: 2400, q: 1 }); at += gap; gap *= 0.6; g *= 0.5; }
    } },
    // ===== ganti senjata: tiap senjata punya bunyi pegangannya =====
    drawPistol: { sec: 0.42, n: 2, lufs: -24, make(t) {
        t.noise({ amp: 0.25, a: 0.03, d: 0.1, type: 'bp', f: 2300, q: 0.7 }); clack(t, 0.15, 1900, 0.5, 0.03);
        t.noise({ at: 0.2, amp: 0.14, a: 0.02, d: 0.05, type: 'bp', f: 3300, q: 1.4 }); clack(t, 0.245, 2700, 0.8, 0.035);
    } },
    drawRifle: { sec: 0.5, n: 2, lufs: -23, make(t) {
        t.noise({ amp: 0.25, a: 0.04, d: 0.12, type: 'bp', f: 1700, q: 0.6 }); t.modes([[310, 0.5, 0.06], [720, 0.4, 0.05]], { at: 0.1, amp: 0.4 });
        clack(t, 0.19, 1650, 0.6, 0.035); t.noise({ at: 0.24, amp: 0.2, a: 0.03, d: 0.05, type: 'bp', f: 2600, q: 1.5 }); clack(t, 0.315, 2300, 0.9, 0.04);
    } },
    drawShotgun: { sec: 0.55, n: 2, lufs: -22, make(t) {
        t.noise({ amp: 0.22, a: 0.04, d: 0.12, type: 'bp', f: 1300, q: 0.6 });
        clack(t, 0.16, 980, 0.9, 0.06); clack(t, 0.172, 1650, 0.5, 0.04); t.noise({ at: 0.2, amp: 0.18, a: 0.03, d: 0.06, type: 'bp', f: 1900, q: 1.2 });
        clack(t, 0.31, 1350, 1, 0.06); clack(t, 0.322, 2250, 0.6, 0.04);
    } },
    drawLauncher: { sec: 0.62, n: 2, lufs: -22, make(t) {
        t.noise({ amp: 0.25, a: 0.05, d: 0.14, type: 'bp', f: 900, q: 0.6 }); t.modes([[176, 0.8, 0.2], [352, 0.4, 0.12], [610, 0.3, 0.09]], { at: 0.14, amp: 0.6 });
        clack(t, 0.15, 760, 0.7, 0.08); clack(t, 0.36, 1150, 0.9, 0.07); t.modes([[240, 0.5, 0.12]], { at: 0.36, amp: 0.5 });
    } },
    // ===== pisau =====
    slash: { sec: 0.42, n: 4, lufs: -21, make(t, R) {
        const p = R.r(0.05, 0.08);
        t.noise({ amp: 1, a: p, d: 0.16, type: 'bp', f: x => 700 + 3600 * Math.exp(-Math.pow((x - p) / 0.045, 2)), q: 1.4 });
        t.noise({ at: 0.015, amp: 0.3, a: p, d: 0.1, type: 'hp', f: 5200 });
        t.modes([[3300 * R.j(0.05), 0.4, 0.22], [5130, 0.25, 0.17], [7400, 0.12, 0.1]], { at: 0.03, amp: 0.05, a: 0.03 });
    } },
    slashHit: { sec: 0.75, n: 4, lufs: -14, make(t, R) {
        t.noise({ amp: 0.5, a: 0.02, d: 0.06, type: 'bp', f: 3000, q: 1.2 });
        t.noise({ at: 0.02, amp: 1, d: 0.05, f: 7000, f1: 900, ft: 0.015 }); t.tone({ at: 0.02, amp: 1.1, d: 0.13, f: 180, f1: 62, ft: 0.02 });
        t.modes([[610, 0.6, 0.18], [1370, 0.5, 0.22], [2240, 0.4, 0.2], [3610, 0.3, 0.16], [5200, 0.2, 0.12]].map(m => [m[0] * R.j(0.06), m[1], m[2]]), { at: 0.02, amp: 0.7 });
        t.noise({ at: 0.03, amp: 0.4, a: 0.01, d: 0.16, type: 'bp', f: 3800, f1: 1800, ft: 0.06, q: 2.4, am: x => 0.6 + 0.4 * Math.sin(x * 900) }); t.drive(2);
        t.grains({ at: 0.06, dur: 0.4, count: 14, f: [1400, 5200], amp: 0.12 });
    } },
    // ===== senjata musuh =====
    // kelas b: baut plasma ringan
    boltB: { sec: 0.55, n: 5, lufs: -16, make(t, R) {
        const k = R.j(0.05);
        t.tone({ amp: 1, d: 0.2, f: 980 * k, f1: 170, ft: 0.045, wave: 'tri', fm: 1.5, fmi: 0.35, fmd: 0.08 });
        t.noise({ amp: 0.9, d: 0.05, type: 'bp', f: 2600, f1: 900, ft: 0.02, q: 0.8 }); t.tone({ amp: 0.8, d: 0.12, f: 210, f1: 70, ft: 0.025 });
        t.noise({ at: 0.01, amp: 0.2, a: 0.01, d: 0.3, type: 'bp', f: 1500, f1: 500, ft: 0.1, q: 1.5 }); t.drive(2);
        t.echo([[60, 0.1, 1300]]);
    } },
    // kelas a: dua laras berat
    boltA: { sec: 0.75, n: 5, lufs: -13.5, make(t, R) {
        const k = R.j(0.05);
        t.blast(0, 1.2, 0.9); t.tone({ amp: 1.1, d: 0.28, f: 620 * k, f1: 86, ft: 0.05, wave: 'saw', fm: 0.5, fmi: 0.4, fmd: 0.12 });
        t.noise({ amp: 1, d: 0.08, f: 5200, f1: 600, ft: 0.025 }); t.tone({ amp: 1.3, d: 0.22, f: 150, f1: 46, ft: 0.035 });
        t.noise({ at: 0.015, amp: 0.3, a: 0.015, d: 0.45, type: 'bp', f: 1100, f1: 300, ft: 0.14, q: 1.2 }); t.eq('lp', 6500); t.drive(2.8);
        t.echo([[71, 0.12, 900], [150, 0.06, 600]]);
    } },
    // turet kecil: lokomotif, menara
    turret: { sec: 0.42, n: 5, lufs: -15, make(t, R) {
        crack(t, 0.7, 2200, 0.008); t.blast(0, 0.8, 1); t.noise({ amp: 1, d: 0.07, f: 5600, f1: 700, ft: 0.02 });
        t.tone({ amp: 0.9, d: 0.1, f: 230 * R.j(0.05), f1: 82, ft: 0.02 }); t.modes([[740, 0.5, 0.08], [1290, 0.35, 0.06]], { at: 0.006, amp: 0.35 }); t.drive(2.6); roarOf(t, { f: 900 * R.j(0.06), f1: 480, d: 0.18, amp: 1.5, hi: 2900, hd: 0.07, ha: 1 });
    } },
    // senapan mesin berat tank: lambat, bulat, badan besinya ikut berdering
    heavyMG: { sec: 0.6, n: 5, lufs: -13, make(t, R) {
        crack(t, 0.8, 1900, 0.01); t.blast(0, 1.2, 1.4); t.noise({ amp: 1.2, d: 0.1, f: 4600, f1: 420, ft: 0.026 });
        t.tone({ amp: 1.4, d: 0.16, f: 170 * R.j(0.05), f1: 56, ft: 0.025 }); t.modes([[380, 0.5, 0.16], [835, 0.4, 0.12], [1490, 0.25, 0.09]], { at: 0.005, amp: 0.45 });
        TAIL(t, { d: 0.42, f: 1500, f1: 200, ft: 0.12, amp: 0.28 }); t.drive(3); roarOf(t, { f: 520 * R.j(0.06), f1: 280, d: 0.36, amp: 2.2, hi: 1900, hd: 0.13, ha: 1.4 });
    } },
    // meriam utama tank
    cannon: { sec: 2.6, n: 3, lufs: -8.5, make(t, R) {
        crack(t, 1, 1300, 0.02); t.blast(0, 3.4, 2); t.noise({ amp: 1.6, h: 0.02, d: 0.35, f: 5200, f1: 240, ft: 0.06 });
        t.tone({ amp: 2, d: 0.7, f: 120, f1: 32, ft: 0.07 }); t.modes([[212, 0.5, 0.6], [437, 0.35, 0.5], [698, 0.2, 0.35]], { at: 0.01, amp: 0.3 });
        t.noise({ at: 0.03, amp: 0.8, a: 0.03, d: 2.3, f: 900, f1: 90, ft: 0.4, color: 'p' }); t.drive(3.4); roarOf(t, { f: 330 * R.j(0.05), f1: 170, d: 1.9, amp: 2.6, hi: 1300, hd: 0.5, ha: 1.6 });
        clack(t, 0.62, 520, 0.09, 0.16); clack(t, 0.86, 760, 0.07, 0.12);
        t.echo([[110, 0.16, 700], [260, 0.1, 400], [430, 0.06, 280]]);
    } },
    // mortir: "tunk" tabung baja
    mortar: { sec: 1.5, n: 3, lufs: -11.5, make(t, R) {
        t.blast(0, 3, 1.4); t.tone({ amp: 1.4, d: 0.3, f: 240 * R.j(0.04), f1: 78, ft: 0.035 });
        t.modes([[118, 1, 0.55], [241, 0.6, 0.45], [472, 0.4, 0.4], [910, 0.24, 0.35], [1540, 0.12, 0.25]], { amp: 0.8 });
        t.noise({ amp: 0.6, d: 0.14, f: 2400, f1: 300, ft: 0.04 }); t.noise({ at: 0.05, amp: 0.25, a: 0.06, d: 0.9, type: 'bp', f: 700, f1: 1500, ft: 0.5, q: 0.9 }); t.drive(2.2); roarOf(t, { f: 460 * R.j(0.05), f1: 240, d: 0.7, amp: 1.3, hi: 1400, hd: 0.2, ha: 0.7 });
        t.echo([[95, 0.14, 700], [210, 0.08, 420]]);
    } },
    // peluru lob mendekat: siulan turun yang makin keras, berhenti saat ledakan
    incoming: { sec: 1.15, n: 2, lufs: -16, make(t, R) {
        const k = R.j(0.04), up = x => Math.pow(Math.min(1, x / 1.05), 1.7);
        t.tone({ amp: 0.55, a: 0.02, h: 1.05, d: 0.08, f: x => (1650 - 950 * x) * k, am: up, vib: 0.012, vr: 17 });
        t.tone({ amp: 0.2, a: 0.02, h: 1.05, d: 0.08, f: x => (3320 - 1900 * x) * k, am: up });
        t.noise({ amp: 0.9, a: 0.02, h: 1.05, d: 0.08, type: 'bp', f: x => 1900 - 1050 * x, q: 3, am: up }); t.noise({ amp: 0.5, a: 0.1, h: 0.95, d: 0.1, f: 420, color: 'p', am: up });
    } },
    // rudal lepas dari rel: desis tajam, lebih tipis dari roket bahu
    missile: { sec: 1.4, n: 3, lufs: -13, make(t, R) {
        clack(t, 0, 900, 0.35, 0.05); t.blast(0.02, 1.6, 0.9);
        t.noise({ at: 0.02, amp: 1.1, a: 0.015, h: 0.08, d: 1.15, type: 'bp', f: 2900, f1: 800, ft: 0.45, q: 0.6, am: x => 0.82 + 0.18 * Math.sin(x * 210 * R.j(0.002)) });
        t.noise({ at: 0.02, amp: 0.4, a: 0.02, d: 0.9, type: 'hp', f: 5200 }); t.noise({ at: 0.02, amp: 0.7, a: 0.02, d: 0.8, f: 260, color: 'b' }); t.drive(1.9);
    } },
    // gatling helikopter: satu kelompok peluru sangat rapat
    chainMG: { sec: 0.5, n: 4, lufs: -13, make(t, R) {
        for (let i = 0; i < 4; i++) { const at = i * 0.031 * R.j(0.05), g = R.j(0.12); t.noise({ at, amp: g, d: 0.034, f: 6200, f1: 700, ft: 0.012 }); t.blast(at, 0.8, g); t.tone({ at, amp: g * 0.9, d: 0.06, f: 190, f1: 76, ft: 0.014 }); }
        t.modes([[520, 0.4, 0.14], [1130, 0.25, 0.1]], { amp: 0.4 }); TAIL(t, { at: 0.1, d: 0.35, f: 1700, f1: 260, amp: 0.24 }); t.drive(2.8); roarOf(t, { f: 780 * R.j(0.06), f1: 420, d: 0.34, amp: 1.7, hi: 2700, hd: 0.13, ha: 1.2 });
    } },
    // meriam helikopter
    gunshipCannon: { sec: 1.5, n: 3, lufs: -10.5, make(t, R) {
        crack(t, 1, 1700, 0.014); t.blast(0, 2, 1.7); t.noise({ amp: 1.3, d: 0.2, f: 5600, f1: 360, ft: 0.04 }); t.tone({ amp: 1.7, d: 0.4, f: 165 * R.j(0.04), f1: 41, ft: 0.05 });
        TAIL(t, { d: 1.2, f: 1300, f1: 120, ft: 0.3, amp: 0.4 }); t.drive(3.2); roarOf(t, { f: 420 * R.j(0.05), f1: 220, d: 1, amp: 2.5, hi: 1700, hd: 0.3, ha: 1.6 }); clack(t, 0.19, 700, 0.09, 0.1); t.echo([[84, 0.12, 800], [180, 0.07, 480]]);
    } },
    // meriam jet pemain di stage udara
    jetGun: { sec: 0.4, n: 5, lufs: -18, make(t, R) {
        for (let i = 0; i < 3; i++) { const at = i * 0.028, g = 1 - i * 0.18; t.noise({ at, amp: g, d: 0.03, f: 8200, f1: 1300, ft: 0.01 }); t.tone({ at, amp: g * 0.8, d: 0.05, f: 270 * R.j(0.05), f1: 105, ft: 0.012 }); }
        TAIL(t, { at: 0.07, d: 0.24, f: 2400, f1: 500, amp: 0.16 }); t.drive(2.4); roarOf(t, { f: 1200 * R.j(0.05), f1: 640, d: 0.24, amp: 1.2, hi: 3600, hd: 0.09, ha: 1 });
    } },
    // tembakan jet musuh
    orb: { sec: 0.42, n: 4, lufs: -21, make(t, R) {
        t.tone({ amp: 1, d: 0.22, f: 520 * R.j(0.08), f1: 230, ft: 0.05, fm: 2, fmi: 0.3, fmd: 0.06 }); t.noise({ amp: 0.5, d: 0.05, type: 'bp', f: 1700, q: 0.9 }); t.tone({ amp: 0.6, d: 0.1, f: 160, f1: 80 }); t.drive(1.6);
    } },
    // meriam energi mahapatih
    energyCannon: { sec: 1.9, n: 2, lufs: -9.5, make(t) {
        t.blast(0, 2.4, 1.4); t.tone({ amp: 1.2, d: 0.9, f: 760, f1: 52, ft: 0.11, wave: 'saw', fm: 0.5, fmi: 0.5, fmd: 0.3 }); t.tone({ amp: 1.8, d: 0.6, f: 130, f1: 34, ft: 0.06 });
        t.noise({ amp: 1.1, d: 0.22, f: 6800, f1: 500, ft: 0.05 }); t.noise({ at: 0.03, amp: 0.5, a: 0.03, d: 1.4, type: 'bp', f: 1300, f1: 240, ft: 0.35, q: 1.4, am: x => 0.7 + 0.3 * Math.sin(x * 330) }); t.eq('lp', 9000); t.drive(3); roarOf(t, { f: 480, f1: 220, d: 1.2, amp: 2, hi: 1900, hd: 0.4, ha: 1.2 });
        t.echo([[120, 0.14, 700], [270, 0.08, 420]]);
    } },
    // senjata rel warden: sentakan elektromagnet
    rail: { sec: 1.1, n: 3, lufs: -12, make(t, R) {
        t.noise({ amp: 1.1, a: 0.0001, d: 0.02, type: 'hp', f: 3000 }); t.tone({ amp: 1, d: 0.5, f: 2400 * R.j(0.05), f1: 140, ft: 0.035, wave: 'saw' }); t.tone({ amp: 1.5, d: 0.3, f: 170, f1: 44, ft: 0.03 });
        t.noise({ amp: 0.8, d: 0.12, type: 'bp', f: 1800, q: 0.7 }); t.modes([[930, 0.4, 0.5], [1870, 0.3, 0.42], [2960, 0.2, 0.3]], { at: 0.01, amp: 0.25 }); t.eq('lp', 10000); t.drive(2.6); roarOf(t, { f: 900, f1: 420, d: 0.6, amp: 1.4, hi: 3400, hd: 0.2, ha: 1.1 });
        t.echo([[88, 0.12, 1400], [176, 0.07, 800]]);
    } },
    // bilah energi mahapatih
    energySlash: { sec: 0.95, n: 3, lufs: -14, make(t, R) {
        const p = 0.16; t.noise({ amp: 1, a: p, d: 0.4, type: 'bp', f: x => 260 + 1700 * Math.exp(-Math.pow((x - p) / 0.09, 2)), q: 1.2 });
        t.tone({ amp: 0.6, a: p, d: 0.45, f: x => 96 + 92 * Math.exp(-Math.pow((x - p) / 0.1, 2)), wave: 'saw', vib: 0.02, vr: 43 }); t.noise({ at: 0.03, amp: 0.25, a: p, d: 0.3, type: 'hp', f: 4200, am: () => (R.n() < 0.06 ? 3 : 0.5) }); t.eq('lp', 8500); t.drive(1.8);
    } },
};
