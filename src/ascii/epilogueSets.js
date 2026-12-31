import { TAU, V, V2, add, clamp, div, fmt, lathe, lerp, limb, mix, mul, prism, rgb, setU, smooth, spin } from './kit.js';
import { AsciiStage, AMBER, PALE, RED, TEAL } from './stage.js';


export class EpilogueSets extends AsciiStage {
    // Penutup kampanye: arsip dibuka, disiarkan, lalu fajar.

    lamp(tint = AMBER, gain = 1.1) {
        return this.clay(tint, { glow: 1, vcol: 0, gain: gain });
    }

    // --- terminal arsip di kaki Monas

    open() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.5, 0.65), keyCol: mul(V(0.8, 0.84, 0.92), 0.65), rimCol: mul(AMBER, 0.45), amb: 0.12, lampCol: mul(AMBER, 0.95), lampR: 40, lampPos: V(0, 16, -6), fog: V2(150, 620) });
        this.box(this.root, V(900, 1, 900), this.clay(V(0.22, 0.22, 0.22), { vcol: 0, rimCol: V(), fog: V2(40, 300) }), V(0, -0.5, -200));
        const m = this.monas(this.root, this.clay(V(0.8, 0.8, 0.82), { amb: 0.25, fog: V2(900, 1500) }), this.clay(AMBER, { glow: 1, vcol: 0, gain: 1 }));
        m.position.copy(V(62, 0, -300));
        m.scale.copy(mul(V(1, 1, 1), 1.8));
        const steel = this.clay(V(0.52, 0.55, 0.6));
        this.box(this.root, V(30, 2.4, 14), steel, V(0, 1.2, -16));
        this.box(this.root, V(24, 34, 7), steel, V(0, 19, -18));
        prism(this.root, steel, [V2(-12, 0), V2(-12, 8.2), V2(-6.6, 6.4), V2(-6.6, 0)], 22, V(), V(), 0.4, 'x');
        this.n.glass = this.lamp(AMBER, 0.3);
        this.box(this.root, V(20, 19, 0.6), this.n.glass, V(0, 22, -14.2));
        this.n.rows = [];
        for (let i = 0; i < 8; i++) {
            this.n.rows.push([this.box(this.root, V(1, 1, 0.5), this.lamp((i % 3 ? AMBER : PALE), 1.25), V(0, 29.6 - i * 2.2, -13.6)), this.rng.randfRange(7, 17)]);
        }
        // halaman arsip melayang keluar dari layar
        this.n.page = [];
        for (let i = 0; i < 38; i++) {
            const p = this.node(this.root);
            this.box(p, V(3.4, 4.6, 0.14), this.clay(PALE, { vcol: 0, amb: 0.4 }));
            for (let j = 0; j < 4; j++) {
                this.box(p, V([2.5, 1.9, 2.4, 1.3][j], 0.34, 0.2), this.clay(V(0.3, 0.27, 0.24), { vcol: 0 }), V(0, 1.5 - j * 0.9, 0.06));
            }
            this.n.page.push([p, this.rng.randf(), this.rng.randf() * TAU, this.rng.randfRange(0.7, 1.4)]);
        }
        this.drift(this.root, 70, { tint: AMBER, tintB: PALE, box: V(60, 60, 40), vel: V(0, 7, 0), sway: V(3, 0, 3), dotSize: V2(0.4, 0.4) }, V(0, 26, -14));
        this.drift(this.root, 90, { tint: PALE, box: V(1200, 360, 30), dotSize: V2(2.6, 2.6), power: 0.5, twinkle: 0.9 }, V(0, 280, -700));
        this.n.man = this.gibran(this.root, false);
        this.n.man.g.rotation.y = Math.PI;
    }

    openGo(t, k) {
        const on = smooth(0.03, 0.18, k);
        this.look(V(lerp(-21, 13, k), lerp(9, 13, k), lerp(32, 28, k)), V(lerp(1, 3, k), lerp(15, 17, k), -14), 46);
        setU(this.n.glass, 'gain', 0.3 * on);
        for (let i = 0; i < 8; i++) {
            const e = this.n.rows[i];
            const w = mul(e[1], smooth(0, 1, on * 1.8 - i * 0.1));
            e[0].scale.x = Math.max(0.01, w);
            e[0].position.x = -9 + w * 0.5;
        }
        for (const e of this.n.page) {
            const u = add(mul(t * 0.13, e[3]), e[1]) % 1;
            const p = e[0];
            const a = add(e[2], mul(t * 0.5, e[3]));
            const r = lerp(3, 26, u);
            p.position.copy(V(Math.cos(a) * r, 18 + 40 * u * u + 3 * Math.sin(a * 1.7), -13 + Math.sin(a) * r * 0.45 + 6 * u));
            spin(p, V(0.5 * Math.sin(add(t, e[2])), a, 0.4 * Math.sin(add(t * 0.8, e[2]))));
            p.scale.copy(mul(V(1, 1, 1), Math.max(0.01, on * Math.sin(Math.PI * Math.min(1, u * 1.15 + 0.04)) * 0.9)));
        }
        const h = this.n.man;
        this.lean(h, 0.05);
        h.head.rotation.x = lerp(0.05, -0.18, on);
        spin(h.arms[1][0], V(-1, 0, 0.1));
        h.arms[1][1].rotation.x = -0.55 + 0.06 * Math.sin(t * 5);
        spin(h.arms[0][0], V(-0.85 + 0.05 * Math.sin(t * 4), 0, -0.12));
        h.arms[0][1].rotation.x = -0.7;
        this.scarf(h, t, 0.7);
    }

    // --- disiarkan ke seluruh kepulauan

    send() {
        Object.assign(this.light, { keyDir: V(-0.35, 0.8, 0.45), keyCol: mul(V(0.5, 0.56, 0.6), 0.5), rimCol: V(), amb: 0.13, lampCol: mul(AMBER, 1.5), fog: V2(600, 1200) });
        this.map(this.clay(V(0.8, 0.86, 0.9), { vcol: 0 }));
        const home = this.geo(106.83, -6.18, 2);
        this.n.home = home;
        this.all('lamp_pos', add(home, V(0, 30, 0)));
        this.monas(this.root, this.lamp(PALE, 0.9), this.lamp(AMBER, 1.5)).position.copy(home);
        this.root.children[this.root.children.length - 1].scale.copy(mul(V(1, 1, 1), 0.24));
        this.n.ring = [];
        for (let i = 0; i < 5; i++) {
            const m = this.lamp(AMBER, 1);
            this.n.ring.push([this.torus(this.root, 10, 0.12, m, home), m]);
        }
        this.n.arcs = [];
        for (const e of [[98.7, 3.5], [104.7, -2.9], [110.4, -7], [116.6, -1], [115.2, -8.5], [119.5, -4.9], [124.8, 1.3], [128.2, -3.2], [123.6, -10.1], [138.5, -4], [140.5, -8]]) {
            const p = this.geo(e[0], e[1], 2);
            const m = this.lamp(AMBER, 0);
            this.ball(this.root, 2.2, m, add(p, V(0, 2, 0)), 8);
            this.n.arcs.push([this.arc(home, p, 8 + home.distanceTo(p) * 0.16, 30, AMBER, 0.62), m, clamp(home.distanceTo(p) / 260, 0.08, 0.9)]);
        }
        this.drift(this.root, 90, { tint: PALE, box: V(360, 60, 180), vel: V(3, 2, 0), dotSize: V2(0.6, 0.6), power: 0.5, twinkle: 0.8 }, V(0, 40, 0));
        this.labelCol = rgb('#ffb03b');
    }

    sendGo(t, k) {
        const p = (this.feed.progress ?? 0);
        this.look(V(lerp(-78, 0, k), lerp(46, 126, k), lerp(88, 158, k)), V(lerp(-70, 0, k), 4, lerp(24, 8, k)), 44);
        this.labelAt = V(lerp(-70, 0, k), 0, lerp(48, 62, k));
        this.all('lamp_r', lerp(20, 330, p));
        for (let i = 0; i < 5; i++) {
            const w = (t * 0.28 + i * 0.2) % 1;
            this.n.ring[i][0].scale.copy(mul(V(1, 1, 1), (0.4 + 26 * w * Math.max(0.15, p))));
            setU(this.n.ring[i][1], 'gain', 0.9 * (1 - w));
        }
        for (const e of this.n.arcs) {
            this.trace(e[0], clamp(div(p * 1.25, add(e[2], 0.1)), 0, 1), t);
            setU(e[1], 'gain', (p * 1.25 > add(e[2], 0.1) ? 1.5 : 0.1));
        }
        this.label = fmt('TRANSMITTING %d%%', Math.trunc(p * 100));
    }

    // --- fajar

    dawn() {
        Object.assign(this.light, { keyDir: V(0.3, 0.35, -0.75), keyCol: mul(AMBER, 0.2), rimCol: mul(AMBER, 0.5), amb: 0.14, fog: V2(300, 900) });
        this.n.sky = [];
        for (let i = 0; i < 9; i++) {
            const m = this.clay(AMBER, { glow: 1, vcol: 0, fog: V2(3000, 4000) });
            this.box(this.root, V(1700, 46, 2), m, V(0, -10 + i * 44, -880));
            this.n.sky.push(m);
        }
        this.n.sun = this.clay(V(1, 0.86, 0.6), { glow: 1, vcol: 0, gain: 1.5, fog: V2(3000, 4000) });
        this.n.disc = this.ball(this.root, 62, this.n.sun, V(66, -70, -860), 28);
        this.ridge(-760, 46, 40, 1.3, this.clay(V(0.3, 0.2, 0.16), { vcol: 0, amb: 0.8, keyCol: V(), rimCol: V(), fog: V2(3000, 4000) }));
        this.box(this.root, V(1500, 1, 1500), this.clay(V(0.26, 0.27, 0.2), { vcol: 0, fog: V2(200, 900) }), V(0, -0.5, -400));
        const m = this.monas(this.root, this.clay(V(0.95, 0.86, 0.74), { amb: 0.35, rimCol: mul(AMBER, 0.8), fog: V2(900, 1700) }), this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.4 }));
        m.position.copy(V(-34, 0, -330));
        m.scale.copy(mul(V(1, 1, 1), 2.2));
        const list = [];
        for (let i = 0; i < 90; i++) {
            const x = this.rng.randfRange(-560, 560);
            if (Math.abs(x + 34) < 70) {
                continue;
            }
            list.push([V(x, 0, this.rng.randfRange(-640, -430)), this.rng.randfRange(22, 46), lerp(26, 130, Math.pow(this.rng.randf(), 1.9)), 26]);
        }
        this.blocks(list, this.clay(V(0.36, 0.28, 0.24), { win: V2(7, 8), lit: 0.1, vcol: 0, winA: mul(AMBER, 0.8), winB: mul(PALE, 0.7), fog: V2(700, 1700) }));
        const tile = this.clay(mul(PALE, 0.5), { vcol: 0, fog: V2(60, 420) });
        for (let i = 0; i < 16; i++) {
            this.box(this.root, V(70, 0.2, 1.2), tile, V(-10, 0.1, 20 - i * 22));
        }
        // bangkai robot yang sudah diam
        for (let i = 0; i < 9; i++) {
            const r = this.robot(this.root, 'C', V([-46, 34, -30, 52, -62, 22, 64, -18, 44][i], 1, -34 - i * 17), this.rng.randf() * TAU, { eye: V(), gain: 0.7, amb: 0.05 });
            r.group.rotation.x = -1.45;
        }
        this.n.fly = [];
        const wing = this.clay(V(0.16, 0.12, 0.1), { vcol: 0, amb: 0.4, fog: V2(3000, 4000) });
        for (let i = 0; i < 11; i++) {
            const b = this.node(this.root);
            const pair = [];
            for (const s of [-1, 1]) {
                const w = this.node(b);
                prism(w, wing, [V2(0, -1.2), V2(s * 7, -2.2), V2(s * 7.4, -1.4), V2(0, 1.6)], 0.3, V(), V(), 0, 'y');
                pair.push(w);
            }
            this.n.fly.push([b, pair, V(-Math.abs(i - 5) * 13, (i % 3) * 5, (i - 5) * 15), i * 0.8]);
        }
        this.n.man = this.gibran(this.root);
        this.n.man.g.rotation.y = Math.PI + 0.12;
    }

    dawnGo(t, k) {
        this.look(V(lerp(-16, -24, k), lerp(8, 13, k), lerp(36, 58, k)), V(lerp(6, 4, k), lerp(26, 42, k), -200), 46);
        this.n.disc.position.y = lerp(-60, 176, smooth(0, 1, k));
        this.all('key_col', mul(mix(AMBER, V(1, 0.9, 0.74), k), lerp(0.25, 0.95, k)));
        this.all('amb', lerp(0.1, 0.4, k));
        for (let i = 0; i < 9; i++) {
            const h = i / 8;
            const c = mul(mul(mix(V(0.95, 0.42, 0.16), V(0.36, 0.3, 0.36), h), lerp(0.2, 1.15, k)), lerp(1, 0.3, h));
            setU(this.n.sky[i], 'tint', c);
            setU(this.n.sky[i], 'keyCol', V(1, 1, 1));
        }
        for (const e of this.n.fly) {
            e[0].position.copy(add(V(-230 + t * 17, 128, -300), e[2]));
            e[0].rotation.y = -Math.PI / 2;
            const f = 0.55 * Math.sin(add(t * 7, e[3]));
            e[1][0].rotation.z = -f;
            e[1][1].rotation.z = f;
        }
        const g = this.n.man;
        g.g.position.copy(V(-9, 0, 6));
        this.lean(g, 0.02 + 0.012 * Math.sin(t * 1.5));
        g.head.rotation.x = -0.14;
        this.scarf(g, t, 0.8);
    }

    // --- mesin yang padam, rumput yang tumbuh

    quiet() {
        Object.assign(this.light, { keyDir: V(0.6, 0.5, 0.4), keyCol: mul(V(1, 0.86, 0.66), 0.85), rimCol: mul(AMBER, 0.4), amb: 0.2, fog: V2(90, 420) });
        this.box(this.root, V(900, 1, 900), this.clay(V(0.24, 0.32, 0.18), { vcol: 0, rimCol: V() }), V(0, -0.5, -200));
        for (let i = 0; i < 20; i++) {
            const s = (i % 2 ? 1 : -1);
            const z = 22 - Math.trunc(i / 2) * 19;
            const r = this.robot(this.root, ['C', 'B', 'C', 'A'][i % 4], V(s * (this.rng.randfRange(15, 26) + Math.trunc(i / 2) * 3.4), 0, z), -s * this.rng.randfRange(0, 0.8), { eye: V(), gain: 2.2, amb: 0.14 });
            r.rig.head.rotation.x = 0.5;
            r.rig.inner.rotation.x = 0.16;
        }
        const blade = [];
        for (let i = 0; i < 900; i++) {
            blade.push([V(this.rng.randfRange(-130, 130), 0, this.rng.randfRange(-230, 46)), 0.22, this.rng.randfRange(1, 3.6), 0.2]);
        }
        this.blocks(blade, this.clay(V(0.4, 0.62, 0.26), { vcol: 0, amb: 0.3 }));
        this.drift(this.root, 80, { tint: PALE, tintB: AMBER, box: V(200, 46, 180), vel: V(5, 1.6, 0), sway: V(4, 2, 3), dotSize: V2(0.7, 0.7), power: 0.8, twinkle: 0.5 }, V(0, 20, -60));
        const m = this.monas(this.root, this.clay(V(0.95, 0.86, 0.74), { amb: 0.35, fog: V2(900, 1700) }), this.clay(AMBER, { glow: 1, vcol: 0, gain: 1.4 }));
        m.position.copy(V(0, 0, -420));
        m.scale.copy(mul(V(1, 1, 1), 2.4));
    }

    quietGo(t, k) {
        this.look(V(5 * Math.sin(t * 0.12), 10, 66 - t * 1.3), V(0, 17, -120), 46);
    }

    // --- penerima di luar Jawa

    relay() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.6, 0.5), keyCol: mul(V(0.62, 0.72, 0.86), 0.6), rimCol: mul(TEAL, 0.35), amb: 0.12, lampCol: mul(AMBER, 0.8), lampR: 34, lampPos: V(-6, 20, 14), fog: V2(240, 760) });
        this.box(this.root, V(1500, 1, 1500), this.clay(V(0.1, 0.17, 0.22), { vcol: 0, rimCol: V() }), V(0, -0.5, -300));
        this.drift(this.root, 220, { tint: V(0.5, 0.62, 0.72), box: V(420, 0.4, 340), vel: V(4, 0, 0), dotSize: V2(6, 0.4), power: 0.5, twinkle: 0.8 }, V(0, 0.6, -60));
        const rock = this.clay(V(0.34, 0.34, 0.32));
        lathe(this.root, rock, [[52, -1], [46, 3], [32, 7], [18, 10], [0, 11]], 11);
        const steel = this.clay(V(0.62, 0.64, 0.68));
        const hut = this.node(this.root, V(-12, 8, 6));
        this.box(hut, V(18, 12, 14), this.clay(V(0.5, 0.42, 0.32)), V(0, 6, 0));
        prism(hut, steel, [V2(-11, 12), V2(0, 18), V2(11, 12)], 17, V(), V(), 0.3);
        this.n.window = this.lamp(AMBER, 1.2);
        this.box(hut, V(5, 5, 0.6), this.n.window, V(3.6, 6.4, 7.2));
        const top = V(14, 92, -4);
        for (const e of [V(6, 9, 2), V(22, 9, 2), V(14, 9, -12)]) {
            limb(this.root, steel, e, top, 0.7, 0.35, 5);
        }
        for (let i = 0; i < 6; i++) {
            const u = (i + 1) / 7;
            const a = mix(V(6, 9, 2), top, u);
            const b = mix(V(22, 9, 2), top, u);
            limb(this.root, steel, a, b, 0.35, 0.35, 5);
            limb(this.root, steel, a, mix(V(22, 9, 2), top, u + 0.13), 0.28, 0.28, 5);
        }
        const dish = this.node(this.root, V(14, 58, 1));
        spin(dish, V(1.1, 0, 0.35));
        lathe(dish, steel, [[0, 0], [6, 1.4], [10.5, 4.6], [10.2, 5.2], [6, 2.2], [0, 0.8]], 14);
        this.n.eye = this.lamp(RED, 1.4);
        this.ball(this.root, 1.9, this.n.eye, top, 8);
        this.n.ring = [];
        for (let i = 0; i < 4; i++) {
            const m = this.lamp(TEAL, 1);
            const n = this.node(this.root, top);
            n.rotation.x = Math.PI / 2;
            this.n.ring.push([this.torus(n, 10, 0.14, m), m]);
        }
        this.drift(this.root, 130, { tint: PALE, box: V(1300, 380, 30), dotSize: V2(2.6, 2.6), power: 0.65, twinkle: 0.9 }, V(0, 230, -700));
    }

    relayGo(t, k) {
        this.look(V(lerp(-46, -22, k), lerp(17, 24, k), lerp(150, 132, k)), V(4, 50, 0), 44);
        const on = smooth(0.1, 0.2, k);
        setU(this.n.eye, 'tint', mix(RED, TEAL, on));
        setU(this.n.eye, 'gain', (t % 1 < 0.5 ? 1.6 : 0.3));
        setU(this.n.window, 'gain', lerp(0.25, 1.2, on));
        for (let i = 0; i < 4; i++) {
            const w = (t * 0.4 + i * 0.25) % 1;
            // gelombang datang menyempit ke antena
            this.n.ring[i][0].scale.copy(mul(V(1, 1, 1), lerp(8, 0.3, w)));
            setU(this.n.ring[i][1], 'gain', w * 1.1);
        }
    }
}
