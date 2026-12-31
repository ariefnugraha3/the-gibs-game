// kompilasi shader paralel di latar. three menunggu tiap program satu per satu;
// di sini semua varian ditautkan sekaligus tanpa menunggu selagi dunia dibangun,
// lalu dibuang. saat three meminta program yang sama, driver mengambil dari cache.
import { gfxReady } from './gfx.js';

let pending = [];
const wait = (ms) => new Promise(r => setTimeout(r, ms));

function variants() {
    const T = THREE, out = [], box = new T.BoxGeometry(1, 1, 1);
    const tx = (enc) => { const t = new T.DataTexture(new Uint8Array(4), 1, 1); t.encoding = enc; return t; };
    const L = (p = {}) => new T.MeshLambertMaterial(p);
    const map = tx(T.sRGBEncoding), one = (m) => out.push(new T.Mesh(box, m));
    const many = (m, color) => {
        const o = new T.InstancedMesh(box, m, 1);
        if (color) o.setColorAt(0, new T.Color());
        out.push(o);
    };
    const pack = L(); pack.userData.pack = 1;
    one(L()); one(pack); one(L({ map })); one(L({ map, emissiveMap: map })); one(L({ flatShading: true }));
    many(L()); many(L(), true); many(L({ map, emissiveMap: map }), true); many(L({ flatShading: true })); many(L({ map }));
    const rig = L(); rig.skinning = true; rig.defines = { GFX_RIG: '' };
    const sk = new T.SkinnedMesh(box, rig), bone = new T.Bone();
    sk.skeleton = new T.Skeleton([bone]);
    out.push(sk);
    one(new T.MeshBasicMaterial()); one(new T.MeshBasicMaterial({ map })); one(new T.MeshBasicMaterial({ side: T.DoubleSide }));
    many(new T.MeshBasicMaterial());
    return out;
}

// lamps = jumlah point light yang akan ada di adegan
export function prelink(renderer, camera, lamps, shadows) {
    if (!gfxReady()) return 0;
    const gl = renderer.getContext(), ext = gl.getExtension('KHR_parallel_shader_compile');
    if (!ext) return 0;
    const s = new THREE.Scene();
    s.fog = new THREE.Fog(0, 1, 2);
    const sun = new THREE.DirectionalLight(); sun.castShadow = shadows;
    s.add(sun, new THREE.DirectionalLight(), new THREE.HemisphereLight(), new THREE.AmbientLight());
    for (let i = 0; i < lamps; i++) s.add(new THREE.PointLight());
    const meshes = variants();
    s.add(...meshes);
    const held = [], ask = gl.getProgramParameter;
    gl.getProgramParameter = (p, e) => e === gl.ACTIVE_UNIFORMS || e === gl.ACTIVE_ATTRIBUTES ? 0 : ask.call(gl, p, e);
    gl.deleteProgram = (p) => { held.push(p); };
    try {
        renderer.compile(s, camera);
        for (const m of meshes) m.material.dispose();
        meshes[0].geometry.dispose();
    } finally { delete gl.getProgramParameter; delete gl.deleteProgram; }
    pending = held;
    const poll = () => {
        pending = pending.filter(p => {
            if (!gl.getProgramParameter(p, ext.COMPLETION_STATUS_KHR)) return true;
            gl.getProgramParameter(p, gl.LINK_STATUS);
            gl.deleteProgram(p);
            return false;
        });
        if (pending.length) setTimeout(poll, 40);
    };
    setTimeout(poll, 40);
    return held.length;
}

export async function prelinkDone(maxMs = 20000) {
    for (const end = performance.now() + maxMs; pending.length && performance.now() < end;) await wait(40);
}
