import { TAU, V, V2, add, clamp, fmt, fposmod, hull, lathe, lerp, limb, mix, mul, norm, prism, quat, rad, setU, smooth, spin, spinDeg, sub, tube, worldAxis, worldPos } from './kit.js';
import { AsciiStage, AMBER, CIVIL, EMBER, PALE, RED, TEAL } from './stage.js';

export const ERAS = ['city', 'nusa', 'garuda', 'coexist', 'jets', 'mahapatih', 'fortress', 'zero_hour', 'last_stand'];

export class PrologueSets extends AsciiStage {
    // Sembilan era prolog.

    // --- 2028: Jakarta terbangun

    city() {
        Object.assign(this.light, { keyDir: V(-0.7, 0.35, 0.45), keyCol: mul(PALE, 0.62), rimCol: V(0.2, 0.23, 0.25), amb: 0.14, fog: V2(330, 820) });
        const walls = this.clay(V(0.5, 0.53, 0.56), { win: V2(5, 6), lit: 0.56, vcol: 0 });
        this.n.walls = [walls, this.clay(V(0.2, 0.21, 0.23), { win: V2(1, 1), vcol: 0, pool: 330 })];
        this.blocks(this.skyline(420, 66, 480, 128), walls);
        this.box(this.root, V(1200, 1, 1200), this.n.walls[1], V(0, -0.6, 0));
        this.n.stone = this.clay(V(0.95, 0.93, 0.88), { gain: 1, keyCol: mul(PALE, 1.1), amb: 0.2 });
        this.monas(this.root, this.n.stone, this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.1 }));
        for (const x of [-9, 9]) {
            this.drift(this.root, 34, { tint: (x < 0 ? AMBER : RED), box: V(3, 1, 420), vel: V(0, 0, 30 * -Math.sign(x)), dotSize: V2(2.4, 2.4), twinkle: 0 }, V(x, 1.5, 60));
        }
        for (const z of [-9, 9]) {
            this.drift(this.root, 40, { tint: AMBER, tintB: RED, box: V(620, 1, 3), vel: V(26 * Math.sign(z), 0, 0), dotSize: V2(2.4, 2.4), twinkle: 0 }, V(0, 1.5, z * 4));
        }
        this.drift(this.root, 90, { tint: PALE, box: V(700, 150, 20), dotSize: V2(1.5, 1.5), power: 0.55, twinkle: 0.8 }, V(0, 190, -420));
        this.n.data = this.drift(this.root, 130, { tint: TEAL, tintB: AMBER, box: V(300, 130, 220), vel: V(0, 7, 0), sway: V(3, 0, 3), dotSize: V2(1.7, 1.7), power: 0 }, V(0, 70, -30));
    }

    cityGo(t, k) {
        const a = lerp(-0.5, 0.3, k);
        this.look(V(Math.sin(a) * 235, lerp(15, 66, k), Math.cos(a) * 235), V(0, lerp(66, 58, k), 0), 38);
        const wave = Math.max(0, t - 0.8) * 34;
        setU(this.n.walls[0], 'wave', wave);
        setU(this.n.walls[1], 'wave', wave % 420);
        setU(this.n.data.material, 'power', smooth(3, 8, t) * 0.9);
    }

    // --- 2029: inti komputasi PT N.U.S.A

    nusa() {
        Object.assign(this.light, { keyDir: V(-0.45, 0.6, 0.6), keyCol: mul(PALE, 0.55), rimCol: mul(PALE, 0.12), amb: 0.09, lampPos: V(0, 21, -8), lampCol: TEAL, lampR: 34, fog: V2(70, 190) });
        const steel = this.clay(V(0.62, 0.65, 0.68));
        const dark = this.clay(V(0.3, 0.32, 0.35), { vcol: 0 });
        this.box(this.root, V(140, 1, 220), this.clay(V(0.3, 0.32, 0.35), { vcol: 0, pool: 46 }), V(0, -0.5, -40));
        const rack = this.clay(V(0.4, 0.43, 0.46), { win: V2(1.5, 1.9), lit: 0.42, vcol: 0, winA: mul(TEAL, 0.7), winB: mul(AMBER, 0.8) });
        const racks = [];
        for (let i = 0; i < 9; i++) {
            for (const s of [-1, 1]) {
                racks.push([V(s * 27, 0, 18 - i * 14), 9, 25, 9.5]);
                racks.push([V(s * 41, 0, 11 - i * 14), 9, 34, 9.5]);
            }
        }
        this.blocks(racks, rack);
        const core = this.node(this.root, V(0, 0, -8));
        lathe(core, steel, [[0, 0], [17, 0], [17, 1.6], [13, 1.7], [13, 3.2], [9, 3.4], [6, 8], [3.2, 10.5], [0, 10.6]], 24);
        lathe(core, steel, [[0, 32], [2.6, 32], [4.6, 34.5], [6.4, 38], [5, 44], [5, 70], [0, 70]], 24);
        for (let i = 0; i < 6; i++) {
            const a = TAU * i / 6;
            tube(core, steel, [V(Math.cos(a) * 14, 3, Math.sin(a) * 14), V(Math.cos(a) * 15.5, 20, Math.sin(a) * 15.5), V(Math.cos(a) * 5.5, 39, Math.sin(a) * 5.5)], 0.45, 5);
        }
        this.n.heart = this.clay(TEAL, { glow: 1, vcol: 0 });
        this.n.ball = this.ball(core, 5.6, this.n.heart, V(0, 21, 0), 18);
        this.n.rings = [];
        const bright = this.clay(PALE, { gain: 1.1, vcol: 0 });
        for (const e of [[8.6, 0.42], [10.9, 0.5], [13.2, 0.36]]) {
            const h = this.node(core, V(0, 21, 0));
            this.torus(h, e[0], e[1], bright);
            for (const s of [-1, 1]) {
                this.box(h, V(1.6, 1.6, 1.6), this.n.heart, V(mul(s, e[0]), 0, 0));
            }
            this.n.rings.push(h);
        }
        this.n.staff = [this.person(this.root, V(-9, 0, 13), 2.75, V(0.95, 0.94, 0.9)), this.person(this.root, V(-4, 0, 16.5), 3.5, V(0.6, 0.62, 0.64)), this.person(this.root, V(10.5, 0, 12), -2.7, V(0.95, 0.94, 0.9))];
        this.drift(this.root, 120, { tint: TEAL, tintB: PALE, box: V(24, 40, 24), vel: V(0, 9, 0), dotSize: V2(0.55, 0.55) }, V(0, 21, -8));
        this.label = 'N.U.S.A';
        this.labelAt = V(0, 35.6, 0);
    }

    nusaGo(t, k) {
        this.look(V(lerp(-19, 12, k), lerp(9, 17, k), lerp(60, 50, k)), V(0, lerp(18, 19.5, k), -8), 40);
        const on = smooth(0.4, 5, t);
        const beat = 0.86 + 0.14 * Math.sin(t * 2.3);
        setU(this.n.heart, 'gain', lerp(0.25, 1.35, on) * beat);
        this.n.ball.scale.copy(mul(V(1, 1, 1), lerp(0.4, 1, on) * (0.97 + 0.03 * Math.sin(t * 2.3))));
        this.all('lamp_col', mul(mul(TEAL, lerp(0.1, 0.85, on)), beat));
        for (let i = 0; i < 3; i++) {
            const h = this.n.rings[i];
            const s = mul(mul(t, [0.9, -0.63, 0.41][i]), lerp(0.35, 1, on));
            spin(h, V(0.5 + s, s * 0.7 + i, 0.3 * i + s * 0.3));
        }
        for (let i = 0; i < 3; i++) {
            const p = this.n.staff[i];
            spin(p.head, V(-0.28 + 0.08 * Math.sin(t * 0.7 + i), 0.25 * Math.sin(t * 0.45 + i * 2), 0));
            p.arms[1][0].rotation.x = -0.75 + 0.2 * Math.sin(t * 1.1 + i * 1.7);
            p.arms[1][1].rotation.x = -1.2 + 0.25 * Math.sin(t * 1.9 + i);
        }
    }

    // --- 2030: G.A.R.U.D.A membuka sayap

    garuda() {
        Object.assign(this.light, { keyDir: V(0.35, 0.55, 0.75), keyCol: V(0.95, 0.88, 0.74), rimCol: mul(AMBER, 0.2), amb: 0.1, lampPos: V(0, 3, 12), lampCol: mul(TEAL, 0.8), lampR: 20, fog: V2(300, 600) });
        const gold = this.clay(V(1, 0.82, 0.5));
        const plate = this.clay(V(0.5, 0.36, 0.17));
        const dark = this.clay(V(0.34, 0.35, 0.37));
        this.bird(this.root, gold, plate, dark);
        // sepuluh simpul konsorsium ASEAN mengalirkan data ke inti
        for (let i = 0; i < 10; i++) {
            const a = TAU * (i + 0.5) / 10;
            const p = V(Math.cos(a) * 44, -25 + Math.sin(a) * 5, Math.sin(a) * 24);
            this.ball(this.root, 1.1, this.n.core, p, 8);
            const l = this.beam(this.root, 0.32, 0.32, p.distanceTo(V(0, -9, 0)), TEAL, 0.95, 2);
            const h = l.parent;
            h.position.copy(p);
            h.quaternion.copy(quat(V(0, 1, 0), norm(sub(V(0, -9, 0), p))));
        }
        this.drift(this.root, 90, { tint: PALE, tintB: TEAL, box: V(170, 120, 60), vel: V(0, 2.5, 0), dotSize: V2(0.7, 0.7), power: 0.5, twinkle: 0.9 }, V(0, 0, -50));
        this.label = 'G.A.R.U.D.A';
        this.labelAt = V(0, -31, 10);
    }

    garudaGo(t, k) {
        const a = lerp(-0.34, 0.3, k);
        this.look(V(Math.sin(a) * 146, lerp(-14, 12, k), Math.cos(a) * 146), V(0, 2, 0), 38);
        let open = smooth(0.6, 5.5, t);
        open = open * open * (3 - 2 * open);
        this.birdPose(t, open);
        spin(this.n.head, V(0.08 * Math.sin(t * 0.8), lerp(0, -1, smooth(5, 7.5, t)) + 0.1 * Math.sin(t * 0.5), 0));
        const on = smooth(2, 4.5, t) * (0.88 + 0.12 * Math.sin(t * 3));
        setU(this.n.core, 'gain', lerp(0.15, 1.35, on));
        this.all('lamp_col', mul(mul(TEAL, on), 0.9));
    }

    // --- 2032: robot dan manusia di lini kerja yang sama

    coexist() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.62, 0.6), keyCol: V(0.95, 0.9, 0.82), rimCol: mul(PALE, 0.3), amb: 0.12, lampPos: V(0, 8.5, 1), lampCol: TEAL, lampR: 11, fog: V2(60, 330) });
        const steel = this.clay(V(0.55, 0.57, 0.6));
        const dark = this.clay(V(0.26, 0.28, 0.3), { vcol: 0 });
        this.box(this.root, V(220, 1, 120), this.clay(V(0.14, 0.15, 0.16), { vcol: 0, pool: 40 }), V(0, -0.5, -10));
        // meja kerja di antara keduanya, dengan inti android setengah jadi di atasnya
        hull(this.root, steel, [[5.6, 3.9, 2.6, 0.2], [6.2, 4.2, 2.9, 0.2]]);
        for (const s of [-1, 1]) {
            this.box(this.root, V(0.9, 5.6, 4), dark, V(s * 3, 2.7, 0));
        }
        this.n.core = this.node(this.root, V(0, 8.7, 0));
        this.n.glow = this.clay(TEAL, { glow: 1, vcol: 0, gain: 1.25 });
        this.ball(this.n.core, 0.95, this.n.glow, V(), 10);
        for (const r of [1.5, 2]) {
            this.torus(this.node(this.n.core), r, 0.13, this.clay(PALE, { gain: 1.2, vcol: 0 }));
        }
        lathe(this.root, steel, [[0, 6.2], [1.5, 6.2], [1.1, 6.7], [0.5, 6.9]], 10);
        this.n.bot = this.robot(this.root, 'C', V(6.6, 0, -0.6), -0.95, CIVIL);
        this.n.tech = this.person(this.root, V(-6.4, 0, -0.6), 0.95, V(0.98, 0.95, 0.88));
        this.box(this.n.tech.arms[0][1], V(1.9, 0.2, 2.5), this.clay(TEAL, { glow: 1, vcol: 0, gain: 0.75 }), V(0.6, -2.8, 0.7), V(50, 0, 0));
        // ban berjalan dan android pengangkut di belakang
        const crate = this.clay(V(0.42, 0.31, 0.17));
        const belt = this.clay(V(0.28, 0.29, 0.31));
        this.box(this.root, V(150, 0.9, 6), belt, V(0, 20.4, -36));
        for (let i = 0; i < 5; i++) {
            this.box(this.root, V(1, 20, 4.4), belt, V(-56 + i * 28, 10, -36));
        }
        this.n.crates = [];
        for (let i = 0; i < 8; i++) {
            const c = this.node(this.root, V(0, 20.9, -36));
            this.box(c, V(5, 4.2, 4.4), crate, V(0, 2.1, 0));
            this.box(c, V(5.2, 0.5, 4.6), dark, V(0, 2.1, 0));
            this.n.crates.push(c);
        }
        this.n.walkers = [];
        for (let i = 0; i < 3; i++) {
            const w = this.robot(this.root, 'C', V(0, 0, -22 - i * 24), Math.PI / 2, { ...CIVIL, ...{ gain: 0.62, amb: 0.05 } });
            this.box(w.rig.inner, V(5, 4, 4), crate, V(0, 7.6, 4.2));
            w.rig.armL.rotation.x = -1.35;
            w.rig.armR.rotation.x = -1.35;
            this.n.walkers.push(w);
        }
        const sky = [];
        for (let i = 0; i < 34; i++) {
            sky.push([V(-190 + i * 11.5, -20, this.rng.randfRange(-230, -180)), 10, this.rng.randfRange(34, 104), 14]);
        }
        this.blocks(sky, this.clay(V(0.26, 0.28, 0.31), { win: V2(4.4, 5.6), lit: 0.3, vcol: 0, winA: mul(AMBER, 0.6), winB: mul(TEAL, 0.6) }));
        this.drift(this.root, 60, { tint: TEAL, tintB: PALE, box: V(4.5, 8, 4.5), vel: V(0, 2.4, 0), dotSize: V2(0.24, 0.24), power: 0.9 }, V(0, 11, 0));
    }

    coexistGo(t, k) {
        this.look(V(lerp(-11, 11, k), lerp(8.5, 12, k), lerp(34, 28, k)), V(0, 7.7, -1), 37);
        for (let i = 0; i < 8; i++) {
            this.n.crates[i].position.x = fposmod(i * 14 + t * 4.2, 112) - 56;
        }
        this.n.core.rotation.y = t * 0.8;
        this.n.core.position.y = 8.9 + 0.18 * Math.sin(t * 1.3);
        for (let i = 0; i < 2; i++) {
            spin(this.n.core.children[1 + i], V(add(mul(t, [1.1, -0.8][i]), 0.7), 0, mul(t, [0.4, 0.7][i])));
        }
        const beat = 0.85 + 0.15 * Math.sin(t * 2.6);
        setU(this.n.glow, 'gain', 1.3 * beat);
        this.all('lamp_col', mul(mul(TEAL, 0.95), beat));
        const rig = this.n.bot.rig;
        spin(rig.armL, V(-1.05 + 0.12 * Math.sin(t * 1.7), 0, 0.16 + 0.08 * Math.sin(t * 2.3)));
        spin(rig.armR, V(-1.05 + 0.12 * Math.sin(t * 1.7 + 1.9), 0, -0.16 - 0.08 * Math.sin(t * 2)));
        spin(rig.inner, V(0.08 + 0.02 * Math.sin(t * 0.9), 0, 0));
        // keduanya saling menoleh di tengah pekerjaan
        const meet = smooth(0.52, 0.6, k) * (1 - smooth(0.86, 0.94, k));
        spin(rig.head, V(0.32 * (1 - meet), 0.12 * Math.sin(t * 0.5) * (1 - meet), 0.1 * meet));
        const p = this.n.tech;
        spin(p.head, V(0.36 * (1 - meet), 0.1 * Math.sin(t * 0.6), -0.08 * meet));
        spin(p.arms[0][0], V(-0.5, 0, -0.1));
        p.arms[0][1].rotation.x = -1.1;
        spin(p.arms[1][0], V(-1 + 0.1 * Math.sin(t * 2.2), 0, 0.1));
        spin(p.arms[1][1], V(-0.7 + 0.14 * Math.sin(t * 3.1), 0, 0.1));
        for (let i = 0; i < 3; i++) {
            const w = this.n.walkers[i];
            w.group.position.x = fposmod(i * 47 + t * (6.5 + i * 0.6), 150) - 75;
            this.stride(w.rig, t * 4.4 + i * 1.9, 0.5);
        }
    }

    // --- 2039: jet tempur di atas kota

    jet(host) {
        const g = this.node(host);
        const skin = this.clay(V(0.74, 0.77, 0.8));
        const dark = this.clay(V(0.34, 0.36, 0.4));
        // hidung menghadap +z
        hull(g, skin, [[-11, 2, 1.1], [-4, 2.7, 1.5], [4, 2.3, 1.5], [10, 1.4, 1.1, 0.3, 0, -0.1], [16, 0.6, 0.5, 0.3, 0, -0.2], [19.5, 0.08, 0.08, 0.3, 0, -0.3]], V(), V(), 'z');
        hull(g, this.clay(AMBER, { gain: 0.9, vcol: 0 }), [[4, 0.4, 0.3, 0.4, 0, 1.4], [6.5, 0.85, 0.85, 0.4, 0, 1.5], [9.5, 0.75, 0.6, 0.4, 0, 1.15], [12, 0.15, 0.1, 0.4, 0, 0.7]], V(), V(), 'z');
        for (const s of [-1, 1]) {
            prism(g, skin, [V2(s * 2, 7), V2(s * 14, -5), V2(s * 14, -7.6), V2(s * 9, -7), V2(s * 2, -8.6)], 0.45, V(0, -0.2, 0), V(), 0.12, 'y');
            prism(g, skin, [V2(s * 1.8, -8.5), V2(s * 7.6, -12.6), V2(s * 7.4, -14.4), V2(s * 1.8, -13)], 0.35, V(0, -0.2, 0), V(), 0.1, 'y');
            prism(g, dark, [V2(-5.5, 0), V2(-10.5, 6.2), V2(-13, 6.2), V2(-12, 0)], 0.35, V(s * 2, 0.9, 0), V(0, 0, -s * 24), 0.1, 'x');
            hull(g, dark, [[-8, 0.9, 0.9], [5.5, 1, 1.1], [6.6, 1, 0.7]], V(s * 2.5, -0.5, 0), V(), 'z');
            hull(g, dark, [[-2, 0.28, 0.28], [2.5, 0.28, 0.28], [3.6, 0.05, 0.05]], V(s * 8.5, -0.9, -3), V(), 'z');
        }
        const burn = [];
        for (const s of [-1, 1]) {
            this.ball(g, 0.95, this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.3 }), V(s * 1.25, 0, -11.2), 8);
            const f = this.beam(g, 1.15, 0.1, 13, mul(EMBER, 1.2), 1);
            let h = f.parent;
            h.position.copy(V(s * 1.25, 0, -11));
            h.rotation.x = rad(-90);
            burn.push(h);
            const tr = this.beam(g, 0.35, 0.9, 95, PALE, 0.34);
            h = tr.parent;
            h.position.copy(V(s * 14, -0.2, -7));
            h.rotation.x = rad(-90);
        }
        return { g: g, burn: burn };
    }

    jets() {
        Object.assign(this.light, { keyDir: V(0.55, 0.62, 0.5), keyCol: V(0.84, 0.88, 0.92), rimCol: V(0.3, 0.33, 0.36), amb: 0.16, fog: V2(260, 560) });
        this.n.jets = [];
        for (let i = 0; i < 3; i++) {
            this.n.jets.push(this.jet(this.root));
        }
        this.drift(this.root, 900, { tint: mul(AMBER, 0.8), tintB: mul(PALE, 0.8), box: V(420, 1, 560), vel: V(0, 0, -62), dotSize: V2(1.7, 1.7), power: 0.7, twinkle: 0.3 }, V(0, -95, 60));
        this.drift(this.root, 46, { tint: mul(PALE, 0.5), box: V(300, 60, 460), vel: V(0, 0, -150), dotSize: V2(0.5, 30), power: 0.5, twinkle: 0 }, V(0, -6, 0));
        this.drift(this.root, 60, { tint: PALE, box: V(700, 260, 30), dotSize: V2(1.4, 1.4), power: 0.5, twinkle: 0.8 }, V(0, 120, -420));
        this.n.beams = [];
        for (let i = 0; i < 4; i++) {
            const b = this.beam(this.root, 1.5, 15, 170, V(0.75, 0.8, 0.85), 0.2).parent;
            b.position.copy(V(-150 + i * 95, -95, -210));
            this.n.beams.push(b);
        }
        this.n.flash = this.ball(this.root, 1, this.clay(EMBER, { glow: 1, vcol: 0, gain: 1.4 }), V(), 10);
        const ms = this.node(this.root);
        hull(ms, this.clay(PALE), [[-2.6, 0.4, 0.4], [2.4, 0.4, 0.4], [4.2, 0.05, 0.05]], V(), V(), 'z');
        const tr = this.beam(ms, 0.6, 1.6, 44, EMBER, 0.95).parent;
        tr.position.z = -2.4;
        tr.rotation.x = rad(-90);
        this.n.missile = ms;
    }

    jetsGo(t, k) {
        const a = lerp(0.72, -0.62, k);
        this.look(V(Math.sin(a) * 60, lerp(22, 60, k), Math.cos(a) * 60), V(0, -1, lerp(0, -6, k)), 42);
        for (let i = 0; i < 3; i++) {
            const j = this.n.jets[i];
            const ph = t * 0.55 - i * 0.5;
            j.g.position.copy(add([V(0, 0, 10), V(-27, -7, -20), V(27, 3, -24)][i], V(4 * Math.sin(ph), 1.6 * Math.sin(t * 0.9 + i * 2.1), 2 * Math.sin(t * 0.4 + i))));
            spin(j.g, V(-0.05 * Math.sin(t * 0.9 + i * 2.1), 0.1 * Math.cos(ph), -0.42 * Math.cos(ph)));
            for (const f of j.burn) {
                f.scale.copy(V(1, 0.75 + 0.35 * Math.abs(Math.sin(t * 31 + i * 2 + f.position.x)), 1));
            }
        }
        for (let i = 0; i < 4; i++) {
            const b = this.n.beams[i];
            spin(b, V(0.3 * Math.sin(t * 0.37 + i * 1.9), 0, 0.5 * Math.sin(t * 0.29 + i * 1.3)));
        }
        // kilatan di cakrawala dan rudal yang dilepas pesawat pemimpin
        const c = t % 3.1;
        this.n.flash.position.copy(V(-130 + 90 * ((Math.floor(t / 3.1) * 1.618) % 1) * 3, -78, -170));
        this.n.flash.scale.copy(mul(V(1, 1, 1), (0.01 + 20 * Math.exp(-c * 5) * smooth(0, 0.06, c))));
        const m = (t + 5) % 9 - 1;
        this.n.missile.visible = m > 0 && m < 2.6;
        if (m > 0) {
            const j = this.n.jets[0].g;
            this.n.missile.position.copy(add(j.position.clone(), V(8.5, -1.5 - 5 * Math.min(m, 0.8), -3 + 95 * m * m)));
        }
    }

    // --- 2040: Protokol Mahapatih, robot pekerja menjadi prajurit

    mahapatih() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.6, 0.6), keyCol: mul(PALE, 0.62), rimCol: mul(PALE, 0.55), amb: 0.09, lampR: 15, fog: V2(46, 120) });
        const steel = this.clay(V(0.6, 0.62, 0.65));
        const dark = this.clay(V(0.3, 0.32, 0.35), { vcol: 0 });
        this.box(this.root, V(160, 1, 160), this.clay(V(0.24, 0.25, 0.27), { vcol: 0, pool: 34 }), V(0, -2, -30));
        lathe(this.root, steel, [[0, -1.5], [9.5, -1.5], [9.5, -0.6], [8, 0], [0, 0]], 20);
        for (const s of [-1, 1]) {
            this.box(this.root, V(2, 34, 2.6), steel, V(s * 13, 15, -5));
            for (let i = 0; i < 6; i++) {
                this.box(this.root, V(2.6, 0.7, 3.2), this.clay(AMBER, { vcol: 0, gain: 0.8 }), V(s * 13, 2 + i * 5, -5));
            }
        }
        this.box(this.root, V(30, 2.4, 3), steel, V(0, 27, -5));
        for (const x of [-3, 0, 3]) {
            tube(this.root, dark, [V(x, 27, -5), V(x * 1.6, 21, -5.5), V(x * 0.5, 12, -2.4)], 0.32, 5);
        }
        this.n.old = this.robot(this.root, 'C', V(), 0, CIVIL);
        this.n.new_ = this.robot(this.root, 'A', V(), 0, { gain: 3 });
        for (const r of [this.n.old, this.n.new_]) {
            spin(r.rig.armL, V(-0.12, 0, -0.16));
            spin(r.rig.armR, V(-0.12, 0, 0.16));
        }
        this.n.ring = this.node(this.root);
        this.n.scan = this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.1 });
        this.torus(this.n.ring, 6.6, 0.22, this.n.scan);
        this.torus(this.n.ring, 7.6, 0.12, this.n.scan);
        this.n.arms = [];
        for (const s of [-1, 1]) {
            const b = this.node(this.root, V(s * 12.5, 0, 3));
            lathe(b, steel, [[0, -1.5], [2.4, -1.5], [2, 1.5], [0, 1.8]], 10);
            const up = this.node(b, V(0, 1.5, 0));
            const lo = this.node(this.root);
            for (const e of [[up, 9, 1.15], [lo, 9, 0.85]]) {
                limb(e[0], this.clay(V(0.95, 0.72, 0.34)), V(), V(0, e[1], 0), e[2], mul(e[2], 0.65));
                this.ball(e[0], mul(e[2], 1.25), dark, V(), 10);
            }
            const tip = this.ball(this.root, 0.5, this.clay(V(1, 1, 1), { glow: 1, vcol: 0, gain: 1.4 }), V(), 8);
            const sp = this.drift(this.root, 40, { tint: AMBER, tintB: V(1, 1, 1), box: V(5, 7, 5), vel: V(-s * 2, -15, 3), sway: V(1, 0, 1), dotSize: V2(0.28, 0.28), twinkle: 0.6 });
            this.n.arms.push([b, up, lo, tip, sp, s]);
        }
        // barisan tubuh lain menunggu di belakang
        for (let i = 0; i < 4; i++) {
            const r = this.robot(this.root, 'A', V([-24, 24, -21, 21][i], -1.5, [-20, -20, -46, -46][i]), 0, { gain: 1.6, eye: V(0.35, 0.08, 0.06) });
            r.rig.head.rotation.x = 0.4;
        }
    }

    mahapatihGo(t, k) {
        const a = lerp(-0.62, 0.36, k);
        const close = smooth(0.72, 1, k);
        const r = lerp(43, 25, close);
        this.look(V(Math.sin(a) * r, lerp(lerp(6, 11, k), 11.5, close), Math.cos(a) * r), V(0, lerp(8, 10.4, close), 0), 38);
        const y = lerp(-0.6, 15.5, smooth(0.1, 0.78, k));
        for (const m of this.n.old.paint) {
            setU(m, 'clip', V2(y, -1));
        }
        for (const m of this.n.new_.paint) {
            setU(m, 'clip', V2(y, 1));
        }
        this.n.ring.position.y = y;
        this.n.ring.rotation.y = t;
        this.n.ring.visible = y < 15;
        const work = y > 0 && y < 14;
        const flick = (work ? (0.55 + 0.45 * Math.sin(t * 47) * Math.sin(t * 29)) : 0);
        for (const e of this.n.arms) {
            const s = e[5];
            const on = work && Math.sin(t * 1.7 + s) > -0.45;
            let at = V(s * (2.7 + 0.5 * Math.sin(t * 2.3 + s)), clamp(y, 1, 12.5) + 0.7 * Math.sin(t * 3.1 + s), 2.4);
            if (!work) {
                at = V(s * 11, 14, 6);
            }
            const was = (this.n[fmt('at%d', s)] ?? at);
            at = mix(was, at, 0.3);
            this.n[fmt('at%d', s)] = at;
            this.reach(e[1], e[2], V(s * 12.5, 1.5, 3), at, 9, V(s * 0.4, 1, 0.5));
            e[3].position.copy(at);
            e[3].visible = on;
            e[4].position.copy(add(at, V(0, -3, 0)));
            e[4].visible = on;
        }
        const hot = this.n.arms[(Math.sin(t * 1.7 - 1) > -0.45 ? 0 : 1)];
        this.all('lamp_pos', add(hot[3].position.clone(), V(0, 0, 2.5)));
        this.all('lamp_col', mul(mul(V(1, 0.85, 0.6), flick), 1.3));
        // mata merah menyala setelah cincin melewati kepala
        const wake = smooth(0.8, 0.86, k);
        setU(this.n.new_.paint[1], 'gain', lerp(0.3, 1.35, wake));
        this.n.new_.rig.head.rotation.x = lerp(0.42, 0, wake);
        this.n.old.rig.head.rotation.x = 0.42;
    }

    // --- 2043: batalion besi di gerbang benteng

    fortress() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.62, 0.5), keyCol: mul(PALE, 0.8), rimCol: V(0.2, 0.21, 0.23), amb: 0.1, fog: V2(44, 230) });
        const stone = this.clay(V(0.36, 0.37, 0.39), { vcol: 0 });
        const steel = this.clay(V(0.7, 0.72, 0.74));
        this.box(this.root, V(300, 1, 400), this.clay(V(0.16, 0.17, 0.18), { vcol: 0, rimCol: V() }), V(0, -0.5, -80));
        for (const s of [-1, 1]) {
            this.box(this.root, V(90, 46, 16), stone, V(s * 72, 23, -110));
            hull(this.root, stone, [[0, 15, 13, 0.2], [44, 12, 11, 0.2], [50, 14.5, 13, 0.2], [58, 14.5, 13, 0.2]], V(s * 34, 0, -104));
            hull(this.root, steel, [[58, 9, 8, 0.2], [66, 7, 6, 0.2]], V(s * 34, 0, -104));
            for (let i = 0; i < 3; i++) {
                this.box(this.root, V(5.5, 1.6, 0.6), this.clay(AMBER, { glow: 1, vcol: 0 }), V(s * 34, 16 + i * 11, -91.5));
            }
            for (let i = 0; i < 7; i++) {
                this.box(this.root, V(5, 5, 17), stone, V(s * (56 + i * 11), 48, -110));
            }
        }
        this.box(this.root, V(56, 12, 18), stone, V(0, 50, -110));
        this.box(this.root, V(40, 2.4, 1), this.clay(RED, { glow: 1, vcol: 0, gain: 0.85 }), V(0, 46.5, -100.5));
        // cahaya dari dalam gerbang membingkai kepala barisan
        this.box(this.root, V(58, 46, 0.5), this.clay(mul(PALE, 0.17), { glow: 1, vcol: 0, fog: V2(900, 1500) }), V(0, 23, -132));
        this.n.marks = [];
        for (let i = 0; i < 10; i++) {
            for (const x of [-13, 13]) {
                this.n.marks.push([this.box(this.root, V(0.6, 0.2, 7), this.clay(mul(PALE, 0.6), { vcol: 0 }), V(x, 0.1, 0)), i * 16]);
            }
        }
        this.n.beams = [];
        for (const s of [-1, 1]) {
            const b = this.beam(this.root, 1.6, 20, 150, PALE, 0.5).parent;
            b.position.copy(V(s * 34, 66, -100));
            this.n.beams.push(b);
        }
        const spots = [];
        for (let row = 0; row < 9; row++) {
            for (const x of [-30, -19.5, -9, 9, 19.5, 30]) {
                spots.push(V(x, 0, -2 - row * 13));
            }
        }
        this.n.lead = this.legion('B', spots, { gain: 2.7 });
        this.n.chief = this.robot(this.root, 'A', V(0, 0, 13), 0, { gain: 3, amb: 0.2, fog: V2(400, 900) });
        this.drift(this.root, 80, { tint: mul(PALE, 0.6), box: V(80, 7, 120), vel: V(5, 0.6, 7), dotSize: V2(0.35, 0.35), power: 0.6 }, V(0, 3, -20));
    }

    // Kamera berjalan mundur bersama barisan; yang bergeser marka jalannya.
    fortressGo(t, k) {
        this.look(V(lerp(-13, 11, k), lerp(4, 17, k), lerp(43, 47, k)), V(0, lerp(12, 9, k), 6), 40);
        const ph = t * 4.6;
        const rig = this.n.lead.rig;
        this.stride(rig, ph, 0.62);
        spin(rig.armR, V(-0.95, 0, 0));
        spin(rig.armL, V(0.45 * Math.sin(ph), 0, -0.05));
        const c = this.n.chief.rig;
        this.stride(c, ph, 0.58);
        spin(c.armL, V(-0.28 + 0.16 * Math.sin(ph), 0, -0.1));
        spin(c.armR, V(-0.28 - 0.16 * Math.sin(ph), 0, 0.1));
        // komandan menoleh ke arah penonton
        c.head.rotation.y = 0.32 * smooth(0.66, 0.74, k);
        this.march(this.n.lead);
        for (const e of this.n.marks) {
            e[0].position.z = 45 - fposmod(add(e[1], ph / TAU * 6.6), 160);
        }
        for (let i = 0; i < 2; i++) {
            spin(this.n.beams[i], V(0.75 + 0.18 * Math.sin(t * 0.5 + i * 2), 0, (0.42 * Math.sin(t * 0.42 + i * Math.PI))));
        }
    }

    // --- 2044: Jakarta terbakar

    zeroHour() {
        Object.assign(this.light, { keyDir: V(-0.6, 0.35, -0.35), keyCol: mul(EMBER, 0.9), rimCol: mul(EMBER, 0.7), amb: 0.13, lampR: 30, fog: V2(240, 620) });
        const wall = this.clay(V(0.36, 0.33, 0.32), { win: V2(5, 6), lit: 0.04, burn: 0.8, vcol: 0, winA: EMBER, winB: AMBER, rimCol: mul(EMBER, 0.2), keyCol: mul(EMBER, 0.35) });
        const list = [];
        for (let i = 0; i < 46; i++) {
            const z = this.rng.randfRange(-330, -120);
            const x = this.rng.randfRange(-1, 1) * (70 - z * 0.42);
            if (Math.abs(x + 34) < 24 && z > -230) {
                continue;
            }
            const h = this.rng.randfRange(24, 105);
            list.push([V(x, 0, z), this.rng.randfRange(16, 30), h, 20]);
            if (this.rng.randf() < 0.5) {
                list.push([V(x + this.rng.randfRange(-5, 5), h, z), 8, this.rng.randfRange(4, 16), 8]);
            }
        }
        this.blocks(list, wall);
        this.box(this.root, V(900, 1, 900), this.clay(V(0.3, 0.24, 0.2), { vcol: 0, pool: 60, rimCol: V() }), V(0, -0.5, -200));
        const m = this.monas(this.root, this.clay(V(0.95, 0.85, 0.76), { amb: 0.4 }), this.clay(EMBER, { glow: 1, vcol: 0, gain: 1.2 }));
        m.position.copy(V(-46, 0, -215));
        spinDeg(m, V(0, 20, 11));
        const rubble = this.clay(V(0.46, 0.42, 0.4), { vcol: 0 });
        for (let i = 0; i < 46; i++) {
            const s = this.rng.randfRange(1, 4.4);
            this.box(this.root, V(s * 1.5, s, s * 1.2), rubble, V(this.rng.randfRange(-40, 40), s * 0.2, this.rng.randfRange(-46, 14)), V(this.rng.randfRange(-40, 40), this.rng.randfRange(0, 180), this.rng.randfRange(-40, 40)));
        }
        this.n.fires = [];
        for (const p of [V(-19, 0, -26), V(26, 0, -52), V(-44, 0, -84), V(58, 0, -120)]) {
            const s = 1 + Math.abs(p.z) * 0.02;
            this.drift(this.root, 70, { tint: EMBER, tintB: AMBER, box: mul(V(9, 17, 5), s), vel: mul(V(1.5, 15, 0), s), sway: mul(V(1.6, 0, 0), s), dotSize: mul(V2(1.5, 1.5), s), twinkle: 0.5 }, add(p, V(0, 7.5 * s, 0)));
        }
        this.drift(this.root, 150, { tint: EMBER, tintB: AMBER, box: V(80, 44, 60), vel: V(6, 7, 0), sway: V(3, 0, 2), dotSize: V2(0.36, 0.36), twinkle: 0.7 }, V(0, 20, -8));
        this.n.hero = this.robot(this.root, 'A', V(4.6, 0.4, 0), -0.75, { gain: 3, amb: 0.3 });
        this.n.squad = [];
        for (let i = 0; i < 4; i++) {
            this.n.squad.push(this.robot(this.root, 'B', V(0, 0, [-24, -34, -46, -60][i]), -Math.PI / 2, { gain: 2.6 }));
        }
        this.n.shots = this.drift(this.root, 12, { tint: AMBER, tintB: RED, box: V(130, 3, 34), vel: V(-170, 0, 0), dotSize: V2(0.4, 9), twinkle: 0 }, V(-20, 9, -40));
        this.n.muzzle = this.ball(this.root, 1, this.clay(V(1, 0.86, 0.5), { glow: 1, vcol: 0, gain: 1.4 }), V(), 8);
        this.n.tracer = this.beam(this.root, 0.16, 0.04, 34, AMBER, 0.9).parent;
    }

    zeroHourGo(t, k) {
        const a = lerp(0.5, -0.12, k);
        this.look(V(Math.sin(a) * lerp(42, 25, k), lerp(12, 7.5, k), Math.cos(a) * lerp(42, 25, k)), V(lerp(-1, 3, k), lerp(11.5, 9.2, k), -4), 42);
        const rig = this.n.hero.rig;
        const turn = smooth(0.8, 0.88, k);
        const c = t % 2.6;
        const fire = c < 1.1 && turn < 0.5 && t > 1;
        const kick = (fire ? Math.abs(Math.sin(t * 34)) : 0);
        spin(rig.armR, mul(V(-1.42 + 0.05 * kick, 0.18 * Math.sin(t * 0.8), 0), (1 - 0.45 * turn)));
        spin(rig.armL, mul(V(-1.1, 0, 0.05), (1 - 0.45 * turn)));
        rig.inner.rotation.y = 0.18 * Math.sin(t * 0.8) * (1 - turn);
        rig.inner.position.y = 0.12 * Math.sin(t * 1.6);
        spin(rig.head, V(-0.05, lerp(0.12 * Math.sin(t * 0.8), 0.72, turn), 0));
        const mz = rig.muzzle;
        const on = fire && kick > 0.45;
        this.n.muzzle.visible = on;
        this.n.tracer.visible = on;
        if (on) {
            const at = worldPos(mz);
            const dir = norm(worldAxis(mz, 'z'));
            this.n.muzzle.position.copy(add(at, mul(dir, 0.8)));
            this.n.muzzle.scale.copy(mul(V(1, 1, 1), (0.4 + 0.5 * kick)));
            this.n.tracer.position.copy(at);
            this.n.tracer.quaternion.copy(quat(V(0, 1, 0), dir));
        }
        const glow = 0.55 + 0.25 * Math.sin(t * 7.3) * Math.sin(t * 4.1 + 1);
        this.all('lamp_pos', (on ? worldPos(mz) : V(-17, 9, -20)));
        this.all('lamp_col', (on ? mul(V(1, 0.8, 0.45), 0.7) : mul(EMBER, glow)));
        setU(this.n.shots.material, 'power', (t % 1.7 < 0.8 ? 1 : 0));
        for (let i = 0; i < 4; i++) {
            const w = this.n.squad[i];
            w.group.position.x = 60 - fposmod(i * 31 + t * 6, 124);
            this.stride(w.rig, t * 4.4 + i * 1.7, 0.55);
            w.rig.armR.rotation.x = -1.25;
        }
    }

    // --- 2045: Mayor Gibran di atas Bandung

    lastStand() {
        Object.assign(this.light, { keyDir: V(-0.35, 0.3, -0.75), keyCol: V(1, 0.76, 0.45), rimCol: mul(V(0.95, 0.66, 0.34), 0.8), amb: 0.12, fog: V2(700, 1300) });
        const rock = this.clay(V(0.3, 0.28, 0.26), { rimCol: mul(EMBER, 0.25) });
        hull(this.root, rock, [[-34, 40, 26, 0.35, 3, 8], [-16, 26, 17, 0.35, 2, 4], [-5, 17, 11, 0.4, 1, 1], [-1.2, 10, 7.5, 0.45], [0, 7.4, 5.4, 0.45]]);
        for (let i = 0; i < 16; i++) {
            const s = this.rng.randfRange(0.8, 2.6);
            const a = this.rng.randf() * TAU;
            this.ball(this.root, s, rock, V(Math.cos(a) * this.rng.randfRange(7, 15), -1.4 - s * 0.2, Math.sin(a) * this.rng.randfRange(5, 10)), 5);
        }
        for (let i = 0; i < 3; i++) {
            this.ridge([-560, -430, -330][i], [22, -4, -34][i], [34, 26, 18][i], i * 2.3 + 0.7, this.clay([V(0.42, 0.3, 0.22), V(0.2, 0.15, 0.12), V()][i], { vcol: 0, amb: 0.7, keyCol: V(), rimCol: V() }));
        }
        this.n.sun = this.ball(this.root, 62, this.clay(V(1, 0.74, 0.36), { glow: 1, vcol: 0 }), V(212, 0, -640), 24);
        this.n.halo = [];
        for (let i = 0; i < 3; i++) {
            this.n.halo.push(this.ball(this.root, 104 + i * 62, this.clay(mul(EMBER, [0.42, 0.24, 0.13][i]), { glow: 1, vcol: 0 }), V(212 + i * 50, 0, -760 - i * 160), 24));
        }
        // lampu terakhir Kota Bandung di lembah
        this.drift(this.root, 520, { tint: AMBER, tintB: PALE, box: V(520, 3, 190), dotSize: V2(2.5, 2.5), power: 0.85, twinkle: 0.55 }, V(0, -64, -240));
        this.drift(this.root, 60, { tint: PALE, box: V(900, 260, 20), dotSize: V2(3, 3), power: 0.5, twinkle: 0.9 }, V(0, 300, -700));
        this.drift(this.root, 70, { tint: EMBER, tintB: AMBER, box: V(60, 30, 40), vel: V(9, 1.6, 0), sway: V(0, 1.5, 2), dotSize: V2(0.24, 0.24), twinkle: 0.6 }, V(0, 10, -4));
        this.n.hero = this.gibran(this.root);
        this.n.hero.g.rotation.y = Math.PI + 0.15;
    }

    lastStandGo(t, k) {
        const a = lerp(0.5, -0.33, k);
        const r = lerp(36, 24, smooth(0, 1, k));
        this.look(V(Math.sin(a) * r, lerp(12.5, 9.2, k), Math.cos(a) * r), V(0, lerp(8.2, 8.6, k), 0), 38);
        const rise = smooth(0, 1, k);
        this.n.sun.position.y = lerp(-30, 66, rise);
        for (const h of this.n.halo) {
            h.position.y = lerp(-40, 70, rise);
        }
        const g = this.n.hero;
        g.up.position.y = 0.09 * Math.sin(t * 1.5);
        g.up.rotation.x = 0.012 * Math.sin(t * 1.5);
        spin(g.head, V(lerp(0.3, -0.06, smooth(0.3, 0.55, k)), lerp(0, 0.62, smooth(0.58, 0.8, k)), 0));
        this.scarf(g, t);
    }
}
