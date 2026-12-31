import { TAU, V, V2, add, clamp, fposmod, hull, lerp, limb, mul, prism, smooth, spin, sub, tube } from './kit.js';
import { AsciiStage, AMBER, EMBER, PALE, RED } from './stage.js';


export class SurvivalSets extends AsciiStage {
    // Pembuka Survival: Jakarta jatuh, seorang warga lari ke Monas, lalu berbalik melawan.

    // Kota yang terbakar dilihat dari jauh; 1 unit = 1 m.
    burning(n, near, far, tall) {
        const wall = this.clay(V(0.36, 0.33, 0.32), { win: V2(5, 6), lit: 0.05, burn: 0.95, vcol: 0, winA: EMBER, winB: AMBER, rimCol: mul(EMBER, 0.25), keyCol: mul(EMBER, 0.4) });
        this.blocks(this.skyline(n, near, far, tall), wall);
    }

    // --- kota jatuh

    city() {
        Object.assign(this.light, { keyDir: V(-0.6, 0.3, 0.5), keyCol: mul(EMBER, 0.8), rimCol: mul(EMBER, 0.6), amb: 0.12, fog: V2(300, 760) });
        this.burning(360, 70, 470, 118);
        this.box(this.root, V(1200, 1, 1200), this.clay(V(0.34, 0.24, 0.18), { vcol: 0, pool: 380, rimCol: V() }), V(0, -0.6, 0));
        this.monas(this.root, this.clay(V(0.95, 0.88, 0.8), { amb: 0.5, keyCol: mul(PALE, 0.9) }), this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.2 }));
        for (let i = 0; i < 9; i++) {
            const a = TAU * i / 9 + 0.3;
            const p = mul(V(Math.cos(a), 0, Math.sin(a)), this.rng.randfRange(80, 230));
            this.drift(this.root, 46, { tint: EMBER, tintB: AMBER, box: V(26, 60, 26), vel: V(6, 34, 0), sway: V(5, 0, 3), dotSize: V2(3.4, 3.4), twinkle: 0.5 }, add(p, V(0, 32, 0)));
            this.drift(this.root, 26, { tint: V(0.3, 0.25, 0.22), box: V(60, 150, 40), vel: V(16, 26, 0), sway: V(8, 0, 6), dotSize: V2(17, 17), power: 0.34, twinkle: 0 }, add(p, V(26, 120, 0)));
        }
        this.drift(this.root, 160, { tint: EMBER, tintB: AMBER, box: V(520, 190, 460), vel: V(14, 12, 0), sway: V(6, 0, 4), dotSize: V2(1.5, 1.5), twinkle: 0.7 }, V(0, 95, 0));
        // kapal pengangkut robot menyapu kota dengan lampu sorot
        this.n.ships = [];
        for (let i = 0; i < 4; i++) {
            const s = this.node(this.root);
            const shell = this.clay(V(0.42, 0.44, 0.48), { rimCol: mul(RED, 0.6) });
            hull(s, shell, [[-26, 5, 3], [-14, 11, 5], [8, 10, 5], [22, 4, 2.4], [27, 1, 1]], V(), V(), 'z');
            for (const x of [-1, 1]) {
                prism(s, shell, [V2(x * 8, 8), V2(x * 24, -8), V2(x * 24, -14), V2(x * 8, -12)], 1.4, V(), V(), 0.2, 'y');
                this.ball(s, 2, this.clay(RED, { glow: 1, vcol: 0, gain: 1.3 }), V(x * 23, 0, -12), 8);
            }
            const b = this.beam(s, 2, 20, 150, PALE, 0.42).parent;
            b.rotation.x = Math.PI;
            this.n.ships.push([s, b]);
        }
    }

    cityGo(t, k) {
        const a = lerp(-0.42, -0.08, k);
        this.look(V(Math.sin(a) * 330, lerp(120, 96, k), Math.cos(a) * lerp(360, 300, k)), V(0, 46, 0), 40);
        for (let i = 0; i < 4; i++) {
            const e = this.n.ships[i];
            e[0].position.copy(V(add([-150, 120, -40, 190][i], mul(t, [16, -13, 11, -15][i])), [128, 146, 168, 120][i], [40, 20, -150, -90][i]));
            e[0].rotation.y = [1.4, -1.5, 1.3, -1.6][i];
            spin(e[1], V(Math.PI + 0.32 * Math.sin(t * 1.1 + i), 0, 0.4 * Math.sin(t * 0.9 + i * 2)));
        }
    }

    // --- lari

    road(len, half) {
        this.box(this.root, V(half * 2, 1, len), this.clay(V(0.2, 0.19, 0.19), { vcol: 0, rimCol: V(), fog: V2(40, 210) }), V(0, -0.5, 0));
    }

    flee() {
        Object.assign(this.light, { keyDir: V(0.5, 0.55, 0.65), keyCol: mul(V(1, 0.82, 0.6), 0.85), rimCol: mul(EMBER, 0.9), amb: 0.12, lampR: 60, fog: V2(70, 260) });
        this.road(620, 34);
        const steel = this.clay(V(0.5, 0.5, 0.52));
        const paint = this.clay(mul(PALE, 0.6), { vcol: 0 });
        this.n.pass = [];
        for (let i = 0; i < 16; i++) {
            this.n.pass.push([this.box(this.root, V(1.2, 0.2, 9), paint, V(0, 0.1, 0)), i * 20]);
        }
        for (let i = 0; i < 8; i++) {
            for (const s of [-1, 1]) {
                const p = this.node(this.root, V(s * 34, 0, 0));
                tube(p, steel, [V(0, 0, 0), V(0, 30, 0), V(-s * 4, 34, 0), V(-s * 9, 34, 0)], 0.55, 6);
                this.box(p, V(4.6, 0.8, 2), this.clay(AMBER, { glow: 1, vcol: 0, gain: (i % 3 ? 0.9 : 0.12) }), V(-s * 9, 33.4, 0));
                this.n.pass.push([p, i * 40 + (s > 0 ? 20 : 0)]);
            }
        }
        const dark = this.clay(V(0.36, 0.34, 0.34));
        for (let i = 0; i < 7; i++) {
            const c = this.node(this.root, V([22, 27, 21, 25, 23, 28, 22][i], 0, 0));
            c.rotation.y = this.rng.randfRange(-0.6, 0.6);
            prism(c, dark, [V2(-15, 1.2), V2(-15, 5.4), V2(-8, 6.4), V2(-5, 10), V2(5, 10), V2(9, 6.2), V2(15, 5), V2(15, 1.2)], 12, V(), V(), 0.6, 'x');
            if (i % 2 === 0) {
                this.drift(c, 40, { tint: EMBER, tintB: AMBER, box: V(9, 20, 9), vel: V(1, 17, 0), dotSize: V2(1.6, 1.6) }, V(0, 16, 0));
            }
            this.n.pass.push([c, i * 45]);
        }
        const sky = [];
        for (let i = 0; i < 44; i++) {
            sky.push([V(-430 + i * 20, -10, this.rng.randfRange(-300, -240)), 18, this.rng.randfRange(40, 150), 20]);
        }
        this.blocks(sky, this.clay(V(0.36, 0.32, 0.3), { win: V2(5, 6), lit: 0.05, burn: 1.3, vcol: 0, winA: mul(EMBER, 0.7), winB: mul(AMBER, 0.7), keyCol: mul(EMBER, 0.2), rimCol: V(), fog: V2(260, 620) }));
        this.drift(this.root, 130, { tint: EMBER, tintB: AMBER, box: V(110, 46, 150), vel: V(5, 5, -46), sway: V(3, 0, 0), dotSize: V2(0.5, 0.5), twinkle: 0.5 }, V(0, 22, -20));
        this.n.man = this.gibran(this.root, false);
        this.n.bots = [];
        for (let i = 0; i < 6; i++) {
            this.n.bots.push([this.robot(this.root, (i % 3 ? 'C' : 'B'), V(), 0, { gain: 2.9 }), [8, 19, -7, 13, 1, 24][i], [-21, -27, -37, -43, -50, -62][i]]);
        }
    }

    fleeGo(t, k) {
        const c = smooth(0.55, 0.95, k);
        this.look(V(lerp(lerp(-14, -9, k), -27, c), lerp(5.5, 9, c), lerp(31, 13, c)), V(lerp(4, 1, c), lerp(7, 5.4, c), lerp(-4, -16, c)), 42);
        const ph = t * 10.5;
        this.run(this.n.man, ph, 0.95);
        this.scarf(this.n.man, t, 1.8);
        // menengok ke belakang
        spin(this.n.man.head, V(0, 0.95 * smooth(0.3, 0.38, k) * (1 - smooth(0.52, 0.6, k)), 0));
        this.pass(this.n.pass, -t * 46, 60, 320);
        for (let i = 0; i < 6; i++) {
            const e = this.n.bots[i];
            const r = e[0];
            r.group.position.copy(V(add(e[1], 1.2 * Math.sin(t * 1.3 + i)), 0, add(add(e[2], 7 * k), 1.5 * Math.sin(t * 1.7 + i * 2))));
            this.stride(r.rig, t * (8.4 + 0.5 * i) + i * 1.3, 0.85);
            r.rig.inner.rotation.x = 0.24;
            spin(r.rig.armL, V(-1.35 + 0.3 * Math.sin(t * 7 + i), 0, -0.2));
            spin(r.rig.armR, V(-1.35 - 0.3 * Math.sin(t * 7 + i), 0, 0.2));
        }
        this.all('lamp_pos', V(-22, 14, 8 - (t * 46) % 90));
        this.all('lamp_col', mul(EMBER, 0.75));
    }

    // --- pasukan mesin melompati pagar

    horde() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.6, 0.55), keyCol: mul(PALE, 0.72), rimCol: mul(EMBER, 0.6), amb: 0.1, fog: V2(60, 270) });
        this.box(this.root, V(700, 1, 500), this.clay(V(0.18, 0.19, 0.15), { vcol: 0, rimCol: V() }), V(0, -0.5, -80));
        const iron = this.clay(V(0.5, 0.52, 0.55));
        const bars = [];
        for (let i = 0; i < 70; i++) {
            bars.push([V(-122 + i * 3.5, 0, 0), 0.6, 13, 0.6]);
        }
        this.blocks(bars, iron);
        for (const y of [2, 11]) {
            this.box(this.root, V(246, 0.8, 0.8), iron, V(0, y, 0));
        }
        for (let i = 0; i < 5; i++) {
            this.box(this.root, V(2.4, 15, 2.4), this.clay(V(0.6, 0.58, 0.55)), V(-112 + i * 56, 7.5, 0));
        }
        // kobaran di belakang barisan membentuk siluet mereka
        this.box(this.root, V(620, 70, 1), this.clay(mul(EMBER, 0.22), { glow: 1, vcol: 0, fog: V2(900, 1500) }), V(0, 20, -200));
        for (let i = 0; i < 7; i++) {
            this.drift(this.root, 60, { tint: EMBER, tintB: AMBER, box: V(46, 66, 10), vel: V(4, 40, 0), sway: V(5, 0, 0), dotSize: V2(4.4, 4.4), power: 0.8 }, V(-165 + i * 55, 30, -186));
        }
        const spots = [];
        for (let row = 0; row < 9; row++) {
            for (let i = 0; i < 13; i++) {
                spots.push(V(-96 + i * 16 + (row % 2 ? 8 : 0) + this.rng.randfRange(-1.5, 1.5), 0, -26 - row * 15));
            }
        }
        this.n.far = this.legion('C', spots, { gain: 2.6 });
        this.n.jump = [];
        for (let i = 0; i < 9; i++) {
            this.n.jump.push([this.robot(this.root, ['C', 'B', 'A'][i % 3], V(), 0, { gain: 3, amb: 0.16 }), -66 + i * 16.5 + this.rng.randfRange(-3, 3), i * 0.37 + this.rng.randf() * 0.3]);
        }
        this.drift(this.root, 90, { tint: mul(PALE, 0.6), box: V(190, 8, 70), vel: V(4, 1, 6), dotSize: V2(0.7, 0.7), power: 0.6 }, V(0, 3, 10));
        this.n.beams = [];
        for (const s of [-1, 1]) {
            const b = this.beam(this.root, 2, 26, 190, PALE, 0.5).parent;
            b.position.copy(V(s * 92, 40, -150));
            this.n.beams.push(b);
        }
    }

    hordeGo(t, k) {
        this.look(V(lerp(-22, 14, k), lerp(5, 27, k), lerp(46, 66, k)), V(0, lerp(13, 7, k), lerp(0, -20, k)), 44);
        const ph = t * 5.4;
        const rig = this.n.far.rig;
        this.stride(rig, ph, 0.62);
        spin(rig.armL, V(-1.1 + 0.2 * Math.sin(ph), 0, -0.1));
        spin(rig.armR, V(-1.1 - 0.2 * Math.sin(ph), 0, 0.1));
        this.march(this.n.far, V(0, 0, t * 3.4));
        for (let i = 0; i < 9; i++) {
            const e = this.n.jump[i];
            const r = e[0];
            const c = sub(t, e[2]);
            const u = clamp(c / 0.95, 0, 1);
            const walk = Math.max(0, c - 0.95);
            r.group.position.copy(V(e[1], 19 * Math.sin(Math.PI * u), lerp(-15, 13, u) + walk * 7.5));
            if (u <= 0 || u >= 1) {
                this.stride(r.rig, t * 5.8 + i, 0.62);
                r.rig.inner.rotation.x = 0;
            } else {
                for (const s of ['L', 'R']) {
                    r.rig[add('thigh', s)].rotation.x = -1.1 * Math.sin(Math.PI * u);
                    r.rig[add('shin', s)].rotation.x = 1.5 * Math.sin(Math.PI * u);
                }
                r.rig.inner.rotation.x = 0.35 * Math.cos(Math.PI * u);
            }
            r.rig.armL.rotation.x = -1.2 - 1.3 * Math.sin(Math.PI * u);
            r.rig.armR.rotation.x = -1.2 - 1.3 * Math.sin(Math.PI * u);
        }
        for (let i = 0; i < 2; i++) {
            spin(this.n.beams[i], V(0.9 + 0.2 * Math.sin(t * 0.8 + i * 2), 0, 0.5 * Math.sin(t * 0.7 + i * Math.PI)));
        }
    }

    // --- menuju Monas

    refuge() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.55, 0.6), keyCol: mul(PALE, 0.6), rimCol: mul(PALE, 0.3), amb: 0.12, fog: V2(120, 760) });
        this.box(this.root, V(900, 1, 1300), this.clay(V(0.2, 0.2, 0.17), { vcol: 0, rimCol: V() }), V(0, -0.5, -400));
        const m = this.monas(this.root, this.clay(V(1, 0.95, 0.86), { keyCol: V(1, 0.92, 0.78), keyDir: V(-0.35, 0.1, 0.93), amb: 0.35, fog: V2(900, 1500) }), this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.3 }));
        m.position.copy(V(0, 0, -430));
        m.scale.copy(mul(V(1, 1, 1), 3));
        for (const s of [-1, 1]) {
            const b = this.beam(this.root, 3, 26, 430, mul(AMBER, 0.8), 0.28).parent;
            b.position.copy(V(s * 95, 0, -380));
            b.rotation.z = s * 0.2;
        }
        this.n.pass = [];
        const tile = this.clay(mul(PALE, 0.42), { vcol: 0, fog: V2(60, 330) });
        for (let i = 0; i < 24; i++) {
            this.n.pass.push([this.box(this.root, V(44, 0.2, 1), tile, V(0, 0.1, 0)), i * 18]);
        }
        for (const x of [-22, 22]) {
            this.box(this.root, V(1.4, 0.8, 900), this.clay(mul(PALE, 0.7), { vcol: 0, fog: V2(80, 420) }), V(x, 0.4, -380));
        }
        const steel = this.clay(V(0.5, 0.5, 0.52));
        const leaf = this.clay(V(0.24, 0.42, 0.24), { rimCol: mul(AMBER, 0.25) });
        for (let i = 0; i < 11; i++) {
            for (const s of [-1, 1]) {
                const p = this.node(this.root, V(s * 28, 0, 0));
                tube(p, steel, [V(), V(0, 17, 0)], 0.5, 6);
                this.ball(p, 2, this.clay(AMBER, { glow: 1, vcol: 0 }), V(0, 18.5, 0), 8);
                this.n.pass.push([p, i * 40]);
                const tr = this.node(this.root, V(s * this.rng.randfRange(46, 60), 0, 0));
                limb(tr, this.clay(V(0.36, 0.28, 0.2)), V(), V(0, 14, 0), 1.3, 0.8);
                for (let j = 0; j < 4; j++) {
                    this.ball(tr, this.rng.randfRange(6, 9), leaf, V(this.rng.randfRange(-6, 6), this.rng.randfRange(15, 25), this.rng.randfRange(-5, 5)), 7);
                }
                this.n.pass.push([tr, i * 40 + 20]);
            }
        }
        this.drift(this.root, 110, { tint: PALE, box: V(1200, 420, 30), dotSize: V2(2.6, 2.6), power: 0.6, twinkle: 0.9 }, V(0, 330, -700));
        this.drift(this.root, 80, { tint: EMBER, tintB: AMBER, box: V(120, 50, 160), vel: V(5, 5, 24), sway: V(3, 0, 0), dotSize: V2(0.55, 0.55), twinkle: 0.6 }, V(0, 24, -40));
        this.n.man = this.gibran(this.root, false);
        this.n.man.g.rotation.y = Math.PI;
    }

    refugeGo(t, k) {
        const slow = smooth(0.62, 0.98, k);
        this.look(V(lerp(9, -7, k), lerp(4.5, 13, k), lerp(27, 47, k)), V(0, lerp(15, 17, k), -40), 46);
        this.n.ph = add((this.n.ph ?? 0), mul(sub(t, (this.n.t ?? 0)), lerp(10, 5, slow)));
        this.n.way = add((this.n.way ?? 0), mul(sub(t, (this.n.t ?? 0)), lerp(44, 12, slow)));
        this.n.t = t;
        this.run(this.n.man, this.n.ph, lerp(0.95, 0.5, slow));
        this.scarf(this.n.man, t, 1.6);
        this.n.man.head.rotation.x = -0.3 * slow;
        for (const e of this.n.pass) {
            e[0].position.z = fposmod(add(e[1], this.n.way), 440) - 390;
        }
    }

    // --- "I WILL FIGHT."

    stand() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.45, 0.75), keyCol: mul(V(1, 0.8, 0.55), 0.9), rimCol: mul(EMBER, 0.7), amb: 0.16, fog: V2(120, 760) });
        this.box(this.root, V(900, 1, 1300), this.clay(V(0.24, 0.21, 0.18), { vcol: 0, rimCol: V(), fog: V2(40, 330) }), V(0, -0.5, -300));
        const m = this.monas(this.root, this.clay(V(1, 0.95, 0.86), { keyCol: mul(V(1, 0.88, 0.7), 0.8), keyDir: V(-0.35, 0.1, 0.93), amb: 0.3, fog: V2(900, 1500) }), this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.3 }));
        m.position.copy(V(30, 0, -300));
        m.scale.copy(mul(V(1, 1, 1), 2));
        for (const r of [36, 58, 92]) {
            this.torus(this.root, r, 0.5, this.clay(mul(PALE, 0.5), { vcol: 0, fog: V2(60, 330) }), V(0, 0.1, 0));
        }
        for (const s of [-1, 1]) {
            const b = this.beam(this.root, 3, 24, 330, mul(AMBER, 0.8), 0.3).parent;
            b.position.copy(V(30 + s * 70, 0, -270));
            b.rotation.z = s * 0.2;
        }
        this.drift(this.root, 110, { tint: PALE, box: V(1200, 360, 30), dotSize: V2(2.6, 2.6), power: 0.6, twinkle: 0.9 }, V(0, 300, -700));
        this.drift(this.root, 150, { tint: EMBER, tintB: AMBER, box: V(80, 40, 70), vel: V(9, 5, 0), sway: V(2, 0, 2), dotSize: V2(0.34, 0.34), twinkle: 0.6 }, V(0, 18, 0));
        this.n.man = this.gibran(this.root);
        // punggung mesin-mesin yang mengepung, di depan kamera
        this.n.ring = [];
        for (let i = 0; i < 4; i++) {
            this.n.ring.push(this.robot(this.root, ['B', 'C', 'C', 'A'][i], V([-15, 17, -27, 30][i], 0, [19, 21, 12, 9][i]), add(Math.PI, [0.55, -0.6, 1, -1.1][i]), { gain: 1.5, amb: 0.05 }));
        }
    }

    standGo(t, k) {
        const turn = smooth(0.04, 0.27, k);
        const up = smooth(0.36, 0.5, k);
        const push = smooth(0.3, 1, k);
        this.look(V(lerp(-9, -5, push), lerp(9.5, 4.6, push), lerp(44, 23, push)), V(lerp(2, 1.4, push), lerp(9, 8.4, push), 0), 40);
        const h = this.n.man;
        h.g.rotation.y = lerp(Math.PI, -0.18, turn);
        const step = Math.sin(Math.PI * clamp(k / 0.27, 0, 1));
        for (let i = 0; i < 2; i++) {
            spin(h.legs[i][0], V((i ? -0.35 : 0.35) * step + (i === 0 ? -0.12 : 0.1), 0, (i ? 0.12 : -0.12)));
            h.legs[i][1].rotation.x = 0.1 + 0.4 * step;
        }
        const breath = Math.sin(t * 3.4) * lerp(0.05, 0.015, up);
        this.lean(h, lerp(0.34, -0.03, up) + breath);
        spin(h.head, V(lerp(0.35, -0.1, up), 0, 0));
        this.scarf(h, t, 1.1);
        for (let i = 0; i < 4; i++) {
            const r = this.n.ring[i];
            r.rig.inner.rotation.x = 0.16 + 0.05 * Math.sin(t * 1.3 + i);
            spin(r.rig.armL, V(-0.7 + 0.12 * Math.sin(t * 1.7 + i), 0, -0.25));
            spin(r.rig.armR, V(-0.7 - 0.12 * Math.sin(t * 1.5 + i), 0, 0.25));
            r.group.position.y = -3 * push;
        }
    }
}
