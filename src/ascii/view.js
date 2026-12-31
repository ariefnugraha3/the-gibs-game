// layar ascii: adegan 3d kecil digambar ke tekstur, tiap sel dicocokkan dengan
// bentuk huruf courier prime, lalu hurufnya digambar dari atlas seukuran piksel layar.
export const GLYPHS = " .,'`\"^:;-_~=+*!|/\\()[]{}<>?ilctvxzsoeaunrjfTLJYVICXZSOUQ0NDHKARGBM%&#$@8W7";
// hanya untuk label, tidak ikut dipilih sebagai arsiran
const LABEL_GLYPHS = 'EFP12345689';
const ALL = GLYPHS + LABEL_GLYPHS;
const LABEL_MAX = 28;
// tangga gelap-terang untuk bidang yang rata
const RAMP = ' .,:;+*icosxZ&#$@W';
export const ASCII_FONT = '"Prologue ASCII", "Courier Prime", monospace';
// sebaran tinta tiap huruf dalam petak 2x4
const SHAPES = 'AAAAAAAAAAAAAAAANjYICAAAAAA9JlsEHR0xMQAAAABRJAAHAAAAADo6YmIAAAAACwt7ewkJAAAAADk4NjYICAAAOTg4L1UHAAA3NyIiAAUAAAAAAAB6egAAY0IJLgUAAABWVl9fAAAAAGVlPz8AAAwMkpEtLQAAICA+PTAwBwcjIjw7PDsqKgBNCn11EV4ATQB9ChJ1AF4RQXsDegAsPkMVAXwAej4nWjl3AHcAcjM5WgB4AHg0cg9ccBl8FiVfXA8ZcBd8XyUAAF9fYGgAAAAAX19oYAAAUUY+fUAZCQQjJlo4XIMeIlsbMUdkex8hAACAkaVfDAwWALpLfGAEEQAAmZF7egYGAACilqmzHiAAAICfqo0fHwAAjXG5yxEPAAB8e6OiCwsAAIeL0aQLDwAAZnvS6RMRAABxfZXHDxUAAKx8oJ8fHwAAl3apKSEVAElDcgB4XGwYdq1NnTUeG01NoqJkZBoaVBaMB6ygJiIrVQ6MqIYTBEdCkI5kZBkZTUeNi3R0BgU+PkxLamkdHR42mnajYwoPSEKPjbC3HyFDRGyKsI8fHykqtZCbsxEOIiKbm6enCwtFRYWFmZkMDCIim5unp3ptHByQkJeXCQk3RdyeodQhCFQii5iroyYLRES2tp2dHh5KRb6Hu50lDz8Sh3rW2B8hVCaop7aaJA8gNZuFpucLD1Qks7CsqyYSNDTs7MPCHh4wAMx+ev8ADyIbpl/E8RESEhSywMm3BwcWEuK7wM4VEQAAss7VwE4sHR6np6KiCgpIRLy40NAKCj1BQIw+RAgA';

const VERT = 'varying vec2 vUv; void main() { vUv = vec2(position.x * .5 + .5, .5 - position.y * .5); gl_Position = vec4(position.xy, 0., 1.); }';

const PICK = `
precision highp float;
uniform sampler2D view; uniform sampler2D shapes; uniform float ramp[18]; uniform vec2 grid; uniform float expose; uniform float reveal;
uniform float seed; uniform vec3 decode; uniform float label[28]; uniform int labelN; uniform vec2 labelAt; uniform vec3 labelCol; uniform vec4 frame; uniform vec3 mouse;
varying vec2 vUv;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float pw(float a, float b) { return a > 0. ? pow(max(a, 1e-5), b) : 0.; }
void main() {
    vec2 cell = floor(vUv * grid);
    vec2 mid = (cell + .5) / grid;
    vec2 e = min(mid, 1. - mid);
    float edge = mix(1., smoothstep(0., .17, e.x) * smoothstep(0., .1, e.y), frame.x);
    float lum[8];
    float top = 0., low = 1., avg = 0., w = .0001;
    vec3 sum = vec3(0.);
    for (int i = 0; i < 8; i++) {
        vec2 o = vec2(float(i % 2) * .5 + .25, float(i / 2) * .25 + .125);
        vec2 u = (cell + o) / grid;
        vec3 c = texture2D(view, vec2(u.x, 1. - u.y)).rgb;
        float l = mix(dot(c, vec3(.3, .59, .11)), max(c.r, max(c.g, c.b)), .6);
        l = clamp(l * expose * edge, 0., 1.);
        lum[i] = l; top = max(top, l); low = min(low, l); avg += l * .125; sum += c * l; w += l;
    }
    int best = 0;
    if (low > top * .52) {
        float lv = pw(avg, .9) * 17.6 + (hash(cell * 1.31 + 9.) - .5) * 1.1;
        best = int(ramp[clamp(int(lv + .5), 0, 17)]);
    } else if (top > .03) {
        for (int i = 0; i < 8; i++) lum[i] = pw(lum[i] / top, 1.6) * top;
        vec4 la = vec4(lum[0], lum[1], lum[2], lum[3]), lb = vec4(lum[4], lum[5], lum[6], lum[7]);
        float cost = 1e9;
        for (int g = 0; g < COUNT; g++) {
            vec4 da = texelFetch(shapes, ivec2(g, 0), 0) - la, db = texelFetch(shapes, ivec2(g, 1), 0) - lb;
            float d = dot(da, da) + dot(db, db);
            if (d < cost) { cost = d; best = g; }
        }
    }
    vec3 col = sum / w;
    col /= max(.02, max(col.r, max(col.g, col.b)));
    col *= mix(.34, 1., smoothstep(.02, .62, top));
    // huruf menyusun diri dari tengah bawah saat adegan dibuka
    float r1 = hash(cell + 3.7);
    float th = .62 * length((mid - vec2(.5, .72)) * vec2(.9, 1.1)) + .3 * r1;
    if (reveal < th) best = 0;
    else if (reveal < th + .1 && (best > 0 || r1 > .8)) {
        best = 1 + int(hash(cell + seed) * float(COUNT - 1));
        col = mix(decode, col, .35);
    }
    // huruf di sekitar kursor teracak dan menyala teal
    if (mouse.z > 0.) {
        float w = smoothstep(mouse.z, 0., length((cell - mouse.xy) * vec2(.58, 1.)));
        if (w > 0. && r1 < w * .55) {
            float h = hash(cell * 1.7 + seed);
            if (best > 0) { if (h < .5) best = 1 + int(hash(cell + seed) * float(COUNT - 1)); col = mix(col, decode * 1.25, w); }
            else if (h < .6) { best = 1 + int(h * 30.); col = decode * w * .8; }
        }
    }
    vec2 lp = cell - labelAt;
    if (lp.y == 0. && lp.x >= -1. && lp.x <= float(labelN)) {
        int k = int(lp.x);
        best = (k >= 0 && k < labelN) ? int(label[clamp(k, 0, 27)]) : 0;
        col = labelCol;
    }
    gl_FragColor = vec4(col, float(best) / 255.);
}`;

const SHOW = `
precision highp float;
uniform sampler2D cells; uniform sampler2D atlas; uniform vec2 grid; uniform float count; uniform float fade; uniform float gone; uniform float halo;
varying vec2 vUv;
vec3 lit(vec2 u) { vec4 s = texture2D(cells, vec2(u.x, 1. - u.y)); return s.rgb * step(.002, s.a); }
void main() {
    vec2 g = vUv * grid, c = min(floor(g), grid - 1.);
    vec4 d = texelFetch(cells, ivec2(int(c.x), int(grid.y - 1. - c.y)), 0);
    float id = floor(d.a * 255. + .5);
    vec2 f = g - c;
    float ink = texture2D(atlas, vec2((id + f.x) / count, f.y)).r;
    vec2 px = 1. / grid;
    vec3 h = lit(vUv) * .3 + (lit(vUv + px * vec2(1.6, 0.)) + lit(vUv - px * vec2(1.6, 0.)) + lit(vUv + px * vec2(0., 1.2)) + lit(vUv - px * vec2(0., 1.2))) * .175;
    vec4 o = vec4((d.rgb * ink * 1.12 + h * h * halo) * fade, 1.);
    if (gone > 0.) {
        // layar rontok sel demi sel; hurufnya bertahan sedikit lebih lama dari latarnya
        vec3 q = fract(vec3(c.xyx) * .1031); q += dot(q, q.yzx + 33.33);
        float left = fract((q.x + q.y) * q.z) * .6 + .3 * length((c + .5) / grid - .5) - gone;
        o = left > 0. ? o : (left > -.16 ? vec4(d.rgb, 1.) * ink * fade : vec4(0.));
    }
    gl_FragColor = o;
}`;

const flat = (o) => new THREE.ShaderMaterial({ vertexShader: VERT, depthTest: false, depthWrite: false, ...o });
const target = (w, h, filter, depth) => new THREE.WebGLRenderTarget(w, h, { minFilter: filter, magFilter: filter, depthBuffer: depth, stencilBuffer: false });
const LINEAR = 1006;

export class AsciiView {
    constructor(renderer, { rows = 64, rate = 20, frame = 1, halo = 0.13 } = {}) {
        this.r = renderer; this.rows = rows; this.rate = rate;
        this.acc = 1; this.beat = 0; this.key = ''; this.grid = new THREE.Vector2(1, 1);
        const n = GLYPHS.length, raw = Uint8Array.from(atob(SHAPES), c => c.charCodeAt(0)), px = new Uint8Array(n * 8);
        for (let g = 0; g < n; g++) for (let k = 0; k < 8; k++) px[(k >> 2) * n * 4 + g * 4 + (k & 3)] = raw[g * 8 + k];
        this.shapes = new THREE.DataTexture(px, n, 2, THREE.RGBAFormat, THREE.UnsignedByteType);
        this.shapes.needsUpdate = true;
        this.view = target(4, 4, LINEAR, true);
        this.cells = target(4, 4, LINEAR, false);
        this.canvas = document.createElement('canvas');
        this.atlas = new THREE.CanvasTexture(this.canvas);
        this.atlas.flipY = false; this.atlas.generateMipmaps = false; this.atlas.minFilter = LINEAR;
        this.pick = flat({
            fragmentShader: PICK.replace(/COUNT/g, n),
            uniforms: {
                view: { value: this.view.texture }, shapes: { value: this.shapes }, ramp: { value: [...RAMP].map(c => GLYPHS.indexOf(c)) },
                grid: { value: this.grid }, expose: { value: 1 }, reveal: { value: 1 }, seed: { value: 0 }, decode: { value: new THREE.Vector3(0.18, 0.72, 0.65) },
                label: { value: new Array(LABEL_MAX).fill(0) }, labelN: { value: 0 }, labelAt: { value: new THREE.Vector2() },
                labelCol: { value: new THREE.Vector3(1, 1, 1) }, frame: { value: new THREE.Vector4(frame, 0, 0, 0) }, mouse: { value: new THREE.Vector3() },
            },
        });
        this.show = flat({
            fragmentShader: SHOW, transparent: true, blending: 5, blendEquation: 100, blendSrc: 201, blendDst: 205,
            uniforms: {
                cells: { value: this.cells.texture }, atlas: { value: this.atlas }, grid: { value: this.grid }, count: { value: ALL.length },
                fade: { value: 1 }, gone: { value: 0 }, halo: { value: halo },
            },
        });
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
        this.tri = new THREE.Mesh(g, this.pick);
        this.tri.frustumCulled = false;
        this.fs = new THREE.Scene(); this.fs.add(this.tri);
        this.fcam = new THREE.Camera();
        this.box = [0, 0, 1, 1];
    }

    // kotak tampil dalam piksel perangkat; sel dibulatkan supaya hurufnya tetap tajam
    fit(x, y, w, h) {
        const key = [x, y, w, h, this.rows].join();
        if (key === this.key || w < 8 || h < 8) return;
        this.key = key;
        const ch = Math.max(6, Math.min(36, Math.round(h / this.rows))), cw = Math.max(4, Math.round(ch * 0.575));
        this.grid.set(Math.floor(w / cw), Math.floor(h / ch));
        this.cells.setSize(this.grid.x, this.grid.y);
        this.view.setSize(this.grid.x * 4, Math.round(this.grid.y * 4 * ch / cw));
        const W = this.grid.x * cw, H = this.grid.y * ch;
        this.box = [x + Math.round((w - W) / 2), y + Math.round((h - H) / 2), W, H];
        this.full = [x, y, w, h];
        this.canvas.width = cw * ALL.length; this.canvas.height = ch;
        const g = this.canvas.getContext('2d');
        g.fillStyle = '#000'; g.fillRect(0, 0, this.canvas.width, ch);
        g.fillStyle = '#fff'; g.font = `${Math.max(4, Math.round(cw / 0.6))}px ${ASCII_FONT}`; g.textBaseline = 'alphabetic';
        for (let i = 0; i < ALL.length; i++) {
            g.save(); g.beginPath(); g.rect(i * cw, 0, cw, ch); g.clip();
            g.fillText(ALL[i], i * cw, ch * 0.77); g.restore();
        }
        this.atlas.needsUpdate = true;
        this.acc = 1;
    }

    // true saat gambar berikutnya waktunya dirender
    due(dt) {
        this.acc += dt * this.rate;
        if (this.acc < 1) return false;
        this.acc %= 1;
        return true;
    }

    pass(mat, rt) { this.tri.material = mat; this.r.setRenderTarget(rt); this.r.render(this.fs, this.fcam); }

    render(stage, expose, reveal) {
        const r = this.r, was = r.getRenderTarget(), auto = r.autoClear, tone = r.toneMapping, sh = r.shadowMap.autoUpdate;
        stage.cam.aspect = this.view.width / this.view.height;
        stage.cam.updateProjectionMatrix();
        this.beat = (this.beat + 7.13) % 997;
        const u = this.pick.uniforms;
        u.expose.value = expose; u.reveal.value = reveal; u.seed.value = this.beat;
        r.autoClear = true; r.toneMapping = 0; r.shadowMap.autoUpdate = false;
        if (stage.mirror) {
            // adegan yang memantulkan gambarnya sendiri membaca frame sebelumnya
            if (!this.prev) this.prev = target(4, 4, LINEAR, true);
            [this.view, this.prev] = [this.prev, this.view];
            if (this.view.width !== this.prev.width || this.view.height !== this.prev.height) this.view.setSize(this.prev.width, this.prev.height);
            const m = stage.mirror.uniforms;
            m.last.value = this.prev.texture; m.res.value.set(this.view.width, this.view.height);
            u.view.value = this.view.texture;
        }
        r.setRenderTarget(this.view);
        r.render(stage.scene, stage.cam);
        this.pass(this.pick, this.cells);
        r.setRenderTarget(was); r.autoClear = auto; r.toneMapping = tone; r.shadowMap.autoUpdate = sh;
    }

    // gambar hurufnya ke layar; back = latar hitam menutup seluruh kotak
    draw(back = true) {
        const r = this.r, pr = r.getPixelRatio(), auto = r.autoClear, H = r.domElement.height;
        const rect = (b) => [b[0] / pr, (H - b[1] - b[3]) / pr, b[2] / pr, b[3] / pr];
        const vp = r.getViewport(new THREE.Vector4());
        r.setRenderTarget(null); r.autoClear = false;
        if (back && this.full) {
            const col = r.getClearColor(new THREE.Color()), a = r.getClearAlpha();
            r.setScissorTest(true); r.setScissor(...rect(this.full)); r.setClearColor(0, 1); r.clear(true, true, false); r.setScissorTest(false);
            r.setClearColor(col, a);
        }
        r.setViewport(...rect(this.box));
        this.pass(this.show, null);
        r.setViewport(vp); r.autoClear = auto;
    }

    // kursor dalam pecahan layar; r = jari-jari dalam sel, 0 = mati
    mouse(x, y, r) { this.pick.uniforms.mouse.value.set(x * this.grid.x, y * this.grid.y, r); }
    set fade(a) { this.show.uniforms.fade.value = a; }
    // 0 utuh, 1 rontok habis dan yang di baliknya terlihat
    set gone(a) { this.show.uniforms.gone.value = a * 1.13; }

    // tulisan huruf asli yang menempel pada titik 3d di adegan
    label(text, at, col, cam) {
        const u = this.pick.uniforms, ids = [];
        if (text) {
            cam.updateMatrixWorld();
            const p = at.clone().applyMatrix4(cam.matrixWorldInverse.copy(cam.matrixWorld).invert());
            if (p.z < 0) {
                p.applyMatrix4(cam.projectionMatrix);
                for (const c of text.slice(0, LABEL_MAX)) ids.push(Math.max(0, ALL.indexOf(c)));
                u.labelAt.value.set(Math.round((p.x * 0.5 + 0.5) * this.grid.x - text.length * 0.5), Math.floor((0.5 - p.y * 0.5) * this.grid.y));
                u.labelCol.value.copy(col);
            }
        }
        u.labelN.value = ids.length;
        for (let i = 0; i < LABEL_MAX; i++) u.label.value[i] = ids[i] || 0;
    }

    dispose() {
        if (this.prev) this.prev.dispose();
        for (const o of [this.view, this.cells, this.shapes, this.atlas, this.pick, this.show, this.tri.geometry]) o.dispose();
    }
}

export const asciiSupported = (r) => !!(r && r.capabilities && r.capabilities.isWebGL2);
export const loadAsciiFont = () => (document.fonts && document.fonts.load ? document.fonts.load('16px "Prologue ASCII"').catch(() => null) : Promise.resolve());
