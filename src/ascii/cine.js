// layar ascii untuk cutscene cerita, di bawah hud dan di atas dunia permainan.
// aturan permainan tetap memegang waktu, dialog, dan skip; di sini hanya gambarnya.
import { CFG } from '../core/config.js';
import { isPaused } from '../core/state.js';
import { activeScene } from '../core/sceneManager.js';
import { AsciiView, asciiSupported } from './view.js';
import { SurvivalSets } from './survivalSets.js';
import { CampaignSets } from './campaignSets.js';
import { EpilogueSets } from './epilogueSets.js';
import { clamp, lerp, smooth } from './kit.js';

const BOOKS = { survival: SurvivalSets, campaign: CampaignSets, epilogue: EpilogueSets };
const REVEAL_SEC = 1.3;
const CUT_SEC = 0.5;
// lama huruf rontok saat kendali kembali ke pemain
export const LEAVE_SEC = 0.8;

let on = null, art = null, renderer = null;

export const asciiOn = () => !!on && on.goneSec === 0;
export const asciiShot = () => asciiOn() && !on.warm.length ? on.shot : '';
export const asciiReady = () => asciiSupported(renderer);
export const setAsciiRenderer = (r) => { renderer = r; };

// semua adegan satu cutscene disusun di awal supaya potongan gambarnya tidak tersendat
export function asciiStart(book, shots, sec) {
    asciiClose();
    if (!asciiSupported(renderer)) return false;
    if (!art) art = new AsciiView(renderer, { rows: 72, rate: 30 });
    on = {
        sets: {}, shot: '', t: 0, sec: 8, expose: 0, dim: 1, open: 0, openSec: REVEAL_SEC, gone: 0, goneSec: 0,
        warm: ['', ...shots],
    };
    art.gone = 0; art.fade = 0;
    // huruf digambar pada resolusi layar penuh meski dunia 3d memakai skala rendah
    on.pr = renderer.getPixelRatio();
    renderer.setPixelRatio(Math.max(on.pr, Math.min(1.5, globalThis.devicePixelRatio || 1)));
    for (const s of shots) on.sets[s] = new BOOKS[book]().build(s);
    cutTo(shots[0], sec);
    on.openSec = REVEAL_SEC;
    return true;
}

function cutTo(to, sec) {
    on.shot = to; on.t = 0; on.sec = Math.max(0.5, sec); on.open = 0; on.openSec = CUT_SEC; on.fresh = true;
}

export function asciiCut(to, sec) { if (asciiOn() && on.shot !== to && on.sets[to]) { cutTo(to, sec); } }

// lama satu baris dialog tampil di layar
export function saySec(line) {
    const d = CFG.campaign.dialogue;
    return String(line.text).length / Math.max(1, d.cps) + d.holdSec;
}

// gambar untuk tiap baris dialog; "extra" = detik tambahan di luar dialog
const SCRIPTS = {
    depot: { stage: 'stage5', shots: { opening: 'depot' } },
    bandung: { stage: 'stage6', shots: { arrivalSystem: 'bandungRail', arrivalCommand: 'bandungCity', arrivalGibran: 'bandungMan' } },
    upload: {
        stage: 'stage6', extra: { upSend: 'uploadSec' },
        shots: {
            insertCommand: 'upInsert', uploadSystem: 'upSend', uploadFailed: 'upDenied', gibranFailure: 'upDenied',
            commandIKN: 'upMap', gibranIKN: 'upMap', commandKertajati: 'upMap', lockdownWarning: 'upLockdown',
            commandEscape: 'upLockdown', gibranResolve: 'upLockdown', machinesDeploy: 'upLockdown',
        },
    },
    pasupati: { stage: 'stage7', shots: { openingCommand: 'deck', openingGibran: 'deckMan' } },
    toll: { stage: 'stage8', shots: { openingSystem: 'tollDrive', openingGibran: 'tollGunner', openingCommand: 'tollPursuit' } },
    airport: { stage: 'stage9', shots: { openingCommand: 'airField', openingGibran: 'airTransport' } },
    ikn: { stage: 'stage11', shots: { surfaceReveal: 'iknAxis', rootBelow: 'iknRoot' } },
};
function shotSec(script, shot) {
    const lines = CFG.dialogue.campaign[script.stage].lines, extra = script.extra && script.extra[shot];
    let out = 0.6 + (extra ? CFG.campaign[script.stage][extra] : 0);
    for (const key in script.shots) if (script.shots[key] === shot) out += saySec(lines[key]);
    return out;
}
export function asciiScript(id, delay = 0) {
    const script = SCRIPTS[id], shots = [...new Set(Object.values(script.shots))];
    if (asciiStart('campaign', shots, delay + shotSec(script, shots[0]))) on.script = script;
}
// ganti gambar mengikuti baris dialog yang sedang diketik
export function asciiFollow(line) {
    const to = line && asciiOn() && on.script.shots[line.key];
    if (to) asciiCut(to, shotSec(on.script, to));
}
export function asciiFeed(key, v) { if (asciiOn()) for (const s in on.sets) on.sets[s].feed[key] = v; }
// digelapkan saat ada tulisan di atasnya
export function asciiDim(a) { if (asciiOn()) on.dim = a; }

// sec > 0: hurufnya rontok dan permainan muncul di baliknya
export function asciiClose(sec = 0) {
    if (!on) return;
    if (sec > 0) { on.goneSec = on.goneSec || sec; return; }
    for (const s in on.sets) on.sets[s].clear();
    renderer.setPixelRatio(on.pr);
    on = null;
}
// tutup kalau masih utuh; yang sedang rontok dibiarkan selesai
export function asciiDrop() { if (asciiOn()) asciiClose(); }

// satu frame. true = dunia permainan tertutup penuh dan tidak perlu digambar
export function asciiFrame(dt) {
    if (!on || !renderer) return false;
    // milik scene yang memulainya; pindah scene menutup gambar yang masih utuh
    if (!on.scene) on.scene = activeScene;
    if (on.scene !== activeScene) asciiDrop();
    if (!on) return false;
    const c = renderer.domElement;
    art.fit(0, 0, c.width, c.height);
    if (on.goneSec > 0 && on.warm.length) { on.warm.length = 0; art.fade = 1; }
    if (on.warm.length) {
        // selama masih gelap, tiap gambar dirender sekali supaya shader-nya siap
        const s = on.sets[on.warm.shift()];
        if (!s) return false;   // dunia di baliknya ikut dirender sekali
        s.update(0, 0);
        art.render(s, 0, 0); art.draw();
        if (!on.warm.length) { on.t = 0; on.open = 0; on.openSec = REVEAL_SEC; art.fade = 1; }
        return true;
    }
    on.open += dt;
    if (!isPaused) on.t += dt;
    on.expose = lerp(on.expose, on.dim, 1 - Math.exp(-dt * 3));
    if (on.goneSec > 0) {
        on.gone += dt / on.goneSec;
        art.gone = clamp(on.gone, 0, 1);
        if (on.gone >= 1) { asciiClose(); return false; }
    }
    if (art.due(dt) || on.fresh) {
        on.fresh = false;
        const u = Math.min(1, on.t / on.sec), s = on.sets[on.shot];
        s.update(on.t, lerp(u, smooth(0, 1, u), 0.6));
        art.label(on.t > 0.5 ? s.label.slice(0, Math.ceil((on.t - 0.5) * 14)) : '', s.labelAt, s.labelCol, s.cam);
        art.render(s, on.expose, on.open / on.openSec);
    }
    if (on.goneSec > 0) return false;
    art.draw();
    return true;
}
// digambar di atas dunia: huruf yang sedang rontok, atau hitam selama pemanasan
export function asciiOverlay() { if (on) art.draw(on.goneSec === 0); }
