// merender bunyi di luar thread utama, satu per satu, dan langsung mengirim hasilnya.
import { renderSound } from './library.js';

onmessage = e => {
    for (const [id, v] of e.data.jobs) { const r = renderSound(id, v); postMessage({ id, v, data: r.data, sr: r.sr }, [r.data.buffer]); }
    postMessage({ idle: true });
};
