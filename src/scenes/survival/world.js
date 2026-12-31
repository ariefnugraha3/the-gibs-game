// Dunia Survival: Taman Monas — tanah/rumput, Jalan Medan Merdeka, pelataran +
// Jalan Silang, pagar beton keliling (batas keras player), properti taman
// (air mancur pejal + kolam + pohon pejal), Monas, dan kota latar (instanced).

import { markScatter } from '../../core/viewlist.js';
import { scene, addCamShake } from '../../core/renderer.js';
import { CFG, CAMP_M } from '../../core/config.js';
import { spawnGroundPuff } from '../../entities/effects.js';
import { makeTexture } from '../../utils/textures.js';
import { rand, clamp } from '../../utils/math.js';
import { resolveCylinders } from '../../utils/collision.js';
import { makeNavGrid } from '../../utils/pathfind.js';
import { crownGeometry } from '../../utils/foliage.js';
import { hull, lathe, slab } from '../../utils/meshKit.js';
import { skin } from '../../world/palette.js';
import { waterJets, setFlameLight, setFlameGlow } from '../../world/decor.js';
import { registerStageLight } from '../../world/lighting.js';
import {
    CITY_PALETTE, makeFacadeTex, makeLitTex, makeCityMat, makeBurningCityMat,
    fillBuildingInstances, addFireSprites
} from '../../world/facades.js';
import { towerBoxes } from '../../utils/towerKit.js';

// ----------- Tata letak arena (mengikuti Taman Monas) ----------- //
// Area dalam (rumput) = [-PARK.hx..PARK.hx] x [-PARK.hz..PARK.hz].
// Pagar tepat di tepi area; di luarnya Jalan Medan Merdeka, lalu kota.
export const PARK = { hx: 620, hz: 340 };   // setengah ukuran taman (di dalam pagar)
export const FENCE_H = 16;                  // tinggi pagar keliling
export const ROAD_W = 90;                   // lebar Jalan Medan Merdeka (di luar pagar)

// GERBANG BARAT (2026-09-04): satu bukaan di pagar barat, dipakai Campaign
// Stage 12 sebagai satu-satunya jalan masuk ke arena boss. Ia ada di taman yang
// SAMA — Survival memandangnya sebagai pintu masuk taman biasa, dan clamp
// player Survival (PARK.hx/hz) tetap yang menahan pemain, bukan pagarnya.
export const PARK_GATE = Object.freeze({ x: -620, z: 0, halfSpan: 42 });
// Koridor bebas gedung ke arah BARAT: boulevard pendekatan Stage 12 lewat sini,
// jadi cincin kota latar tidak boleh menanam gedung di atasnya (aturan koridor
// rel Stage 5). Di Survival ini terbaca sebagai jalan yang menjauh dari taman.
export const PARK_WEST_CORRIDOR = Object.freeze({ maxX: -700, halfZ: 150 });
// PETAK YANG DISEDIAKAN untuk instalasi Campaign Stage 12 di taman ini: vault
// tempat M-0 bangkit, dan empat pad hardline yang mengelilingi Monas. Penanam
// pohon menolak petak-petak ini, jadi tidak ada batang acak yang tumbuh
// menembus pelat baja; di Survival mereka hanya lima petak rumput yang tetap
// kosong. Stage 12 MEMBACA koordinatnya dari sini, tidak mengetik ulang, supaya
// yang direservasi dan yang dibangun tak bisa berbeda.
export const PARK_VAULT = Object.freeze({ x: 200, z: 0, r: 74 });
export const PARK_HARDLINE_RING = 230;
export const PARK_HARDLINE_PADS = Object.freeze([0, 1, 2, 3].map(i => {
    const a = i / 4 * Math.PI * 2 + Math.PI / 4;
    return Object.freeze({ x: Math.cos(a) * PARK_HARDLINE_RING,
        z: Math.sin(a) * PARK_HARDLINE_RING, r: 34, index: i });
}));
export const PARK_RESERVED = Object.freeze([PARK_VAULT, ...PARK_HARDLINE_PADS]);

// SATU taman, DUA mode (2026-09-04, permintaan user "gunakan benar-benar area
// monas di survival mode, jangan buat baru lagi"). Semua geometri taman masuk ke
// grup ini alih-alih langsung ke `scene`, supaya Campaign bisa menyembunyikan/
// menampilkannya lewat registry root dunia seperti dunia stage lain.
let parkRoot = null;
export const monasParkRoot = () => parkRoot;
// Penghalang pejal di taman: bak air mancur (bisa dinaiki dari atas) & pohon
export const FOUNTAIN = { x: -620 * 0.55, z: 0, r: 47, topY: 3.2 };   // x = -PARK.hx*0.55
export const treeColliders = [];            // silinder tabrakan batang pohon {x,z,r}

export function buildSurvivalWorld() {
    parkRoot = new THREE.Group();
    parkRoot.name = 'monas-park-medan-merdeka';
    scene.add(parkRoot);
    createGround();      // tanah, rumput taman, Jalan Medan Merdeka
    createParkRoads();   // pelataran tengah + Jalan Silang Monas (diagonal)
    createFence();       // pagar keliling (tembok batas player) + gerbang barat
    createParkProps();   // air mancur, kolam, pohon
    createMonas();
    createCity();
    createFogCanopy();   // kanopi kabut event (tersembunyi sampai dipicu wave 3)
    return parkRoot;
}

// --- Kabut event (survival, dipicu wave 3): kanopi abu-abu tebal MELAYANG di
// atas arena dengan LUBANG bersih di sekitar Monas (radius CFG.monasFogClearMeters).
// scene.fog biasa berbasis jarak-ke-kamera, jadi TIDAK bisa membuat zona bersih
// berbasis-posisi — maka dipakai piringan tembus-pandang overhead: tekstur radial
// meng-alpha-kan pusat (Monas) menjadi bening, sisanya abu pekat. Dibangun SEKALI
// (ikut warm-up preload = tanpa hitch), lalu di-fade oleh index.js saat event.
let fogCanopy = null, fogCanopyMat = null;

// --- Runtuhnya Monas (2026-07-13): saat monasHp habis, Monas TIDAK langsung
// game over — bagian atas obelisk TUMBANG di sebuah engsel di dasarnya, dengan
// tremor, debu, puing berhamburan, dan guncangan kamera, lalu game over setelah
// animasi. Bagian atas (kaki+obelisk+cawan+api) dikumpulkan di `monasTop` (grup
// engsel di titik MONAS_HINGE); undakan dasar tetap. Refs api dipromosikan ke
// modul supaya bisa dipadamkan (decor.js dinolkan sementara agar tak menimpa). ---
let monasTop = null;                                   // grup bagian atas (engsel)
let monasFlame = null, monasFlameLight = null, monasFlameGlow = null;
let monasStoneMat = null, monasMarbleMat = null;       // material dipakai ulang utk puing
let collapse = null;                                   // state animasi (null = tegak)
const MONAS_HINGE = { x: 6.5, y: 8 };                  // engsel tumbang (tepi dasar obelisk)
let debrisGeo = null;                                  // geometri puing (dibuat saat runtuh)
const FOG_H = 26;              // tinggi kanopi (di atas kepala robot, jauh di bawah kamera)
const FOG_DISK_R = 1800;       // radius piringan (jauh melampaui pandangan kamera di sudut mana pun)
const FOG_MAX_OPACITY = 0.72;  // kepekatan puncak kabut (visual-only)

function createFogCanopy() {
    const clearR = (CFG.survival.monasFogClearMeters || 20) * CAMP_M;  // zona bersih di sekitar Monas (unit)
    const featherR = 10 * CAMP_M;                                      // pita transisi bening -> kabut penuh
    const SZ = 1024, half = SZ / 2;
    const cv = document.createElement('canvas');
    cv.width = cv.height = SZ;
    const g = cv.getContext('2d');
    g.fillStyle = '#a7abb0'; g.fillRect(0, 0, SZ, SZ);   // abu dasar
    for (let i = 0; i < 130; i++) {                       // gumpalan kabut lembut (billow)
        const x = Math.random() * SZ, y = Math.random() * SZ, r = 60 + Math.random() * 190;
        const c = Math.random() < 0.5 ? '212,216,220' : '134,139,146';
        const rg = g.createRadialGradient(x, y, 2, x, y, r);
        rg.addColorStop(0, `rgba(${c},0.5)`); rg.addColorStop(1, `rgba(${c},0)`);
        g.fillStyle = rg;
        g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill();
    }
    // Lubang bening di pusat (Monas): destination-out mengikis alpha secara radial
    // -> bening penuh sampai clearR, memudar ke kabut penuh sepanjang featherR.
    const holePx = clearR / FOG_DISK_R * half;
    const outPx = (clearR + featherR) / FOG_DISK_R * half;
    g.globalCompositeOperation = 'destination-out';
    const hg = g.createRadialGradient(half, half, 0, half, half, outPx);
    hg.addColorStop(0, 'rgba(0,0,0,1)');
    hg.addColorStop(holePx / outPx, 'rgba(0,0,0,1)');
    hg.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = hg;
    g.beginPath(); g.arc(half, half, outPx, 0, Math.PI * 2); g.fill();
    g.globalCompositeOperation = 'source-over';

    const tex = new THREE.CanvasTexture(cv);
    tex.wrapS = tex.wrapT = THREE.ClampToEdgeWrapping;
    tex.anisotropy = 4;
    // MeshBasic (unlit) + fog:false = kabut sendiri tak ikut ter-fog jarak; opacity
    // 0 = tersembunyi sampai event. depthWrite:false agar tak mengganggu transparan lain.
    fogCanopyMat = new THREE.MeshBasicMaterial({
        map: tex, transparent: true, opacity: 0, depthWrite: false,
        side: THREE.DoubleSide, fog: false
    });
    const disk = new THREE.Mesh(new THREE.CircleGeometry(FOG_DISK_R, 72), fogCanopyMat);
    disk.rotation.x = -Math.PI / 2;        // rebahkan horizontal
    disk.frustumCulled = false;            // piringan raksasa: jangan di-cull salah
    fogCanopy = new THREE.Group();
    fogCanopy.position.set(0, FOG_H, 0);   // pusat kanopi = Monas (origin) -> lubang tepat di Monas
    fogCanopy.add(disk);
    fogCanopy.visible = false;
    fogCanopy.renderOrder = 3;             // gambar setelah geometri dunia (objek transparan)
    parkRoot.add(fogCanopy);
}

// Kendali kabut event (dipanggil survival/index.js). k = 0..1 kepekatan (envelope
// fade-in/out). Piringan disembunyikan penuh saat k~0.
export function setFogCanopy(k) {
    if (!fogCanopyMat) return;
    fogCanopyMat.opacity = k * FOG_MAX_OPACITY;
    fogCanopy.visible = k > 0.002;
}
// Putar pelan agar gumpalan kabut tampak bergerak; sumbu putar = Monas, jadi
// LUBANG bersih tetap terkunci di Monas (tidak ikut bergeser).
export function driftFogCanopy(dt) {
    if (fogCanopy && fogCanopy.visible) fogCanopy.rotation.y += dt * 0.06;
}

function createMonas() {
    const monas = new THREE.Group();
    const marble = skin(new THREE.MeshLambertMaterial({ color: 0xcfc9bd }), 'terrazzo', [0.58, 0, 0.3, 0.6]);
    const stone = skin(new THREE.MeshLambertMaterial({ color: 0x8f8a80 }), 'concrete', [0.34, 0, 0.4, 0.8]);
    const gold = skin(new THREE.MeshLambertMaterial({ color: 0xc89a3c }), 'steel', [0.8, 0.8, 0.3, 0.4]);
    monasMarbleMat = marble; monasStoneMat = stone;

    // Bagian atas yang bisa tumbang hidup di grup engsel `top` (origin =
    // MONAS_HINGE di tepi dasar obelisk). Posisi anak = dunia - engsel, sehingga
    // memutar top.rotation.z menjungkalkan seluruh menara di engsel itu.
    const top = new THREE.Group();
    top.position.set(MONAS_HINGE.x, MONAS_HINGE.y, 0);
    monas.add(top);
    monasTop = top;

    const base = (mat, s, h, y) => { const m = slab(monas, mat, s, h, s, 0, y, 0, 0.5, 0.12); m.castShadow = m.receiveShadow = true; };
    base(stone, 44, 2, 1);        // undakan bawah
    base(stone, 40, 3, 3.5);      // teras
    base(marble, 30, 3, 6.5);     // pelataran atas (dasar, tetap)
    const tower = new THREE.Group();
    tower.position.set(-MONAS_HINGE.x, -MONAS_HINGE.y, 0);
    top.add(tower);
    const k = Math.SQRT1_2, ring = (y, r, c) => [y, r * k, r * k, c];
    // kaki, tiang meruncing bersudut tumpul, lalu cawan bertingkat berbibir emas
    hull(tower, marble, [ring(8, 7.4, 0.5), ring(10.6, 6.6, 0.5), ring(14, 5.6, 0.5)]);
    hull(tower, marble, [ring(14, 5.6, 0.5), ring(64, 3.4, 0.4)]);
    for (const s of [-1, 1]) for (const a of [0, 1]) {
        const g = hull(tower, stone, [[15, 0.5, 0.16, 0], [63, 0.36, 0.16, 0]], [0, 0, 0]);
        const lean = Math.atan(2.2 * k / 50);
        g.rotation.set(a ? -s * lean : 0, 0, a ? 0 : s * lean);
        g.position.set(a ? 0 : s * 4.42, 0, a ? s * 4.42 : 0);
        if (!a) g.scale.set(0.32, 1, 3.1);
    }
    lathe(tower, marble, [[3.4, 62.6], [4.2, 63.2], [6.2, 64.6], [8.6, 66.2], [9.8, 67.6], [10, 68.4]], 28);
    lathe(tower, gold, [[10, 68.3], [10.25, 68.6], [10.25, 69], [9.4, 69.05], [3.2, 69.1], [0, 69.1]], 28);
    tower.traverse(m => { if (m.isMesh) m.castShadow = m.receiveShadow = true; });
    // Lidah api emas: emissive kuat (ditangkap bloom) + cahaya hangat yang menerangi
    // pelataran + sprite glow yang berdenyut (decor.js). Ikut menara saat tumbang.
    const flame = new THREE.Mesh(
        lathe(tower, null, [[2.4, -7.5], [3.7, -4.6], [3.9, -2.4], [3.2, 0.8], [1.9, 3.6], [0.9, 5.8], [0, 7.5]], 14).geometry,
        new THREE.MeshPhongMaterial({ color: 0xffd700, emissive: 0xffa028, emissiveIntensity: 1.35, shininess: 90, specular: 0xfff2c0 })
    );
    flame.position.set(-MONAS_HINGE.x, 76.5 - MONAS_HINGE.y, 0);
    tower.remove(tower.children[tower.children.length - 1]);
    top.add(flame);
    monasFlame = flame;
    const flameLight = new THREE.PointLight(0xffc36b, 1.1, 420, 2);
    flameLight.position.set(-MONAS_HINGE.x, 80 - MONAS_HINGE.y, 0);
    top.add(flameLight);
    registerStageLight('survival', flameLight);
    monasFlameLight = flameLight;
    setFlameLight(flameLight);
    const glowTex = makeTexture(64, 64, (g) => {
        const rg = g.createRadialGradient(32, 32, 2, 32, 32, 31);
        rg.addColorStop(0, 'rgba(255,190,90,0.9)');
        rg.addColorStop(0.4, 'rgba(255,140,40,0.35)');
        rg.addColorStop(1, 'rgba(255,120,30,0)');
        g.fillStyle = rg; g.fillRect(0, 0, 64, 64);
    });
    const flameGlow = new THREE.Sprite(new THREE.SpriteMaterial({
        map: glowTex, transparent: true, blending: THREE.AdditiveBlending,
        depthWrite: false, toneMapped: false
    }));
    flameGlow.position.set(-MONAS_HINGE.x, 78 - MONAS_HINGE.y, 0);
    flameGlow.scale.set(30, 30, 1);
    top.add(flameGlow);
    monasFlameGlow = flameGlow;
    setFlameGlow(flameGlow);
    parkRoot.add(monas);
}

// ===== Runtuhnya Monas — animasi sinematik (dipanggil survival/index.js) =====
// Tiga fase: TREMBLE (menara bergetar makin keras, debu naik dari dasar, api
// meredup), TOPPLE (menara terjungkal di engsel dengan percepatan gravitasi +
// benturan besar: debu, puing, guncangan kamera, api padam), SETTLE (memantul
// kecil lalu diam, debu mengendap). updateMonasCollapse mengembalikan true saat
// SELURUH urutan selesai -> index.js memicu gameOver.
export function isMonasCollapsing() { return !!collapse; }

export function startMonasCollapse() {
    if (!monasTop || collapse) return;
    collapse = {
        t: 0, phase: 'tremble', impacted: false, dustCd: 0, debris: [],
        tremble: CFG.survival.monasCollapseTrembleSec || 1.4,
        topple: CFG.survival.monasCollapseToppleSec || 2.2,
        settle: CFG.survival.monasCollapseSettleSec || 1.6
    };
    // Ambil alih api dari decor.js supaya bisa dipadamkan tanpa ditimpa denyut.
    setFlameLight(null); setFlameGlow(null);
    debrisGeo = new THREE.BoxGeometry(3.4, 3.4, 3.4);
}

// Hamburkan puing marmer di sekitar (x,z): pecahan yang terlempar + gravitasi + spin.
function spawnDebris(x, z, n, power) {
    if (!debrisGeo) return;
    for (let i = 0; i < n; i++) {
        const m = new THREE.Mesh(debrisGeo, i % 3 === 0 ? monasStoneMat : monasMarbleMat);
        const s = 0.5 + Math.random() * 1.4;
        m.scale.setScalar(s);
        m.position.set(x + rand(-8, 8), 6 + Math.random() * 20, z + rand(-8, 8));
        m.castShadow = true;
        const ang = Math.random() * Math.PI * 2, sp = (10 + Math.random() * 26) * power;
        collapse.debris.push({
            mesh: m,
            vx: Math.cos(ang) * sp, vz: Math.sin(ang) * sp, vy: 10 + Math.random() * 26 * power,
            rx: rand(-6, 6), ry: rand(-6, 6), rz: rand(-6, 6), rest: 0.7 + Math.random() * s * 0.7
        });
        parkRoot.add(m);
    }
}

function updateDebris(dt) {
    for (const d of collapse.debris) {
        if (d.done) continue;
        d.vy -= 62 * dt;
        d.mesh.position.x += d.vx * dt;
        d.mesh.position.y += d.vy * dt;
        d.mesh.position.z += d.vz * dt;
        d.mesh.rotation.x += d.rx * dt;
        d.mesh.rotation.y += d.ry * dt;
        d.mesh.rotation.z += d.rz * dt;
        if (d.mesh.position.y <= d.rest) {   // mendarat: mantul kecil lalu diam
            d.mesh.position.y = d.rest;
            if (d.vy < -6) { d.vy *= -0.32; d.vx *= 0.5; d.vz *= 0.5; d.rx *= 0.4; d.ry *= 0.4; d.rz *= 0.4; }
            else { d.vy = 0; d.vx *= 0.7; d.vz *= 0.7; d.done = true; }
        }
    }
}

export function updateMonasCollapse(dt) {
    if (!collapse) return false;
    const c = collapse;
    c.t += dt;
    updateDebris(dt);

    if (c.phase === 'tremble') {
        // Getaran makin keras (0->1); menara bergetar di engsel, debu naik, api meredup.
        const k = Math.min(1, c.t / c.tremble);
        const amp = 0.006 + k * k * 0.05;
        monasTop.rotation.z = (Math.random() - 0.5) * amp + Math.sin(c.t * 47) * amp * 0.5;
        monasTop.rotation.x = (Math.random() - 0.5) * amp * 0.6;
        monasTop.position.y = MONAS_HINGE.y + Math.sin(c.t * 60) * k * 0.4;
        addCamShake(0.5 + k * 3.5);
        if (monasFlameLight) monasFlameLight.intensity = 1.1 * (1 - k * 0.6) * (0.6 + Math.random() * 0.4);
        c.dustCd -= dt;
        if (c.dustCd <= 0) {
            c.dustCd = 0.12;
            const a = Math.random() * Math.PI * 2, r = 16 + Math.random() * 10;
            spawnGroundPuff(Math.cos(a) * r, Math.sin(a) * r, 0x6b6155, 14 + Math.random() * 10, 3 + Math.random() * 8);
        }
        if (c.t >= c.tremble) { c.phase = 'topple'; c.t = 0; monasTop.position.y = MONAS_HINGE.y; }

    } else if (c.phase === 'topple') {
        // Percepatan gravitasi: sudut ~ u^2 sampai ~PI/2 (rebah), sedikit lewat.
        const u = Math.min(1, c.t / c.topple);
        const target = Math.PI / 2 + 0.14;               // sedikit menancap ke tanah
        monasTop.rotation.z = -target * (u * u);
        monasTop.rotation.x = Math.sin(u * Math.PI) * 0.05;   // sedikit oleng saat jatuh
        addCamShake(1.2 + u * 1.5);
        // Debu terseret di sepanjang badan menara yang menyapu turun
        c.dustCd -= dt;
        if (c.dustCd <= 0 && u < 0.95) {
            c.dustCd = 0.05;
            const reach = MONAS_HINGE.x + 20 + u * 55;     // ujung menara menyapu keluar
            spawnGroundPuff(reach + rand(-10, 10), rand(-12, 12), 0x6b6155, 16 + Math.random() * 12, 2 + Math.random() * 6);
        }
        // BENTURAN (dekat rebah): ledakan debu + puing + guncangan besar, api padam
        if (!c.impacted && u >= 0.9) {
            c.impacted = true;
            const tipX = MONAS_HINGE.x + 46;               // kira-kira posisi ujung obelisk saat mendarat
            addCamShake(11);
            for (let i = 0; i < 7; i++) {
                const fx = MONAS_HINGE.x + 8 + i * 8;
                spawnGroundPuff(fx + rand(-6, 6), rand(-16, 16), 0x7a7064, 34 + Math.random() * 22, 3 + Math.random() * 8);
            }
            spawnGroundPuff(tipX, 0, 0x8a8175, 90, 4);      // gumpalan debu besar di ujung
            spawnDebris(tipX - 6, 0, 16, 1.3);
            spawnDebris(MONAS_HINGE.x + 20, 0, 10, 0.9);
            if (monasFlame) monasFlame.visible = false;
            if (monasFlameGlow) monasFlameGlow.visible = false;
            if (monasFlameLight) monasFlameLight.intensity = 0;
        }
        if (c.t >= c.topple) {
            monasTop.rotation.z = -target;
            c.phase = 'settle'; c.t = 0;
        }

    } else {   // settle: pantulan kecil menara yang rebah + debu mengendap
        const u = Math.min(1, c.t / c.settle);
        const target = Math.PI / 2 + 0.14;
        monasTop.rotation.z = -target + Math.sin(u * Math.PI * 3) * (1 - u) * 0.05;
        if (u < 0.4) addCamShake(2.2 * (1 - u / 0.4));
        c.dustCd -= dt;
        if (c.dustCd <= 0 && u < 0.6) {
            c.dustCd = 0.14;
            spawnGroundPuff(MONAS_HINGE.x + 10 + Math.random() * 50, rand(-14, 14), 0x6b6155, 20 + Math.random() * 14, 2 + Math.random() * 10);
        }
        if (c.t >= c.settle) return true;   // seluruh urutan selesai
    }
    return false;
}

// Kembalikan Monas ke posisi tegak (world persist antar-run; dipanggil di enter()).
export function resetMonasCollapse() {
    if (collapse) {
        collapse.debris.forEach(d => parkRoot.remove(d.mesh));
        collapse = null;
    }
    if (debrisGeo) { debrisGeo.dispose(); debrisGeo = null; }
    if (monasTop) { monasTop.rotation.set(0, 0, 0); monasTop.position.set(MONAS_HINGE.x, MONAS_HINGE.y, 0); }
    if (monasFlame) monasFlame.visible = true;
    if (monasFlameGlow) { monasFlameGlow.visible = true; setFlameGlow(monasFlameGlow); }
    if (monasFlameLight) { monasFlameLight.intensity = 1.1; setFlameLight(monasFlameLight); }
}

const lam = (color, tex, surf) => skin(new THREE.MeshLambertMaterial({ color }), tex, surf);

// petak datar tipis (marka, garis nat) dalam satu geometri: [x, z, panjang, lebar, yaw]
function flats(list, mat, y) {
    const p = [], n = [], uv = [];
    for (const [x, z, w, d, a] of list) {
        const c = Math.cos(a) / 2, s = Math.sin(a) / 2;
        const v = [[-1, -1], [-1, 1], [1, 1], [1, -1]].map(([i, j]) => [x + i * w * c + j * d * s, z - i * w * s + j * d * c, i * w / 2, j * d / 2]);
        for (const k of [0, 1, 2, 0, 2, 3]) { p.push(v[k][0], y, v[k][1]); n.push(0, 1, 0); uv.push(v[k][2] / w + 0.5, v[k][3] / d + 0.5); }
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(n, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    const m = new THREE.Mesh(g, mat);
    m.receiveShadow = true;
    parkRoot.add(m);
}
const dashes = (out, x, z, len, a) => {
    for (let t = -len / 2 + 16; t < len / 2 - 8; t += 32) out.push([x + Math.cos(a) * t, z - Math.sin(a) * t, 17, 1.5, a]);
};
const ground = (geo, mat, x, y, z, yaw = 0) => {
    const m = new THREE.Mesh(geo, mat);
    m.rotation.set(-Math.PI / 2, 0, yaw);
    m.position.set(x, y, z);
    m.receiveShadow = true;
    parkRoot.add(m);
};

function createGround() {
    ground(new THREE.PlaneGeometry(5000, 5000), lam(0x211f1a, 'asphalt', [0.2, 0, 0, 0.8]), 0, -0.5, 0);
    ground(new THREE.PlaneGeometry(PARK.hx * 2, PARK.hz * 2), lam(0x37662a, 'grass'), 0, 0, 0);

    // Jalan Medan Merdeka: aspal + marka putus-putus + trotoar luar
    const road = lam(0x2f2f34, 'asphalt', [0.34, 0, 0, 0.8]), curb = lam(0x6a675f, 'concrete', [0.3, 0, 0.3, 0.7]);
    const ox = PARK.hx + ROAD_W / 2, oz = PARK.hz + ROAD_W / 2;
    const lenX = PARK.hx * 2 + ROAD_W * 2, lenZ = PARK.hz * 2 + ROAD_W * 2, marks = [];
    for (const s of [-1, 1]) {
        ground(new THREE.PlaneGeometry(lenX, ROAD_W), road, 0, 0.02, s * oz);
        ground(new THREE.PlaneGeometry(ROAD_W, lenZ), road, s * ox, 0.02, 0);
        dashes(marks, 0, s * oz, PARK.hx * 2, 0); dashes(marks, s * ox, 0, PARK.hz * 2, Math.PI / 2);
    }
    flats(marks, lam(0xb9b29e, 'paint', [0.3, 0, 0, 0.9]), 0.1);
    const co = ROAD_W + 1.5;
    for (const s of [-1, 1]) {
        slab(parkRoot, curb, lenX + 6, 1.4, 3, 0, 0.7, s * (PARK.hz + co), 0.3, 0.1).receiveShadow = true;
        slab(parkRoot, curb, 3, 1.4, lenZ + 6, s * (PARK.hx + co), 0.7, 0, 0.3, 0.1).receiveShadow = true;
    }
}

function createParkRoads() {
    // Pelataran tengah: pola radial (cincin konsentris + jari-jari) khas pelataran Monas
    ground(new THREE.CircleGeometry(95, 64), lam(0x9c8c5e, 'paver', [0.36, 0, 0, 0.7]), 0, 0.05, 0);
    const lines = [], seg = 48;
    for (let r = 10.4; r < 94; r += 10.4) {
        const step = Math.PI * 2 / seg, wd = Math.round(r / 10.4) % 3 === 0 ? 1.3 : 0.6;
        for (let i = 0; i < seg; i++) { const a = i * step; lines.push([Math.cos(a) * r, Math.sin(a) * r, 2 * (r + wd / 2) * Math.tan(step / 2), wd, -a - Math.PI / 2]); }
    }
    for (let i = 0; i < 36; i++) { const a = i / 36 * Math.PI * 2; lines.push([Math.cos(a) * 58, Math.sin(a) * 58, 72, 0.5, -a]); }
    flats(lines, lam(0x5d5236, 'concrete', [0.24, 0, 0, 0.6]), 0.1);
    const rim = [];
    for (let i = 0; i < 64; i++) { const a = (i + 0.5) / 64 * Math.PI * 2; rim.push([Math.cos(a) * 94, Math.sin(a) * 94, 9.4, 2.6, -a - Math.PI / 2]); }
    flats(rim, lam(0xb4aa92, 'concrete', [0.34, 0, 0, 0.6]), 0.12);

    // Jalan Silang Monas: dua pita diagonal menyilang membentuk X + marka tengah
    const diagLen = 2 * Math.hypot(PARK.hx, PARK.hz), ang = Math.atan2(PARK.hz, PARK.hx);
    const road = lam(0x3c3c42, 'asphalt', [0.32, 0, 0, 0.8]), marks = [], edge = [];
    [ang, -ang].forEach((a, i) => {
        ground(new THREE.PlaneGeometry(diagLen, 40), road, 0, 0.03 + i * 0.004, 0, a);
        const c = Math.cos(a), s = Math.sin(a), half = (diagLen / 2 - 92) / 2, mid = 92 + half;
        for (const e of [-1, 1]) {
            dashes(marks, c * mid * e, -s * mid * e, half * 2, a);
            for (const k of [-19.4, 19.4]) edge.push([c * mid * e + s * k, -s * mid * e + c * k, half * 2, 1.6, a]);
        }
    });
    flats(marks, lam(0xb9b29e, 'paint', [0.3, 0, 0, 0.9]), 0.1);
    flats(edge, lam(0x8b877c, 'concrete', [0.3, 0, 0, 0.7]), 0.08);
}

function createFence() {
    // Pagar BETON keliling: dinding panel + pilar + coping. Tetap batas keras
    // player (clamp di playerCollide) & tetap dilompati robot saat masuk.
    const grp = new THREE.Group();
    const hx = PARK.hx, hz = PARK.hz, H = FENCE_H;
    const WH = H * 0.78;   // tinggi dinding panel (pilar sedikit lebih tinggi)

    const wallMat = lam(0x96928a, 'concrete', [0.3, 0, 0.4, 0.9]), capMat = lam(0xa5a198, 'concrete', [0.34, 0, 0.5, 0.7]);

    // Dinding panel per sisi + coping (ambang atas)
    const mkWall = (w, d, x, z, mat) => {
        const m = new THREE.Mesh(new THREE.BoxGeometry(w, WH, d), mat);
        m.position.set(x, WH / 2, z);
        m.castShadow = true; m.receiveShadow = true;
        grp.add(m);
        const cop = new THREE.Mesh(new THREE.BoxGeometry(w + 1.2, 0.9, d + 1.2), capMat);
        cop.position.set(x, WH + 0.45, z);
        cop.castShadow = true;
        grp.add(cop);
    };
    mkWall(hx * 2, 2.4, 0, -hz, wallMat);
    mkWall(hx * 2, 2.4, 0, hz, wallMat);
    mkWall(2.4, hz * 2, hx, 0, wallMat);
    // Pagar BARAT terbelah oleh gerbang taman: dua ruas, satu bukaan. Ini satu-
    // satunya jalan masuk arena boss Campaign Stage 12, dan di Survival ia
    // terbaca sebagai pintu masuk taman — batas keras Survival tetap clamp
    // PARK.hx/hz di `playerCollide`, bukan pagarnya, jadi bukaan ini tidak bisa
    // membocorkan pemain ke luar taman.
    const gh = PARK_GATE.halfSpan;
    for (const sign of [-1, 1]) {
        const outer = sign * hz, inner = sign * gh;
        mkWall(2.4, Math.abs(outer - inner), -hx, (outer + inner) / 2, wallMat);
    }
    // Pilar gerbang: lebih tinggi dari pagar, menandai bukaannya dari jauh.
    for (const sign of [-1, 1]) {
        const post = new THREE.Mesh(new THREE.BoxGeometry(7, H + 7, 7), capMat);
        post.position.set(-hx, (H + 7) / 2, sign * (gh + 4));
        post.castShadow = true; post.receiveShadow = true; grp.add(post);
    }

    // Pilar beton tiap ~38 unit + topi pilar — dua InstancedMesh (2 draw call)
    const step = 38;
    const posts = [];
    for (let x = -hx; x <= hx; x += step) { posts.push([x, -hz]); posts.push([x, hz]); }
    for (let z = -hz; z <= hz; z += step) {
        // Mulut gerbang tetap kosong: sebuah pilar di tengah bukaan akan
        // menutup separuh jalan masuknya.
        if (Math.abs(z) > gh + 8) posts.push([-hx, z]);
        posts.push([hx, z]);
    }
    const pillarMesh = new THREE.InstancedMesh(new THREE.BoxGeometry(4, H, 4), capMat, posts.length);
    const capMesh = new THREE.InstancedMesh(new THREE.BoxGeometry(5.2, 1.1, 5.2), capMat, posts.length);
    const _m = new THREE.Matrix4();
    posts.forEach(([x, z], i) => {
        _m.setPosition(x, H / 2, z);
        pillarMesh.setMatrixAt(i, _m);
        _m.setPosition(x, H + 0.55, z);
        capMesh.setMatrixAt(i, _m);
    });
    pillarMesh.castShadow = capMesh.castShadow = true;
    pillarMesh.frustumCulled = capMesh.frustumCulled = false;   // bounds instance tak dihitung r128
    grp.add(pillarMesh); grp.add(capMesh);
    markScatter(pillarMesh); markScatter(capMesh);
    parkRoot.add(grp);
}

function createParkProps() {
    // Air mancur & kolam kosmetik; bak air mancur + pohon PEJAL (lihat kolisi scene).
    const stoneRim = lam(0x8d877a, 'concrete', [0.4, 0, 0.4, 0.7]);
    const water = skin(new THREE.MeshLambertMaterial({ color: 0x2b6078, transparent: true, opacity: 0.92 }), 'water', [0.9, 0, 0, 0.1]);
    // Air Mancur Menari (barat): bak batu + air + semburan berdenyut (decor.js).
    // Bak = penghalang pejal (resolveObstacles) dan puncaknya bisa dinaiki (groundHeightAt).
    const fountainX = FOUNTAIN.x;
    const basin = lathe(parkRoot, stoneRim, [[48.4, 0], [48.4, 0.8], [47.2, 1.2], [46.8, 2.6], [47.6, 2.8], [47.6, 3.3], [43.6, 3.3], [43.4, 2.2]], 40);
    basin.position.set(fountainX, 0, 0);
    basin.castShadow = true; basin.receiveShadow = true;
    const fountain = new THREE.Mesh(new THREE.CylinderGeometry(43.6, 43.6, 2.6, 40), water);
    fountain.position.set(fountainX, 1.9, 0);
    parkRoot.add(fountain);
    for (let i = 0; i < 3; i++) {
        const jet = new THREE.Mesh(
            new THREE.ConeGeometry(3 - i * 0.7, 20 - i * 4, 10),
            new THREE.MeshLambertMaterial({ color: 0x9fd2ee, transparent: true, opacity: 0.5 - i * 0.1, depthWrite: false })
        );
        jet.position.set(fountainX + (i - 1) * 14, 11 - i * 2, (i - 1) * 8);
        parkRoot.add(jet);
        waterJets.push(jet);
    }

    // Kolam Pantul (utara) + bibir kolam
    const rim = slab(parkRoot, stoneRim, 156, 2.4, 66, 0, 0, 0, 0.6, 0.14);
    rim.position.set(0, 1.0, -PARK.hz * 0.55);
    rim.receiveShadow = true;
    const pool = new THREE.Mesh(new THREE.BoxGeometry(150, 1.5, 60), water);
    pool.position.set(0, 1.4, -PARK.hz * 0.55);
    parkRoot.add(pool);

    // Pohon-pohon: InstancedMesh batang lancip + 3 gerombol tajuk daun (utils/foliage.js)
    // (organik-stilistik) dgn variasi warna, ukuran, dan kemiringan -> tetap 2 draw call.
    const N_TREE = 40;
    const leafGeo = crownGeometry(12.5, 21, 1, 2);
    const trunkMesh = new THREE.InstancedMesh(
        new THREE.CylinderGeometry(1.6, 2.6, 16, 7),
        lam(0xffffff, 'bark'), N_TREE);
    const leafMesh = new THREE.InstancedMesh(
        leafGeo, lam(0xffffff, 'leaf'), N_TREE * 3);
    const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _qt = new THREE.Quaternion(),
        _p = new THREE.Vector3(), _s = new THREE.Vector3(), _c = new THREE.Color();
    const up = new THREE.Vector3(0, 1, 0);
    const tiltAxis = new THREE.Vector3(1, 0, 0);
    // Titik valid = RUMPUT saja: tolak pelataran tengah, Jalan Silang (diagonal),
    // bak air mancur, dan kolam pantul.
    const diagA = Math.atan2(PARK.hz, PARK.hx);
    // Koridor polyline cutscene Survival. Dua ruas akhirnya membelok dari Jalan
    // Silang menuju plaza; hanya mengosongkan pita diagonal membuat batang acak
    // sesekali muncul tepat di belokan. Salin koordinat panggung (kontrak visual,
    // bukan tuning gameplay) agar world tidak mengimpor cutscene secara circular.
    const introPath = [[520, 285], [300, 164], [150, 82], [70, 104], [0, 120]];
    const introPathDist = (x, z) => {
        let best = Infinity;
        for (let i = 1; i < introPath.length; i++) {
            const a = introPath[i - 1], b = introPath[i];
            const vx = b[0] - a[0], vz = b[1] - a[1];
            const t = clamp(((x - a[0]) * vx + (z - a[1]) * vz) / (vx * vx + vz * vz || 1), 0, 1);
            best = Math.min(best, Math.hypot(x - (a[0] + vx * t), z - (a[1] + vz * t)));
        }
        return best;
    };
    const isOnGrass = (x, z) => {
        if (Math.abs(x) < 120 && Math.abs(z) < 120) return false;                       // pelataran + Monas
        if (Math.abs(x * Math.sin(diagA) - z * Math.cos(diagA)) < 30) return false;     // diagonal 1 (lebar 40/2 + margin)
        if (Math.abs(x * Math.sin(diagA) + z * Math.cos(diagA)) < 30) return false;     // diagonal 2
        if (Math.hypot(x - FOUNTAIN.x, z - FOUNTAIN.z) < FOUNTAIN.r + 12) return false; // air mancur
        if (Math.abs(x) < 88 && Math.abs(z + PARK.hz * 0.55) < 43) return false;        // kolam pantul
        if (introPathDist(x, z) < CFG.player.radius + 6) return false;                  // koridor intro utuh
        for (const k of PARK_RESERVED)                                                  // petak instalasi Stage 12
            if (Math.hypot(x - k.x, z - k.z) < k.r) return false;
        return true;
    };
    let ti = 0, li = 0;
    for (let i = 0; i < N_TREE; i++) {
        // rejection sampling: coba beberapa kali sampai dapat titik rumput
        let x = 0, z = 0, ok = false;
        for (let attempt = 0; attempt < 24 && !ok; attempt++) {
            x = rand(-PARK.hx + 30, PARK.hx - 30);
            z = rand(-PARK.hz + 30, PARK.hz - 30);
            ok = isOnGrass(x, z);
        }
        if (!ok) continue;
        const sc = rand(0.8, 1.3);
        treeColliders.push({ x, z, r: 3.4 * sc });   // batang pejal (player & robot)
        _q.setFromAxisAngle(up, Math.random() * Math.PI);
        _qt.setFromAxisAngle(tiltAxis, rand(-0.07, 0.07));      // sedikit doyong
        _q.multiply(_qt);

        _m.compose(_p.set(x, 8 * sc, z), _q, _s.set(sc, sc, sc));
        trunkMesh.setMatrixAt(ti, _m);
        trunkMesh.setColorAt(ti, _c.setHex(0x4a3322).offsetHSL(0, 0, rand(-0.03, 0.03)));
        ti++;

        // 3 gerombol tajuk: besar bawah, samping, kecil atas
        const blobs = [
            [x, 22 * sc, z, sc],
            [x + rand(-7, 7), 20 * sc, z + rand(-7, 7), sc * 0.66],
            [x + rand(-4, 4), 30 * sc, z + rand(-4, 4), sc * 0.52],
        ];
        for (const [bx, by, bz, bs] of blobs) {
            _m.compose(_p.set(bx, by, bz), _q, _s.set(bs, bs * rand(0.85, 1.1), bs));
            leafMesh.setMatrixAt(li, _m);
            leafMesh.setColorAt(li, _c.setHex(0x2a5c20).offsetHSL(rand(-0.02, 0.02), rand(-0.06, 0.06), rand(-0.05, 0.03)));
            li++;
        }
    }
    trunkMesh.count = ti; leafMesh.count = li;   // sebagian slot batal (area tengah)
    if (trunkMesh.instanceColor) trunkMesh.instanceColor.needsUpdate = true;
    if (leafMesh.instanceColor) leafMesh.instanceColor.needsUpdate = true;
    trunkMesh.castShadow = leafMesh.castShadow = true;
    trunkMesh.frustumCulled = leafMesh.frustumCulled = false;   // bounds instance tak dihitung r128
    parkRoot.add(trunkMesh); parkRoot.add(leafMesh);
    markScatter(trunkMesh); markScatter(leafMesh);
}

function createCity() {
    // Siluet kota Jakarta yang runtuh: cincin gedung jauh di luar taman & jalan
    // (backdrop). InstancedMesh: ~280 gedung + puing = 3 draw call. Resep fasad
    // bersama ada di world/facades.js (dipakai juga campaign stage 2).
    const facadeTex = makeFacadeTex();
    const litTex = makeLitTex();

    const RINGS = [
        { r0: 820, r1: 1050, hMin: 40, hMax: 160, count: 90 },
        { r0: 1050, r1: 1380, hMin: 80, hMax: 320, count: 110 }, // skyline menara tinggi
        { r0: 1380, r1: 1750, hMin: 60, hMax: 380, count: 70 },  // siluet terjauh dalam kabut
    ];

    // Kumpulkan data dulu supaya jumlah tiap instance pasti
    const normal = [], burn = [], rubble = [];
    for (const ring of RINGS) {
        for (let i = 0; i < ring.count; i++) {
            const angle = Math.random() * Math.PI * 2;
            const rad = ring.r0 + Math.random() * (ring.r1 - ring.r0);
            const x = Math.cos(angle) * rad;
            const z = Math.sin(angle) * rad;
            const w = 18 + Math.random() * 36;
            const d = 18 + Math.random() * 36;
            // Koridor barat tetap KOSONG: boulevard pendekatan Campaign Stage 12
            // berjalan di sana, dan sebuah gedung di tengah jalan adalah persis
            // cacat yang sudah pernah dilaporkan. Di Survival ini hanya membuka
            // pandangan ke arah jalan yang menjauh dari taman.
            if (x < PARK_WEST_CORRIDOR.maxX
                && Math.abs(z) < PARK_WEST_CORRIDOR.halfZ + Math.max(w, d)) continue;
            const h = ring.hMin + Math.random() * (ring.hMax - ring.hMin);
            const b = {
                x, z, w, d, h,
                ry: Math.random() * 0.4,
                rz: Math.random() < 0.25 ? (Math.random() - 0.5) * 0.18 : 0,   // sebagian miring/runtuh
                color: CITY_PALETTE[(Math.random() * CITY_PALETTE.length) | 0]
            };
            (Math.random() < 0.06 ? burn : normal).push(b);
            // Puing tumpukan di kaki gedung
            if (Math.random() < 0.4) {
                const rw = w * (0.5 + Math.random() * 0.6);
                rubble.push({
                    x: x + (Math.random() - 0.5) * w, z: z + (Math.random() - 0.5) * d,
                    w: rw, d: rw, h: 4 + Math.random() * 8,
                    ry: Math.random(), rz: 0,
                    color: CITY_PALETTE[(Math.random() * CITY_PALETTE.length) | 0]
                });
            }
        }
    }

    const near = (b) => Math.hypot(b.x, b.z) < 1160;
    fillBuildingInstances(scene, towerBoxes(normal, near), makeCityMat(facadeTex, litTex));
    fillBuildingInstances(scene, towerBoxes(burn, near), makeBurningCityMat(facadeTex));   // berkedip via decor.js
    fillBuildingInstances(scene, rubble, lam(0xffffff, 'concrete'));
    addFireSprites(scene, burn);
}

// ----- Kolisi & lantai khas taman ----- //

// Dorong keluar dari penghalang silinder pejal: pohon selalu; bak air mancur
// hanya bila kaki masih di bawah bibirnya (di atas -> bebas berjalan/mendarat).
// Murni horizontal; dipakai player (radius 5) dan robot (radius 3.5).
// Return true bila DINDING BAK yang menghalangi (pemicu vault robot).
// Setengah lebar dasar Monas (undakan bawah 44×44 -> half 22) = kolisi pejal.
export const MONAS_HALF = 22;

// Monas = AABB pejal. Dorong entitas keluar PER-SUMBU (bukan revert total)
// supaya player MENYUSUR sisi Monas, tidak menempel/macet — sama seperti
// perbaikan dinding campaign (slideWalk). oldX/oldZ = posisi awal frame:
// sumbu yang tadinya di luar box dibiarkan bergerak (menyusur), sumbu penembus
// dikembalikan. Sudut / sudah-di-dalam = berhenti penuh (jaring pengaman).
export function resolveMonas(pos, oldX, oldZ, radius) {
    const h = MONAS_HALF + radius;
    if (Math.abs(pos.x) >= h || Math.abs(pos.z) >= h) return;   // di luar box
    if (Math.abs(oldZ) >= h) pos.z = oldZ;        // sebelumnya di luar via Z -> susur X, blok Z
    else if (Math.abs(oldX) >= h) pos.x = oldX;   // sebelumnya di luar via X -> susur Z, blok X
    else { pos.x = oldX; pos.z = oldZ; }          // sudut / sudah di dalam -> berhenti
}

export function resolveObstacles(pos, radius, feetY) {
    resolveCylinders(pos, radius, treeColliders);
    let fountainBlocked = false;
    if (feetY < FOUNTAIN.topY - 0.4) {
        const dx = pos.x - FOUNTAIN.x, dz = pos.z - FOUNTAIN.z;
        const minD = FOUNTAIN.r + radius;
        const d2 = dx * dx + dz * dz;
        if (d2 < minD * minD && d2 > 1e-6) {
            const d = Math.sqrt(d2);
            pos.x = FOUNTAIN.x + dx / d * minD;
            pos.z = FOUNTAIN.z + dz / d * minD;
            fountainBlocked = true;
        }
    }
    return fountainBlocked;
}

// Nav-grid pathfinder robot: taman di dalam pagar; Monas & pohon = penghalang.
// fountainWalkable=true (survival): bak air mancur SENGAJA walkable — jalur
// lurus yang melintasinya membentur dinding bak lalu memicu perilaku vault.
// fountainWalkable=false (campaign stage 3): campaignRobotAI TIDAK punya
// vault, jadi bak harus jadi penghalang agar robot memutarinya (bukan macet).
// Panggil SETELAH buildSurvivalWorld (treeColliders sudah terisi).
export function buildSurvivalNav(fountainWalkable = true) {
    const cell = 14, m = 6;   // margin tepi pagar
    return makeNavGrid(-PARK.hx, -PARK.hz, cell,
        Math.ceil(PARK.hx * 2 / cell), Math.ceil(PARK.hz * 2 / cell),
        (x, z) => {
            if (Math.abs(x) > PARK.hx - m || Math.abs(z) > PARK.hz - m) return false;
            if (Math.abs(x) < 28 && Math.abs(z) < 28) return false;   // Monas (AABB 24 + badan robot)
            if (!fountainWalkable
                && Math.hypot(x - FOUNTAIN.x, z - FOUNTAIN.z) < FOUNTAIN.r + 4) return false;
            for (const t of treeColliders)
                if (Math.hypot(x - t.x, z - t.z) < t.r + 4) return false;
            return true;
        });
}

// --- Dunia taman DIBAGI dua scene: survivalScene & campaign stage3Scene ---
// (satu kali bangun; tiap scene mengambil nav-grid versinya sendiri).
let parkBuilt = false;
let navVault = null;    // bak walkable (survival — vault hidup)
let navSolid = null;    // bak pejal (stage 3 — tanpa vault)
export function ensureParkWorld() {
    if (!parkBuilt) { buildSurvivalWorld(); parkBuilt = true; }
    return parkRoot;
}
export function getSurvivalNav() {
    if (!navVault) navVault = buildSurvivalNav(true);
    return navVault;
}
export function getParkNavSolidFountain() {
    if (!navSolid) navSolid = buildSurvivalNav(false);
    return navSolid;
}

// Apakah ruas garis (x1,z1)->(x2,z2) melintasi lingkaran bak air mancur?
// Dipakai robot: vault hanya bila jalur ke player memang lewat bak.
export function segmentHitsFountain(x1, z1, x2, z2) {
    const dx = x2 - x1, dz = z2 - z1;
    const len2 = dx * dx + dz * dz || 1;
    const t = clamp(((FOUNTAIN.x - x1) * dx + (FOUNTAIN.z - z1) * dz) / len2, 0, 1);
    const px = x1 + dx * t - FOUNTAIN.x, pz = z1 + dz * t - FOUNTAIN.z;
    return px * px + pz * pz < FOUNTAIN.r * FOUNTAIN.r;
}

// Ketinggian "lantai" di (x,z): puncak bak air mancur bisa dipijak bila
// player datang dari atas; selain itu tanah datar y=0.
export function groundHeightAt(x, z, feetY) {
    if (feetY >= FOUNTAIN.topY - 0.6 &&
        Math.hypot(x - FOUNTAIN.x, z - FOUNTAIN.z) < FOUNTAIN.r + 2) return FOUNTAIN.topY;
    return 0;
}
