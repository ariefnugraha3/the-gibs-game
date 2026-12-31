// kanvas ascii untuk layar sebelum permainan punya renderer sendiri: menu lalu prolog.
import { AsciiView, asciiSupported, loadAsciiFont } from './view.js';

let r = null, view = null, tick = null, raf = 0, last = 0, ready = false;

function ensure() {
    if (r) return true;
    if (globalThis.__GIBS_TEST__ || typeof THREE === 'undefined' || !THREE.WebGLRenderer) return false;
    try { r = new THREE.WebGLRenderer({ antialias: false, alpha: false, powerPreference: 'high-performance' }); } catch { return false; }
    if (!asciiSupported(r)) { r.dispose(); r = null; return false; }
    r.debug.checkShaderErrors = !!globalThis.__gfxDebug;
    r.domElement.className = 'asciiCanvas';
    r.setClearColor(0, 1);
    loadAsciiFont().then(() => { ready = true; });
    return true;
}

// pasang kanvas ke "host" lalu panggil draw(dt, view) tiap frame. false = tanpa webgl2
export function soloShow(host, opts, draw) {
    if (!host || !ensure()) return false;
    if (view) view.dispose();
    view = new AsciiView(r, opts);
    if (r.domElement.parentNode !== host) { unhost(); host.replaceChildren(r.domElement); }
    host.classList.add('live');
    tick = draw;
    if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); }
    return true;
}

// kelas "live" di induk kanvas menyalakan latarnya lewat css
const unhost = () => { const p = r.domElement.parentNode; if (p && p.classList) p.classList.remove('live'); };
export const soloCanvas = () => r && r.domElement;

function frame(now) {
    raf = requestAnimationFrame(frame);
    const dt = Math.min(0.1, (now - last) / 1000), c = r.domElement, w = c.clientWidth, h = c.clientHeight;
    last = now;
    if (!ready || !tick || !w || document.hidden) return;
    const k = Math.min(2, globalThis.devicePixelRatio || 1), W = Math.round(w * k), H = Math.round(h * k);
    if (c.width !== W || c.height !== H) { r.setPixelRatio(1); r.setSize(W, H, false); }
    view.fit(0, 0, W, H);
    tick(dt, view);
}

export function soloClose() {
    if (!r) return;
    cancelAnimationFrame(raf); raf = 0; tick = null;
    if (view) view.dispose();
    view = null;
    unhost();
    r.domElement.remove(); r.dispose(); r.forceContextLoss();
    r = null; ready = false;
}
