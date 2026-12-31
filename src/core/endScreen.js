// LAYAR AKHIR: kaca retak dan garis jantung saat pemain mati, lalu papan baja
// bergantung rantai + dek laporan (GAME OVER maupun STAGE N COMPLETE).
// game.gameOver() mengisi angka dan memanggil showEndScreen(); main.animate memutar
// updateEndScreen() tiap frame. Tampilan diam ada di css/end.css, gambarnya dibuat
// tools/endArt.js. Tanpa update (uji headless) semua angka sudah bernilai akhir.
import { playSFX, sfxHeart, sfxFlatline, sfxSignDrop, sfxSignOn, sfxSignDead, sfxLampOn, sfxTally } from '../utils/sfx.js';
import { setDeathCam, resetDeathCam, camOffsetActive } from './renderer.js';
import { activeScene } from './sceneManager.js';

const $ = id => document.getElementById(id);
const bodyFlag = (k, on) => document.body?.classList?.toggle(k, !!on);
const calm = () => typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches;
const sat = t => Math.max(0, Math.min(1, t)), ease = t => { t = sat(t); return t * t * (3 - 2 * t); };

// ---------- kaca lensa ----------
const glass = $('deathGlass');
export function crackGlass() { glass?.classList.add('crack'); }
export function bleedGlass() { glass?.classList.add('blood'); }

// ---------- garis jantung: tiga denyut yang melambat, lalu mendatar ----------
const BEATS = [[0.07, 1], [0.24, 0.8], [0.47, 0.5]], FLAT = 0.6;
const pulse = $('deathPulse'), pg = pulse?.getContext?.('2d');
let px = 0, py = 0, pulseN = 0, pulseW = 0, pulseH = 0;
function wave(k) {
    let y = 0;
    for (const [at, g] of BEATS) {
        const d = (k - at) * 100;
        if (d < -4 || d > 9) continue;
        y += g * (0.10 * Math.exp(-((d + 2.4) ** 2) / 0.5) - 0.16 * Math.exp(-((d + 0.5) ** 2) / 0.05)
            + Math.exp(-(d * d) / 0.06) - 0.34 * Math.exp(-((d - 0.55) ** 2) / 0.07) + 0.2 * Math.exp(-((d - 3.6) ** 2) / 1.6));
    }
    return y;
}
export function startPulse() {
    bodyFlag('dying', true);
    px = 0; pulseN = 0;
    if (!pg) return;
    pulseW = pulse.width = Math.min(1600, window.innerWidth); pulseH = pulse.height = 150;
    py = pulseH * 0.62;
    pulse.classList.add('on');
}
// k = 0..1 dari ajal sampai layar GAME OVER
export function stepPulse(k) {
    if (pulseN < BEATS.length && k >= BEATS[pulseN][0]) playSFX(sfxHeart, BEATS[pulseN++][1]);
    else if (pulseN === BEATS.length && k >= FLAT) { pulseN++; playSFX(sfxFlatline); }
    if (!pg || !pulseW) return;
    const x1 = Math.min(1, k) * pulseW, base = pulseH * 0.62;
    if (x1 <= px) return;
    pg.lineJoin = pg.lineCap = 'round';
    pg.beginPath(); pg.moveTo(px, py);
    for (let x = px + 1.5; x < x1 + 1.5; x += 1.5) { px = Math.min(x, x1); py = base - wave(px / pulseW) * pulseH * 0.54; pg.lineTo(px, py); }
    pg.strokeStyle = 'rgba(255,60,34,0.20)'; pg.lineWidth = 9; pg.stroke();
    pg.strokeStyle = '#ff7658'; pg.lineWidth = 2.4; pg.stroke();
}
export function resetGlass() {
    bodyFlag('dying', false);
    glass?.classList.remove('crack', 'blood');
    pulse?.classList.remove('on');
}

// ---------- percikan, bara, abu ----------
const fx = $('goFx'), fg = fx?.getContext?.('2d');
const MAX = 130, bits = [];
let fw = 0, fh = 0, fs = 1;
function sizeFx() {
    const w = window.innerWidth, h = window.innerHeight;
    fs = Math.min(1, 1100 / w);
    if (fx && (fw !== w || fh !== h)) { fw = w; fh = h; fx.width = Math.round(w * fs); fx.height = Math.round(h * fs); }
}
function sparks(x, y, n, power = 1, dir = -Math.PI / 2, cone = 2.6) {
    for (let i = 0; i < n && bits.length < MAX; i++) {
        const a = dir + (Math.random() - 0.5) * cone, v = (120 + 520 * Math.random() ** 2) * power;
        bits.push({ k: 0, x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, t: 0, d: 0.35 + 0.75 * Math.random(), s: 1 + 1.4 * Math.random() });
    }
}
// k: 1 = bara naik (menang), 2 = abu turun (kalah)
function drift(k, anywhere) {
    const y = anywhere ? Math.random() * fh : k === 1 ? fh + 8 : -8;
    bits.push({ k, x: Math.random() * fw, y, vx: 0, vy: k === 1 ? -(16 + 34 * Math.random()) : 14 + 26 * Math.random(), t: 0, d: 1e9, s: 1 + 1.6 * Math.random(), p: Math.random() * 6.3 });
}
function drawFx(dt) {
    if (!fg) return;
    sizeFx();
    fg.setTransform(fs, 0, 0, fs, 0, 0); fg.clearRect(0, 0, fw, fh); fg.lineCap = 'round';
    for (let i = bits.length - 1; i >= 0; i--) {
        const b = bits[i]; b.t += dt;
        if (b.t > b.d) { bits.splice(i, 1); continue; }
        if (b.k === 0) {
            const f = 1 - b.t / b.d; b.vy += 900 * dt; b.vx *= 1 - 1.2 * dt;
            b.x += b.vx * dt; b.y += b.vy * dt;
            fg.strokeStyle = `rgba(255,${110 + 135 * f | 0},${40 + 170 * f * f | 0},${sat(f * 1.6)})`; fg.lineWidth = b.s;
            fg.beginPath(); fg.moveTo(b.x, b.y); fg.lineTo(b.x - b.vx * 0.022, b.y - b.vy * 0.022); fg.stroke();
        } else {
            b.p += dt; b.x += Math.sin(b.p * 0.9) * 13 * dt; b.y += b.vy * dt;
            if (b.k === 1 ? b.y < -8 : b.y > fh + 8) { b.y = b.k === 1 ? fh + 8 : -8; b.x = Math.random() * fw; }
            fg.fillStyle = b.k === 1 ? `rgba(255,${178 + 34 * Math.sin(b.p * 3) | 0},92,${0.45 + 0.35 * Math.sin(b.p * 2.3)})` : 'rgba(178,172,166,0.34)';
            fg.beginPath(); fg.arc(b.x, b.y, b.s, 0, 6.3); fg.fill();
        }
    }
}

// ---------- papan + dek ----------
const TOTAL = 12;
let on = false, won = false, t = 0, cues = [], tallies = [], zoom0 = 1, sputter = 0;
const sign = $('goSign'), screenEl = $('gameOver'), title = $('gameOverTitle'), lamps = $('goLamps');

function buildTitle(text) {
    title.textContent = '';
    title.style.setProperty('--n', text.length);
    const dead = won ? -1 : text.replace(/ /g, '').length * 0.6 | 0;   // satu huruf mati total
    let i = 0;
    for (const ch of text) {
        const s = document.createElement('span');
        s.textContent = ch;
        if (ch !== ' ') { s.className = i === dead ? 'dead' : i % 4 === 1 ? 'weak' : ''; s.style.setProperty('--i', i++); }
        title.appendChild(s);
    }
}
function buildLamps(stage) {
    lamps.textContent = ''; lamps.style.display = stage ? 'flex' : 'none';
    if (!stage) return;
    for (let i = 1; i <= TOTAL; i++) {
        const s = document.createElement('span');
        s.textContent = i; s.className = i < stage ? 'done' : i === stage ? 'now' : '';
        s.style.setProperty('--i', i); lamps.appendChild(s);
    }
}
const hook = side => { const r = sign.getBoundingClientRect(); return [r.left + r.width * (side < 0 ? 0.13 : 0.87), (sign.querySelector('.goPlate') || sign).getBoundingClientRect().top + 6]; };

// counters = [[elemen, nilai akhir, format]] ; stage = nomor stage campaign atau 0
export function showEndScreen(o) {
    won = o.won; on = true; t = 0; bits.length = 0; sputter = 2.2; zoom0 = 1;
    screenEl.dataset.kind = won ? 'win' : 'lose';
    buildTitle(o.title); buildLamps(o.stage);
    bodyFlag('ended', true);
    if (!won) crackGlass();
    pulse?.classList.remove('on');
    screenEl.style.display = 'flex';
    const r = sign.getBoundingClientRect();
    sign.style.setProperty('--hook', Math.round(r.width * 0.74) + 'px');
    tallies = o.counters.map(([el, to, fmt], i) => ({ el, to, fmt, at: 1.25 + i * 0.2, n: 0 }));
    const hit = () => { playSFX(sfxSignDrop, won ? 1 : 0.8); for (const s of [-1, 1]) sparks(...hook(s), won ? 26 : 12); };
    cues = won
        ? [[0.42, hit], [0.8, () => playSFX(sfxSignOn)], [1.5 + 0.05 * (o.stage || 0), () => {
            if (!o.stage) return;
            playSFX(sfxLampOn); const l = lamps.children[o.stage - 1]?.getBoundingClientRect?.(); if (l) sparks(l.left + l.width / 2, l.top + l.height / 2, 18, 0.55, -Math.PI / 2, 6.3);
        }]]
        : [[0.42, hit], [0.8, () => playSFX(sfxSignDead)], [1.42, () => { playSFX(sfxSignDrop, 0.55); sparks(...hook(-1), 24, 0.9); }]];
    if (calm()) { cues = []; tallies = []; }
}
export function hideEndScreen() {
    if (!on) return;
    on = false; bits.length = 0;
    bodyFlag('ended', false);
    screenEl.style.display = 'none';
    if (won) resetDeathCam();
    resetGlass();
}
export function updateEndScreen(dt) {
    if (!on) return;
    if (t === 0) {
        for (const c of tallies) c.el.innerText = c.fmt(0);
        sizeFx();
        if (!calm()) for (let i = 0; i < (won ? 34 : 26); i++) drift(won ? 1 : 2, true);
    }
    t += dt;
    while (cues.length && t >= cues[0][0]) cues.shift()[1]();
    for (const c of tallies) {
        if (c.n >= 1 || t < c.at) continue;
        const was = Math.floor(c.n * 5); c.n = sat((t - c.at) / 0.6);
        c.el.innerText = c.fmt(c.n >= 1 ? c.to : c.to * ease(c.n));
        if (c.to > 0 && Math.floor(c.n * 5) !== was) playSFX(sfxTally, 0.5);
    }
    if (won) heroCam();
    else if (t > sputter && !calm()) { sputter = t + 1.6 + 3 * Math.random(); sparks(...hook(-1), 10, 0.6, Math.PI / 2, 2); }
    drawFx(dt);
}
// kamera merapat ke Gibran sambil bergeser pelan. shot yang sudah dekat dibiarkan.
function heroCam() {
    const c = camOffsetActive(), len = Math.hypot(c.x, c.y, c.z) || 1, top = !!activeScene?.exactTopDown;
    const to = top ? 0.82 : Math.min(1, 50 / len), k = ease(t / 3.2);
    setDeathCam(zoom0 + (to - zoom0) * k, top || calm() ? 0 : 0.13 * Math.sin(t * 0.16) * k, 0);
}
export const endScreenDebug = () => ({ on, won, t, bits: bits.length, kind: screenEl?.dataset?.kind || '' });
