// bentuk major gibran: tubuh, zirah, dan senjata. tiap fungsi mengisi satu simpul
// rangka; penggabungannya urusan pemanggil (batchRig atau weldJoints).
import { hull, lathe, limb, prism, tube, place } from '../utils/meshKit.js';
import { PAL } from '../world/palette.js';

const TAU = Math.PI * 2;
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), V2 = (x = 0, y = 0) => new THREE.Vector2(x, y);
const hex = (s) => parseInt(s.slice(1), 16);
const paint = (color, emissive = 0, k = 0, rough = 0.8, metal = 0) => {
    const m = new THREE.MeshLambertMaterial({ color, emissive, emissiveIntensity: emissive ? k : 1 });
    (m.userData || (m.userData = {})).surf = [Math.max(0.05, 1 - rough), metal, 0.5, 0.35];
    return m;
};
const addBox = (g, s, m, pos, rot) => place(g, new THREE.BoxGeometry(s.x, s.y, s.z), m, pos, rot);
const addSphere = (g, r, m, pos, sc, a = 10, b = 6) => {
    const o = place(g, new THREE.SphereGeometry(r, a, b), m, pos);
    if (sc) o.scale.copy(sc);
    return o;
};

export const WEAPON_AT = { pistol: V(0, 0.05, 1.45), rifle: V(0, 0, -0.35), shotgun: V(0, 0, -0.45), launcher: V(0, 0, 0.2), medkit: V(-0.05, -1.4, -0.9) };
export class GibranModel {
    mOlive = paint(hex('#55624a'), 0, 0, 0.78);
    mCloth = paint(hex('#3d433b'), 0, 0, 0.84);
    mSkin = paint(hex('#c49a74'), 0, 0, 0.7);
    mInk = paint(PAL.ink, 0, 0, 0.78, 0.18);
    mScarf = paint(PAL.amber, PAL.amberDim, 0.28, 0.72);
    mVisor = paint(PAL.tech, PAL.tech, 0.75, 0.25, 0.2);
    mPack = paint(PAL.gunmetal, 0, 0, 0.72, 0.28);
    mPouch = paint(hex('#2f342d'), 0, 0, 0.82);
    mPlate = paint(hex('#2b3034'), 0, 0, 0.66, 0.2);
    mStrap = paint(hex('#6a6148'), 0, 0, 0.86);
    mMetal = paint(PAL.steel, 0, 0, 0.4, 0.65);
    mArm = paint(PAL.steel, 0, 0, 0.36, 0.7);
    mGun = paint(PAL.gunmetal, 0, 0, 0.48, 0.55);
    mSteel = paint(PAL.steel, 0, 0, 0.42, 0.62);
    mDark = paint(PAL.ink, 0, 0, 0.75, 0.25);
    mWood = paint(PAL.wood);
    mAmber = paint(PAL.amber, PAL.amber, 0.75);
    mTech = paint(PAL.tech, PAL.tech, 0.8);
    mBlade = paint(PAL.white, PAL.tech, 0.45, 0.2, 0.8);

    thigh(h, sd) {
        hull(h, this.mCloth, [[-2.75, 0.6, 0.64], [-1.9, 0.78, 0.8], [-0.6, 0.94, 1], [0.25, 0.8, 0.84]]);
        hull(h, this.mPouch, [[-1.9, 0.18, 0.5], [-1.75, 0.26, 0.6], [-0.7, 0.26, 0.6], [-0.6, 0.16, 0.5]], V(sd * 0.88, 0, -0.05));
        if (sd > 0) {
            prism(h, this.mInk, [V2(-0.35, 0.1), V2(0.45, 0.1), V2(0.4, -0.5), V2(0.12, -1.3), V2(-0.22, -1.3)], 0.36, V(1.24, -0.45, 0.15), V(), 0.06, 'x');
            addBox(h, V(2, 0.16, 2.06), this.mStrap, V(0, -1.35, 0));
        }
    }

    shin(kn, sd) {
        prism(kn, this.mPlate, [V2(-0.52, 0.15), V2(-0.34, 0.68), V2(0.34, 0.68), V2(0.52, 0.15), V2(0.3, -0.62), V2(-0.3, -0.62)], 0.42, V(0, 0, 0.66), V(-5, 0, 0), 0.13);
        hull(kn, this.mCloth, [[-1.75, 0.54, 0.58], [-0.8, 0.66, 0.72, 0.3, 0, -0.08], [0.1, 0.58, 0.62]]);
        hull(kn, this.mInk, [[-2.42, 0.5, 0.54], [-1.95, 0.6, 0.66], [-1.35, 0.64, 0.7], [-1.2, 0.5, 0.56]]);
    }

    // pivot = pergelangan, 0.8 di atas lantai
    boot(an) {
        hull(an, this.mInk, [[-0.5, 0.42, 0.44], [0, 0.52, 0.55], [0.22, 0.46, 0.48]]);
        hull(an, this.mInk, [[-0.62, 0.42, 0.3, 0.3, 0, -0.34], [0.1, 0.6, 0.42, 0.3, 0, -0.24], [1.05, 0.62, 0.32, 0.35, 0, -0.36], [1.55, 0.42, 0.2, 0.35, 0, -0.46]], V(), V(), 'z');
        hull(an, this.mPlate, [[-0.7, 0.46, 0.1, 0.3, 0, -0.68], [1.15, 0.66, 0.1, 0.3, 0, -0.68], [1.62, 0.44, 0.08, 0.3, 0, -0.64]], V(), V(), 'z');
    }

    upper(upperG) {
        hull(upperG, this.mCloth, [[-0.55, 1.1, 0.78], [-0.1, 1.42, 0.95], [0.55, 1.4, 0.95]]);
        hull(upperG, this.mOlive, [[0.3, 1.38, 0.9], [1.4, 1.5, 0.98], [2.9, 1.78, 1.06], [3.8, 1.68, 0.92], [4.35, 0.85, 0.66]]);
        hull(upperG, this.mPlate, [[1, 1.46, 1.08], [1.35, 1.66, 1.24], [3, 1.66, 1.28], [3.65, 1.2, 1.12], [3.95, 0.95, 0.9]]);
        prism(upperG, this.mPlate, [V2(-0.95, 0), V2(0.95, 0), V2(1.05, 0.75), V2(0.7, 1.35), V2(-0.7, 1.35), V2(-1.05, 0.75)], 0.34, V(0, 2.45, 1.28), V(-5, 0, 0), 0.1);
        for (const px of [-0.98, 0, 0.98]) {
            hull(upperG, this.mPouch, [[1.15, 0.34, 0.24], [1.3, 0.42, 0.3], [2.2, 0.42, 0.28], [2.32, 0.32, 0.2]], V(px, 0, 1.42));
            addBox(upperG, V(0.88, 0.4, 0.16), this.mPlate, V(px, 2.14, 1.68));
        }
        hull(upperG, this.mStrap, [[0.36, 1.5, 1.04], [0.42, 1.56, 1.1], [0.82, 1.56, 1.1], [0.88, 1.5, 1.04]]);
        hull(upperG, this.mMetal, [[0.44, 0.34, 0.1], [0.8, 0.34, 0.1]], V(0, 0, 1.12));
        for (const sx of [-1, 1]) {
            hull(upperG, this.mPouch, [[-0.15, 0.26, 0.42], [0, 0.34, 0.5], [0.85, 0.34, 0.5], [0.95, 0.24, 0.4]], V(sx * 1.66, 0, -0.1));
            prism(upperG, this.mStrap, [V2(-1.15, 3.3), V2(-0.6, 4.16), V2(0.5, 4.16), V2(1.18, 3.2), V2(1.05, 3.05), V2(0.4, 3.95), V2(-0.5, 3.95), V2(-1.05, 3.2)], 0.42, V(sx * 0.98, 0, 0), V(), 0.05, 'x');
        }
        hull(upperG, this.mInk, [[2.75, 0.26, 0.2], [3.75, 0.26, 0.2]], V(-1.28, 0, 1.28), V(0, 0, 4));
        tube(upperG, this.mInk, [V(-1.42, 3.7, 1.25), V(-1.62, 5.4, 0.9)], 0.05, 4);
        hull(upperG, this.mOlive, [[0.9, 0.95, 0.46], [1.3, 1.24, 0.72], [3.3, 1.26, 0.76], [3.9, 0.95, 0.5]], V(0, 0, -1.62));
        hull(upperG, this.mPouch, [[1.2, 0.72, 0.24], [1.4, 0.86, 0.36], [2.5, 0.86, 0.34], [2.65, 0.7, 0.22]], V(0, 0, -2.42));
        for (const sx of [-1, 1]) {
            hull(upperG, this.mPouch, [[1.2, 0.26, 0.42], [2.5, 0.3, 0.46], [2.7, 0.2, 0.34]], V(sx * 1.4, 0, -1.65));
            addBox(upperG, V(0.2, 3.1, 1.62), this.mStrap, V(sx * 0.6, 2.5, -1.68));
        }
        lathe(upperG, this.mStrap, [[0, -1.45], [0.4, -1.45], [0.56, -1.3], [0.56, 1.3], [0.4, 1.45], [0, 1.45]], 10, V(0, 4.25, -1.6), V(0, 0, 90));
        for (const px of [-0.7, 0.7]) {
            lathe(upperG, this.mInk, [[0.6, -0.1], [0.6, 0.1]], 10, V(px, 4.25, -1.6), V(0, 0, 90));
        }
        // syal amber: lilitan dua lapis + dua ekor
        lathe(upperG, this.mScarf, [[1, 3.75], [1.42, 3.95], [1.5, 4.25], [1.3, 4.45], [1.36, 4.65], [1.2, 4.95], [0.8, 5]], 11, V(0, 0, 0.1), V(5, 0, 0));
        prism(upperG, this.mScarf, [V2(-0.45, 0), V2(0.45, 0), V2(0.36, -1.9), V2(0.1, -1.7), V2(-0.3, -2.1)], 0.22, V(-0.72, 4.3, -1.35), V(24, 14, -14), 0.05);
        prism(upperG, this.mScarf, [V2(-0.4, 0), V2(0.4, 0), V2(0.42, -1.2), V2(0, -1.55), V2(-0.34, -1.25)], 0.2, V(0.6, 4.2, 1.15), V(-16, 0, 10), 0.05);
        for (const sx of [-1, 1]) {
            addSphere(upperG, 0.72, this.mOlive, V(sx * 1.76, 3.72, 0.15), V(1, 0.92, 1), 10, 6);
        }
    }

    head(headG) {
        hull(headG, this.mInk, [[0.1, 0.62, 0.66], [0.55, 0.92, 0.98], [1.4, 1, 1.06], [1.7, 0.9, 0.95]]);
        addBox(headG, V(1.3, 0.34, 0.2), this.mSkin, V(0, 0.86, 1));
        lathe(headG, this.mOlive, [[1.16, 1.12], [1.32, 1.18], [1.36, 1.5], [1.24, 1.98], [0.92, 2.36], [0.48, 2.56], [0, 2.62]], 14, V(0, 0, -0.06), V(-4, 0, 0)).scale.copy(V(0.96, 1, 1.08));
        prism(headG, this.mOlive, [V2(-1.05, 0), V2(1.05, 0), V2(0.8, 0.42), V2(-0.8, 0.42)], 0.2, V(0, 1.36, 1.36), V(-62, 0, 0), 0.06);
        for (const sx of [-1, 1]) {
            hull(headG, this.mPlate, [[-0.75, 0.1, 0.16], [0.75, 0.1, 0.16]], V(sx * 1.3, 1.62, 0), V(), 'z');
            lathe(headG, this.mInk, [[0, 0], [0.48, 0], [0.52, 0.2], [0.4, 0.42], [0, 0.46]], 9, V(sx * 0.95, 0.98, 0), V(0, 0, sx * -90));
        }
        tube(headG, this.mInk, [V(-1.25, 0.8, 0.2), V(-1.1, 0.4, 0.9), V(-0.5, 0.38, 1.15)], 0.07, 5);
        hull(headG, this.mInk, [[1.75, 0.3, 0.14], [2.15, 0.24, 0.12]], V(0, 0, 1.22), V(-12, 0, 0));
        hull(headG, this.mInk, [[0.98, 1, 0.3], [1.52, 1.04, 0.3]], V(0, 0, 0.9));
        for (const sx of [-1, 1]) {
            addBox(headG, V(0.9, 0.42, 0.2), this.mVisor, V(sx * 0.46, 1.24, 1.14), V(0, sx * 16, 0), false);
        }
        addBox(headG, V(0.44, 0.3, 0.12), this.mScarf, V(0, 1.75, -1.42));
    }

    armor1(a1) {
        prism(a1, this.mArm, [V2(-1.2, 0.1), V2(1.2, 0.1), V2(1.62, 0.9), V2(1.3, 1.62), V2(0.4, 1.45), V2(-0.4, 1.45), V2(-1.3, 1.62), V2(-1.62, 0.9)], 0.3, V(0, 2.3, 1.58), V(-6, 0, 0), 0.12);
        prism(a1, this.mArm, [V2(-0.8, 0), V2(0.8, 0), V2(0.95, 0.9), V2(-0.95, 0.9)], 0.24, V(0, 0.7, 1.36), V(5, 0, 0), 0.08);
    }

    armor2(a2) {
        for (const sx of [-1, 1]) {
            hull(a2, this.mArm, [[-0.95, 0.5, 0.86, 0.3, sx * 0.42], [-0.2, 0.86, 1.12, 0.35, sx * 0.22], [0.55, 0.66, 0.86, 0.4, 0], [0.8, 0.3, 0.4, 0.4, -sx * 0.1]], V(sx * 2.15, 3.75, 0));
        }
    }

    armor3(a3) {
        for (const sx of [-1, 1]) {
            addBox(a3, V(0.18, 1.5, 0.14), paint(PAL.tech, PAL.tech, 0.8), V(sx * 1.02, 3.05, 1.78), V(-6, 0, sx * -16), false);
            addBox(a3, V(0.14, 0.16, 1.7), paint(PAL.tech, PAL.tech, 0.8), V(sx * 1.74, 2.4, 0), V(), false);
        }
        hull(a3, this.mArm, [[1.3, 0.62, 0.3], [1.6, 0.86, 0.46], [3.3, 0.86, 0.46], [3.6, 0.6, 0.3]], V(0, 0, -2.72));
        addBox(a3, V(0.9, 1.3, 0.24), paint(PAL.amber, PAL.amber, 0.85), V(0, 2.5, -3.14), V(), false);
    }

    // Ruas lengan: tinggi satu satuan, pangkal di bawah; dipanjangkan oleh rangka.
    armUp(g, sd) {
        limb(g, this.mOlive, V(0, -0.5, 0), V(0, 0.5, 0), 0.6, 0.48, 8);
        lathe(g, (sd < 0 ? this.mScarf : this.mStrap), [[0.6, -0.16], [0.6, 0]], 9);
    }

    armLo(g) {
        limb(g, this.mCloth, V(0, -0.5, 0), V(0, 0.42, 0), 0.48, 0.35, 8);
        limb(g, this.mInk, V(0, 0.12, 0), V(0, 0.46, 0), 0.43, 0.4, 8);
    }

    elbow(g) {
        addSphere(g, 0.52, this.mPlate, V(0, -0.04, -0.06), V(1, 1, 1), 8, 5);
    }

    hand(g) {
        addBox(g, V(0.7, 0.62, 0.76), this.mInk, V());
        addBox(g, V(0.74, 0.18, 0.46), this.mPlate, V(0, 0.33, -0.02));
    }

    wpnPistol(wp) {
        prism(wp, this.mGun, [V2(-0.2, 0.1), V2(2.2, 0.1), V2(2.2, 0.62), V2(2.05, 0.72), V2(-0.1, 0.72), V2(-0.3, 0.5)], 0.46, V(), V(), 0.08, 'x');
        prism(wp, this.mDark, [V2(-0.25, 0.12), V2(1.9, 0.12), V2(1.7, -0.16), V2(0.75, -0.2), V2(0.45, -0.95), V2(-0.4, -0.95), V2(-0.15, -0.2)], 0.38, V(), V(), 0.06, 'x');
        for (let k = 0; k < 4; k++) {
            addBox(wp, V(0.5, 0.34, 0.07), this.mDark, V(0, 0.46, 0 + 0.15 * k));
        }
        lathe(wp, this.mSteel, [[0, 0], [0.17, 0], [0.17, 0.5], [0.08, 0.5]], 8, V(0, 0.42, 2.1), V(90, 0, 0));
        hull(wp, this.mDark, [[0.8, 0.16, 0.14], [1.7, 0.16, 0.14]], V(0, -0.12, 0), V(), 'z');
        addBox(wp, V(0.2, 0.18, 0.3), this.mTech, V(0, 0.8, 0.3), V(), false);
    }

    wpnRifle(wr) {
        prism(wr, this.mGun, [V2(-0.2, -0.24), V2(-0.3, 0.42), V2(0.1, 0.6), V2(2.7, 0.6), V2(2.9, 0.45), V2(2.9, -0.1), V2(1.5, -0.28)], 0.5, V(), V(), 0.08, 'x');
        prism(wr, this.mDark, [V2(-0.25, 0.05), V2(-0.3, 0.4), V2(-1.75, 0.42), V2(-1.9, -0.55), V2(-1.55, -0.6), V2(-0.9, -0.1)], 0.36, V(), V(), 0.07, 'x');
        prism(wr, this.mDark, [V2(0, -0.2), V2(0.55, -0.2), V2(0.3, -1.15), V2(-0.28, -1.05)], 0.34, V(), V(), 0.06, 'x');
        prism(wr, this.mSteel, [V2(1.35, -0.2), V2(2.05, -0.2), V2(2.25, -0.85), V2(2.6, -1.4), V2(2, -1.62), V2(1.6, -1)], 0.3, V(), V(), 0.06, 'x');
        hull(wr, this.mDark, [[2.8, 0.24, 0.28, 0.35, 0, 0.22], [3, 0.3, 0.34, 0.35, 0, 0.22], [4.3, 0.27, 0.3, 0.35, 0, 0.22], [4.45, 0.2, 0.22, 0.35, 0, 0.22]], V(), V(), 'z');
        for (let k = 0; k < 3; k++) {
            addBox(wr, V(0.62, 0.12, 0.26), this.mGun, V(0, 0.26, 3.2 + 0.42 * k));
        }
        lathe(wr, this.mSteel, [[0, 0], [0.13, 0], [0.13, 0.75], [0.21, 0.8], [0.21, 1.3], [0.1, 1.3]], 8, V(0, 0.24, 4.4), V(90, 0, 0));
        addBox(wr, V(0.22, 0.12, 2.6), this.mDark, V(0, 0.66, 1.3));
        hull(wr, this.mDark, [[0.55, 0.22, 0.24, 0.4, 0, 0.98], [0.8, 0.26, 0.28, 0.4, 0, 0.98], [1.7, 0.24, 0.26, 0.4, 0, 0.98]], V(), V(), 'z');
        addBox(wr, V(0.3, 0.3, 0.12), this.mTech, V(0, 0.98, 1.74), V(), false);
    }

    wpnShotgun(ws) {
        prism(ws, this.mWood, [V2(0.2, 0.42), V2(0.2, -0.2), V2(-0.5, -0.38), V2(-1.75, -0.72), V2(-1.9, 0.12), V2(-0.6, 0.28)], 0.44, V(), V(), 0.1, 'x');
        prism(ws, this.mGun, [V2(0, -0.26), V2(-0.05, 0.42), V2(0.35, 0.62), V2(2.4, 0.62), V2(2.5, 0.2), V2(2.3, -0.26)], 0.58, V(), V(), 0.1, 'x');
        lathe(ws, this.mSteel, [[0, 0], [0.2, 0], [0.2, 2.7], [0.26, 2.75], [0.26, 2.95], [0.12, 2.95]], 9, V(0, 0.4, 2.4), V(90, 0, 0));
        lathe(ws, this.mDark, [[0, 0], [0.18, 0], [0.18, 2.3], [0.22, 2.35], [0, 2.55]], 9, V(0, -0.02, 2.4), V(90, 0, 0));
        const ribs = [[0, 0]];
        for (let k = 0; k < 5; k++) {
            ribs.push(...[[0.36, 0.28 * k], [0.36, 0.28 * k + 0.18], [0.3, 0.28 * k + 0.2], [0.3, 0.28 * k + 0.27]]);
        }
        ribs.push([0, 1.4]);
        lathe(ws, this.mWood, ribs, 9, V(0, -0.02, 2.6), V(90, 0, 0), 30);
        for (let k = 0; k < 4; k++) {
            lathe(ws, paint(PAL.hazard, 0, 0, 0.5), [[0, -0.28], [0.12, -0.28], [0.12, 0.28], [0, 0.28]], 6, V(0.38, 0.2, 0.55 + 0.36 * k));
        }
    }

    wpnLauncher(wl) {
        lathe(wl, this.mGun, [[0, 0], [0.5, 0], [0.5, 1.7], [0.62, 1.75], [0.62, 2.1], [0.5, 2.15], [0.5, 2.3], [0.36, 2.3], [0.34, 1.2]], 11, V(0, 0.24, 2.3), V(90, 0, 0));
        const drum = [[0, 0], [0.72, 0], [0.95, 0.16], [0.95, 1.34], [0.72, 1.5], [0, 1.5]];
        lathe(wl, this.mSteel, drum, 12, V(0, 0.1, 0.75), V(90, 0, 0));
        for (let k = 0; k < 6; k++) {
            const an = TAU * k / 6;
            lathe(wl, this.mDark, [[0, 0], [0.2, 0], [0.2, 1.62], [0, 1.62]], 7, V(Math.cos(an) * 0.78, 0.1 + Math.sin(an) * 0.78, 0.69), V(90, 0, 0));
        }
        prism(wl, this.mDark, [V2(0.75, 0.5), V2(0.75, -0.3), V2(0.2, -0.4), V2(0.05, -1.2), V2(-0.45, -1.15), V2(-0.4, -0.2), V2(-1.7, -0.5), V2(-1.85, 0.4), V2(-0.4, 0.42)], 0.42, V(), V(), 0.08, 'x');
        hull(wl, this.mDark, [[2.6, 0.2, 0.42], [3.5, 0.2, 0.42]], V(0, -0.55, 0), V(), 'z');
        addBox(wl, V(0.44, 0.42, 0.7), this.mAmber, V(0, 1.2, 2.2), V(), false);
    }

    wpnMedkit(wm) {
        addBox(wm, V(1.85, 1.45, 1.25), paint(PAL.white), V(-0.6, -0.1, 0.7));
        addBox(wm, V(0.95, 0.32, 1.3), paint(PAL.hazard), V(-0.6, -0.1, 0.7), V(), false);
        addBox(wm, V(0.32, 0.95, 1.3), paint(PAL.hazard), V(-0.6, -0.1, 0.7), V(), false);
    }

    blade(n) {
        prism(n, this.mBlade, [V2(0, -0.2), V2(0, 0.2), V2(1.9, 0.28), V2(3.1, -0.05), V2(2.2, -0.26)], 0.16, V(), V(), 0.07, 'x');
        lathe(n, paint(PAL.ink, 0, 0, 0.8), [[0, -1], [0.2, -1], [0.16, -0.5], [0.2, 0], [0, 0.05]], 7, V(), V(90, 0, 0));
        addBox(n, V(0.3, 0.7, 0.16), paint(PAL.steel, 0, 0, 0.4, 0.6), V(0, 0, 0.04));
    }
}
