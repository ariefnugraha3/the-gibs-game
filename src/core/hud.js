// HUD: teks skor/amunisi/granat, health bar, status wave/stage, dan radar.
// Konten yang bergantung mode (teks status, landmark radar) disuplai scene
// aktif lewat hook hudStatus() dan radarLandmarks(plot).

import { CFG } from './config.js';
import { player, score, robots, drops, _dir, maxAmmoFor, upgradeTier } from './state.js';
import { camera, SCREEN_UP } from './renderer.js';
import { activeScene } from './sceneManager.js';
import {
    scoreText, ammoWeapon, ammoCount, ammoMags, ammoHint, ammoBox,
    healthFill, healthNum, armorRow, armorFill, armorNum,
    waveText, radar, radarCtx, invSlots, statsHud, scoreBox, inventoryHud,
    barsHud, hudDeck, ammoFill, healthRow, healthLabel, staminaRow, aircraftBombBox,
    aircraftBombCount, aircraftBombHint
} from './dom.js';
import { currentWeapon, WEAPON_DEF, medkitMode } from '../entities/weapons.js';
import { AMMO_KINDS } from '../entities/ammoPickups.js';

let appliedHudProfile = '';

// teks hanya ditulis saat berubah supaya pelat di bawahnya tidak dilukis ulang
const put = (el, v) => { v = String(v); if (el._v !== v) { el._v = v; el.innerText = v; } };

function syncHudProfile() {
    const profile = activeScene?.hudProfile === 'aircraft' ? 'aircraft' : 'operator';
    if (profile === appliedHudProfile) return profile;
    appliedHudProfile = profile;
    const aircraft = profile === 'aircraft';
    // Saat airframe aktif, HUD manusia tidak relevan. MONEY tetap milik
    // campaign dan sengaja tidak disembunyikan.
    inventoryHud.style.display = aircraft ? 'none' : '';
    ammoBox.style.display = aircraft ? 'none' : '';
    aircraftBombBox.style.display = aircraft ? 'grid' : 'none';
    aircraftBombBox.setAttribute('aria-hidden', aircraft ? 'false' : 'true');
    staminaRow.style.display = aircraft ? 'none' : '';
    if (hudDeck) hudDeck.className = aircraft ? 'aircraft' : '';
    barsHud.className = aircraft ? 'aircraftHud' : '';
    statsHud.className = aircraft ? 'aircraftHud' : '';
    healthRow.className = aircraft ? 'barRow aircraftHealth' : 'barRow';
    healthLabel.innerText = aircraft ? 'AIRFRAME INTEGRITY' : 'HEALTH';
    healthNum.style.display = aircraft ? 'none' : '';
    return profile;
}

export function updateUI() {
    const hudProfile = syncHudProfile();
    const aircraftHud = hudProfile === 'aircraft';
    const w = player[currentWeapon];
    const wName = WEAPON_DEF[currentWeapon].name;
    put(scoreText, score);   // label "MONEY" statis di HTML (2026-07-22; `score` = uang/mata uang shop)
    // Modul amunisi (tanpa magazen 2026-07-11): nama senjata/item + hitungan
    // peluru besar + "/ maxAmmo" + baris petunjuk. Memegang granat/medkit ->
    // hitungan item itu. (Reload dihapus bersama sistem magazen.)
    let itemName, count, mags = '', hint = '';
    if (medkitMode) {
        itemName = 'Medkit'; count = player.medkits; hint = 'Hold LEFT CLICK to use';
    } else {
        // Nama senjata + tier upgrade shop. Level 0 = senjata dasar; Alpha..Delta
        // dikutip dari gameplay.json agar HUD sama dengan kartu shop.
        const wl = player.weaponLvl && player.weaponLvl[currentWeapon] != null
            ? player.weaponLvl[currentWeapon] : 0;
        const tier = upgradeTier(wl);
        itemName = wName + (tier ? ' ' + tier.name : '');
        count = w.ammo; mags = `/ ${maxAmmoFor(currentWeapon)}`;
    }
    put(ammoWeapon, itemName);
    put(ammoCount, count);
    put(ammoMags, mags);
    put(ammoHint, hint);
    if (ammoFill) ammoFill.style.width = (medkitMode ? 100 : Math.max(0, Math.min(1, count / maxAmmoFor(currentWeapon))) * 100) + '%';
    if (aircraftHud) {
        const ordnance = activeScene?.aircraftOrdnanceStatus?.() || {};
        aircraftBombCount.innerText = `×${Math.max(0, ordnance.bombs || 0)}`;
        aircraftBombHint.innerText = ordnance.hint || 'SPACE / RMB';
    }
    // Health bar (maks = player.maxHp EFEKTIF — bisa naik via item Vitality):
    // warna merah tetap (CSS) — JS menulis LEBAR + angka + kelas 'low' (<= 25%).
    const mhp = player.maxHp || CFG.player.maxHp;
    healthFill.style.width = Math.max(0, player.hp / mhp * 100) + '%';
    healthNum.innerText = aircraftHud ? '' : Math.max(0, Math.ceil(player.hp));
    healthFill.classList.toggle('low', player.hp <= mhp * 0.25);
    // Bar ARMOR (2026-07-13): tampil hanya saat memakai armor; lebar =
    // durability sisa / durability penuh tier (baja kebiruan, CSS).
    const wearing = (player.armorLvl || 0) > 0 && player.armorMax > 0;
    armorRow.style.display = wearing && !aircraftHud ? '' : 'none';
    if (wearing) {
        armorFill.style.width = Math.max(0, player.armor / player.armorMax * 100) + '%';
        armorNum.innerText = Math.max(0, Math.ceil(player.armor));
    }
    // Radar minimap disembunyikan sampai dimiliki (Survival: dibeli di shop).
    radar.style.display = player.hasRadar ? '' : 'none';
    updateInventory();
    // Survival: nomor wave. Campaign: sisa robot di stage aktif.
    if (activeScene && activeScene.hudStatus) put(waveText, activeScene.hudStatus());
}

export function hudProfileDebug() {
    return {
        profile: appliedHudProfile,
        moneyVisible: scoreBox.style.display !== 'none',
        bombVisible: aircraftBombBox.style.display !== 'none',
        bombCount: aircraftBombCount.innerText,
        bombHint: aircraftBombHint.innerText,
        inventoryVisible: inventoryHud.style.display !== 'none',
        ammoVisible: ammoBox.style.display !== 'none',
        staminaVisible: staminaRow.style.display !== 'none',
        armorVisible: armorRow.style.display !== 'none',
        healthLabel: healthLabel.innerText,
        healthNumber: healthNum.innerText,
        healthClass: healthRow.className,
        barsClass: barsHud.className,
        statsClass: statsHud.className,
    };
}

// ----- Ikon item inventori: siluet samping, moncong ke kanan, viewBox 48x24.
// Warna = currentColor (ikut keadaan slot); bagian kedua lebih redup supaya
// popor, magasin dan pompa terbaca sebagai bahan lain.
const icon = (main, second, cut) => '<svg viewBox="0 0 48 24" aria-hidden="true">'
    + `<path fill="currentColor" d="${main}"/><path fill="currentColor" opacity=".58" d="${second}"/>`
    + `<path fill="#0b0e10" d="${cut}"/></svg>`;
const ITEM_ICONS = {
    pistol: icon(
        'M10 5h27v1.5h2V10H10zM11.5 10.8h22v2.4h-8.3l-1.5 3.6h-5.4l.7-3.6h-7z',
        'M11.7 13.2h6.3L15.3 22H8.2z',
        'M12.5 6h1v3.2h-1zM14.7 6h1v3.2h-1zM16.9 6h1v3.2h-1zM25 6h6.5v1.5H25zM21.3 13.2h2.2l-.9 2.2h-1.9z'),
    rifle: icon(
        'M10 7.5h15.5V13H10zM26 8h10.5v4H26zM36.5 9.2H44v1.6h-7.5zM43.5 8.5H46.5v3h-3zM14.5 3.8h9v2.4h-9zM16 6.2h1.5v1.3H16zM20.5 6.2H22v1.3h-1.5zM33 6h1.3v2H33z',
        'M1.5 8.2h8.5V13L4.5 16.8h-3zM13 13h4.2l-1.7 6.8h-4zM19.5 13h4.7l1.9 7.8h-4.7z',
        'M27.5 9.3h2v1.3h-2zM30.5 9.3h2v1.3h-2zM33.5 9.3h2v1.3h-2zM18.5 9h5v1.2h-5z'),
    shotgun: icon(
        'M11 7h11.5v6H11zM22.5 7.3H46v2H22.5zM22.5 10.3h19.5v1.9H22.5zM44.3 6.1h1.2v1.2h-1.2z',
        'M1.5 9.5 11 7.3V13L5 17.8H1.5zM12.3 13h3.7l-2 5H10.5zM26.5 9.6h10v4.5h-10z',
        'M14 8.5h5.5v1.3H14zM28.5 10.2h1v3.3h-1zM31 10.2h1v3.3h-1zM33.5 10.2h1v3.3h-1z'),
    launcher: icon(
        'M9 7h8.5v7H9zM28 8.3h14.5v5.4H28zM42 7.2h3.5v7.6H42zM22.5 4.8a7.2 7.2 0 1 1-.01 0z',
        'M1.5 8.5H9v5H5l-3.5 3.5zM11 14h4l-1.5 6.5H9.3zM34 13.7h3.2v6H34z',
        'M22.5 6.5a1.7 1.7 0 1 1-.01 0zM22.5 14a1.7 1.7 0 1 1-.01 0zM18.7 10.2a1.7 1.7 0 1 1-.01 0zM26.3 10.2a1.7 1.7 0 1 1-.01 0z'),
    medkit: icon(
        'M13 6.5h22a2 2 0 0 1 2 2V20a2 2 0 0 1-2 2H13a2 2 0 0 1-2-2V8.5a2 2 0 0 1 2-2z',
        'M19 2.5h10a1.5 1.5 0 0 1 1.5 1.5v2.5h-2V4.5h-9v2h-2V4A1.5 1.5 0 0 1 19 2.5z',
        'M22.2 9.5h3.6v3h3v3.6h-3v3h-3.6v-3h-3v-3.6h3z'),
};

// Panel inventori (pojok kanan-bawah, baris IKON): slot 1/2/3 = senjata
// (player.weapons, maks 3), 4 = medkit (jumlah). Slot aktif (senjata terpegang /
// mode medkit) disorot; slot kosong / hitungan 0 diredupkan. Ikon (SVG) ditulis
// ulang HANYA saat KEY berubah (cache `_iconKey`) — updateUI sering dipanggil
// (per tembakan), hindari re-parse.
function updateInventory() {
    const W = player.weapons || [];
    const setSlot = (i, iconKey, count, active, dim) => {
        const s = invSlots[i];
        if (!s || !s.row) return;
        if (s.icon && s._iconKey !== iconKey) {
            s.icon.innerHTML = iconKey ? ITEM_ICONS[iconKey] : '';
            s._iconKey = iconKey;
        }
        if (s.count) s.count.innerText = count == null ? '' : count;
        s.row.classList.toggle('active', !!active);
        s.row.classList.toggle('dim', !!dim);
    };
    for (let i = 0; i < 3; i++) {
        const wk = W[i];
        setSlot(i, wk || null, null, wk && !medkitMode && currentWeapon === wk, !wk);
    }
    setSlot(3, 'medkit', player.medkits, medkitMode, player.medkits <= 0);
}

// ----------- Radar / minimap ----------- //
// Proyeksi relatif-player ke frame (fx,fz) = arah "atas" radar di dunia. Sejak
// 2026-07-16 drawRadar memanggilnya dgn frame SEJAJAR LAYAR (fx,fz = SCREEN_UP)
// supaya radar sebidang dgn tampilan (dulu utara-tetap fx=0,fz=-1). Radar TETAP
// tak berputar mengikuti kursor (frame = orientasi kamera yang tetap).
// Diekspor agar bisa di-unit-test tanpa canvas.
export function radarProject(dx, dz, fx, fz, R, range) {
    return {
        px: (dx * -fz + dz * fx) / range * R,
        py: -(dx * fx + dz * fz) / range * R,
    };
}

export function drawRadar() {
    if (!player.hasRadar) return;   // radar belum dimiliki (Survival: belum dibeli) -> jangan gambar
    const W = 150, R = 70, range = 420;
    radarCtx.clearRect(0, 0, W, W);

    // Radar SEJAJAR LAYAR (2026-07-16): frame proyeksi = SCREEN_UP (arah "atas
    // layar" di dunia) — bukan lagi utara-tetap. Sejak kamera diputar ke barat
    // daya, utara dunia (-z) tampil serong di layar; menyamakan frame radar dgn
    // layar membuat blip di radar sejajar dengan yang terlihat (permintaan user).
    // Penanda N lalu bergeser ke arah utara SEBENARNYA (serong kiri-atas), cocok
    // dgn tampilan. Peta tetap TAK berputar mengikuti kursor (frame kamera tetap).
    const fx = SCREEN_UP.x, fz = SCREEN_UP.z;
    camera.getWorldDirection(_dir);
    // Sudut BIDIK relatif "atas radar" (= atas layar): 0 = atas, + searah jarum jam.
    // Rumus umum thd frame (fx,fz); utk fx=0,fz=-1 menyusut ke atan2(dir.x,-dir.z).
    const aimAngle = Math.atan2(_dir.x * -fz + _dir.z * fx, _dir.x * fx + _dir.z * fz);

    radarCtx.save();
    radarCtx.translate(W / 2, W / 2);
    radarCtx.beginPath();
    radarCtx.arc(0, 0, R, 0, Math.PI * 2);
    radarCtx.clip();

    // Latar: isian gelap polos (flat, tanpa gradien)
    radarCtx.fillStyle = 'rgba(10, 13, 15, 0.94)';
    radarCtx.fillRect(-R, -R, R * 2, R * 2);

    // Grid: dua cincin jarak + garis silang tipis
    radarCtx.strokeStyle = 'rgba(206, 214, 218, 0.17)';
    radarCtx.lineWidth = 1;
    for (const rr of [R * 0.38, R * 0.72]) {
        radarCtx.beginPath(); radarCtx.arc(0, 0, rr, 0, Math.PI * 2); radarCtx.stroke();
    }
    radarCtx.beginPath();
    radarCtx.moveTo(-R, 0); radarCtx.lineTo(R, 0);
    radarCtx.moveTo(0, -R); radarCtx.lineTo(0, R);
    radarCtx.stroke();

    // Kerucut BIDIK player (FOV ~70°), diputar ke arah bidik dlm frame utara-atas
    radarCtx.save();
    radarCtx.rotate(aimAngle);
    const cone = radarCtx.createRadialGradient(0, 0, 2, 0, 0, R * 0.62);
    cone.addColorStop(0, 'rgba(255, 181, 71, 0.4)');
    cone.addColorStop(1, 'rgba(255, 181, 71, 0)');
    radarCtx.fillStyle = cone;
    radarCtx.beginPath();
    radarCtx.moveTo(0, 0);
    radarCtx.arc(0, 0, R * 0.62, -Math.PI / 2 - 0.61, -Math.PI / 2 + 0.61);
    radarCtx.closePath();
    radarCtx.fill();
    radarCtx.restore();

    // Blip bercahaya. Landmark (clampEdge=true) di luar jangkauan DIJEPIT ke
    // tepi sebagai penunjuk arah (mis. tangga exit / air mancur / Monas).
    const plot = (dx, dz, color, size, clampEdge = false) => {
        let { px, py } = radarProject(dx, dz, fx, fz, R, range);
        const d = Math.hypot(px, py);
        if (d > R - 3) {
            if (!clampEdge) return;   // di luar jangkauan
            const s = (R - 6) / (d || 1);
            px *= s; py *= s;
            radarCtx.globalAlpha = 0.8;
        }
        radarCtx.shadowColor = color;
        radarCtx.shadowBlur = 6;
        radarCtx.fillStyle = color;
        radarCtx.beginPath();
        radarCtx.arc(px, py, size, 0, Math.PI * 2);
        radarCtx.fill();
        radarCtx.shadowBlur = 0;
        radarCtx.globalAlpha = 1;
    };

    // Landmark per scene: Monas (survival) / tangga exit / air mancur + blokade
    if (activeScene && activeScene.radarLandmarks) activeScene.radarLandmarks(plot);

    // Robot. Yang meshnya disembunyikan scene (mis. awak gerbong kereta musuh
    // yang masih tersegel, atau robot campaign di luar jarak cull) TIDAK
    // diplot: radar memetakan apa yang ada di medan, bukan isi peti baja.
    for (const z of robots) {
        if (!z.mesh.visible) continue;
        plot(z.mesh.position.x - camera.position.x, z.mesh.position.z - camera.position.z, "#ff4757", 3);
    }
    // Drops — amunisi memakai warna KHAS jenis senjatanya (AMMO_KINDS, 2026-07-26),
    // medkit merah muda, loot/uang amber, lainnya hijau.
    for (const d of drops)
        plot(d.mesh.position.x - camera.position.x, d.mesh.position.z - camera.position.z,
            d.type === 'ammo' ? ((AMMO_KINDS[d.weapon] || AMMO_KINDS.pistol).color)
                : d.type === 'medkit' ? "#ff6b81"
                    : d.type === 'loot' ? "#ffb03b" : "#2ecc71", 2.5);

    // Penanda N — di titik tempat utara SEBENARNYA jatuh di radar. Dgn frame
    // sejajar-layar (SCREEN_UP unit), rumus (-fx, fz)·(R-9) = arah utara dunia
    // pada radar (serong kiri-atas saat kamera barat daya).
    radarCtx.fillStyle = '#ccd3d7';
    radarCtx.font = 'bold 9px "Gasalt", sans-serif';
    radarCtx.textAlign = 'center';
    radarCtx.textBaseline = 'middle';
    radarCtx.fillText('N', -fx * (R - 9), fz * (R - 9));

    // Panah player di pusat (dgn glow), diputar ke arah BIDIK (frame utara-atas)
    radarCtx.save();
    radarCtx.rotate(aimAngle);
    radarCtx.shadowColor = '#ffb547';
    radarCtx.shadowBlur = 5;
    radarCtx.fillStyle = '#f6f3ec';
    radarCtx.beginPath();
    radarCtx.moveTo(0, -7); radarCtx.lineTo(4.6, 5.4); radarCtx.lineTo(0, 2.6); radarCtx.lineTo(-4.6, 5.4);
    radarCtx.closePath(); radarCtx.fill();
    radarCtx.shadowBlur = 0;
    radarCtx.restore();   // tutup rotate panah
    radarCtx.restore();   // tutup translate+clip radar

    // Bibir kaca: cincin gelap yang tenggelam ke ring baja (di luar clip)
    radarCtx.save();
    radarCtx.translate(W / 2, W / 2);
    radarCtx.lineWidth = 5;
    radarCtx.strokeStyle = '#060809';
    radarCtx.beginPath(); radarCtx.arc(0, 0, R + 2, 0, Math.PI * 2); radarCtx.stroke();
    radarCtx.lineWidth = 1.2;
    radarCtx.strokeStyle = 'rgba(255, 255, 255, 0.55)';
    radarCtx.beginPath(); radarCtx.arc(0, 0, R + 4.6, 0.25, Math.PI - 0.25); radarCtx.stroke();
    radarCtx.restore();
}
