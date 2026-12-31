// dari mana telinga mendengar: titik pandang kamera, gema tempat, suasana, dan
// bahan lantai. satu-satunya berkas audio yang tahu tentang stage.
import { activeScene } from '../core/sceneManager.js';
import { camFocusPos, camOffsetActive, SCREEN_LEFT } from '../core/renderer.js';
import { activeStageLightsKey } from '../world/lighting.js';
import { isPaused, isGameOver } from '../core/state.js';
import { setListener, setRoom, setMuffle, tickLoops } from './engine.js';
import { hum, AIR, STEP_SFX } from '../utils/sfx.js';

// kunci = set lampu aktif (sudah berganti per stage dan per bab)
const PLACES = {
    'campaign-intro': { room: 'open', air: 'wind', step: 'concrete' },
    'campaign-1': { room: 'room', air: 'interior', step: 'concrete' },
    'campaign-2': { room: 'room', air: 'interior', step: 'concrete' },
    'campaign-3': { room: 'hall', air: 'interior', step: 'concrete' },
    'campaign-4': { room: 'street', air: 'city', step: 'asphalt' },
    'campaign-5': { room: 'hall', air: 'interior', step: 'concrete' },
    'campaign-5-ride': { room: 'open', air: 'wind', step: 'metal' },
    'campaign-6': { room: 'hall', air: 'interior', step: 'concrete' },
    'campaign-6-hq': { room: 'room', air: 'server', step: 'concrete' },
    'campaign-7': { room: 'open', air: 'rain', step: 'asphalt' },
    'campaign-8': { room: 'open', air: 'wind', step: 'metal' },
    'campaign-9': { room: 'open', air: 'port', step: 'asphalt' },
    'campaign-9-interior': { room: 'hall', air: 'interior', step: 'concrete' },
    'campaign-9-runway': { room: 'open', air: 'port', step: 'asphalt' },
    'campaign-10-flight': { room: 'dry', air: null, step: 'metal' },
    'campaign-11-forest': { room: 'forest', air: 'forest', step: 'dirt' },
    'campaign-11-surface': { room: 'street', air: 'city', step: 'asphalt' },
    'campaign-11-root': { room: 'bunker', air: 'server', step: 'metal' },
    'campaign-12': { room: 'open', air: 'city', step: 'concrete' },
    survival: { room: 'open', air: 'city', step: 'concrete' },
};
const HOME = { room: 'dry', air: null, step: 'concrete' };
const DEFAULT_CAM = Math.hypot(70.7, 116, 70.7);
// scene boleh menunjuk tempat lain dari kunci lampunya (mis. gerbong kereta stage 5)
const here = () => activeScene ? PLACES[activeScene.soundPlace || activeStageLightsKey()] || HOME : HOME;

// bunyi langkah pada titik ini; scene boleh menyebut bahan lantainya sendiri
export function stepSoundAt(x, z) {
    const s = activeScene && activeScene.floorKind ? activeScene.floorKind(x, z) : null;
    return STEP_SFX[s || here().step] || STEP_SFX.concrete;
}

// sekali per frame, juga saat jeda (supaya mesin sempat padam)
export function soundFrame(dtReal, timeScale = 1) {
    const f = camFocusPos(), o = camOffsetActive(), p = here();
    setListener(f.x, f.z, -SCREEN_LEFT.x, -SCREEN_LEFT.z, Math.max(0.8, Math.hypot(o.x, o.y, o.z) / DEFAULT_CAM));
    setRoom(p.room);
    // kematian: dunia terdengar seperti dari bawah air sampai waktu normal lagi
    setMuffle(Math.min(0.85, (1 - timeScale) * 1.5));
    if (p.air && !isPaused && !isGameOver && !(activeScene && activeScene.skipRender)) hum('air', AIR[p.air], null, 0.7);
    tickLoops(dtReal);
}
