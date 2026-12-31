// tampilan per lokasi: warna cahaya, udara, basah, dan grading layar.
// nilai visual murni, bukan tuning gameplay.
import { gfxGlobals, gfxReady } from '../core/gfx.js';

const BASE = {
    amb: [1, 1, 1], sun: [1, 1, 1], rim: 1, lamp: 1, lampCore: 1.6, sunDir: [-220, 260, -280],
    envLo: [0.05, 0.045, 0.04], envHi: [0.34, 0.36, 0.42], env: 0.8, albedo: 1.32, contact: 0.5,
    wet: 0, ripple: 0, cloud: 0, mist: 0, mistCol: [0.2, 0.22, 0.26], mistH: 0.08,
    sunFog: [0, 0, 0], rigRim: 0.5, rigAmb: 1.25, emis: 1.9, ground: 0,
    exposure: 1, bloom: 0.5, vignette: 0.45, grain: 0.02, sat: 1.12, contrast: 0.34,
    shadow: [-0.01, 0.0, 0.035], high: [0.03, 0.012, -0.03], ao: 1.6, vol: 0.55, volRange: 1,
    reach: 620, air: null, hero: 0.18,
};

const office = {
    amb: [0.62, 0.78, 1.12], sun: [0.95, 0.78, 0.6], rim: 1.5, lamp: 1.35, lampCore: 1.5,
    envLo: [0.05, 0.05, 0.06], envHi: [0.30, 0.36, 0.44], env: 1.0, vol: 0.42, exposure: 1.06,
    albedo: 1.42, contact: 0.62, rigRim: 0.7,
    air: [0.9, 0.78, 0.58, 0.5, 0.5, 0.6, 1.5, -1.2, 0.8, 150], hero: 0.12,
};
const nightCity = {
    amb: [0.95, 1.35, 2.2], sun: [0.62, 0.9, 1.65], rim: 1.6, lamp: 1.7, lampCore: 3.0,
    envLo: [0.03, 0.035, 0.05], envHi: [0.16, 0.24, 0.42], env: 1.25, albedo: 1.4,
    wet: 0.85, ripple: 0.12, mist: 0.16, mistCol: [0.075, 0.10, 0.155], mistH: 0.07,
    hero: 0.62, vol: 1.0, rigRim: 1.5, rigAmb: 2.7, exposure: 1.18, sat: 1.16, bloom: 0.62,
    shadow: [-0.012, 0.004, 0.05], high: [0.045, 0.015, -0.04],
};

export const LOOKS = {
    default: {},
    'campaign-1': office,
    'campaign-2': { ...office, amb: [0.55, 0.78, 1.2], sun: [0.8, 0.74, 0.7] },
    'campaign-3': {
        ...office, amb: [0.62, 0.74, 0.95], sun: [1.0, 0.72, 0.5], lamp: 1.7, vol: 0.7,
        high: [0.045, 0.018, -0.04],
    },
    'campaign-4': { ...nightCity, air: [2.6, 0.8, 0.18, 1.1, 0.62, 1, 7, 9, 3, 110] },
    'campaign-5': { ...office, amb: [0.7, 0.78, 0.95], sun: [1.1, 0.8, 0.55], lamp: 2.4, vol: 0.9, hero: 0.55, rigAmb: 1.7 },
    'campaign-6': { ...office, amb: [0.6, 0.8, 1.15], sun: [0.8, 0.76, 0.75], lamp: 2.4, vol: 0.9, hero: 0.55, rigAmb: 1.7 },
    'campaign-6-hq': { ...office, amb: [0.58, 0.8, 1.2], lamp: 2.4, vol: 0.7, hero: 0.35, rigAmb: 1.6 },
    'campaign-7': { ...nightCity, wet: 1, ripple: 1, mist: 0.2, lamp: 1.25, exposure: 1.3, amb: [1.25, 1.7, 2.6] },
    'campaign-8': {
        amb: [1.0, 1.08, 1.3], sun: [2.6, 2.2, 1.7], rim: 1.4, sunDir: [-250, 190, -210],
        envLo: [0.10, 0.09, 0.08], envHi: [0.62, 0.60, 0.58], env: 0.85, cloud: 0.4, albedo: 1.45,
        sunFog: [0.42, 0.22, 0.08], exposure: 1.0, high: [0.05, 0.02, -0.05], bloom: 0.42, sat: 1.2,
    },
    'campaign-9': {
        amb: [1.05, 1.12, 1.45], sun: [3.0, 2.15, 1.35], rim: 1.5, sunDir: [-260, 175, -200],
        envLo: [0.08, 0.075, 0.07], envHi: [0.52, 0.50, 0.50], cloud: 0.5, mist: 0.10,
        mistCol: [0.30, 0.27, 0.24], sunFog: [0.5, 0.26, 0.1], albedo: 1.42, sat: 1.18, lamp: 1.4,
    },
    'campaign-9-interior': { ...office, amb: [0.7, 0.84, 1.1], lamp: 1.7, vol: 0.5 },
    'campaign-9-runway': { ...nightCity, wet: 0.9, mist: 0.2, lamp: 1.5, exposure: 1.25 },
    'campaign-10-flight': {
        amb: [1.15, 1.2, 1.4], sun: [3.0, 2.75, 2.4], rim: 1.2, sunDir: [-230, 240, -230], cloud: 0.5,
        envLo: [0.12, 0.13, 0.14], envHi: [0.75, 0.8, 0.88], albedo: 1.42, sat: 1.06, contact: 0,
        hero: 0, vol: 0, ao: 0, bloom: 0.42, exposure: 1.0, high: [0.02, 0.012, -0.02], reach: 2800,
    },
    'campaign-11-forest': {
        amb: [0.95, 1.12, 1.05], sun: [3.2, 2.6, 1.7], rim: 1.3, sunDir: [-260, 210, -190], cloud: 0.7,
        envLo: [0.06, 0.08, 0.06], envHi: [0.42, 0.52, 0.46], mist: 0.13, mistCol: [0.26, 0.32, 0.28],
        sunFog: [0.45, 0.32, 0.12], albedo: 1.5, sat: 1.18, wet: 0.35, mistH: 0.05,
        shadow: [-0.015, 0.012, 0.015], high: [0.045, 0.03, -0.04],
        air: [1.5, 1.35, 0.6, 0.7, 0.6, 0.8, 3, 1.2, 2, 200],
    },
    'campaign-11-surface': {
        amb: [0.95, 1.1, 1.35], sun: [2.0, 1.75, 1.45], rim: 1.5, sunDir: [-240, 200, -220], cloud: 0.6,
        envLo: [0.08, 0.085, 0.09], envHi: [0.5, 0.55, 0.62], mist: 0.12, mistCol: [0.27, 0.29, 0.31],
        sunFog: [0.32, 0.22, 0.12], albedo: 1.45, wet: 0.45, lamp: 1.4,
    },
    'campaign-11-root': {
        ...office, amb: [0.5, 0.8, 1.1], sun: [0.45, 0.5, 0.6], lamp: 2.0, vol: 1.1, wet: 0.35,
        shadow: [-0.02, 0.01, 0.05], sat: 1.2,
    },
    'campaign-12': { ...nightCity, amb: [1.2, 1.55, 2.4], mist: 0.26, mistCol: [0.12, 0.10, 0.12], high: [0.06, 0.012, -0.04],
        air: [2.6, 0.75, 0.16, 1.1, 0.62, 1, 6, 8, 4, 130] },
    'campaign-intro': { ...nightCity, wet: 0.6, lamp: 1.4 },
    survival: {
        amb: [0.9, 0.95, 1.25], sun: [1.75, 1.35, 1.05], rim: 2.0, lamp: 1.4, lampCore: 2.6,
        envLo: [0.06, 0.05, 0.05], envHi: [0.40, 0.30, 0.26], env: 1.0, wet: 0.4, mist: 0.2,
        mistCol: [0.17, 0.105, 0.075], sunFog: [0.55, 0.2, 0.05], albedo: 1.4, vol: 0.7, sat: 1.16,
        high: [0.06, 0.018, -0.05], cloud: 0.35, exposure: 1.1, rigRim: 0.9,
        air: [2.6, 0.8, 0.18, 1.1, 0.62, 1, 5, 8, 3, 160],
    },
};
const ALIAS = {
    'campaign-11': 'campaign-11-forest', 'campaign-10': 'campaign-10-flight', 'survival-intro': 'survival',
    'campaign-9-front': 'campaign-9', 'monas-park': 'campaign-12',
};

let cur = { ...BASE }, curKey = '';
export const activeLook = () => cur;

export function lookFor(key) {
    const k = LOOKS[key] ? key : ALIAS[key] || 'default';
    return { ...BASE, ...LOOKS[k] };
}

export function setLook(key, post) {
    if (key === curKey) return false;
    curKey = key;
    cur = lookFor(key);
    if (!gfxReady()) return true;
    const g = gfxGlobals.value;
    g[1] = cur.wet; g[2] = cur.cloud; g[3] = cur.mist;
    g[6] = cur.ground; g[7] = cur.emis;
    g.set(cur.amb, 8); g[11] = cur.contact;
    g.set(cur.sun, 12); g[15] = cur.rim;
    g.set(cur.envLo, 16); g[19] = cur.env;
    g.set(cur.envHi, 20); g[23] = cur.albedo;
    g.set(cur.mistCol, 24); g[27] = cur.mistH;
    g.set(cur.sunFog, 28); g[31] = cur.lampCore;
    g[32] = cur.rigAmb; g[34] = cur.rigRim; g[35] = cur.ripple;
    if (post) Object.assign(post.look, {
        exposure: cur.exposure, bloom: cur.bloom, vignette: cur.vignette, grain: cur.grain, sat: cur.sat,
        contrast: cur.contrast, shadow: cur.shadow, high: cur.high, ao: cur.ao, vol: cur.vol,
    });
    return true;
}

export function setGroundLevel(y) { gfxGlobals.value[6] = y; }

export function tickLook(T, x, z, hero) {
    const g = gfxGlobals.value;
    g[0] = T % 4096;
    g[4] = Math.floor(x / 1024) * 1024; g[5] = Math.floor(z / 1024) * 1024;
    if (hero) { g[36] = hero.x - g[4]; g[37] = hero.y + 15; g[38] = hero.z - g[5]; }
    g[39] = hero ? cur.hero : 0;
}
