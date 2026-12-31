// bunyi tombol menu, jeda, dan toko. satu pendengar untuk semua layar, jadi
// layar baru ikut berbunyi tanpa disambung satu per satu.
import { playSFX, sfxHover, sfxClick, sfxBack } from '../utils/sfx.js';

const HOST = '#mainMenu, #settingsPanel, #achievementsPanel, #creditsPanel, #modeSelect, #continuePrompt, #exitPrompt, #pauseMenu, #shopOverlay, #gameOver';
const HIT = 'button, .navRow, .modeCard, .shopCard, input[type=range]';
const BACK = /back|cancel|^no$|^cpno$|^epno$|^pauseno$/i;
const target = e => {
    const el = e.target && e.target.closest ? e.target.closest(HIT) : null;
    return el && el.closest(HOST) ? el : null;
};
let over = null;
function enter(e) {
    const el = target(e);
    if (el && el !== over) playSFX(sfxHover, 0.5);
    over = el;
}
export function initUiSounds() {
    document.addEventListener('pointerover', enter);
    document.addEventListener('focusin', enter);
    document.addEventListener('click', e => {
        const el = target(e);
        // kartu toko sudah punya bunyi belinya sendiri
        if (!el || el.closest('.shopCard')) return;
        playSFX(BACK.test(el.id || '') || BACK.test((el.textContent || '').trim()) ? sfxBack : sfxClick, 0.6);
    }, true);
}
