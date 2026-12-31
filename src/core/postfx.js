// rantai efek layar buatan sendiri: scene hdr -> ao + sinar lampu (setengah
// resolusi) -> bloom kawase -> satu lintasan akhir: fxaa, tonemap, grading, penajam.
// menggantikan EffectComposer; antarmukanya sengaja sama (render/setSize/setPixelRatio).

import { gfxGlobals } from './gfx.js';
import { beginView, endView } from './viewlist.js';

const FS_VERT = 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4( position.xy, 0.0, 1.0 ); }';
export const VOL_LIGHTS = 8;

const HALF = /* glsl */`
varying vec2 vUv;
uniform sampler2D tDepth;
uniform vec4 uPr;
uniform vec2 uPx;
uniform vec4 uK;
uniform vec4 uLp[ ${VOL_LIGHTS} ];
uniform vec4 uLc[ ${VOL_LIGHTS} ];
vec3 vp( vec2 u ) {
	float d = texture2D( tDepth, u ).x;
	float z = uPr.z * uPr.w / ( uPr.w - d * ( uPr.w - uPr.z ) );
	return vec3( ( u * 2.0 - 1.0 ) * uPr.xy * z, - z );
}
void main() {
	vec3 P = vp( vUv );
	float ao = 1.0;
	float far = step( uPr.w * 0.6, - P.z );
	#ifdef USE_AO
	if ( far < 0.5 ) {
		vec3 a = vp( vUv + vec2( uPx.x, 0.0 ) ) - P, b = P - vp( vUv - vec2( uPx.x, 0.0 ) );
		vec3 c = vp( vUv + vec2( 0.0, uPx.y ) ) - P, e = P - vp( vUv - vec2( 0.0, uPx.y ) );
		vec3 dx = abs( a.z ) < abs( b.z ) ? a : b;
		vec3 dy = abs( c.z ) < abs( e.z ) ? c : e;
		vec3 N = normalize( cross( dx, dy ) );
		float an = 6.2831853 * fract( 52.9829189 * fract( dot( gl_FragCoord.xy, vec2( 0.06711056, 0.00583715 ) ) ) );
		float R = uK.x;
		vec2 rs = vec2( R / ( - P.z * uPr.x ), R / ( - P.z * uPr.y ) ) * 0.5;
		float o = 0.0;
		for ( int i = 0; i < AO_TAPS; i ++ ) {
			float k = ( float( i ) + 0.5 ) / float( AO_TAPS );
			float th = an + float( i ) * 2.39996;
			vec3 v = vp( vUv + vec2( cos( th ), sin( th ) ) * rs * sqrt( k ) ) - P;
			float vv = dot( v, v );
			float f = max( 0.0, 1.0 - vv / ( R * R * 2.2 ) );
			o += max( 0.0, dot( v, N ) - 0.12 ) / ( sqrt( vv ) + 0.35 ) * f;
		}
		ao = clamp( 1.0 - o * uK.y / float( AO_TAPS ), 0.0, 1.0 );
	}
	#endif
	vec3 sc = vec3( 0.0 );
	#ifdef USE_VOL
	float len = length( P );
	vec3 dir = P / len;
	for ( int i = 0; i < ${VOL_LIGHTS}; i ++ ) {
		if ( uLc[ i ].w > 0.0 ) {
			vec3 q = - uLp[ i ].xyz;
			float b = dot( dir, q ), c = dot( q, q );
			float h2 = max( c - b * b, 0.0 );
			float s = inversesqrt( h2 + 3.0 );
			float l = s * ( atan( ( len + b ) * s ) - atan( b * s ) );
			float w = max( 0.0, 1.0 - sqrt( h2 ) / uLc[ i ].w );
			sc += uLc[ i ].rgb * l * w * w;
		}
	}
	#endif
	gl_FragColor = vec4( sqrt( min( sc * uK.z, vec3( 4.0 ) ) * 0.25 ), ao );
}`;

const DOWN = /* glsl */`
varying vec2 vUv;
uniform sampler2D tMap;
uniform vec2 uPx;
uniform vec2 uTh;
vec3 s( vec2 o ) { return max( texture2D( tMap, vUv + o * uPx ).rgb, vec3( 0.0 ) ); }
void main() {
	vec3 a = s( vec2( - 1.0 ) ), b = s( vec2( 1.0, - 1.0 ) ), c = s( vec2( - 1.0, 1.0 ) ), d = s( vec2( 1.0 ) );
	#ifdef FIRST
		float wa = 1.0 / ( 1.0 + max( a.r, max( a.g, a.b ) ) ), wb = 1.0 / ( 1.0 + max( b.r, max( b.g, b.b ) ) );
		float wc = 1.0 / ( 1.0 + max( c.r, max( c.g, c.b ) ) ), wd = 1.0 / ( 1.0 + max( d.r, max( d.g, d.b ) ) );
		vec3 q = ( a * wa + b * wb + c * wc + d * wd ) / ( wa + wb + wc + wd );
		float m = max( q.r, max( q.g, q.b ) );
		float k = clamp( m - uTh.x + uTh.y, 0.0, 2.0 * uTh.y );
		k = k * k / ( 4.0 * uTh.y + 1e-4 );
		q *= max( k, m - uTh.x ) / max( m, 1e-4 );
		gl_FragColor = vec4( min( q, vec3( 12.0 ) ), 1.0 );
	#else
		gl_FragColor = vec4( ( s( vec2( 0.0 ) ) * 4.0 + a + b + c + d ) * 0.125, 1.0 );
	#endif
}`;

const UP = /* glsl */`
varying vec2 vUv;
uniform sampler2D tMap;
uniform sampler2D tAdd;
uniform vec2 uPx;
uniform float uMix;
vec3 s( float x, float y ) { return texture2D( tMap, vUv + vec2( x, y ) * uPx ).rgb; }
void main() {
	vec3 c = s( - 2.0, 0.0 ) + s( 2.0, 0.0 ) + s( 0.0, - 2.0 ) + s( 0.0, 2.0 );
	c += ( s( - 1.0, 1.0 ) + s( 1.0, 1.0 ) + s( - 1.0, - 1.0 ) + s( 1.0, - 1.0 ) ) * 2.0;
	gl_FragColor = vec4( c / 12.0 * uMix + texture2D( tAdd, vUv ).rgb, 1.0 );
}`;

// satu pass akhir: anti-gerigi + penajam langsung pada hdr, lalu gabung
// sinar/ao/bloom, tonemap, grading dan butiran film
const COMP = /* glsl */`
varying vec2 vUv;
uniform sampler2D tMap;
uniform sampler2D tHalf;
uniform sampler2D tBloom;
uniform vec2 uHp;
uniform vec2 uPx;
uniform float uSharp;
uniform vec4 uA;
uniform vec4 uB;
uniform vec4 uC;
uniform vec4 uD;
uniform vec4 uE;
uniform float uSeed;
vec3 aces( vec3 v ) {
	v = mat3( 0.59719, 0.07600, 0.02840, 0.35458, 0.90834, 0.13383, 0.04823, 0.01566, 0.83777 ) * v;
	v = ( v * ( v + 0.0245786 ) - 0.000090537 ) / ( v * ( 0.983729 * v + 0.4329510 ) + 0.238081 );
	v = mat3( 1.60475, - 0.10208, - 0.00327, - 0.53108, 1.10813, - 0.07276, - 0.07367, - 0.00605, 1.07602 ) * v;
	return clamp( v, 0.0, 1.0 );
}
// terang perseptual murah dari nilai hdr
float lm( vec3 c ) { float l = dot( c, vec3( 0.3, 0.59, 0.11 ) ) * uA.x; return sqrt( l / ( l + 0.55 ) ); }
vec3 tx( vec2 o ) { return texture2D( tMap, vUv + o ).rgb; }
void main() {
	vec2 q = vUv - 0.5;
	float r2 = dot( q, q );
	vec3 c = tx( vec2( 0.0 ) );
	#ifdef USE_AA
	{
		float m = lm( c ), nw = lm( tx( - uPx ) ), ne = lm( tx( vec2( uPx.x, - uPx.y ) ) );
		float sw = lm( tx( vec2( - uPx.x, uPx.y ) ) ), se = lm( tx( uPx ) );
		float mn = min( m, min( min( nw, ne ), min( sw, se ) ) ), mx = max( m, max( max( nw, ne ), max( sw, se ) ) );
		if ( mx - mn > max( 0.035, mx * 0.11 ) ) {
			vec2 d = vec2( - ( ( nw + ne ) - ( sw + se ) ), ( nw + sw ) - ( ne + se ) );
			float rd = max( ( nw + ne + sw + se ) * 0.03125, 0.0078125 );
			d = clamp( d / ( min( abs( d.x ), abs( d.y ) ) + rd ), - 8.0, 8.0 ) * uPx;
			vec3 a = 0.5 * ( tx( d * - 0.166667 ) + tx( d * 0.166667 ) );
			vec3 b = a * 0.5 + 0.25 * ( tx( d * - 0.5 ) + tx( d * 0.5 ) );
			float lb = lm( b );
			c = ( lb < mn || lb > mx ) ? a : b;
		} else c *= max( 0.0, 1.0 + ( m * 4.0 - nw - ne - sw - se ) * 0.5 * uSharp / max( m, 0.1 ) );
	}
	#endif
	#ifdef USE_CA
		vec2 of = q * r2 * 0.0065;
		c.r = texture2D( tMap, vUv + of ).r;
		c.b = texture2D( tMap, vUv - of ).b;
	#endif
	#ifdef USE_HALF
		vec4 h = ( texture2D( tHalf, vUv + uHp * vec2( - 0.75, - 0.75 ) ) + texture2D( tHalf, vUv + uHp * vec2( 0.75, - 0.75 ) )
			+ texture2D( tHalf, vUv + uHp * vec2( - 0.75, 0.75 ) ) + texture2D( tHalf, vUv + uHp * vec2( 0.75, 0.75 ) ) ) * 0.25;
		float lum0 = dot( c, vec3( 0.3, 0.55, 0.15 ) );
		c *= mix( h.a, 1.0, smoothstep( 0.6, 2.2, lum0 ) );
		c += h.rgb * h.rgb * 4.0;
	#endif
	#ifdef USE_BLOOM
		c += texture2D( tBloom, vUv ).rgb * uA.y;
	#endif
	c *= uA.x * ( 1.0 - uA.z * smoothstep( 0.12, 0.62, r2 ) );
	c = aces( c / 0.6 );
	c = pow( c, vec3( 1.0 / 2.2 ) );
	float l = dot( c, vec3( 0.2126, 0.7152, 0.0722 ) );
	c = mix( vec3( l ), c, uB.w );
	c += uB.rgb * ( 1.0 - l ) * ( 1.0 - l ) * 0.5 + uC.rgb * l * l * 0.5;
	c = mix( c, c * c * ( 3.0 - 2.0 * c ), uC.w );
	c = c * uD.rgb + uD.w;
	float g = fract( sin( dot( gl_FragCoord.xy + uSeed, vec2( 12.9898, 78.233 ) ) ) * 43758.5453 ) - 0.5;
	c += g * uA.w * ( 1.0 - l * 0.6 );
	gl_FragColor = vec4( clamp( mix( c, uE.rgb, uE.w ), 0.0, 1.0 ), 1.0 );
}`;

export function postFxSupported(renderer) {
    return !!(THREE.WebGLRenderTarget && THREE.ShaderMaterial && THREE.OrthographicCamera
        && renderer && renderer.capabilities && renderer.capabilities.isWebGL2);
}

export class PostFx {
    constructor(renderer, scene, cam) {
        this.renderer = renderer; this.scene = scene; this.cam = cam;
        this.w = 1; this.h = 1; this.pr = 1; this.scale = 1;
        this.q = { ao: 8, vol: true, bloom: 5, fxaa: true, ca: true, sharp: 0.5, hdr: true };
        this.look = {
            exposure: 1, bloom: 0.55, vignette: 0.42, grain: 0.022, shadow: [0, 0, 0], sat: 1,
            high: [0, 0, 0], contrast: 0.3, ao: 1.7, vol: 1,
        };
        this.gain = [1, 1, 1, 0];
        this.wash = [0, 0, 0, 0];
        this.lights = [];
        this.fs = new THREE.Scene();
        this.fcam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
        g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array([0, 0, 2, 0, 0, 2]), 2));
        this.tri = new THREE.Mesh(g, null);
        this.tri.frustumCulled = false;
        this.fs.add(this.tri);
        this.mats = null; this.rt = null; this.seed = 0;
        this.passes = [];
    }

    addPass(p) { this.passes.push(p); }

    mat(frag, uniforms, defines = {}) {
        const u = {};
        for (const k in uniforms) u[k] = { value: uniforms[k] };
        return new THREE.ShaderMaterial({
            vertexShader: FS_VERT, fragmentShader: frag, uniforms: u, defines,
            depthTest: false, depthWrite: false, toneMapped: false,
        });
    }

    configure(q) {
        Object.assign(this.q, q);
        if (this.mats) { for (const k in this.mats) this.mats[k].dispose(); this.mats = null; }
        this.alloc();
    }

    build() {
        const V2 = THREE.Vector2, V4 = THREE.Vector4, q = this.q;
        const hd = {};
        if (q.ao) { hd.USE_AO = ''; hd.AO_TAPS = q.ao; }
        if (q.vol) hd.USE_VOL = '';
        const cd = {};
        if (q.ao || q.vol) cd.USE_HALF = '';
        if (q.bloom) cd.USE_BLOOM = '';
        if (q.ca) cd.USE_CA = '';
        if (q.fxaa) cd.USE_AA = '';
        this.lp = new Float32Array(VOL_LIGHTS * 4); this.lc = new Float32Array(VOL_LIGHTS * 4);
        this.mats = {
            half: this.mat(HALF, { tDepth: null, uPr: new V4(), uPx: new V2(), uK: new V4(), uLp: this.lp, uLc: this.lc }, hd),
            first: this.mat(DOWN, { tMap: null, uPx: new V2(), uTh: new V2(1.0, 0.55) }, { FIRST: '' }),
            down: this.mat(DOWN, { tMap: null, uPx: new V2(), uTh: new V2() }),
            up: this.mat(UP, { tMap: null, tAdd: null, uPx: new V2(), uMix: 1 }),
            comp: this.mat(COMP, {
                tMap: null, tHalf: null, tBloom: null, uHp: new V2(), uPx: new V2(), uSharp: q.sharp, uA: new V4(), uB: new V4(),
                uC: new V4(), uD: new V4(1, 1, 1, 0), uE: new V4(), uSeed: 0,
            }, cd),
        };
    }

    setSize(w, h) { this.w = w; this.h = h; this.alloc(); }
    setPixelRatio(pr) { this.pr = pr; this.alloc(); }
    setScale(s) { if (Math.abs(s - this.scale) < 0.001) return; this.scale = s; this.alloc(); }

    alloc() {
        const W = Math.max(8, Math.floor(this.w * this.pr * this.scale));
        const H = Math.max(8, Math.floor(this.h * this.pr * this.scale));
        const sig = [W, H, this.q.ao, this.q.vol, this.q.bloom, this.q.fxaa, this.q.hdr].join();
        if (this.sig === sig) return;
        this.sig = sig;
        if (this.rt) this.free();
        const type = this.q.hdr ? THREE.HalfFloatType : THREE.UnsignedByteType;
        const mk = (w, h, t, depth, deep) => {
            const r = new THREE.WebGLRenderTarget(Math.max(2, w), Math.max(2, h), {
                minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter,
                format: THREE.RGBAFormat, type: t, depthBuffer: !!depth, stencilBuffer: false,
            });
            r.texture.generateMipmaps = false;
            if (deep) r.depthTexture = new THREE.DepthTexture(W, H, THREE.UnsignedIntType);
            if (t === THREE.HalfFloatType) this.slim(r);
            return r;
        };
        const deep = this.q.ao || this.q.vol;
        const rt = { scene: mk(W, H, type, true, deep), mips: [] };
        if (deep) {
            rt.half = mk(W >> 1, H >> 1, THREE.UnsignedByteType);
        }
        let mw = W >> 1, mh = H >> 1;
        for (let i = 0; i < this.q.bloom && mw > 6 && mh > 6; i++) {
            rt.mips.push(mk(mw, mh, type));
            if (i < this.q.bloom - 1) rt.mips[i].up = mk(mw, mh, type);
            mw >>= 1; mh >>= 1;
        }
        this.rt = rt; this.W = W; this.H = H;
    }

    // tanpa alpha: 32 bit per piksel, separuh lebar pita rgba16f. three r128 menolak
    // format ini untuk target render, jadi penyimpanannya ditetapkan ulang lewat gl
    slim(rt) {
        const r = this.renderer, gl = r.getContext(), prev = r.getRenderTarget();
        if (!gl.getExtension('EXT_color_buffer_float')) return;
        r.setRenderTarget(rt);
        r.state.bindTexture(gl.TEXTURE_2D, r.properties.get(rt.texture).__webglTexture);
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.R11F_G11F_B10F, rt.width, rt.height, 0, gl.RGB, gl.HALF_FLOAT, null);
        r.setRenderTarget(prev);
    }

    free() {
        const r = this.rt;
        if (r.scene.depthTexture) r.scene.depthTexture.dispose();
        r.scene.dispose();
        if (r.half) r.half.dispose();
        for (const m of r.mips) { if (m.up) m.up.dispose(); m.dispose(); }
        this.rt = null;
    }

    pass(mat, target) {
        this.tri.material = mat;
        this.renderer.setRenderTarget(target);
        this.renderer.render(this.fs, this.fcam);
    }

    // lampu untuk sinar volumetrik: [{x,y,z,r,g,b,range}] ruang dunia
    fillLights() {
        const vm = this.cam.matrixWorldInverse.elements;
        for (let i = 0; i < VOL_LIGHTS; i++) {
            const L = this.lights[i], k = i * 4;
            if (!L || !(L.k > 0)) { this.lc[k + 3] = 0; continue; }
            this.lp[k] = vm[0] * L.x + vm[4] * L.y + vm[8] * L.z + vm[12];
            this.lp[k + 1] = vm[1] * L.x + vm[5] * L.y + vm[9] * L.z + vm[13];
            this.lp[k + 2] = vm[2] * L.x + vm[6] * L.y + vm[10] * L.z + vm[14];
            this.lc[k] = L.r * L.k; this.lc[k + 1] = L.g * L.k; this.lc[k + 2] = L.b * L.k;
            this.lc[k + 3] = L.range;
        }
    }

    render() {
        const r = this.renderer, q = this.q, lk = this.look;
        if (!this.mats) this.build();
        if (!this.rt) this.alloc();
        const rt = this.rt, m = this.mats;
        const prev = r.getRenderTarget();
        r.setRenderTarget(rt.scene);
        beginView(this.scene, this.cam);
        try { r.render(this.scene, this.cam); } finally { endView(); }
        const auto = r.shadowMap.autoUpdate;
        r.shadowMap.autoUpdate = false;
        if (rt.half) {
            const u = m.half.uniforms, pe = this.cam.projectionMatrix.elements;
            u.tDepth.value = rt.scene.depthTexture;
            u.uPr.value.set(1 / pe[0], 1 / pe[5], this.cam.near, this.cam.far);
            u.uPx.value.set(1 / this.W, 1 / this.H);
            u.uK.value.set(7, lk.ao, lk.vol, 0);
            this.fillLights();
            this.pass(m.half, rt.half);
        }
        const n = rt.mips.length;
        if (n) {
            m.first.uniforms.tMap.value = rt.scene.texture;
            m.first.uniforms.uPx.value.set(1 / this.W, 1 / this.H);
            this.pass(m.first, rt.mips[0]);
            for (let i = 1; i < n; i++) {
                m.down.uniforms.tMap.value = rt.mips[i - 1].texture;
                m.down.uniforms.uPx.value.set(1 / rt.mips[i - 1].width, 1 / rt.mips[i - 1].height);
                this.pass(m.down, rt.mips[i]);
            }
            let src = rt.mips[n - 1];
            for (let i = n - 2; i >= 0; i--) {
                const u = m.up.uniforms;
                u.tMap.value = src.texture; u.tAdd.value = rt.mips[i].texture;
                u.uPx.value.set(0.5 / src.width, 0.5 / src.height);
                u.uMix.value = 0.9;
                this.pass(m.up, rt.mips[i].up);
                src = rt.mips[i].up;
            }
            m.comp.uniforms.tBloom.value = src.texture;
        }
        const c = m.comp.uniforms;
        c.tMap.value = rt.scene.texture;
        if (rt.half) { c.tHalf.value = rt.half.texture; c.uHp.value.set(1 / rt.half.width, 1 / rt.half.height); }
        c.uA.value.set(lk.exposure, lk.bloom, lk.vignette, lk.grain);
        c.uB.value.set(lk.shadow[0], lk.shadow[1], lk.shadow[2], lk.sat);
        c.uC.value.set(lk.high[0], lk.high[1], lk.high[2], lk.contrast);
        c.uD.value.set(...this.gain); c.uE.value.set(...this.wash);
        this.seed = (this.seed + 7.31) % 311; c.uSeed.value = this.seed;
        c.uPx.value.set(1 / this.W, 1 / this.H);
        this.pass(m.comp, null);
        r.shadowMap.autoUpdate = auto;
        r.setRenderTarget(prev);
    }

    debug() { return { W: this.W, H: this.H, scale: this.scale, q: this.q, time: gfxGlobals.value[0] }; }
}
