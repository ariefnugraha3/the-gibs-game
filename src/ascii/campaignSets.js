import { TAU, V, V2, add, clamp, deg, fmt, fposmod, has, hull, isA, lathe, lerp, lerpAngle, limb, mix, mul, prism, rgb, setU, smooth, spin, sub, tube, worldPos } from './kit.js';
import { AsciiStage, AMBER, EMBER, PALE, RED, TEAL } from './stage.js';


export class CampaignSets extends AsciiStage {
    // Adegan briefing helikopter, pembuka stage, dan upload yang gagal.

    ground(tint, y = -0.5, o = {}) {
        return this.box(this.root, V(1600, 1, 1600), this.clay(tint, { ...o, ...{ vcol: 0, rimCol: V() } }), V(0, y, 0));
    }

    lamp(tint = AMBER, gain = 1.1) {
        return this.clay(tint, { glow: 1, vcol: 0, gain: gain });
    }

    stars(n, at, span = V(1400, 420, 30)) {
        this.drift(this.root, n, { tint: PALE, box: span, dotSize: V2(2.6, 2.6), power: 0.55, twinkle: 0.9 }, at);
    }

    wheel(host, r, w, at, rubber, rim) {
        const n = this.node(host, at);
        n.rotation.z = Math.PI / 2;
        const spin = this.node(n);
        lathe(spin, rubber, [[0, -w], [r * 0.86, -w], [r, -w * 0.7], [r, w * 0.7], [r * 0.86, w], [0, w]], 14);
        lathe(spin, rim, [[0, -w * 1.1], [r * 0.5, -w * 1.1], [r * 0.5, w * 1.1], [0, w * 1.1]], 6);
        for (let i = 0; i < 3; i++) {
            this.box(spin, V(r * 0.9, w * 2.3, r * 0.16), rubber, V(), V(0, i * 60, 0));
        }
        return spin;
    }

    // --- briefing helikopter

    // Hidung menghadap +z, panjang 62 unit.
    heli(host) {
        const g = this.node(host);
        const skin = this.clay(V(0.8, 0.82, 0.84));
        const dark = this.clay(V(0.36, 0.38, 0.42));
        const glass = this.clay(mul(TEAL, 0.55), { vcol: 0, amb: 0.5, gain: 1 });
        hull(g, skin, [[-12, 2.6, 2.4, 0.35, 0, 12.4], [-7, 5, 4.6, 0.35, 0, 10.8], [1, 5.7, 5.3, 0.35, 0, 10], [8, 5.3, 4.9, 0.35, 0, 9.6], [12.5, 3.8, 3.3, 0.35, 0, 8.6], [15.6, 1.4, 1.3, 0.3, 0, 7.6]], V(), V(), 'z');
        hull(g, glass, [[4.5, 4.6, 2.2, 0.35, 0, 13], [8.5, 4.3, 2.4, 0.35, 0, 12], [12.2, 2.9, 1.7, 0.35, 0, 10.4], [14, 1.2, 0.8, 0.35, 0, 9.2]], V(), V(), 'z');
        hull(g, dark, [[-10, 1.6, 1.4, 0.35, 0, 15.4], [-5, 3.4, 2.2, 0.35, 0, 15.8], [3, 3.2, 2, 0.35, 0, 15.8], [6, 1.6, 0.9, 0.35, 0, 15.2]], V(), V(), 'z');
        limb(g, skin, V(0, 12.6, -9), V(0, 14.6, -36), 2.5, 1, 10);
        prism(g, skin, [V2(-31.5, 14), V2(-37, 24), V2(-40, 24), V2(-37.6, 13.4)], 0.9, V(), V(), 0.2, 'x');
        this.box(g, V(12, 0.6, 3.2), skin, V(0, 15, -31));
        this.box(g, V(11.7, 1.3, 12), this.clay(AMBER, { vcol: 0, gain: 0.9 }), V(0, 7.4, 1));
        for (const s of [-1, 1]) {
            tube(g, dark, [V(s * 6, 0.6, -10), V(s * 6, 0.4, 10), V(s * 6, 2, 13.5)], 0.55, 6);
            for (const z of [-5, 6]) {
                tube(g, dark, [V(s * 6, 0.6, z), V(s * 3.6, 5.4, z)], 0.45, 5);
            }
        }
        // kabin terang di balik pintu geser sisi +x
        this.box(g, V(0.5, 7.4, 8.4), this.lamp(AMBER, 0.8), V(5.5, 10.4, 0.4));
        const door = this.box(g, V(0.8, 7.8, 8.8), skin, V(5.9, 10.4, 0.4));
        const rotor = this.node(g, V(0, 20.4, 0));
        limb(g, dark, V(0, 16, 0), V(0, 21, 0), 0.9, 0.7);
        this.ball(rotor, 1.5, dark, V(), 8);
        for (let i = 0; i < 4; i++) {
            const b = this.node(rotor);
            b.rotation.y = TAU * i / 4;
            this.box(b, V(2, 0.3, 32), dark, V(0, 0.2, 17), V(1.5, 0, 0));
            this.box(b, V(2.1, 0.4, 2.4), this.lamp(AMBER, 1), V(0, -0.4, 32.5));
        }
        this.torus(rotor, 33, 0.16, this.clay(mul(PALE, 0.5), { vcol: 0, glow: 1 }));
        const tail = this.node(g, V(-1.4, 18, -37.6));
        for (let i = 0; i < 3; i++) {
            this.box(tail, V(0.4, 11, 0.9), dark, V(), V(i * 60, 0, 0));
        }
        const red = this.lamp(RED, 1.3);
        this.ball(g, 0.8, red, V(0, 24.8, -38.6), 6);
        this.ball(g, 0.8, red, V(0, 4.6, -4), 6);
        const beam = this.beam(g, 0.8, 9, 74, PALE, 0.62).parent;
        beam.position.copy(V(0, 5.6, 12));
        beam.rotation.x = 2.2;
        return { g: g, rotor: rotor, tail: tail, door: door, beam: beam, red: red };
    }

    spin(h, t) {
        h.rotor.rotation.y = t * 19;
        h.tail.rotation.x = t * 27;
        setU(h.red, 'gain', (t % 0.96 < 0.2 ? 1.4 : 0.25));
    }

    nightCity(n, near, far, tall, lit = 0.34) {
        this.blocks(this.skyline(n, near, far, tall), this.clay(V(0.4, 0.43, 0.48), { win: V2(5, 6), lit: lit, vcol: 0, winA: mul(AMBER, 0.75), winB: mul(TEAL, 0.6) }));
    }

    // Heli di atas Jakarta malam; kota bergeser di bawahnya.
    heliFlight() {
        Object.assign(this.light, { keyDir: V(0.5, 0.6, 0.6), keyCol: mul(V(0.78, 0.84, 0.92), 0.95), rimCol: V(0.3, 0.36, 0.42), amb: 0.13, fog: V2(230, 640) });
        this.n.town = this.node(this.root);
        const was = this.root;
        this.root = this.n.town;
        const list = [];
        for (let i = 0; i < 190; i++) {
            const x = this.rng.randfRange(-1, 1);
            const h = lerp(16, 92, Math.pow(this.rng.randf(), 2));
            list.push([V(x * 330, -150, this.rng.randfRange(-900, 560)), this.rng.randfRange(16, 34), h, this.rng.randfRange(16, 34)]);
        }
        this.blocks(list, this.clay(V(0.4, 0.43, 0.48), { win: V2(6, 7), lit: 0.42, vcol: 0, winA: mul(AMBER, 0.8), winB: mul(TEAL, 0.7) }));
        this.root = was;
        for (const x of [-70, 64]) {
            this.drift(this.root, 60, { tint: AMBER, tintB: RED, box: V(6, 2, 900), vel: V(0, 0, -86), dotSize: V2(3.4, 3.4), twinkle: 0 }, V(x, -147, -60));
        }
        this.drift(this.root, 60, { tint: mul(PALE, 0.5), box: V(260, 90, 380), vel: V(0, 0, -170), dotSize: V2(0.4, 26), power: 0.5, twinkle: 0 }, V(0, 6, 0));
        this.stars(90, V(0, 210, -760));
        this.ball(this.root, 40, this.lamp(PALE, 0.9), V(-300, 190, -780), 20);
        this.n.heli = this.heli(this.root);
    }

    heliFlightGo(t, k) {
        const a = lerp(0.95, 0.32, k);
        this.look(V(Math.sin(a) * 78, lerp(4, 26, k), Math.cos(a) * 78), V(0, lerp(9, 5, k), -6), 40);
        const h = this.n.heli;
        this.spin(h, t);
        h.g.position.copy(V(3 * Math.sin(t * 0.6), 2 * Math.sin(t * 1.1), 0));
        spin(h.g, V(0.14 + 0.03 * Math.sin(t * 0.8), 0.08 * Math.sin(t * 0.4), -0.1 * Math.sin(t * 0.6 + 0.6)));
        spin(h.beam, V(2.35 + 0.2 * Math.sin(t * 0.7), 0, 0.3 * Math.sin(t * 0.9)));
        this.n.town.position.z = -t * 42;
    }

    // Pindaian termal menara N.U.S.A.: titik panas di tiap lantai, dengan server di jantungnya.
    heliScan() {
        Object.assign(this.light, { keyDir: V(-0.4, 0.5, 0.7), keyCol: mul(TEAL, 0.35), rimCol: mul(TEAL, 0.6), amb: 0.07, fog: V2(300, 700) });
        const frame = this.clay(mul(TEAL, 0.65), { vcol: 0, glow: 1, gain: 0.62 });
        const slab = this.clay(mul(TEAL, 0.2), { vcol: 0, glow: 1, gain: 0.8 });
        const tower = this.node(this.root);
        this.n.tower = tower;
        for (let i = 0; i < 11; i++) {
            this.box(tower, V(44, 0.7, 44), slab, V(0, i * 9, 0));
            for (const s of [-1, 1]) {
                this.box(tower, V(44, 0.7, 0.7), frame, V(0, i * 9, s * 22));
                this.box(tower, V(0.7, 0.7, 44), frame, V(s * 22, i * 9, 0));
            }
        }
        for (const x of [-22, 0, 22]) {
            for (const z of [-22, 22]) {
                this.box(tower, V(0.9, 92, 0.9), frame, V(x, 45, z));
            }
        }
        tube(tower, frame, [V(0, 90, 0), V(0, 116, 0)], 0.6, 5);
        this.n.hot = [];
        for (let i = 0; i < 34; i++) {
            const m = this.lamp((i % 3 ? EMBER : RED), 1.3);
            const n = this.node(tower, V(this.rng.randfRange(-18, 18), mul(9, this.rng.randiRange(0, 9)), this.rng.randfRange(-18, 18)));
            this.ball(n, 1.1, m, V(0, 5.4, 0), 7);
            limb(n, m, V(0, 4.6, 0), V(0, 1, 0), 1.3, 0.8, 6);
            this.n.hot.push([n, m, n.position.clone()]);
        }
        this.n.core = this.lamp(AMBER, 1.2);
        this.n.box = this.box(tower, V(9, 7, 9), this.n.core, V(0, 40.8, 0));
        this.n.ring = this.node(tower);
        for (const r of [31, 33.5]) {
            this.torus(this.n.ring, r, 0.35, this.lamp(TEAL, 1.2));
        }
        this.box(this.n.ring, V(48, 0.3, 48), this.clay(mul(TEAL, 0.35), { vcol: 0, glow: 1 }), V());
        for (const r of [40, 58, 80]) {
            this.torus(this.root, r, 0.3, slab, V(0, -1, 0));
        }
        this.drift(this.root, 90, { tint: TEAL, box: V(120, 130, 120), vel: V(0, 9, 0), dotSize: V2(0.7, 0.7), power: 0.6 }, V(0, 50, 0));
        this.label = 'KILL-SWITCH SERVER';
    }

    heliScanGo(t, k) {
        const c = smooth(0.55, 0.95, k);
        const a = 0.5 + t * 0.16;
        this.look(V(Math.sin(a) * lerp(172, 118, c), lerp(66, 58, c), Math.cos(a) * lerp(172, 118, c)), V(0, lerp(46, 38, c), 0), 40);
        const y = 45 - 47 * Math.cos(t * 0.75);
        this.n.ring.position.y = y;
        for (const e of this.n.hot) {
            const p = e[2];
            e[0].position.copy(add(p, V(2.5 * Math.sin(t * 0.7 + p.x), 0, 2.5 * Math.cos(t * 0.6 + p.z))));
            setU(e[1], 'gain', 0.35 + 1.1 * Math.exp(-Math.abs(p.y + 4 - y) * 0.09));
        }
        const on = smooth(0.18, 0.3, k);
        setU(this.n.core, 'gain', lerp(0.1, 1.1 + 0.3 * Math.sin(t * 6), on));
        this.n.box.rotation.y = -t * 0.8;
        this.label = (on > 0.5 ? 'KILL-SWITCH SERVER' : '');
        this.labelAt = V(0, 50.4, 0);
    }

    // Mendekati atap: tubuh gedung, lingkaran helipad, dan heli dilihat dari belakang.
    heliNear() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.6, 0.55), keyCol: mul(V(0.8, 0.85, 0.92), 0.85), rimCol: V(0.3, 0.36, 0.42), amb: 0.13, fog: V2(260, 760) });
        this.nightCity(210, 190, 620, 150, 0.36);
        this.ground(V(0.1, 0.11, 0.13), -0.5, { pool: 520 });
        const wall = this.clay(V(0.46, 0.48, 0.52), { win: V2(7, 8), lit: 0.2, vcol: 0, winA: mul(RED, 0.9), winB: mul(AMBER, 0.6) });
        this.box(this.root, V(120, 190, 120), wall, V(0, 95, 0));
        this.box(this.root, V(126, 5, 126), this.clay(V(0.6, 0.62, 0.66), { vcol: 0 }), V(0, 189, 0));
        this.n.pad = this.roof(V(0, 191.6, 0));
        this.stars(80, V(0, 480, -860));
        this.n.heli = this.heli(this.root);
    }

    // Helipad dan rumah tangga di atap.
    roof(at) {
        const r = this.node(this.root, at);
        const line = this.clay(PALE, { vcol: 0, gain: 1 });
        this.box(r, V(120, 0.4, 120), this.clay(V(0.24, 0.26, 0.29), { vcol: 0, rimCol: V() }));
        this.torus(r, 27, 0.9, line, V(0, 0.3, 0));
        for (const s of [-1, 1]) {
            this.box(r, V(3, 0.5, 20), line, V(s * 7.5, 0.3, 0));
        }
        this.box(r, V(14, 0.5, 3), line, V(0, 0.3, 0));
        this.n.edge = [];
        for (let i = 0; i < 12; i++) {
            const a = TAU * i / 12;
            this.n.edge.push(this.ball(r, 0.9, this.lamp(AMBER, 1.2), V(Math.cos(a) * 32, 0.9, Math.sin(a) * 32), 6));
        }
        return r;
    }

    heliNearGo(t, k) {
        const p = V(lerp(-54, -4, k), lerp(262, 222, k), lerp(150, 34, k));
        const h = this.n.heli;
        this.spin(h, t);
        h.g.position.copy(add(p, V(0, 1.5 * Math.sin(t * 1.2), 0)));
        spin(h.g, V(lerp(0.16, -0.1, smooth(0.5, 1, k)), Math.PI - 0.35 + 0.25 * k, 0.08 * Math.sin(t * 0.8)));
        this.look(add(p, V(lerp(34, 60, k), lerp(26, 34, k), lerp(86, 78, k))), V(lerp(-10, 0, k), lerp(214, 200, k), lerp(40, 0, k)), 42);
        for (let i = 0; i < 12; i++) {
            this.n.edge[i].visible = (t * 2 - i / 12) % 1 < 0.55;
        }
    }

    // Mendarat, pintu bergeser, lalu Gibran turun.
    heliLand() {
        Object.assign(this.light, { keyDir: V(0.55, 0.6, 0.55), keyCol: mul(V(0.8, 0.85, 0.92), 0.95), rimCol: V(0.3, 0.36, 0.42), amb: 0.13, lampCol: mul(AMBER, 0.7), lampR: 30, fog: V2(150, 520) });
        this.roof(V());
        this.nightCity(170, 130, 480, 90, 0.36);
        for (const c of this.root.children.slice()) {
            if (isA(c, "MultiMeshInstance3D")) {
                c.position.y = -70;
            }
        }
        this.n.dust = this.drift(this.root, 90, { tint: mul(PALE, 0.6), box: V(130, 9, 130), sway: V(9, 1, 9), dotSize: V2(3, 3), power: 0.3, twinkle: 0.3 }, V(0, 4, 0));
        this.stars(70, V(0, 230, -700));
        this.n.heli = this.heli(this.root);
        this.n.man = this.gibran(this.root);
    }

    heliLandGo(t, k) {
        const down = smooth(0, 1, Math.min(1, t / 3.9));
        const out = clamp((t - 4.4) / 1.7, 0, 1);
        this.look(V(lerp(72, 48, down), lerp(16, 9.5, down), lerp(34, 25, down)), V(lerp(0, 5, down), lerp(30, 10.5, down), 0), 46);
        const h = this.n.heli;
        this.spin(h, t);
        h.g.position.copy(V(0, lerp(30, 0.2, down) + 0.3 * Math.sin(t * 9) * (1 - down), 0));
        spin(h.g, V(0.05 * Math.sin(Math.PI * down), 0, -0.05 * Math.sin(Math.PI * down)));
        h.beam.visible = down < 0.9;
        h.door.position.z = 0.4 - 9.2 * smooth(4, 5, t);
        setU(this.n.dust.material, 'power', 0.4 * smooth(0.35, 0.9, down));
        setU(this.n.dust.material, 'vel', V(0, 2, 0));
        const g = this.n.man;
        const hop = Math.sin(Math.PI * clamp(out * 2.2, 0, 1));
        g.g.visible = t > 4.3;
        this.run(g, t * 7, 0.55 * smooth(0.3, 0.5, out));
        g.g.position.copy(V(lerp(4.5, 21, smooth(0, 1, out)), lerp(5.6, 0.2, clamp(out * 2.2, 0, 1)) + 1.3 * hop, 0.4));
        g.g.rotation.y = Math.PI / 2;
        this.scarf(g, t, 2.4);
        this.all('lamp_pos', V(9, 11, 0.4));
        this.all('lamp_col', mul(mul(AMBER, 0.8), smooth(4, 5, t)));
    }

    // Lari ke pintu tangga; heli menunggu di belakang.
    heliRun() {
        Object.assign(this.light, { keyDir: V(-0.4, 0.55, 0.7), keyCol: mul(V(0.84, 0.86, 0.9), 0.9), rimCol: V(0.34, 0.4, 0.46), amb: 0.13, lampCol: mul(AMBER, 0.8), lampR: 44, lampPos: V(0, 15, 52), fog: V2(120, 520) });
        const r = this.roof(V(0, 0, -50));
        this.box(r, V(220, 0.3, 240), this.clay(V(0.24, 0.26, 0.29), { vcol: 0, rimCol: V() }), V(0, -0.2, 60));
        this.nightCity(170, 170, 520, 110, 0.36);
        for (const c of this.root.children.slice()) {
            if (isA(c, "MultiMeshInstance3D")) {
                c.position.y = -60;
            }
        }
        this.drift(this.root, 90, { tint: mul(PALE, 0.6), box: V(110, 10, 120), vel: V(2, 0.5, 16), sway: V(3, 0, 0), dotSize: V2(0.8, 0.8), power: 0.5 }, V(0, 5, 0));
        this.stars(70, V(0, 230, -700));
        this.n.heli = this.heli(this.root);
        this.n.heli.g.position.copy(V(0, 0.2, -50));
        this.n.heli.beam.visible = false;
        this.n.heli.door.position.z = -8.8;
        const steel = this.clay(V(0.6, 0.62, 0.66), { vcol: 0 });
        for (const s of [-1, 1]) {
            this.box(this.root, V(3, 22, 3), steel, V(s * 9, 11, 60));
        }
        this.box(this.root, V(21, 3, 3), steel, V(0, 23, 60));
        this.n.man = this.gibran(this.root);
    }

    heliRunGo(t, k) {
        const u = Math.min(1, t / 5.3);
        const z = lerp(-28, 74, u);
        this.look(V(lerp(9, 2.5, k), lerp(6, 8.5, k), lerp(26, 104, smooth(0, 1, u))), V(lerp(-4, 0, k), lerp(9, 9.5, k), z - 10), lerp(46, 40, k));
        this.spin(this.n.heli, t);
        this.run(this.n.man, t * 9.4, 0.85);
        this.n.man.g.position.z = z;
        this.scarf(this.n.man, t, 1.8);
    }

    // --- kereta: depo malam (stage 5) dan stasiun Bandung (stage 6)

    // Lokomotif lapis baja, moncong menghadap +z, panjang 104 unit.
    loco(host, awake) {
        const g = this.node(host);
        const skin = this.clay(V(0.62, 0.65, 0.68));
        const dark = this.clay(V(0.32, 0.34, 0.38));
        const body = this.clay(V(0.5, 0.53, 0.56));
        prism(g, body, [V2(-52, 3.5), V2(-52, 25), V2(26, 25), V2(40, 20), V2(51, 11), V2(52, 4.5), V2(48, 3.5)], 24, V(), V(), 1.4, 'x');
        prism(g, skin, [V2(30, 23.6), V2(41, 19.6), V2(46, 15.2), V2(43, 14.6), V2(30, 18)], 18, V(0, 0.7, 0), V(), 0.3, 'x');
        const glass = this.clay(mul(TEAL, (awake ? 0.9 : 0.22)), { vcol: 0, glow: 0.7 });
        this.box(g, V(17, 4.6, 0.8), glass, V(0, 18.6, 43.2), V(-42, 0, 0));
        this.box(g, V(25, 1.6, 74), this.clay(AMBER, { vcol: 0, gain: 0.85 }), V(0, 9, -14));
        for (let i = 0; i < 7; i++) {
            this.box(g, V(25.2, 13, 1), dark, V(0, 16.5, 20 - i * 11));
        }
        for (let i = 0; i < 5; i++) {
            this.box(g, V(12, 2.6, 8), dark, V(0, 26, 12 - i * 14));
        }
        prism(g, dark, [V2(-12.6, 1.2), V2(12.6, 1.2), V2(9, 7.5), V2(-9, 7.5)], 3, V(0, 0, 52), V(), 0.4);
        for (let i = 0; i < 6; i++) {
            for (const s of [-1, 1]) {
                lathe(g, dark, [[0, -1], [3.4, -1], [3.4, 1], [0, 1]], 12, V(s * 9.6, 3.4, 36 - i * 15), V(0, 0, 90));
            }
        }
        const eye = this.lamp(PALE, (awake ? 1.4 : 0.12));
        for (const s of [-1, 1]) {
            this.box(g, V(4.6, 2.2, 1), eye, V(s * 7.6, 11.6, 50.6));
        }
        const beams = [];
        for (const s of [-1, 1]) {
            const b = this.beam(g, 1, 9, 100, PALE, (awake ? 0.2 : 0)).parent;
            b.position.copy(V(s * 7.6, 11.6, 51));
            b.rotation.x = Math.PI / 2 + 0.05;
            b.visible = awake;
            beams.push(b);
        }
        return { g: g, eye: eye, glass: glass, beams: beams };
    }

    boxcar(host, z) {
        const skin = this.clay(V(0.44, 0.46, 0.5));
        const dark = this.clay(V(0.26, 0.28, 0.31));
        prism(host, skin, [V2(-11.5, 4), V2(-11.5, 21), V2(-9, 24), V2(9, 24), V2(11.5, 21), V2(11.5, 4)], 92, V(0, 0, z), V(), 0.8);
        for (let i = 0; i < 9; i++) {
            this.box(host, V(24, 17, 1), dark, V(0, 12.5, z - 42 + i * 10.5));
        }
        this.box(host, V(18, 2.4, 80), dark, V(0, 2.6, z));
    }

    rails(x, len, mid = 0) {
        const steel = this.clay(mul(PALE, 0.8), { vcol: 0 });
        for (const s of [-1, 1]) {
            this.box(this.root, V(1, 1, len), steel, V(x + s * 7, 0.3, mid));
        }
        const ties = [];
        for (let i = 0; i < Math.trunc(len / 9); i++) {
            ties.push([V(x, -0.5, mid - len * 0.5 + i * 9), 21, 0.6, 3]);
        }
        this.blocks(ties, this.clay(V(0.28, 0.23, 0.19), { vcol: 0, rimCol: V() }));
    }

    // Kereta militer mati di jalur depo; penjaga berpatroli, Gibran mengintip dari balik peti.
    depot() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.6, 0.5), keyCol: mul(V(0.8, 0.86, 0.92), 0.75), rimCol: V(0.32, 0.38, 0.44), amb: 0.1, lampCol: mul(AMBER, 0.7), lampR: 62, lampPos: V(34, 40, 8), fog: V2(110, 360) });
        this.ground(V(0.15, 0.16, 0.18), -1, { pool: 300 });
        this.rails(0, 460, -60);
        this.rails(-42, 460, -60);
        this.n.train = this.loco(this.root, false);
        for (let i = 0; i < 3; i++) {
            this.boxcar(this.root, -101 - i * 96);
        }
        const deck = this.clay(V(0.34, 0.35, 0.37), { vcol: 0 });
        this.box(this.root, V(44, 5, 420), deck, V(38, 1.5, -90));
        this.box(this.root, V(1.6, 0.6, 420), this.clay(AMBER, { vcol: 0, gain: 0.8 }), V(18, 4.2, -90));
        const steel = this.clay(V(0.44, 0.47, 0.52));
        for (let i = 0; i < 6; i++) {
            const z = 46 - i * 46;
            tube(this.root, steel, [V(56, 4, z), V(56, 42, z), V(48, 51, z), V(-66, 58, z)], 1, 6);
            this.box(this.root, V(9, 1, 3), this.lamp(AMBER, (i !== 2 ? 1.1 : 0.1)), V(34, 49, z));
            if (i !== 2) {
                const b = this.beam(this.root, 2, 15, 44, AMBER, 0.24).parent;
                b.position.copy(V(34, 48, z));
                b.rotation.x = Math.PI;
            }
        }
        const crate = this.clay(V(0.46, 0.35, 0.2));
        for (const e of [[30, -22, 11], [44, -30, 14], [32, -76, 12], [48, -84, 9], [30, 70, 13], [45, 60, 10], [33, 84, 9]]) {
            this.box(this.root, V(e[2], e[2], e[2]), crate, V(e[0], add(4, mul(e[2], 0.5)), e[1]), V(0, this.rng.randfRange(-20, 20), 0));
            this.box(this.root, V(mul(e[2], 1.04), 1.2, mul(e[2], 1.04)), steel, V(e[0], add(4, mul(e[2], 0.5)), e[1]));
        }
        this.n.guard = [];
        for (let i = 0; i < 5; i++) {
            const r = this.robot(this.root, ['B', 'C', 'C', 'A', 'C'][i], V(), 0, { gain: 2.6 });
            const torch = this.beam(r.group, 0.5, 6.5, 40, RED, 0.5).parent;
            torch.position.copy(V(0, 10.5, 1.4));
            torch.rotation.x = Math.PI / 2 + 0.16;
            this.n.guard.push([r, [36, 28, -21, 40, -20][i], [10, -52, 30, -100, -60][i], (has([0, 1, 3], i) ? 4 : 0)]);
        }
        this.drift(this.root, 90, { tint: mul(PALE, 0.6), box: V(130, 50, 240), vel: V(2, 0.5, 3), dotSize: V2(0.6, 0.6), power: 0.45 }, V(10, 26, -20));
        // peti besar dan Gibran di latar depan
        this.box(this.root, V(20, 15, 16), crate, V(33, 7.5, 124));
        this.box(this.root, V(21, 1.4, 17), steel, V(33, 11, 124));
        this.n.man = this.gibran(this.root);
        this.n.man.g.position.copy(V(17, 0, 126));
        this.n.man.g.rotation.y = Math.PI + 0.12;
    }

    depotGo(t, k) {
        const c = smooth(0.35, 0.95, k);
        this.look(V(lerp(-34, 25, c), lerp(34, 13.5, c), lerp(96, 156, c)), V(lerp(6, 9, c), lerp(12, 13.5, c), lerp(-20, 20, c)), 42);
        for (let i = 0; i < 5; i++) {
            const e = this.n.guard[i];
            const r = e[0];
            const w = t * 0.32 + i * 0.7;
            const dir = Math.sign(Math.cos(w));
            r.group.position.copy(V(e[1], e[3], add(e[2], 26 * Math.sin(w))));
            r.group.rotation.y = lerpAngle(r.group.rotation.y, (dir > 0 ? 0 : Math.PI), 0.12);
            this.stride(r.rig, t * 3.4 + i, 0.42);
            r.rig.head.rotation.y = 0.5 * Math.sin(t * 0.9 + i);
        }
        const h = this.n.man;
        this.lean(h, 0.3 - 0.16 * smooth(0.7, 0.9, k) + 0.02 * Math.sin(t * 2));
        spin(h.head, V(-0.1, 0.4 * Math.sin(t * 0.7), 0));
        this.scarf(h, t, 0.7);
        // lampu depan kereta berkedip lemah: masih ada harapan
        const blink = (t % 1.9 < 0.12 || Math.abs(t % 1.9 - 0.3) < 0.05 ? 1 : 0.12);
        setU(this.n.train.eye, 'gain', (k > 0.45 ? blink : 0.12));
    }

    hall(z0, n) {
        const steel = this.clay(V(0.5, 0.53, 0.58));
        for (let i = 0; i < n; i++) {
            const z = z0 - i * 44;
            const arc = [];
            for (let j = 0; j < 13; j++) {
                const a = Math.PI * j / 12;
                arc.push(V(Math.cos(a) * 88, 26 + Math.sin(a) * 52, z));
            }
            tube(this.root, steel, arc, 1.3, 6);
            for (const s of [-1, 1]) {
                tube(this.root, steel, [V(s * 88, 0, z), V(s * 88, 27, z)], 1.8, 6);
                this.box(this.root, V(3, 1.2, 12), this.lamp(AMBER, 1), V(s * 44, 62, z));
            }
        }
    }

    // Kereta Gibran masuk dan mengerem di stasiun.
    bandungRail() {
        Object.assign(this.light, { keyDir: V(0.5, 0.6, 0.55), keyCol: mul(V(0.92, 0.88, 0.82), 0.8), rimCol: V(0.34, 0.36, 0.4), amb: 0.11, fog: V2(130, 430) });
        this.ground(V(0.15, 0.15, 0.17), -1, { pool: 420 });
        this.rails(0, 640, -150);
        this.rails(-40, 640, -150);
        this.box(this.root, V(46, 5, 640), this.clay(V(0.36, 0.37, 0.39), { vcol: 0 }), V(38, 1.5, -150));
        this.box(this.root, V(1.8, 0.6, 640), this.clay(AMBER, { vcol: 0, gain: 0.9 }), V(17.6, 4.2, -150));
        this.hall(40, 8);
        const crate = this.clay(V(0.44, 0.33, 0.2));
        for (let i = 0; i < 7; i++) {
            const s = this.rng.randfRange(8, 13);
            this.box(this.root, V(s, s, s), crate, V(this.rng.randfRange(34, 54), 4 + s * 0.5, 20 - i * 36), V(0, this.rng.randfRange(-30, 30), 0));
        }
        this.n.train = this.loco(this.root, true);
        this.boxcar(this.n.train.g, -101);
        this.n.steam = this.drift(this.root, 90, { tint: mul(PALE, 0.8), box: V(54, 26, 70), vel: V(2, 9, 2), sway: V(5, 0, 3), dotSize: V2(2.6, 2.6), power: 0.3, twinkle: 0.2 }, V());
        this.n.spark = this.drift(this.root, 50, { tint: AMBER, tintB: EMBER, box: V(30, 6, 60), vel: V(0, 6, -40), dotSize: V2(0.6, 0.6) }, V());
    }

    bandungRailGo(t, k) {
        const u = clamp(t / 3.6, 0, 1);
        const z = lerp(-250, 8, 1 - Math.pow(1 - u, 2.2));
        this.n.train.g.position.z = z;
        this.n.steam.position.copy(V(0, 12, z + 40));
        setU(this.n.steam.material, 'power', 0.1 + 0.3 * smooth(0.6, 1, u));
        this.n.spark.position.copy(V(0, 2, z));
        setU(this.n.spark.material, 'power', 1 - smooth(0.75, 1, u));
        this.look(V(lerp(-24, -33, k), lerp(7, 13, k), lerp(98, 116, k)), V(lerp(3, 6, k), lerp(18, 19, k), 0), 46);
        for (const b of this.n.train.beams) {
            b.rotation.x = Math.PI / 2 + 0.05;
        }
    }

    // Bandung dikepung: markas di tengah kota dan lorong rahasia di bawah tanah menuju ke sana.
    bandungCity() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.5, 0.6), keyCol: mul(V(0.8, 0.82, 0.88), 0.6), rimCol: mul(EMBER, 0.3), amb: 0.12, fog: V2(420, 1000) });
        for (let i = 0; i < 2; i++) {
            this.ridge([-520, -430][i], [96, 56][i], [64, 44][i], i * 2.9 + 0.4, this.clay([V(0.24, 0.27, 0.31), V(0.15, 0.17, 0.2)][i], { vcol: 0, amb: 0.8, keyCol: V(), rimCol: V(), fog: V2(900, 1500) }));
        }
        const list = [];
        while (list.length < 230) {
            const p = V(this.rng.randfRange(-330, 330), 0, this.rng.randfRange(-330, 60));
            if (V2(p.x - 90, p.z + 110).length() < 52) {
                continue;
            }
            list.push([p, this.rng.randfRange(12, 26), lerp(9, 46, Math.pow(this.rng.randf(), 2.4)), this.rng.randfRange(12, 26)]);
        }
        this.blocks(list, this.clay(V(0.42, 0.42, 0.44), { win: V2(5, 5), lit: 0.08, burn: 0.55, vcol: 0, winA: EMBER, winB: AMBER }));
        // tepi kota terpotong; lapisan tanah di bawahnya terlihat
        this.box(this.root, V(700, 3, 420), this.clay(V(0.24, 0.24, 0.25), { vcol: 0, rimCol: V() }), V(0, -1.6, -140));
        for (let i = 0; i < 5; i++) {
            this.box(this.root, V(700, 15.4, 2), this.clay(mul(V(0.3, 0.22, 0.15), (0.66 - i * 0.1)), { vcol: 0, amb: 0.5, rimCol: V() }), V(0, -11 - i * 16, 69));
        }
        // markas
        const steel = this.clay(V(0.75, 0.78, 0.82), { amb: 0.3 });
        hull(this.root, steel, [[0, 26, 26, 0.2], [30, 22, 22, 0.2], [34, 17, 17, 0.2], [82, 13, 13, 0.2], [86, 16, 16, 0.2], [92, 16, 16, 0.2]], V(90, 0, -110));
        tube(this.root, steel, [V(90, 92, -110), V(90, 132, -110)], 1.4, 6);
        this.n.beacon = this.lamp(TEAL, 1.3);
        this.ball(this.root, 4.2, this.n.beacon, V(90, 134, -110), 10);
        for (let i = 0; i < 4; i++) {
            this.box(this.root, V(27, 1.6, 27), this.n.beacon, V(90, 42 + i * 11, -110));
        }
        this.n.wave = [];
        for (let i = 0; i < 3; i++) {
            const m = this.lamp(TEAL, 0.8);
            this.n.wave.push([this.torus(this.root, 10, 0.3, m, V(90, 134, -110)), m]);
        }
        // lorong servis: titik cahaya mengalir dari stasiun ke markas
        this.n.path = [];
        const way = [V(-190, 4, 71), V(-190, -34, 71), V(-40, -40, 71), V(60, -34, 71), V(90, -30, 71), V(90, 2, 71)];
        for (let i = 0; i < 5; i++) {
            const a = way[i];
            const b = way[i + 1];
            const n = Math.trunc(a.distanceTo(b) / 8);
            for (let j = 0; j < n; j++) {
                const m = this.lamp(AMBER, 0.2);
                this.box(this.root, V(3.6, 3.6, 1), m, mix(a, b, j / n));
                this.n.path.push(m);
            }
        }
        this.box(this.root, V(70, 13, 20), this.clay(V(0.66, 0.66, 0.68), { win: V2(9, 13), lit: 0.8, vcol: 0, winA: AMBER }), V(-190, 6.5, 56));
        const red = this.drift(this.root, 210, { tint: RED, tintB: EMBER, box: V(560, 1, 330), sway: V(9, 0, 9), dotSize: V2(2.6, 2.6), power: 1, twinkle: 0.5 }, V(0, 5, -110));
        red.position.z = -110;
        for (let i = 0; i < 5; i++) {
            this.drift(this.root, 34, { tint: EMBER, tintB: AMBER, box: V(22, 48, 14), vel: V(5, 26, 0), dotSize: V2(3, 3) }, V([-250, -90, 10, 190, 280][i], 24, [-60, -190, -30, -210, -20][i]));
        }
        this.label = 'HEADQUARTERS';
        this.labelAt = V(90, 150, -110);
    }

    bandungCityGo(t, k) {
        this.look(V(lerp(-120, 40, k), lerp(60, 74, k), lerp(300, 268, k)), V(lerp(-60, 30, k), lerp(26, 34, k), -30), 46);
        setU(this.n.beacon, 'gain', 0.9 + 0.5 * Math.sin(t * 3));
        for (let i = 0; i < 3; i++) {
            const w = (t * 0.5 + i / 3) % 1;
            this.n.wave[i][0].scale.copy(mul(V(1, 1, 1), (0.6 + 7 * w)));
            setU(this.n.wave[i][1], 'gain', 0.9 * (1 - w));
        }
        const n = this.n.path.length;
        const head = clamp(k * 1.5, 0, 1) * n;
        for (let i = 0; i < n; i++) {
            const on = (i < head ? 0.55 + 0.6 * Math.pow(0.5 + 0.5 * Math.sin(i * 0.55 - t * 7), 3) : 0.1);
            setU(this.n.path[i], 'gain', on);
        }
    }

    // Drive kill-switch di tangan.
    bandungMan() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.55, 0.65), keyCol: mul(V(0.95, 0.88, 0.78), 0.85), rimCol: V(0.4, 0.44, 0.5), amb: 0.14, lampCol: mul(TEAL, 0.8), lampR: 7, fog: V2(60, 300) });
        this.box(this.root, V(150, 1, 400), this.clay(V(0.34, 0.35, 0.37), { vcol: 0, rimCol: V(), fog: V2(40, 260) }), V(30, -0.5, -120));
        this.box(this.root, V(1.8, 0.4, 400), this.clay(AMBER, { vcol: 0, gain: 0.9, fog: V2(40, 260) }), V(-17, 0.2, -120));
        this.hall(-20, 6);
        const tr = this.loco(this.root, true);
        tr.g.position.copy(V(-36, -4, -62));
        this.drift(this.root, 60, { tint: mul(PALE, 0.8), box: V(70, 24, 50), vel: V(2, 7, 0), sway: V(5, 0, 3), dotSize: V2(1.8, 1.8), power: 0.22, twinkle: 0.2 }, V(-30, 9, -10));
        this.n.man = this.gibran(this.root, false);
        this.n.man.g.rotation.y = 0.2;
        const hand = this.n.man.arms[1][2];
        this.n.drive = this.node(hand, V(0, -0.9, 0.5));
        this.n.glow = this.lamp(TEAL, 1.4);
        this.box(this.n.drive, V(1.5, 0.45, 2.3), this.clay(PALE, { vcol: 0 }));
        this.box(this.n.drive, V(0.9, 0.6, 1.5), this.n.glow);
        this.drift(this.n.drive, 26, { tint: TEAL, tintB: PALE, box: V(4, 7, 4), vel: V(0, 2.4, 0), dotSize: V2(0.2, 0.2) }, V(0, -3, 0));
    }

    bandungManGo(t, k) {
        const up = smooth(0.45, 0.7, k);
        this.look(V(lerp(9, 5, k), lerp(9.5, 8.6, k), lerp(25, 19, k)), V(lerp(-1.4, -1, k), lerp(8.4, 8.6, k), 0), 38);
        const h = this.n.man;
        this.lean(h, lerp(0.07, 0, up) + 0.01 * Math.sin(t * 1.8));
        spin(h.head, V(lerp(0.42, -0.04, up), lerp(-0.24, 0.16, up), 0));
        spin(h.arms[1][0], V(lerp(-0.75, -0.6, up), 0, 0.1));
        h.arms[1][1].rotation.x = -1.5 + 0.03 * Math.sin(t * 1.8);
        spin(h.arms[0][0], V(0.08, 0, -0.16));
        h.arms[0][1].rotation.x = -0.3;
        this.scarf(h, t, 0.8);
        setU(this.n.glow, 'gain', 1.1 + 0.35 * Math.sin(t * 4));
        this.all('lamp_pos', add(worldPos(this.n.drive), V(0, 0.5, 1)));
    }

    // --- jalan layang Pasupati di malam hujan (stage 7)

    car(host, mat, tall = 0) {
        prism(host, mat, [V2(-16, 1.6), V2(-16, 6.2), V2(-9 - tall, 7.4), V2(-6 - tall, 11 + tall), V2(5, 11 + tall), V2(9, 7), V2(16, 5.8), V2(16, 1.6)], 13, V(), V(), 0.6, 'x');
        for (const z of [-10, 10]) {
            this.box(host, V(14, 4.6, 5), this.clay(V(0.16, 0.16, 0.17), { vcol: 0 }), V(0, 2.3, z));
        }
    }

    span(wet) {
        this.box(this.root, V(190, 6, 1500), this.clay(V(0.2, 0.21, 0.24), { vcol: 0, rimCol: V(), fog: V2(160, 760) }), V(0, -3, -560));
        const paint = this.clay(mul(PALE, 0.75), { vcol: 0, fog: V2(160, 620) });
        const dash = [];
        for (let i = 0; i < 34; i++) {
            for (const x of [-70, -49, -28, 28, 49, 70]) {
                dash.push([V(x, 0, 120 - i * 32), 1.1, 0.25, 15]);
            }
        }
        this.blocks(dash, paint);
        for (const x of [-7, 7, -88, 88]) {
            this.box(this.root, V(1, 0.3, 1500), paint, V(x, 0.1, -560));
        }
        const wall = this.clay(V(0.52, 0.54, 0.58), { vcol: 0, fog: V2(200, 800) });
        for (const s of [-1, 1]) {
            this.box(this.root, V(3, 9, 1500), wall, V(s * 95, 4.5, -560));
        }
        this.box(this.root, V(9, 2.4, 1500), wall, V(0, 1.2, -560));
        // pilon dan kabelnya
        const stone = this.clay(V(0.86, 0.86, 0.88), { amb: 0.3, fog: V2(700, 1300) });
        hull(this.root, stone, [[0, 9, 13, 0.2], [70, 6.5, 9, 0.2], [205, 4.4, 6, 0.2], [212, 6, 7.4, 0.2], [230, 5, 6.4, 0.2]], V(0, 0, -430));
        this.n.crown = this.lamp(RED, 1.3);
        this.box(this.root, V(11, 4, 13), this.n.crown, V(0, 218, -430));
        const rope = this.clay(mul(PALE, 0.95), { vcol: 0, amb: 0.5, fog: V2(700, 1300) });
        for (let i = 0; i < 7; i++) {
            for (const s of [-1, 1]) {
                limb(this.root, rope, V(0, 200 - i * 9, -430), V(0, 2, -430 + s * (330 - i * 38)), 0.8, 0.8, 5);
            }
        }
        const steel = this.clay(V(0.44, 0.47, 0.52));
        for (let i = 0; i < 7; i++) {
            const z = 30 - i * 105;
            for (const s of [-1, 1]) {
                tube(this.root, steel, [V(s * 95, 6, z), V(s * 95, 58, z), V(s * 74, 63, z)], 0.9, 6);
                this.box(this.root, V(11, 1.4, 4), this.lamp(AMBER, ((i * 3 + Math.trunc(s)) % 4 ? 1.1 : 0.1)), V(s * 72, 62, z));
            }
        }
        const town = [];
        for (let i = 0; i < 230; i++) {
            const s = (i % 2 ? -1 : 1);
            const z = this.rng.randfRange(-900, 60);
            town.push([V(s * this.rng.randfRange(135, 520), -70, z), this.rng.randfRange(26, 54), lerp(40, 190, Math.pow(this.rng.randf(), 2)), this.rng.randfRange(26, 54)]);
        }
        this.blocks(town, this.clay(V(0.34, 0.36, 0.42), { win: V2(8, 9), lit: 0.2, burn: 0.12, vcol: 0, winA: mul(AMBER, 0.7), winB: mul(RED, 0.7), fog: V2(420, 1050) }));
        if (wet) {
            this.drift(this.root, 260, { tint: V(0.6, 0.68, 0.78), box: V(200, 130, 240), vel: V(-26, -190, 0), dotSize: V2(0.28, 8), power: 0.55, twinkle: 0 }, V(0, 56, 0));
        }
        const dead = this.clay(V(0.4, 0.41, 0.44));
        for (const e of [[-58, -70, 0.3, 0], [-22, -118, -0.5, 1], [40, -96, 1.2, 3], [62, -160, 0.1, 0], [-68, -210, -0.2, 4], [20, -236, 0.9, 0], [-36, -290, 0.2, 0], [54, -318, -0.7, 2], [-60, -380, 1.4, 0]]) {
            const c = this.node(this.root, V(e[0], 0, e[1]));
            c.rotation.y = e[2];
            this.car(c, dead, e[3]);
        }
        for (const e of [[-22, -118], [54, -318]]) {
            this.drift(this.root, 44, { tint: EMBER, tintB: AMBER, box: V(13, 26, 13), vel: V(-3, 20, 0), dotSize: V2(2, 2) }, V(e[0], 18, e[1]));
        }
    }

    storm(t) {
        const f = Math.max(Math.exp(-fposmod(t - 1.3, 4.7) * 7), 0.7 * Math.exp(-fposmod(t - 1.55, 4.7) * 9));
        return f;
    }

    deck() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.65, 0.55), keyCol: mul(V(0.72, 0.8, 0.95), 0.75), rimCol: V(0.3, 0.36, 0.46), amb: 0.1, fog: V2(220, 760) });
        this.span(true);
        this.n.bots = [];
        for (let i = 0; i < 7; i++) {
            this.n.bots.push([this.robot(this.root, ['C', 'B', 'C', 'A', 'C', 'C', 'B'][i], V([-40, 14, 60, -14, 36, -66, 76][i], 0, [-160, -178, -205, -226, -262, -256, -120][i]), 0, { gain: 3 }), i * 1.3]);
        }
        this.n.man = this.gibran(this.root);
        this.n.man.g.rotation.y = Math.PI;
    }

    deckGo(t, k) {
        const c = smooth(0, 0.9, k);
        this.look(V(lerp(-120, -46, c), lerp(150, 16, c), lerp(110, 48, c)), V(lerp(0, -8, c), lerp(46, 26, c), lerp(-300, -130, c)), lerp(48, 46, c));
        this.run(this.n.man, t * 4.4, 0.4);
        this.n.man.g.position.copy(V(-34, this.n.man.g.position.y, 6 - t * 1.2));
        this.scarf(this.n.man, t, 1.5);
        for (const e of this.n.bots) {
            const r = e[0];
            r.group.position.z += 0;
            r.rig.head.rotation.y = 0.7 * Math.sin(add(t * 0.8, e[1]));
            r.group.rotation.y = 0.35 * Math.sin(add(t * 0.4, e[1]));
        }
        setU(this.n.crown, 'gain', (t % 1.4 < 0.7 ? 1.4 : 0.3));
        this.all('key_col', mul(V(0.72, 0.8, 0.95), (0.75 + 1.1 * this.storm(t))));
    }

    deckMan() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.5, 0.65), keyCol: mul(V(0.72, 0.8, 0.95), 0.9), rimCol: mul(AMBER, 0.5), amb: 0.12, fog: V2(220, 760) });
        this.span(true);
        this.drift(this.root, 70, { tint: V(0.7, 0.78, 0.88), box: V(60, 2, 60), vel: V(0, 6, 0), dotSize: V2(0.4, 0.4), power: 0.6, twinkle: 0.9 }, V(0, 0.8, 0));
        this.n.bots = [];
        for (let i = 0; i < 5; i++) {
            this.n.bots.push([this.robot(this.root, ['C', 'B', 'A', 'C', 'C'][i], V([-62, -14, -24, 16, -80][i], 0, [-62, -78, -104, -110, -92][i]), 0, { gain: 2.8 }), i * 1.1]);
        }
        this.n.man = this.gibran(this.root);
    }

    deckManGo(t, k) {
        this.look(V(lerp(-46, -29, k), lerp(3.2, 5, k), lerp(27, 23, k)), V(lerp(-32, -31.4, k), lerp(10, 8.6, k), 0), 46);
        const h = this.n.man;
        h.g.position.x = -34;
        h.g.rotation.y = lerp(0.5, -0.12, smooth(0.1, 0.5, k));
        this.lean(h, 0.03 + 0.012 * Math.sin(t * 2));
        spin(h.head, V(0, lerp(0.5, 0, smooth(0, 0.4, k)), 0));
        this.scarf(h, t, 1.7);
        for (const e of this.n.bots) {
            const r = e[0];
            r.group.position.z = sub(lerp(-100, -46, k), mul(e[1], 12));
            this.stride(r.rig, add(t * 4, e[1]), 0.5);
        }
        setU(this.n.crown, 'gain', (t % 1.4 < 0.7 ? 1.4 : 0.3));
        this.all('key_col', mul(V(0.72, 0.8, 0.95), (0.9 + 1.1 * this.storm(t + 0.6))));
    }

    // --- tol Cisumdawu (stage 8)

    // GRD LTV-45, moncong +z, panjang 37 unit.
    ltv(host) {
        const g = this.node(host);
        const skin = this.clay(V(0.62, 0.64, 0.56));
        const dark = this.clay(V(0.24, 0.25, 0.27));
        const glass = this.clay(mul(TEAL, 0.5), { vcol: 0, amb: 0.5 });
        prism(g, skin, [V2(-18, 4), V2(-18.6, 10.6), V2(-15.5, 15.6), V2(3.6, 15.6), V2(8.4, 11.2), V2(16.6, 9.8), V2(18.6, 7), V2(17.2, 3.6)], 14, V(), V(), 0.8, 'x');
        this.box(g, V(11.6, 0.5, 5), glass, V(0, 13.6, 6.1), V(42, 0, 0));
        for (const s of [-1, 1]) {
            for (const z of [-9, -1]) {
                this.box(g, V(0.5, 3, 6), glass, V(s * 7.1, 12.6, z));
            }
            this.box(g, V(0.6, 1, 30), this.clay(AMBER, { vcol: 0, gain: 0.9 }), V(s * 7.2, 8.4, -1));
            tube(g, dark, [V(s * 5.4, 4, 17.6), V(s * 5.4, 9.6, 19.6), V(0, 10.2, 19.8)], 0.55, 6);
            this.box(g, V(3, 1.5, 0.8), this.lamp(PALE, 1.5), V(s * 4.6, 7.6, 18.4));
            this.box(g, V(2.6, 1.2, 0.6), this.lamp(RED, 1.2), V(s * 5, 9.2, -18.5));
        }
        this.box(g, V(9, 3.2, 0.8), dark, V(0, 7.4, 18));
        const spins = [];
        for (const s of [-1, 1]) {
            for (const z of [-11, 11]) {
                spins.push(this.wheel(g, 3.9, 1.7, V(s * 7.3, 3.9, z), dark, this.clay(mul(PALE, 0.6), { vcol: 0 })));
            }
        }
        const ring = this.torus(g, 3.9, 0.7, dark, V(0, 15.9, -5));
        const beams = [];
        for (const s of [-1, 1]) {
            const b = this.beam(g, 0.8, 8, 74, PALE, 0.24).parent;
            b.position.copy(V(s * 4.6, 7.6, 19));
            b.rotation.x = Math.PI / 2 + 0.07;
            beams.push(b);
        }
        return { g: g, spins: spins, ring: ring, beams: beams };
    }

    // Pickup lapis baja musuh dengan dua robot di baknya.
    raider(host) {
        const g = this.node(host);
        const skin = this.clay(V(0.42, 0.4, 0.42), { rimCol: mul(RED, 0.5) });
        const dark = this.clay(V(0.2, 0.2, 0.22));
        prism(g, skin, [V2(-19, 4), V2(-19, 9.4), V2(-3, 9.4), V2(-1.6, 14.6), V2(5.4, 14.6), V2(9, 10), V2(18, 8.6), V2(19, 4)], 13.6, V(), V(), 0.6, 'x');
        this.box(g, V(11.4, 0.5, 4.8), dark, V(0, 12.6, 7.4), V(50, 0, 0));
        for (const s of [-1, 1]) {
            this.box(g, V(3.4, 1.3, 0.8), this.lamp(RED, 1.6), V(s * 4.4, 7.4, 18.8));
        }
        this.box(g, V(10, 0.9, 1.4), this.lamp(RED, 1.3), V(0, 15.4, 2));
        const spins = [];
        for (const s of [-1, 1]) {
            for (const z of [-12, 11]) {
                spins.push(this.wheel(g, 3.9, 1.7, V(s * 7, 3.9, z), dark, skin));
            }
        }
        const bots = [];
        for (const s of [-1, 1]) {
            bots.push(this.robot(g, (s < 0 ? 'B' : 'A'), V(s * 3.4, 7.6, -10 + s * 2), 0, { gain: 2.7 }));
        }
        return { g: g, spins: spins, bots: bots };
    }

    toll(dusk) {
        this.ground(V(0.16, 0.2, 0.15), -1, { pool: 700 });
        this.box(this.root, V(150, 1, 1500), this.clay(V(0.2, 0.2, 0.22), { vcol: 0, rimCol: V(), fog: V2(120, 620) }), V(0, -0.5, -300));
        for (let i = 0; i < 3; i++) {
            this.ridge([-820, -700, -580][i], [150, 96, 50][i], [90, 66, 44][i], i * 3.7 + 1, this.clay([mul(dusk, 0.5), mul(dusk, 0.32), mul(dusk, 0.18)][i], { vcol: 0, amb: 1, keyCol: V(), rimCol: V(), fog: V2(1200, 2000) }));
        }
        this.n.pass = [];
        const paint = this.clay(mul(PALE, 0.8), { vcol: 0, fog: V2(120, 520) });
        for (let i = 0; i < 22; i++) {
            for (const x of [-24, 24]) {
                this.n.pass.push([this.box(this.root, V(1.4, 0.3, 16), paint, V(x, 0.1, 0)), i * 36]);
            }
        }
        for (const x of [-70, 70]) {
            this.box(this.root, V(1.4, 0.3, 1500), paint, V(x, 0.1, -300));
        }
        const steel = this.clay(V(0.6, 0.62, 0.66), { vcol: 0, fog: V2(160, 620) });
        for (const s of [-1, 1]) {
            this.box(this.root, V(1.2, 3.4, 1500), steel, V(s * 78, 6, -300));
            for (let i = 0; i < 26; i++) {
                this.n.pass.push([this.box(this.root, V(1.6, 7, 1.6), steel, V(s * 78, 3.5, 0)), i * 30]);
            }
        }
        for (let i = 0; i < 8; i++) {
            const s = (i % 2 ? -1 : 1);
            const p = this.node(this.root);
            tube(p, steel, [V(s * 84, 0, 0), V(s * 84, 56, 0), V(s * 60, 62, 0)], 1, 6);
            this.box(p, V(12, 1.6, 4), this.lamp(AMBER, 1.1), V(s * 58, 61, 0));
            this.n.pass.push([p, i * 98]);
        }
        const leaf = this.clay(V(0.16, 0.27, 0.17), { fog: V2(120, 560) });
        for (let i = 0; i < 26; i++) {
            const tr = this.node(this.root, V((i % 2 ? -1 : 1) * this.rng.randfRange(104, 190), 0, 0));
            for (let j = 0; j < 3; j++) {
                this.ball(tr, this.rng.randfRange(12, 20), leaf, V(this.rng.randfRange(-10, 10), this.rng.randfRange(12, 28), this.rng.randfRange(-8, 8)), 7);
            }
            this.n.pass.push([tr, i * 30]);
        }
        this.n.streak = this.drift(this.root, 70, { tint: mul(PALE, 0.7), box: V(130, 40, 260), vel: V(0, 0, -260), dotSize: V2(0.5, 0.5), power: 0.5, twinkle: 0 }, V(0, 24, -40));
    }

    tollRoll(t) {
        this.pass(this.n.pass, t * 150, 90, 780);
    }

    tollRide(v, t, ph = 0) {
        v.g.position.y = 0.25 * Math.sin(t * 11 + ph);
        spin(v.g, V(0.012 * Math.sin(t * 7 + ph), 0.02 * Math.sin(t * 0.9 + ph), 0.01 * Math.sin(t * 5 + ph)));
        for (const w of v.spins) {
            w.rotation.y = -t * 9;   // lebih cepat dari ini tampak berputar mundur di 24 fps
        }
    }

    tollDrive() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.5, 0.6), keyCol: mul(V(1, 0.86, 0.68), 0.85), rimCol: mul(EMBER, 0.5), amb: 0.13, fog: V2(260, 900) });
        this.toll(V(0.62, 0.42, 0.34));
        this.n.car = this.ltv(this.root);
        this.n.man = this.gibran(this.n.car.g);
        this.n.man.g.position.copy(V(0, 8.6, -5));
        this.drift(this.root, 60, { tint: V(0.5, 0.45, 0.4), box: V(26, 9, 60), vel: V(0, 3, -90), dotSize: V2(2.2, 2.2), power: 0.35, twinkle: 0 }, V(0, 4, -52));
    }

    tollDriveGo(t, k) {
        this.tollRoll(t);
        this.tollRide(this.n.car, t);
        this.look(V(lerp(-62, -30, k), lerp(8, 15, k), lerp(66, 72, k)), V(lerp(6, 3, k), lerp(13, 10.5, k), lerp(-10, -6, k)), 40);
        this.scarf(this.n.man, t, 2.2);
        this.n.man.g.rotation.y = 0.5 * Math.sin(t * 0.8);
    }

    tollGunner() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.45, 0.65), keyCol: mul(V(1, 0.86, 0.68), 0.95), rimCol: mul(EMBER, 0.6), amb: 0.14, fog: V2(260, 900) });
        this.toll(V(0.62, 0.42, 0.34));
        this.n.car = this.ltv(this.root);
        for (const b of this.n.car.beams) {
            b.visible = false;
        }
        this.n.man = this.gibran(this.n.car.g);
        this.n.man.g.position.copy(V(0, 9, -5));
    }

    tollGunnerGo(t, k) {
        this.tollRoll(t);
        this.tollRide(this.n.car, t);
        this.look(V(lerp(-20, -10, k), lerp(16, 18.5, k), lerp(14, 16, k)), V(lerp(0.6, 0.2, k), lerp(15.6, 16, k), -5), 42);
        const h = this.n.man;
        h.g.rotation.y = lerp(-0.75, 0.1, smooth(0.3, 0.8, k));
        h.head.rotation.y = lerp(0.35, -0.5, smooth(0.15, 0.6, k));
        this.lean(h, 0.06 + 0.02 * Math.sin(t * 7));
        this.scarf(h, t, 2.4);
    }

    tollPursuit() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.5, 0.65), keyCol: mul(V(1, 0.86, 0.68), 0.75), rimCol: mul(RED, 0.45), amb: 0.12, fog: V2(260, 900) });
        this.toll(V(0.62, 0.36, 0.3));
        this.n.car = this.ltv(this.root);
        this.n.man = this.gibran(this.n.car.g);
        this.n.man.g.position.copy(V(0, 8.6, -5));
        this.n.foe = [];
        for (let i = 0; i < 4; i++) {
            const f = this.raider(this.root);
            f.g.position.x = [-46, 47, -14, 22][i];
            this.n.foe.push([f, [-92, -118, -176, -230][i], i * 1.4]);
        }
        // kapal tempur mengintai jauh di belakang
        this.n.ship = this.node(this.root);
        const dark = this.clay(V(0.36, 0.36, 0.4), { rimCol: mul(RED, 0.7), fog: V2(900, 1500) });
        hull(this.n.ship, dark, [[-34, 4, 4], [-14, 11, 8], [10, 10, 8], [28, 4, 4]], V(), V(), 'z');
        for (const s of [-1, 1]) {
            prism(this.n.ship, dark, [V2(s * 8, 8), V2(s * 42, -6), V2(s * 42, -14), V2(s * 8, -12)], 2.4, V(), V(), 0.3, 'y');
            this.ball(this.n.ship, 3, this.lamp(RED, 1.5), V(s * 41, 0, -4), 8);
        }
        this.n.eye = this.beam(this.n.ship, 2, 24, 230, PALE, 0.4).parent;
    }

    tollPursuitGo(t, k) {
        this.tollRoll(t);
        this.tollRide(this.n.car, t);
        this.look(V(lerp(26, -20, k), lerp(26, 32, k), lerp(66, 74, k)), V(lerp(0, 2, k), lerp(6, 9, k), -40), 46);
        this.n.man.g.rotation.y = Math.PI + 0.4 * Math.sin(t * 1.2);
        this.scarf(this.n.man, t, 2.2);
        for (const e of this.n.foe) {
            const f = e[0];
            this.tollRide(f, t, e[2]);
            f.g.position.z = add(sub(e[1], 90 * (1 - smooth(0, 0.8, k))), 5 * Math.sin(add(t * 1.1, e[2])));
            for (const r of f.bots) {
                r.rig.armR.rotation.x = -1.4 + 0.06 * Math.sin(t * 9);
                r.rig.armL.rotation.x = -1.2;
            }
        }
        this.n.ship.position.copy(V(90 * Math.sin(t * 0.35), 118 + 4 * Math.sin(t), -420));
        spin(this.n.eye, V(Math.PI - 0.9, 0, 0.35 * Math.sin(t * 0.8)));
    }

    // --- bandara Kertajati (stage 9)

    // Pesawat angkut, moncong +z, panjang 104 unit.
    plane(host) {
        const g = this.node(host);
        const skin = this.clay(V(0.78, 0.8, 0.83));
        const dark = this.clay(V(0.34, 0.36, 0.4));
        hull(g, skin, [[-52, 2.4, 2, 0.4, 0, 19], [-34, 6, 6, 0.4, 0, 15.6], [-14, 8.4, 8.4, 0.4, 0, 13.4], [24, 8.4, 8.4, 0.4, 0, 13], [38, 6.8, 6.6, 0.4, 0, 12], [47, 3.8, 3.6, 0.4, 0, 10.6], [51, 1.2, 1.2, 0.4, 0, 10]], V(), V(), 'z');
        this.box(g, V(9, 2.6, 1), this.clay(mul(TEAL, 0.8), { vcol: 0, glow: 0.6 }), V(0, 16, 41.8), V(-48, 0, 0));
        for (const s of [-1, 1]) {
            prism(g, skin, [V2(s * 4, 14), V2(s * 62, -4), V2(s * 62, -12), V2(s * 4, -8)], 1.8, V(0, 21.4, 0), V(), 0.4, 'y');
            prism(g, skin, [V2(s * 1, -40), V2(s * 23, -48), V2(s * 23, -54), V2(s * 1, -53)], 1.2, V(0, 41, 0), V(), 0.3, 'y');
            for (const x of [20, 38]) {
                const e = this.node(g, V(s * x, 16.4, 11 - x * 0.24));
                e.rotation.x = Math.PI / 2;
                lathe(e, dark, [[0, -9], [2.4, -9], [4.6, -2], [4.9, 6], [4.2, 8], [3.4, 6.4], [0, 5.4]], 12);
                this.torus(e, 4.6, 0.32, this.lamp(TEAL, 1), V(0, 7.8, 0));
            }
            hull(g, dark, [[-12, 1.8, 2.2, 0.3, s * 9.2, 6.4], [10, 1.8, 2.2, 0.3, s * 9.2, 6.4]], V(), V(), 'z');
            this.ball(g, 1.2, this.lamp((s < 0 ? RED : PALE), 1.4), V(s * 62, 21.6, -8), 6);
            for (const z of [-8, 0, 6]) {
                lathe(g, dark, [[0, -1.2], [2.9, -1.2], [2.9, 1.2], [0, 1.2]], 12, V(s * 8.6, 2.9, z), V(0, 0, 90));
            }
        }
        for (const x of [-1.8, 1.8]) {
            lathe(g, dark, [[0, -0.9], [2.4, -0.9], [2.4, 0.9], [0, 0.9]], 12, V(x, 2.4, 36), V(0, 0, 90));
        }
        limb(g, dark, V(0, 3, 36), V(0, 8, 36), 0.8, 0.8);
        prism(g, skin, [V2(-34, 20), V2(-46, 42), V2(-54, 42), V2(-52, 19)], 1.6, V(), V(), 0.4, 'x');
        this.box(g, V(17.2, 1.4, 64), this.clay(AMBER, { vcol: 0, gain: 0.85 }), V(0, 11, -2));
        return { g: g };
    }

    // Bandara dari arah gerbang: atap bergelombang, menara, dan lampu sorot musuh.
    airField() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.5, 0.65), keyCol: mul(V(0.95, 0.82, 0.68), 0.75), rimCol: V(0.34, 0.36, 0.42), amb: 0.13, fog: V2(330, 900) });
        this.ground(V(0.18, 0.2, 0.17), -1, { pool: 700 });
        for (let i = 0; i < 2; i++) {
            this.ridge([-820, -700][i], [92, 48][i], [52, 38][i], i * 4.1 + 2, this.clay([V(0.3, 0.24, 0.24), V(0.18, 0.16, 0.17)][i], { vcol: 0, amb: 0.9, keyCol: V(), rimCol: V(), fog: V2(1200, 2000) }));
        }
        const road = this.clay(V(0.24, 0.24, 0.26), { vcol: 0, rimCol: V() });
        this.box(this.root, V(64, 1, 420), road, V(0, -0.4, 150));
        this.box(this.root, V(460, 1, 90), road, V(0, -0.4, -36));
        const paint = this.clay(mul(PALE, 0.8), { vcol: 0 });
        for (let i = 0; i < 16; i++) {
            this.box(this.root, V(1.6, 0.3, 11), paint, V(0, 0.2, 20 + i * 22));
        }
        const skin = this.clay(V(0.84, 0.84, 0.86), { vcol: 0, amb: 0.28 });
        // atap terminal: lima lengkung yang makin tinggi ke tengah
        for (let i = 0; i < 5; i++) {
            const h = [34, 48, 64, 48, 34][i];
            const x = (i - 2) * 62;
            const arc = [];
            for (let j = 0; j < 11; j++) {
                const a = Math.PI * j / 10;
                arc.push(V2(x - Math.cos(a) * 36, h - 13 + Math.sin(a) * 13));
            }
            for (let j = 0; j < 11; j++) {
                const a = Math.PI - Math.PI * j / 10;
                arc.push(V2(x - Math.cos(a) * 33.5, h - 14.6 + Math.sin(a) * 11));
            }
            for (let j = 0; j < 10; j++) {
                prism(this.root, skin, [arc[j], arc[j + 1], arc[20 - j], arc[21 - j]], 74 + h * 0.3, V(0, 0, -130), V(), 0);
            }
            this.box(this.root, V(60, h - 12, 54), this.clay(V(0.34, 0.37, 0.4), { win: V2(7, 9), lit: 0.5, vcol: 0, winA: mul(AMBER, 0.8), winB: mul(RED, 0.8) }), V(x, (h - 12) * 0.5, -134));
        }
        // menara pengawas
        lathe(this.root, skin, [[8, 0], [5.4, 20], [5, 92], [12, 100], [12.4, 103], [9, 116], [10, 118], [0, 122]], 14, V(196, 0, -150));
        lathe(this.root, this.clay(RED, { glow: 0.9, vcol: 0, gain: 0.8 }), [[12.3, 103.6], [9.6, 114.6]], 14, V(196, 0, -150));
        this.n.eye = this.beam(this.root, 2, 30, 300, PALE, 0.4).parent;
        this.n.eye.position.copy(V(196, 122, -150));
        const steel = this.clay(V(0.5, 0.52, 0.56));
        for (let i = 0; i < 9; i++) {
            for (const s of [-1, 1]) {
                const z = 300 - i * 38;
                tube(this.root, steel, [V(s * 38, 0, z), V(s * 38, 26, z), V(s * 28, 29, z)], 0.6, 5);
                this.box(this.root, V(6, 1, 2.4), this.lamp(AMBER, ((i + Math.trunc(s)) % 3 ? 1.1 : 0.1)), V(s * 27, 28.4, z));
            }
        }
        const dead = this.clay(V(0.38, 0.39, 0.42));
        for (let i = 0; i < 26; i++) {
            const c = this.node(this.root, V((i % 2 ? -1 : 1) * this.rng.randfRange(56, 190), 0, this.rng.randfRange(8, 190)));
            c.scale.copy(mul(V(1, 1, 1), 0.42));
            c.rotation.y = Math.PI / 2;
            this.car(c, dead, (i % 4 === 0 ? 3 : 0));
        }
        this.drift(this.root, 190, { tint: RED, tintB: EMBER, box: V(330, 1, 210), sway: V(8, 0, 8), dotSize: V2(2.4, 2.4), twinkle: 0.4 }, V(0, 4, 40));
        for (const x of [-150, 90]) {
            this.drift(this.root, 40, { tint: EMBER, tintB: AMBER, box: V(18, 40, 12), vel: V(5, 24, 0), dotSize: V2(2.6, 2.6) }, V(x, 18, 10));
            this.drift(this.root, 26, { tint: V(0.32, 0.27, 0.25), box: V(50, 130, 30), vel: V(14, 22, 0), dotSize: V2(12, 12), power: 0.32, twinkle: 0 }, V(x + 26, 96, 0));
        }
    }

    airFieldGo(t, k) {
        this.look(V(lerp(-96, -18, k), lerp(30, 58, k), lerp(300, 214, k)), V(lerp(30, 34, k), lerp(44, 38, k), -120), 44);
        spin(this.n.eye, V(Math.PI / 2 + 0.5, 0 + 1.1 * Math.sin(t * 0.55), 0));
    }

    // Pesawat angkut menunggu di landasan.
    airTransport() {
        Object.assign(this.light, { keyDir: V(-0.55, 0.5, 0.6), keyCol: mul(V(0.95, 0.84, 0.72), 0.9), rimCol: V(0.36, 0.4, 0.48), amb: 0.13, fog: V2(240, 800) });
        this.ground(V(0.17, 0.18, 0.2), -0.5, { pool: 600 });
        this.ridge(-700, 60, 46, 3.1, this.clay(V(0.24, 0.2, 0.2), { vcol: 0, amb: 0.9, keyCol: V(), rimCol: V(), fog: V2(1200, 2000) }));
        const paint = this.clay(mul(PALE, 0.8), { vcol: 0, fog: V2(160, 640) });
        for (let i = 0; i < 12; i++) {
            this.box(this.root, V(3, 0.3, 26), paint, V(30, 0.2, 60 - i * 50));
        }
        for (let i = 0; i < 18; i++) {
            for (const x of [-62, 122]) {
                this.box(this.root, V(1.6, 1.6, 1.6), this.lamp((i % 2 ? AMBER : PALE), 1.3), V(x, 1, 50 - i * 34));
            }
        }
        this.n.plane = this.plane(this.root);
        this.n.plane.g.scale.copy(mul(V(1, 1, 1), 1.5));
        this.n.plane.g.position.copy(V(32, 0, -150));
        this.n.plane.g.rotation.y = -0.55;
        this.n.guard = [];
        for (let i = 0; i < 4; i++) {
            const r = this.robot(this.root, ['C', 'B', 'C', 'A'][i], V([-14, 74, 24, -40][i], 0, [-84, -76, -58, -120][i]), 0, { gain: 2.6 });
            const torch = this.beam(r.group, 0.5, 6, 38, RED, 0.45).parent;
            torch.position.copy(V(0, 10.5, 1.4));
            torch.rotation.x = Math.PI / 2 + 0.16;
            this.n.guard.push([r, i * 1.7, r.group.position.clone()]);
        }
        this.n.man = this.gibran(this.root);
        this.n.man.g.position.copy(V(-9, 0, 18));
        this.n.man.g.rotation.y = Math.PI - 0.3;
    }

    airTransportGo(t, k) {
        this.look(V(lerp(-22, -14, k), lerp(8, 14, k), lerp(58, 46, k)), V(lerp(10, 14, k), lerp(16, 15, k), -90), 44);
        for (const e of this.n.guard) {
            const r = e[0];
            const w = add(t * 0.5, e[1]);
            r.group.position.copy(add(e[2], V(14 * Math.sin(w), 0, 0)));
            r.group.rotation.y = Math.PI / 2 * Math.sign(Math.cos(w));
            this.stride(r.rig, add(t * 3.6, e[1]), 0.42);
        }
        const h = this.n.man;
        this.lean(h, 0.05 + 0.012 * Math.sin(t * 1.9));
        h.head.rotation.y = -0.2 + 0.15 * Math.sin(t * 0.7);
        this.scarf(h, t, 1.2);
    }

    // --- ibu kota Nusantara (stage 11)

    palace(host, s) {
        const g = this.node(host);
        g.scale.copy(mul(V(1, 1, 1), s));
        const stone = this.clay(V(0.7, 0.7, 0.72), { vcol: 0, amb: 0.2, fog: V2(900, 1700) });
        for (let i = 0; i < 4; i++) {
            this.box(g, V(150 - i * 18, 5, 62 - i * 9), stone, V(0, 2.5 + i * 5, 0));
        }
        this.box(g, V(84, 15, 26), this.clay(V(0.34, 0.36, 0.4), { win: V2(6, 7.5), lit: 0.6, vcol: 0, winA: mul(RED, 0.9), winB: mul(AMBER, 0.7) }), V(0, 27, 0));
        const bird = this.node(g, V(0, 56, 2));
        bird.scale.copy(mul(V(1, 1, 1), 1.35));
        const far = { vcol: 0, amb: 0.34, gain: 1.5, fog: V2(1200, 2000) };
        this.bird(bird, this.clay(V(0.86, 0.68, 0.36), far), this.clay(V(0.6, 0.5, 0.36), far), this.clay(V(0.36, 0.33, 0.3), far));
        setU(this.n.core, 'tint', RED);
        return g;
    }

    iknAxis() {
        Object.assign(this.light, { keyDir: V(-0.45, 0.5, 0.7), keyCol: mul(V(0.95, 0.86, 0.72), 0.85), rimCol: V(0.36, 0.36, 0.42), amb: 0.13, fog: V2(420, 1150) });
        this.ground(V(0.13, 0.19, 0.13), -1, { pool: 900 });
        for (let i = 0; i < 2; i++) {
            this.ridge([-900, -780][i], [110, 62][i], [58, 44][i], i * 2.3 + 5, this.clay([V(0.16, 0.24, 0.2), V(0.1, 0.16, 0.13)][i], { vcol: 0, amb: 1, keyCol: V(), rimCol: V(), fog: V2(1300, 2200) }));
        }
        const pal = this.palace(this.root, 2.5);
        pal.position.copy(V(0, 0, -470));
        this.box(this.root, V(96, 1, 900), this.clay(V(0.3, 0.3, 0.32), { vcol: 0, rimCol: V() }), V(0, -0.4, 40));
        const paint = this.clay(mul(PALE, 0.8), { vcol: 0 });
        for (const s of [-1, 1]) {
            this.box(this.root, V(1.6, 0.3, 900), paint, V(s * 44, 0.2, 40));
        }
        for (let i = 0; i < 20; i++) {
            this.box(this.root, V(1.6, 0.3, 16), paint, V(0, 0.2, 280 - i * 34));
        }
        const leaf = this.clay(V(0.2, 0.36, 0.22), { rimCol: mul(AMBER, 0.2) });
        const balls = [];
        for (let i = 0; i < 15; i++) {
            for (const s of [-1, 1]) {
                const z = 270 - i * 40;
                this.ball(this.root, 11, leaf, V(s * 66, 17, z), 7);
                this.ball(this.root, 8, leaf, V(s * 70, 27, z + 4), 7);
                this.box(this.root, V(2, 12, 2), leaf, V(s * 66, 6, z));
                this.ball(this.root, 2, this.lamp(AMBER, 1.1), V(s * 52, 13, z + 20), 6);
            }
        }
        const list = [];
        while (list.length < 150) {
            const p = V(this.rng.randfRange(-430, 430), 0, this.rng.randfRange(-420, 240));
            if (Math.abs(p.x) < 96) {
                continue;
            }
            list.push([p, this.rng.randfRange(22, 44), lerp(20, 96, Math.pow(this.rng.randf(), 1.8)), this.rng.randfRange(22, 44)]);
        }
        this.blocks(list, this.clay(V(0.44, 0.46, 0.48), { win: V2(6, 7), lit: 0.26, vcol: 0, winA: mul(TEAL, 0.34), winB: mul(RED, 0.6) }));
        this.drift(this.root, 130, { tint: RED, tintB: EMBER, box: V(86, 1, 520), sway: V(8, 0, 8), dotSize: V2(3, 3), twinkle: 0.4 }, V(0, 4, -80));
        this.n.beams = [];
        for (const s of [-1, 1]) {
            const b = this.beam(this.root, 3, 26, 460, RED, 0.4).parent;
            b.position.copy(V(s * 175, 20, -470));
            this.n.beams.push([b, s]);
        }
    }

    iknAxisGo(t, k) {
        this.look(V(lerp(-30, 0, k), lerp(16, 86, k), lerp(300, 250, k)), V(0, lerp(92, 104, k), -400), 44);
        this.birdPose(t * 0.35, 1);
        setU(this.n.core, 'gain', 1.1 + 0.5 * Math.sin(t * 2.4));
        for (const e of this.n.beams) {
            spin(e[0], V(-0.1, 0, mul(e[1], (0.18 + 0.22 * Math.sin(t * 0.6)))));
        }
    }

    // Penampang: pemancar induk jauh di bawah markas, akarnya menjalar ke seluruh jaringan.
    iknRoot() {
        Object.assign(this.light, { keyDir: V(-0.45, 0.5, 0.7), keyCol: mul(V(0.9, 0.84, 0.76), 0.75), rimCol: mul(RED, 0.35), amb: 0.14, lampCol: mul(RED, 0.9), lampR: 150, lampPos: V(0, -190, 60), fog: V2(700, 1400) });
        this.palace(this.root, 0.95).position.copy(V(0, 0, -34));
        this.box(this.root, V(900, 6, 130), this.clay(V(0.2, 0.3, 0.2), { vcol: 0, rimCol: V() }), V(0, -3, -40));
        for (let i = 0; i < 8; i++) {
            this.box(this.root, V(900, 40, 4), this.clay(mul(V(0.3, 0.23, 0.17), (0.62 - i * 0.05)), { vcol: 0, amb: 0.4, rimCol: V() }), V(0, -26 - i * 40, -20 - (i % 2) * 5));
        }
        const steel = this.clay(V(0.62, 0.64, 0.68));
        for (const s of [-1, 1]) {
            this.box(this.root, V(3, 130, 8), steel, V(s * 15, -68, -10));
        }
        this.n.lift = [];
        for (let i = 0; i < 9; i++) {
            this.n.lift.push(this.box(this.root, V(24, 1.6, 4), this.lamp(RED, 1), V(0, 0, -9)));
        }
        // ruang pemancar
        const c = this.node(this.root, V(0, -196, -6));
        for (const r of [66, 60]) {
            const ring = this.torus(c, r, 1.8, steel);
            ring.rotation.x = Math.PI / 2;
        }
        lathe(c, steel, [[26, -56], [30, -48], [13, -40], [8, -10], [14, 0], [8, 10], [12, 40], [22, 52]], 16);
        this.n.heart = this.lamp(RED, 1.5);
        this.ball(c, 15, this.n.heart, V(0, 0, 8), 18);
        this.n.rings = [];
        for (let i = 0; i < 3; i++) {
            const n = this.node(c, V(0, 0, 8));
            this.torus(n, 24 + i * 8, 0.9, this.lamp([EMBER, RED, AMBER][i], 1.1));
            this.n.rings.push(n);
        }
        this.n.net = [];
        for (let i = 0; i < 14; i++) {
            const s = (i % 2 ? -1 : 1);
            const a = lerp(-0.75, 0.75, Math.trunc(i / 2) / 6);
            let p = V(s * 64, -196 + Math.sin(a) * 50, -4);
            const pts = [p];
            for (let j = 0; j < 5; j++) {
                p = add(p, V(s * this.rng.randfRange(34, 54), a * 26 + this.rng.randfRange(-15, 15), 0));
                pts.push(p);
            }
            tube(this.root, this.clay(mul(RED, 0.45), { vcol: 0, glow: 0.7 }), pts, 0.8, 5);
            const m = this.lamp(EMBER, 1.6);
            this.n.net.push([this.ball(this.root, 2.6, m, pts[0], 8), pts, i * 0.13]);
        }
        this.drift(this.root, 80, { tint: RED, tintB: EMBER, box: V(110, 110, 30), vel: V(0, 9, 0), dotSize: V2(1.4, 1.4) }, V(0, -196, 10));
        this.label = 'ROOT TRANSMITTER';
        this.labelAt = V(0, -118, 0);
    }

    iknRootGo(t, k) {
        const d = smooth(0.08, 0.7, k);
        this.look(V(lerp(-30, 0, d), lerp(46, -176, d), lerp(250, 262, d)), V(0, lerp(34, -186, d), -20), 44);
        this.birdPose(t * 0.35, 1);
        for (let i = 0; i < 9; i++) {
            this.n.lift[i].position.y = -6 - (t * 46 + i * 14) % 126;
        }
        setU(this.n.heart, 'gain', 1.2 + 0.5 * Math.sin(t * 5));
        for (let i = 0; i < 3; i++) {
            spin(this.n.rings[i], V(t * (0.7 + 0.2 * i), t * (0.5 - 0.3 * i), i * 1.1));
        }
        for (const e of this.n.net) {
            const u = add(t * 0.45, e[2]) % 1 * 5;
            let i = Math.min(4, Math.trunc(u));
            e[0].position.copy(mix(e[1][i], e[1][i + 1], u - i));
        }
        this.label = (k > 0.5 ? 'ROOT TRANSMITTER' : '');
    }

    // --- upload yang gagal di markas Bandung (stage 6)

    // Ruang server: lorong rak yang menuju layar besar.
    racks(tint) {
        this.box(this.root, V(220, 1, 420), this.clay(V(0.26, 0.28, 0.31), { vcol: 0, rimCol: V(), fog: V2(60, 300) }), V(0, -0.5, -120));
        const body = this.clay(V(0.3, 0.32, 0.36));
        this.n.led = [];
        for (let i = 0; i < 7; i++) {
            for (const s of [-1, 1]) {
                const z = -14 - i * 24;
                this.box(this.root, V(14, 34, 18), body, V(s * 40, 17, z));
                for (let j = 0; j < 7; j++) {
                    const m = this.lamp((this.rng.randf() < 0.75 ? tint : AMBER), 0.9);
                    this.box(this.root, V(0.6, 1.1, this.rng.randfRange(4, 14)), m, V(s * 32.8, 5 + j * 4.2, z));
                    this.n.led.push([m, this.rng.randf() * TAU, this.rng.randfRange(2, 7)]);
                }
            }
        }
    }

    blink(t, dead = 0) {
        for (const e of this.n.led) {
            setU(e[0], 'gain', (0.35 + 0.75 * Math.sin(add(mul(t, e[2]), e[1])) > -0.2) * (1 - dead));
        }
    }

    upInsert() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.55, 0.6), keyCol: mul(V(0.84, 0.88, 0.94), 0.7), rimCol: mul(TEAL, 0.4), amb: 0.12, lampCol: mul(TEAL, 0.8), lampR: 26, fog: V2(80, 330) });
        this.racks(TEAL);
        const skin = this.clay(V(0.56, 0.6, 0.64));
        prism(this.root, skin, [V2(-5, 0), V2(-5, 9.4), V2(4.6, 6.6), V2(4.6, 0)], 26, V(0, 0, -7), V(), 0.5, 'x');
        this.box(this.root, V(22, 0.4, 6), this.clay(mul(TEAL, 0.5), { vcol: 0, glow: 0.8 }), V(0, 8.3, -7.2), V(16, 0, 0));
        this.n.slot = this.lamp(AMBER, 1.2);
        this.box(this.root, V(3.4, 0.7, 2), this.n.slot, V(1.6, 7.4, -3.4), V(16, 0, 0));
        this.box(this.root, V(46, 26, 1.6), skin, V(0, 27, -30));
        this.n.wall = this.clay(mul(TEAL, 0.24), { vcol: 0, glow: 1 });
        this.box(this.root, V(43, 23, 1), this.n.wall, V(0, 27, -28.8));
        this.n.bars = [];
        for (let i = 0; i < 8; i++) {
            const m = this.lamp(TEAL, 0.9);
            this.n.bars.push(this.box(this.root, V(1, 1.2, 0.6), m, V(-19, 36 - i * 2.6, -28)));
        }
        this.n.man = this.gibran(this.root, false);
        this.n.man.g.position.copy(V(2.4, 0, 3.4));
        this.n.man.g.rotation.y = Math.PI + 0.12;
        const hand = this.n.man.arms[0][2];
        this.n.drive = this.node(hand, V(0, -0.9, 0.4));
        this.box(this.n.drive, V(1.3, 0.5, 2.2), this.lamp(TEAL, 1.5));
    }

    upInsertGo(t, k) {
        const push = smooth(0.32, 0.5, k);
        this.look(V(lerp(19, 14, k), lerp(12, 14, k), lerp(17, 13, k)), V(lerp(-1, -2, k), lerp(10.4, 11.6, k), lerp(-6, -8, k)), 48);
        this.blink(t);
        const h = this.n.man;
        this.lean(h, lerp(0.05, 0.2, push));
        h.head.rotation.x = 0.16;
        spin(h.arms[0][0], V(lerp(-0.6, -1.12, push), 0, -0.1));
        h.arms[0][1].rotation.x = lerp(-1.25, -0.42, push);
        spin(h.arms[1][0], V(-0.7, 0, 0.16));
        h.arms[1][1].rotation.x = -0.8;
        this.scarf(h, t, 0.5);
        const on = smooth(0.5, 0.62, k);
        setU(this.n.slot, 'tint', mix(AMBER, TEAL, on));
        setU(this.n.slot, 'gain', 0.7 + 0.7 * Math.abs(Math.sin(t * 4)) + on * 0.4);
        setU(this.n.wall, 'tint', mul(TEAL, lerp(0.12, 0.3, on)));
        for (let i = 0; i < 8; i++) {
            const w = lerp(2, 14 + 22 * Math.abs(Math.sin(i * 2.1)), smooth(0, 1, on * 1.6 - i * 0.08));
            const b = this.n.bars[i];
            b.scale.x = w;
            b.position.x = -19 + w * 0.5;
        }
        this.all('lamp_pos', V(1.6, 9.5, -1));
    }

    // Inti pengirim: cincin terisi mengikuti kemajuan upload.
    core(tint) {
        const steel = this.clay(V(0.5, 0.54, 0.58));
        lathe(this.root, steel, [[34, -6], [30, 0], [15, 3], [9, 9], [0, 9]], 18);
        for (const s of [-1, 1]) {
            lathe(this.root, steel, [[3, 0], [5, 6], [2.4, 16], [0, 17]], 8, V(s * 26, 0, 12));
        }
        this.n.heart = this.lamp(tint, 1.3);
        this.n.gem = this.node(this.root, V(0, 40, 0));
        lathe(this.n.gem, this.n.heart, [[0, -9], [6.5, 0], [0, 9]], 6);
        this.n.seg = [];
        for (let i = 0; i < 48; i++) {
            const a = Math.PI / 2 - TAU * i / 48;
            const m = this.lamp(tint, 0.1);
            const b = this.box(this.root, V(4.6, 2.2, 2.2), m, V(Math.cos(a) * 25, 40 + Math.sin(a) * 25, 0), V(0, 0, deg(a)));
            this.n.seg.push([m, b, b.position.clone(), a]);
        }
    }

    upSend() {
        Object.assign(this.light, { keyDir: V(-0.4, 0.5, 0.75), keyCol: mul(V(0.8, 0.88, 0.92), 0.5), rimCol: mul(TEAL, 0.5), amb: 0.1, lampCol: mul(TEAL, 0.6), lampR: 90, lampPos: V(0, 40, 24), fog: V2(140, 420) });
        this.racks(TEAL);
        this.core(TEAL);
        this.drift(this.root, 150, { tint: TEAL, tintB: PALE, box: V(30, 90, 20), vel: V(0, 46, 0), dotSize: V2(0.7, 2.4), power: 0.9, twinkle: 0 }, V(0, 46, -4));
        this.n.far = [];
        for (let i = 0; i < 12; i++) {
            const s = (i % 2 ? -1 : 1);
            const p = V(s * this.rng.randfRange(48, 92), 18 + Math.trunc(i / 2) * 11, -30);
            const m = this.lamp(TEAL, 0.1);
            this.ball(this.root, 2.2, m, p, 8);
            const wire = this.clay(mul(TEAL, 0.3), { vcol: 0, glow: 0.6 });
            tube(this.root, wire, [V(s * 27, 40, 0), V(s * 38, p.y, -16), p], 0.35, 5);
            this.n.far.push([m, this.rng.randfRange(0.08, 0.86)]);
        }
        this.labelAt = V(0, 74, 0);
    }

    upSendGo(t, k) {
        const p = (this.feed.progress ?? 0);
        this.look(V(lerp(-16, 12, k), lerp(24, 30, k), lerp(118, 104, k)), V(0, 35, 0), 44);
        this.blink(t);
        this.n.gem.rotation.y = t * 1.6;
        setU(this.n.heart, 'gain', 1.1 + 0.35 * Math.sin(t * 7));
        for (let i = 0; i < 48; i++) {
            setU(this.n.seg[i][0], 'gain', (i < p * 48 ? 1.25 : 0.13));
        }
        for (const e of this.n.far) {
            setU(e[0], 'gain', (p > e[1] ? 1.4 : 0.15));
        }
        this.label = fmt('KILL-SWITCH %d%%', Math.trunc(p * 100));
    }

    upDenied() {
        Object.assign(this.light, { keyDir: V(-0.4, 0.5, 0.75), keyCol: mul(V(0.9, 0.7, 0.66), 0.45), rimCol: mul(RED, 0.7), amb: 0.1, lampCol: mul(RED, 0.9), lampR: 90, lampPos: V(0, 40, 24), fog: V2(140, 420) });
        this.racks(RED);
        this.core(RED);
        this.n.spark = this.drift(this.root, 120, { tint: AMBER, tintB: RED, box: V(80, 70, 30), vel: V(0, -44, 0), sway: V(4, 0, 4), dotSize: V2(1, 1) }, V(0, 40, 0));
        this.n.man = this.gibran(this.root);
        this.n.man.g.position.copy(V(-15, 0, 62));
        this.n.man.g.rotation.y = Math.PI - 0.25;
        this.label = 'BROADCAST AUTHORITY DENIED';
        this.labelCol = rgb('#ff4a35');
        this.labelAt = V(0, 74, 0);
    }

    upDeniedGo(t, k) {
        const shake = Math.exp(-t * 2.2) * 3;
        this.look(V(lerp(4, -25, smooth(0.2, 1, k)) + shake * Math.sin(t * 47), lerp(20, 15, k) + shake * Math.sin(t * 61), lerp(112, 92, k)), V(lerp(0, -3, k), lerp(31, 22, k), 0), 46);
        this.blink(t, clamp(t * 0.7, 0, 0.7));
        setU(this.n.heart, 'gain', (t % 0.9 < 0.5 ? 1.5 : 0.35));
        spin(this.n.gem, V(0.3 * Math.sin(t * 21) * Math.exp(-t), t * 0.3, 0));
        for (let i = 0; i < 48; i++) {
            const e = this.n.seg[i];
            // cincin pecah dan jatuh satu per satu
            const d = Math.max(0, t - 0.25 - (i * 0.377) % 1 * 8);
            const out = V(Math.cos(e[3]), Math.sin(e[3]), 0.25 * Math.sin(i * 2.3));
            const at = sub(add(e[2], mul(mul(out, Math.min(d, 1.6)), 7)), V(0, 16 * d * d, 0));
            at.y = Math.max(at.y, 1.2);
            e[1].position.copy(at);
            e[1].rotation.x = Math.min(d, 2) * 5 * Math.sin(i);
            setU(e[0], 'gain', ((t + i * 0.03) % 0.5 < 0.3 ? 1.3 : 0.5) * Math.max(0.4, 1 - d * 0.5));
        }
        setU(this.n.spark.material, 'power', 0.45 + 0.8 * Math.exp(-t * 0.5));
        const h = this.n.man;
        this.lean(h, lerp(-0.12, 0.05, smooth(0, 0.3, k)));
        h.head.rotation.x = -0.1;
        this.scarf(h, t, 0.8);
    }

    // Peta: satu-satunya pemancar ada di pulau lain, dan jalannya lewat Kertajati.
    upMap() {
        Object.assign(this.light, { keyDir: V(-0.35, 0.8, 0.45), keyCol: mul(TEAL, 0.95), rimCol: V(), amb: 0.26, fog: V2(500, 1100) });
        this.map(this.clay(V(0.8, 0.9, 0.9), { vcol: 0 }));
        this.grid();
        const home = this.geo(107.6, -6.9, 2);
        const air = this.geo(108.9, -6.4, 2);
        const ikn = this.geo(116.5, -0.97, 2);
        this.n.home = this.pin(home, PALE, 9);
        this.n.air = this.pin(air, AMBER, 12);
        this.n.ikn = this.pin(ikn, RED, 26);
        this.n.near = this.arc(home, ikn, 15, 30, RED);
        this.n.trip = add(this.arc(home, air, 1, 6, AMBER), this.arc(air, ikn, 24, 30, AMBER));
        this.n.web = [];
        for (const e of [[98.7, 3.5], [104.7, -2.9], [112.7, -7.2], [119.5, -4.9], [124.8, 1.3], [138.5, -4], [128.2, -3.1]]) {
            this.n.web.push(this.arc(ikn, this.geo(e[0], e[1], 2), 10, 20, mul(RED, 0.7)));
        }
    }

    grid() {
        const line = this.clay(mul(TEAL, 0.2), { vcol: 0, glow: 1 });
        for (let i = 0; i < 11; i++) {
            this.box(this.root, V(0.3, 0.2, 150), line, V(-160 + i * 32, -0.6, 0));
        }
        for (let i = 0; i < 5; i++) {
            this.box(this.root, V(340, 0.2, 0.3), line, V(0, -0.6, -70 + i * 35));
        }
    }

    pin(at, tint, h) {
        const m = this.lamp(tint, 1.3);
        const g = this.node(this.root, at);
        lathe(g, m, [[0, 0], [1.6, h], [0, h + 2.4]], 5);
        const r = this.torus(g, 5, 0.4, this.lamp(tint, 1), V(0, 0.6, 0));
        return [g, m, r];
    }

    ping(p, t, on) {
        p[0].visible = on > 0.01;
        p[0].scale.copy(V(1, Math.max(0.02, on), 1));
        const w = (t * 0.7) % 1;
        p[2].scale.copy(V(0.3 + 2 * w, 1, 0.3 + 2 * w));
        setU(p[2].material, 'gain', 1.2 * (1 - w));
    }

    upMapGo(t, k) {
        const a = smooth(0.04, 0.3, k);
        const b = smooth(0.6, 0.72, k);
        const from = mix(mix(V(-66, 58, 104), V(-26, 82, 124), a), V(-52, 62, 98), b);
        const at = mix(mix(V(-68, 0, 30), V(-16, 4, 8), a), V(-46, 4, 20), b);
        this.look(add(from, V(Math.sin(t * 0.3) * 3, 0, 0)), at, 44);
        this.ping(this.n.home, t, smooth(0, 0.06, k));
        this.ping(this.n.ikn, t + 0.3, smooth(0.24, 0.32, k));
        this.ping(this.n.air, t + 0.6, smooth(0.66, 0.72, k));
        this.trace(this.n.near, smooth(0.08, 0.27, k) * (1 - b), t);
        this.trace(this.n.trip, smooth(0.7, 0.92, k), t);
        for (let i = 0; i < this.n.web.length; i++) {
            this.trace(this.n.web[i], smooth(0.32 + i * 0.02, 0.46 + i * 0.02, k), -t);
        }
        if (k < 0.24) {
            this.label = 'BANDUNG';
            this.labelAt = add(this.n.home[0].position.clone(), V(0, 19, 0));
        } else if (k < 0.66) {
            this.label = 'ROOT TRANSMITTER';
            this.labelAt = add(this.n.ikn[0].position.clone(), V(0, 36, 0));
        } else {
            this.label = 'KERTAJATI';
            this.labelAt = this.geo(109.6, -9.6);
        }
    }

    // Markas dikunci: dua pabrik robot naik dan mulai mencetak.
    upLockdown() {
        Object.assign(this.light, { keyDir: V(-0.5, 0.5, 0.65), keyCol: mul(V(0.95, 0.86, 0.8), 0.6), rimCol: mul(RED, 0.8), amb: 0.1, lampCol: mul(RED, 0.9), lampR: 120, lampPos: V(0, 46, -40), fog: V2(120, 420) });
        this.racks(RED);
        const steel = this.clay(V(0.5, 0.52, 0.56));
        this.n.fab = [];
        for (const s of [-1, 1]) {
            const g = this.node(this.root, V(s * 19, 0, -62));
            for (const x of [-9, 9]) {
                this.box(g, V(4, 28, 12), steel, V(x, 14, 0));
            }
            this.box(g, V(24, 5, 14), steel, V(0, 30, 0));
            this.box(g, V(26, 2, 16), steel, V(0, 1, 0));
            this.box(g, V(14, 25, 1), this.clay(EMBER, { glow: 1, vcol: 0, gain: 0.6 }), V(0, 14.6, -4));
            for (let i = 0; i < 3; i++) {
                this.torus(g, 4 + i * 2.2, 0.5, this.lamp(EMBER, 1.2), V(0, 33.4 + i * 1.6, 0));
            }
            const out = [];
            for (let i = 0; i < 3; i++) {
                out.push(this.robot(this.root, ['C', 'B', 'A'][i], V(), 0, { gain: 2.8 }));
            }
            this.n.fab.push([g, out, s]);
        }
        this.n.siren = [];
        for (const s of [-1, 1]) {
            const b = this.beam(this.root, 1, 16, 90, RED, 0.5).parent;
            b.position.copy(V(s * 30, 46, -34));
            this.n.siren.push(b);
        }
        this.drift(this.root, 70, { tint: EMBER, tintB: AMBER, box: V(80, 40, 50), vel: V(0, 12, 6), dotSize: V2(0.7, 0.7) }, V(0, 18, -40));
        this.n.man = this.gibran(this.root);
        this.label = 'LOCKDOWN';
        this.labelCol = rgb('#ff4a35');
        this.labelAt = V(0, 47, -62);
    }

    upLockdownGo(t, k) {
        const up = smooth(0.08, 0.36, k);
        this.look(V(lerp(14, -11, k), lerp(7, 11, k), lerp(40, 34, k)), V(0, lerp(15, 13.5, k), -22), 46);
        this.blink(t, 0.3);
        for (const e of this.n.fab) {
            e[0].position.y = lerp(-39, 0, up);
            for (let i = 0; i < 3; i++) {
                const r = e[1][i];
                const c = t - 5 - i * 3.4 - (e[2] > 0 ? 0.9 : 0);
                r.group.visible = c > 0;
                const z = Math.min(-14 - i * 9, -58 + c * 6.5);
                r.group.position.copy(V(mul(e[2], (19 - 2.5 * i)), (z < -53 ? 2 : 0), z));
                this.stride(r.rig, t * 4.6 + i, (z < -14.5 - i * 9 ? 0.5 : 0));
            }
        }
        for (let i = 0; i < 2; i++) {
            spin(this.n.siren[i], add(V(Math.PI / 2, 0, 0), V(0.5, t * 4 + i * Math.PI, 0)));
        }
        this.all('rim_col', mul(RED, (0.35 + 0.7 * Math.max(0, Math.sin(t * 6)))));
        const h = this.n.man;
        h.g.position.copy(V(-7, 0, 4));
        h.g.rotation.y = lerp(0.2, Math.PI - 0.25, smooth(0.12, 0.3, k));
        this.lean(h, 0.1 + 0.015 * Math.sin(t * 2.4));
        this.scarf(h, t, 1);
    }
}
