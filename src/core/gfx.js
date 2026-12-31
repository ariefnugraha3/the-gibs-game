// mesin permukaan: semua material lambert/phong/standard memakai satu shader
// per-piksel (bevel semu, kotoran, goresan, kilap, pantulan, basah, kabut).
// murni visual; di harness tanpa ShaderChunk modul ini tidak berbuat apa-apa.

import { TEX, TEX_N, TEX_TILE, surfTex } from './surfaces.js';
import { lookTex } from './looktable.js';

const G = new Float32Array(4 * 11);
export const gfxGlobals = { value: G };
const noiseTex = { value: null };
let installed = false, lite = false;

export const setGfxLite = (v) => { lite = !!v; };
export const gfxReady = () => installed;
export const gfxNoise = () => noiseTex;

// Dunia yang digulirkan (Stage 5 dan 8): kendaraan diam, tanahnya yang bergeser.
// Tekstur bidang lebar memakai koordinat dunia, jadi tanah itu harus ditandai
// dengan `rideOn(obj, jalur)` supaya teksturnya ikut bergeser bersama bendanya.
// jalur 1..3 punya laju sendiri; `rideScroll` dipanggil dengan geseran per frame.
// jalur 4 untuk badan yang berjalan sendiri (kereta): tekstur menempel di badannya.
export function rideScroll(ch, dx) { const i = 39 + ch; G[i] = (G[i] + dx) % 4096; }
const rides = new WeakMap();
export function rideOn(root, ch) {
    if (!installed) return root;
    root.traverse(o => {
        const m = o.material;
        if (!m || Array.isArray(m) || m.isMeshBasicMaterial || m.transparent || (m.emissive && m.emissive.getHex())) return;
        let l = rides.get(m);
        if (!l) rides.set(m, l = []);
        if (!l[ch]) { l[ch] = m.clone(); l[ch].userData.ride = ch; }
        o.material = l[ch];
    });
    return root;
}

function buildNoise(S = 256) {
    let seed = 1337;
    const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    const layer = (cells) => {
        const g = new Float32Array(cells * cells);
        for (let i = 0; i < g.length; i++) g[i] = rnd();
        return (x, y) => {
            const fx = x / S * cells, fy = y / S * cells;
            const ix = fx | 0, iy = fy | 0;
            let tx = fx - ix, ty = fy - iy;
            tx = tx * tx * (3 - 2 * tx); ty = ty * ty * (3 - 2 * ty);
            const x1 = (ix + 1) % cells, y1 = (iy + 1) % cells;
            const a = g[iy * cells + ix], b = g[iy * cells + x1];
            const c = g[y1 * cells + ix], d = g[y1 * cells + x1];
            return a + (b - a) * tx + (c - a) * ty + (a - b - c + d) * tx * ty;
        };
    };
    const macro = [layer(4), layer(9), layer(19), layer(43)];
    const fine = [layer(37), layer(83), layer(128)];
    const hgt = new Float32Array(S * S), mac = new Float32Array(S * S);
    for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) {
        const i = y * S + x;
        mac[i] = macro[0](x, y) * 0.46 + macro[1](x, y) * 0.28 + macro[2](x, y) * 0.16 + macro[3](x, y) * 0.1;
        hgt[i] = fine[0](x, y) * 0.34 + fine[1](x, y) * 0.34 + fine[2](x, y) * 0.32;
    }
    // goresan logam tipis, membungkus di tepi supaya tetap berulang mulus
    for (let n = 0; n < 190; n++) {
        let x = rnd() * S, y = rnd() * S;
        const a = (rnd() < 0.7 ? 0.12 : 1.5) + (rnd() - 0.5) * 0.5, L = 10 + rnd() * 62, k = 0.18 + rnd() * 0.5;
        const dx = Math.cos(a), dy = Math.sin(a);
        for (let t = 0; t < L; t++) {
            const xi = ((x | 0) + S) % S, yi = ((y | 0) + S) % S;
            hgt[yi * S + xi] += k * Math.sin(Math.PI * t / L);
            x += dx; y += dy;
        }
    }
    const out = new Uint8Array(S * S * 4);
    const at = (x, y) => hgt[((y + S) % S) * S + ((x + S) % S)];
    const c8 = (v) => Math.max(0, Math.min(255, v * 255)) | 0;
    for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) {
        const i = y * S + x;
        out[i * 4] = c8((mac[i] - 0.22) * 1.75);
        out[i * 4 + 1] = c8(0.5 + (at(x - 1, y) - at(x + 1, y)) * 0.7);
        out[i * 4 + 2] = c8(0.5 + (at(x, y - 1) - at(x, y + 1)) * 0.7);
        out[i * 4 + 3] = c8(hgt[i] * 0.82);
    }
    const t = new THREE.DataTexture(out, S, S, THREE.RGBAFormat, THREE.UnsignedByteType);
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.magFilter = THREE.LinearFilter;
    t.minFilter = THREE.LinearMipmapLinearFilter;
    t.generateMipmaps = true;
    t.anisotropy = 4;
    t.needsUpdate = true;
    return t;
}

const VERT = /* glsl */`
#define GFX
#if defined( GFX_RIG ) || defined( GFX_PACK )
	#define GFX_LOOK
#endif
varying vec3 vViewPosition;
#ifndef FLAT_SHADED
	varying vec3 vNormal;
#endif
varying vec2 vGuv;
varying vec3 vTp;
varying vec3 vWp;
varying vec2 vGp;
uniform float uRd;
uniform vec4 uG[11];
#ifdef GFX_LOOK
	varying vec4 vC;
	varying vec4 vE;
	varying vec4 vS;
#endif
#ifdef GFX_PACK
	attribute vec2 look;
	uniform sampler2D uLk;
#endif
#include <common>
#include <uv_pars_vertex>
#include <uv2_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <uv2_vertex>
	#include <color_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#ifdef GFX_RIG
		vec3 gxSq = vec3( dot( boneMatX[ 0 ].xyz, boneMatX[ 0 ].xyz ), dot( boneMatX[ 1 ].xyz, boneMatX[ 1 ].xyz ), dot( boneMatX[ 2 ].xyz, boneMatX[ 2 ].xyz ) );
		objectNormal = mat3( boneMatX ) * ( objectNormal / max( gxSq, vec3( 1e-8 ) ) );
	#else
		#include <skinnormal_vertex>
	#endif
	#include <defaultnormal_vertex>
	#ifndef FLAT_SHADED
		vNormal = normalize( transformedNormal );
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	mat4 gxM = modelMatrix;
	vec3 gxOff = vec3( 0.0 );
	#ifdef USE_INSTANCING
		gxM = modelMatrix * instanceMatrix;
		gxOff = fract( instanceMatrix[ 3 ].xyz * 0.0137 ) * 97.0;
	#endif
	// dunia stage berada jauh dari titik nol: geser dulu supaya koordinat tekstur tetap presisi
	vec3 gxP = position;
	if ( abs( gxP.x ) > 6000.0 ) gxP.xz -= uG[ 1 ].xy;
	vTp = gxP * vec3( length( gxM[ 0 ].xyz ), length( gxM[ 1 ].xyz ), length( gxM[ 2 ].xyz ) ) + gxOff;
	#ifdef GFX_RIG
		vTp = position * sqrt( gxSq ) * length( modelMatrix[ 1 ].xyz ) + skinIndex.y * 13.7;
	#endif
	vWp = ( gxM * vec4( transformed, 1.0 ) ).xyz - vec3( uG[ 1 ].x, 0.0, uG[ 1 ].y );
	float gxR = uRd;
	vGuv = uv;
	#ifdef GFX_RIG
	{
		int gS = int( boneTextureSize ), gI = gS * gS - 3 * ( int( skinIndex.y ) + 1 );
		vC = texelFetch( boneTexture, ivec2( gI % gS, gI / gS ), 0 );
		vE = texelFetch( boneTexture, ivec2( ( gI + 1 ) % gS, ( gI + 1 ) / gS ), 0 );
		vS = texelFetch( boneTexture, ivec2( ( gI + 2 ) % gS, ( gI + 2 ) / gS ), 0 );
	}
	#endif
	#ifdef GFX_PACK
	{
		int gL = int( look.x + 0.5 ); ivec2 gA = ivec2( gL % 32 * 4, gL / 32 );
		vC = texelFetch( uLk, gA, 0 ); vE = texelFetch( uLk, gA + ivec2( 1, 0 ), 0 ); vS = texelFetch( uLk, gA + ivec2( 2, 0 ), 0 );
		gxR = texelFetch( uLk, gA + ivec2( 3, 0 ), 0 ).x;
	}
	#endif
	// tanah yang digulirkan membawa teksturnya sendiri
	if ( gxR > 3.5 ) vGp = vTp.xz;
	else vGp = vWp.xz + vec2( gxR > 2.5 ? uG[ 10 ].z : gxR > 1.5 ? uG[ 10 ].y : gxR > 0.5 ? uG[ 10 ].x : 0.0, 0.0 );
	#ifdef GFX_LOOK
		vC.rgb = pow( max( vC.rgb, vec3( 0.0 ) ), vec3( uG[ 5 ].w ) );
	#endif
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}
`;

const FRAG = /* glsl */`
#define GFX
#if defined( GFX_RIG ) || defined( GFX_PACK )
	#define GFX_LOOK
#endif
precision highp sampler2DArray;
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
uniform vec4 uG[11];
uniform vec4 uSf;
uniform vec3 uLy;
uniform sampler2D uNz;
uniform sampler2DArray uTx;
varying vec2 vGuv;
varying vec3 vTp;
varying vec3 vWp;
varying vec2 vGp;
#ifdef GFX_LOOK
	varying vec4 vC;
	varying vec4 vE;
	varying vec4 vS;
#endif
#include <common>
#include <packing>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <uv2_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <fog_pars_fragment>
float punctualLightIntensityToIrradianceFactor( const in float a, const in float b, const in float c ) { return 0.0; }
#include <lights_pars_begin>
varying vec3 vViewPosition;
#ifndef FLAT_SHADED
	varying vec3 vNormal;
#endif
#include <shadowmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
const float K = 1.0 / 1024.0;
#ifdef GFX_RIG
	const float RB = 0.22;
#else
	const float RB = 1.0;
#endif
const float RS[ TEX_N ] = float[ TEX_N ]( TEX_RS );

float gxSpec( vec3 N, vec3 V, vec3 L, float a2, float rk ) {
	vec3 H = normalize( L + V );
	float nh = saturate( dot( N, H ) );
	float lh = saturate( dot( L, H ) );
	float d = nh * nh * ( a2 - 1.0 ) + 1.00001;
	return min( a2 / ( d * d * max( 0.1, lh * lh ) * rk ), 24.0 );
}

void main() {
	#include <clipping_planes_fragment>
	vec4 diffuseColor = vec4( diffuse, opacity );
	vec3 totalEmissiveRadiance = emissive;
	vec4 sf = uSf;
	vec2 lyr = uLy.xy;
	#ifdef GFX_LOOK
		diffuseColor *= vC;
		totalEmissiveRadiance += vE.rgb;
		sf = vec4( fract( vE.w ), floor( vE.w ) * 0.1, vS.zw );
		lyr = vS.xy;
	#endif
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	vec3 N = normal;
	vec3 V = normalize( vViewPosition );
	vec3 alb = diffuseColor.rgb;
	#if ! defined( USE_MAP ) && ! defined( GFX_LOOK )
		alb = pow( max( alb, vec3( 0.0 ) ), vec3( uG[ 5 ].w ) );
	#endif
	float gloss = sf.x, metal = sf.y;
	vec3 dpx = - dFdx( vViewPosition ), dpy = - dFdy( vViewPosition );
	float edge = 0.0, cav = 0.0;
	vec2 faceSz = vec2( 0.0 );
	float faceUp = ( vec4( normal, 0.0 ) * viewMatrix ).y;
	vec2 ux = dFdx( vGuv ), uy = dFdy( vGuv );
	float det = ux.x * uy.y - ux.y * uy.x, idet = abs( det ) > 1e-10 ? 1.0 / det : 0.0;

	// bevel semu dari uv muka: memberi kilat tepi pada setiap kotak
	if ( idet != 0.0 ) {
		vec3 Tu = ( dpx * uy.y - dpy * ux.y ) * idet;
		vec3 Tv = ( dpy * ux.x - dpx * uy.x ) * idet;
		vec2 lu = vec2( length( Tu ), length( Tv ) );
		vec2 uvq = clamp( vGuv, 0.0, 1.0 );
		vec2 ed = min( uvq, 1.0 - uvq ) * lu;
		float sz = min( lu.x, lu.y ), px = max( abs( dpx.x ) + abs( dpx.y ), abs( dpy.x ) + abs( dpy.y ) );
		faceSz = vec2( sz, max( lu.x, lu.y ) );
		float bw = max( clamp( sz * 0.09, 0.06, 0.5 ), min( px * 1.15, sz * 0.22 ) );
		float big = ( 1.0 - smoothstep( 46.0, 110.0, sz ) ) * step( 0.001, sf.z );
		vec2 b = ( 1.0 - smoothstep( vec2( 0.0 ), vec2( bw ), ed ) ) * big;
		N = normalize( N + ( Tu / max( lu.x, 1e-5 ) * b.x * sign( uvq.x - 0.5 ) + Tv / max( lu.y, 1e-5 ) * b.y * sign( uvq.y - 0.5 ) ) * 0.85 * min( 1.0, sf.z * 2.0 ) );
		edge = max( b.x, b.y );
		vec2 c = ( 1.0 - smoothstep( vec2( bw * 1.4 ), vec2( bw * 3.4 ), ed ) ) * big;
		cav = max( c.x, c.y ) * ( 1.0 - edge );
	}

	// lapis bahan diproyeksikan pada bidang dominan; bidang datar lebar memakai
	// koordinat dunia supaya menyambung antar potongan
	vec3 tx = dFdx( vTp ), ty = dFdy( vTp ), gn = cross( tx, ty ), an = abs( gn );
	bool lvl = faceUp > 0.92 && lyr.y > - 0.5 && ( vWp.y - uG[ 1 ].z < 2.0 ? idet == 0.0 || faceSz.y > 20.0 : faceSz.x > 46.0 );
	int li = int( floor( ( lvl ? lyr.y : lyr.x ) + 0.5 ) );
	if ( lvl && li == 5 && vWp.y - uG[ 1 ].z >= 2.0 ) li = 3;
	bool car = li >= 24, pane = li == 25;
	if ( car ) li = - 1;
	vec2 tp, tdx, tdy;
	if ( lvl ) { vec3 wx = dFdx( vWp ), wy = dFdy( vWp ); tp = vGp; tdx = wx.xz; tdy = wy.xz; }
	else if ( an.y > max( an.x, an.z ) ) { tp = vTp.xz; tdx = tx.xz; tdy = ty.xz; }
	else if ( an.x > an.z ) { tp = vTp.zy; tdx = tx.zy; tdy = ty.zy; }
	else { tp = vTp.xy; tdx = tx.xy; tdy = ty.xy; }
	if ( li == 12 && ! lvl ) {
		// genteng: baris selalu tegak lurus arah turun air
		vec3 q = gn / max( length( gn ), 1e-12 ); float hz = max( length( q.xz ), 0.05 );
		vec2 c = vec2( - q.z, q.x ) / hz;
		tp = vec2( dot( vTp.xz, c ), vTp.y / hz ); tdx = vec2( dot( tx.xz, c ), tx.y / hz ); tdy = vec2( dot( ty.xz, c ), ty.y / hz );
	} else if ( li == 2 || li == 8 || li == 20 ) {
		// serat kayu, poles baja dan jendela mengikuti sisi panjang
		vec2 gu = ( tdx * uy.y - tdy * ux.y ) * idet, gv = ( tdy * ux.x - tdx * uy.x ) * idet, ex = abs( gu ) + abs( gv );
		bool sw = ex.y > ex.x * 1.15;
		if ( sw ) { tp = tp.yx; tdx = tdx.yx; tdy = tdy.yx; ex = ex.yx; gu = gu.yx; }
		if ( li == 20 ) {
			float t = abs( gu.y ) > ex.y * 0.5 ? vGuv.x : vGuv.y;
			if ( ex.y < 17.0 ) { tp.x += floor( ( tp.y - t * ex.y ) * 0.71 ) * 4.28; tp.y = t * 7.5; }
			if ( ex.y < 1.6 || ex.x < 5.0 ) li = - 1;
		}
	}
	float litK = 0.0;
	if ( li == 15 ) {
		// fasad: jendela dibagi utuh per muka gedung, sebagian menyala
		if ( an.y > max( an.x, an.z ) * 1.2 ) li = 3;
		else if ( idet != 0.0 ) {
			vec2 gu = ( tdx * uy.y - tdy * ux.y ) * idet, gv = ( tdy * ux.x - tdx * uy.x ) * idet, ex = abs( gu ) + abs( gv );
			bool sw = abs( gu.y ) > ex.y * 0.5;
			if ( ex.y < 13.0 || ex.x < 9.0 ) li = 4;
			else {
				vec2 q = sw ? vGuv.yx : vGuv, n = max( floor( ex / vec2( 17.0, 21.0 ) + 0.47 ), 1.0 ), c = q * n;
				vec2 sg = sw ? vec2( sign( gv.x ), sign( gu.y ) ) : vec2( sign( gu.x ), sign( gv.y ) );
				vec2 ctr = tp + ( floor( c ) + 0.5 - c ) * ex / n * sg;
				float th = 0.74 - 0.42 * sf.z;
				litK = smoothstep( th, th + 0.05, textureLod( uNz, ctr * 0.0043 + 0.17, 0.0 ).a ) * step( 0.01, sf.z );
				tp = vec2( c.x * sg.x, c.y ) * 0.5 / RS[ 15 ];
			}
		}
		sf.z = 0.0;
		// gedung terbakar: hanya jendelanya yang menyala, atap dan listnya tidak
		if ( li != 15 ) totalEmissiveRadiance *= 0.03;
	}
	vec4 n0 = texture2D( uNz, tp * 12.0 * K );
	vec4 t = vec4( 0.5 );
	if ( li >= 0 ) t = texture( uTx, vec3( tp * RS[ li ], float( li ) ) );
	#ifndef GFX_LITE
	if ( li >= 0 ) {
		float dd = tdx.x * tdy.y - tdx.y * tdy.x;
		if ( abs( dd ) > 1e-10 ) {
			dd = 1.0 / dd;
			vec2 nn = t.rg * 2.0 - 1.0;
			N = normalize( N + ( dpx * ( tdy.y * nn.x - tdy.x * nn.y ) + dpy * ( tdx.x * nn.y - tdx.y * nn.x ) ) * dd * uLy.z * RB );
		}
	}
	#endif
	float tone = t.b * 2.0;
	#ifdef USE_MAP
		tone = mix( 1.0, tone, 0.45 );
	#endif
	#ifdef GFX_RIG
		tone = mix( 1.0, tone, 0.6 );
	#endif
	gloss += ( t.a - 0.5 ) * 0.8;
	if ( li == 20 ) {
		float fr = 1.0 - smoothstep( 0.04, 0.09, t.b );
		totalEmissiveRadiance *= tone;
		alb = mix( alb, vec3( 0.13 ), fr ); gloss = mix( 0.92, 0.45, fr ); tone = 1.0;
	} else if ( li == 15 ) {
		float gl = smoothstep( 0.5, 0.57, t.a );
		alb = mix( alb, vec3( 0.075, 0.085, 0.095 ), gl );
		if ( emissive.r > 0.3 ) {
			alb *= 0.42;
			totalEmissiveRadiance = emissive * ( gl * smoothstep( 0.25, 0.7, n0.r ) * 1.5 + 0.05 * n0.a );
		} else totalEmissiveRadiance += vec3( 1.0, 0.6, 0.26 ) * litK * gl * ( 0.16 + t.b * 1.5 );
	}
	if ( li == 13 || li == 16 ) alb = mix( alb, dot( alb, vec3( 0.33 ) ) * vec3( 1.06, 1.0, 0.62 ), 0.3 );
	else if ( li == 17 ) alb = mix( alb, dot( alb, vec3( 0.33 ) ) * vec3( 1.02, 0.92, 0.8 ), 0.6 );
	alb *= tone;
	#ifndef GFX_RIG
	if ( lvl ) {
		vec2 wp = vGp;
		vec4 nm = texture2D( uNz, wp * 5.0 * K );
		if ( li != 21 && li != 7 ) { int ml = li == 13 || li == 14 || li == 5 ? li : 4; alb *= mix( 1.0, texture( uTx, vec3( vec2( wp.y, - wp.x ) * RS[ ml ] * 0.25, float( ml ) ) ).b * 2.0, 0.45 ); }
		if ( li == 3 ) {
			// lantai pelat beton: nat dan beda warna tiap pelat
			vec2 cell = wp * 24.0 * K, id = floor( cell ), f = abs( fract( cell ) - 0.5 ) * 42.667;
			float jd = 21.333 - max( f.x, f.y ), fw = max( abs( tdx.x ) + abs( tdx.y ), abs( tdy.x ) + abs( tdy.y ) );
			float h = fract( sin( dot( mod( id, 24.0 ), vec2( 41.3, 289.1 ) ) ) * 43758.5 ), joint = 1.0 - smoothstep( 0.16, 0.3 + fw, jd );
			alb *= ( 0.92 + 0.16 * h ) * ( 1.0 - 0.42 * joint );
			gloss += 0.14 * ( h - 0.4 ) - joint * 0.3;
		} else if ( li == 5 ) {
			vec2 pc = wp * 18.0 * K, pi = mod( floor( pc ), 18.0 ), pf = abs( fract( pc ) - 0.5 );
			float ph = fract( sin( dot( pi, vec2( 12.98, 78.23 ) ) ) * 43758.5 );
			vec2 ps = vec2( 0.16 + 0.24 * ph, 0.12 + 0.2 * fract( ph * 7.3 ) );
			float pt = step( 0.8, ph ) * step( pf.x, ps.x ) * step( pf.y, ps.y );
			alb *= ( 0.8 + 0.42 * nm.r ) * ( 1.0 - 0.22 * pt );
			gloss += 0.1 * pt + 0.12 * ( nm.r - 0.5 );
		} else if ( li == 13 ) {
			float cl = n0.r * 0.5 + nm.r * 0.5;
			alb = mix( alb * vec3( 0.6, 0.78, 0.55 ), alb * vec3( 1.3, 1.16, 0.74 ), smoothstep( 0.25, 0.72, cl ) );
			float dirt = smoothstep( 0.62, 0.8, nm.r + ( t.b - 0.5 ) * 0.4 );
			alb = mix( alb, vec3( 0.105, 0.07, 0.042 ) * tone, dirt * 0.7 );
			gloss = 0.18;
		} else if ( li == 14 ) { alb = mix( alb, vec3( dot( alb, vec3( 0.33 ) ) ), 0.42 ) * ( 0.8 + 0.42 * nm.r ); gloss = 0.16; }
		else if ( li == 21 ) {
			vec2 w1 = texture( uTx, vec3( wp * RS[ 21 ] + uG[ 0 ].x * vec2( 0.02, 0.013 ), 21.0 ) ).rg;
			vec2 w2 = texture( uTx, vec3( wp.yx * RS[ 21 ] * 2.0 - uG[ 0 ].x * vec2( 0.017, 0.026 ), 21.0 ) ).rg;
			vec2 wv = w1 + w2 - 1.0;
			N = normalize( normal + ( viewMatrix * vec4( wv.x, 0.0, wv.y, 0.0 ) ).xyz * 0.6 );
			alb *= 0.55 + 0.7 * nm.r;
			gloss = 0.93; metal = 0.0;
		}
	}
	#endif
	if ( car ) {
		// cat mobil: butir logam halus dan debu jalan yang naik dari bawah
		#ifdef GFX_RIG
			float hg = ( vWp.y - uG[ 1 ].z ) / 7.0;
		#else
			float hg = vTp.y / 7.0;
		#endif
		alb *= pane ? 0.34 : 0.93 + 0.14 * texture2D( uNz, tp * 190.0 * K ).r;
		float dust = smoothstep( 0.85, 0.08, hg + ( n0.r - 0.5 ) * 0.7 ) * step( - 0.4, hg ) * sf.w * ( pane ? 0.5 : 1.0 );
		alb = mix( alb, vec3( 0.15, 0.118, 0.086 ), dust * 0.6 );
		gloss -= dust * 0.45;
	}
	float grime = smoothstep( 0.42, 0.86, n0.r + ( t.b - 0.5 ) * 0.3 ) * sf.w;
	alb *= 1.0 - grime * 0.36;
	alb = mix( alb, alb * vec3( 0.82, 0.74, 0.66 ), grime * 0.6 );
	alb *= 1.0 - cav * 0.22 * sf.w;
	float wear = edge * smoothstep( 0.24, 0.6, n0.a * 0.7 + n0.r * 0.35 ) * sf.z;
	alb = mix( alb, alb * 1.55 + 0.05, wear );
	gloss = clamp( gloss + wear * 0.2 - grime * 0.2, 0.03, 0.96 );

	vec3 wN = normalize( ( vec4( N, 0.0 ) * viewMatrix ).xyz );
	float up = wN.y;

	// genangan & lapisan basah pada permukaan datar
	#ifndef GFX_RIG
		float wet = uG[ 0 ].y;
		if ( wet > 0.001 && up > 0.6 ) {
			float w0 = texture2D( uNz, vGp * 4.0 * K ).r;
			float pud = smoothstep( 0.60 - wet * 0.2, 0.72 - wet * 0.12, w0 + ( t.b - 0.5 ) * 0.1 ) * smoothstep( 0.6, 0.95, up );
			float film = wet * 0.55;
			alb *= 1.0 - 0.42 * max( film, pud );
			gloss = mix( gloss, 0.62, film );
			gloss = mix( gloss, 0.9, pud );
			metal *= 1.0 - pud;
			if ( pud > 0.02 ) {
				vec2 rp = texture2D( uNz, vGp * 92.0 * K + vec2( uG[ 0 ].x * 0.05, - uG[ 0 ].x * 0.037 ) ).gb * 2.0 - 1.0;
				vec3 wv = normalize( ( viewMatrix * vec4( rp.x * ( 0.03 + 0.14 * uG[ 8 ].w ), 1.0, rp.y * ( 0.03 + 0.14 * uG[ 8 ].w ), 0.0 ) ).xyz );
				N = normalize( mix( N, wv, pud ) );
				wN = normalize( ( vec4( N, 0.0 ) * viewMatrix ).xyz );
			}
		}
	#endif

	float rough = 1.0 - gloss * 0.93;
	float a2 = rough * rough; a2 = max( a2 * a2, 0.0006 );
	// kilap dilebarkan saat normal berubah cepat antar piksel, agar tidak berkerlip
	vec3 nx = dFdx( N ), ny = dFdy( N );
	a2 = min( 1.0, a2 + min( ( dot( nx, nx ) + dot( ny, ny ) ) * 0.5, 0.22 ) );
	float rk = rough * 4.0 + 2.0;
	float nv = saturate( abs( dot( N, V ) ) + 1e-4 );
	vec3 F0 = mix( vec3( 0.045 ), alb * 1.35, metal );
	vec3 dif = alb * ( 1.0 - metal * 0.62 );
	vec3 cDif = vec3( 0.0 ), cSpc = vec3( 0.0 );
	vec3 P = - vViewPosition;

	#if NUM_DIR_LIGHTS > 0
	{
		vec3 L = directionalLights[ 0 ].direction;
		float nl = saturate( dot( N, L ) );
		float sh = 1.0;
		#if defined( USE_SHADOWMAP ) && NUM_DIR_LIGHT_SHADOWS > 0
			if ( receiveShadow && nl > 0.0 ) sh = getShadow( directionalShadowMap[ 0 ], directionalLightShadows[ 0 ].shadowMapSize, directionalLightShadows[ 0 ].shadowBias, directionalLightShadows[ 0 ].shadowRadius, vDirectionalShadowCoord[ 0 ] );
		#endif
		float cl = uG[ 0 ].z;
		if ( cl > 0.001 ) sh *= 1.0 - cl * smoothstep( 0.38, 0.66, texture2D( uNz, vWp.xz * K + uG[ 0 ].x * vec2( 0.0046, 0.0021 ) ).r );
		vec3 lc = directionalLights[ 0 ].color * uG[ 3 ].rgb * nl * sh;
		cDif += lc; cSpc += lc * gxSpec( N, V, L, a2, rk );
	}
	#endif
	#if NUM_DIR_LIGHTS > 1
	{
		vec3 L = directionalLights[ 1 ].direction;
		vec3 lc = directionalLights[ 1 ].color * uG[ 3 ].w * saturate( dot( N, L ) );
		cDif += lc;
		#ifndef GFX_FAST
			cSpc += lc * gxSpec( N, V, L, a2, rk );
		#endif
	}
	#endif
	#if NUM_POINT_LIGHTS > 0
	#ifdef GFX_FAST
		// satu kilap gabungan untuk semua lampu: arah = rata-rata berbobot
		vec3 dL = vec3( 0.0 ), dC = vec3( 0.0 );
	#endif
	for ( int i = 0; i < NUM_POINT_LIGHTS; i ++ ) {
		vec3 L = pointLights[ i ].position - P;
		float d2 = dot( L, L ), cd = pointLights[ i ].distance;
		if ( d2 < cd * cd ) {
			float id = inversesqrt( max( d2, 1e-4 ) );
			float at = 1.0 - d2 * id / cd;
			at *= at * ( 0.55 + uG[ 7 ].w / ( 1.0 + d2 * 0.0011 ) );
			L *= id;
			float nl = max( dot( N, L ), 0.0 );
			vec3 lc = pointLights[ i ].color * at * nl;
			cDif += lc;
			#ifdef GFX_FAST
				dL += L * ( lc.r + lc.g + lc.b ); dC += lc;
			#else
				if ( nl > 0.0 ) cSpc += lc * gxSpec( N, V, L, a2, rk );
			#endif
		}
	}
	#ifdef GFX_FAST
		float dk = dot( dL, dL );
		if ( dk > 1e-6 ) cSpc += dC * gxSpec( N, V, dL * inversesqrt( dk ), a2, rk );
	#endif
	#endif

	float contact = 1.0;
	#ifndef GFX_RIG
		contact = mix( 1.0, smoothstep( -1.0, 7.0, vWp.y - uG[ 1 ].z ), uG[ 2 ].w * ( 1.0 - smoothstep( 0.4, 0.8, abs( up ) ) ) * step( - 3.0, vWp.y - uG[ 1 ].z ) );
	#endif
	vec3 amb = ambientLightColor;
	#if NUM_HEMI_LIGHTS > 0
		amb += mix( hemisphereLights[ 0 ].groundColor, hemisphereLights[ 0 ].skyColor, 0.5 * dot( N, hemisphereLights[ 0 ].direction ) + 0.5 );
	#endif
	amb *= uG[ 2 ].rgb * contact * ( 1.0 - cav * 0.25 );
	#ifdef GFX_RIG
		amb *= uG[ 8 ].x;
	#endif

	// lingkungan semu: langit atas, cakrawala, pantulan lantai
	vec3 R = reflect( - V, N );
	float wRy = dot( vec4( R, 0.0 ), viewMatrix[ 1 ] );
	vec3 env = mix( uG[ 4 ].rgb, uG[ 5 ].rgb, smoothstep( - 0.25, 0.75, wRy + ( n0.r - 0.5 ) * 0.25 ) );
	env += uG[ 5 ].rgb * 1.6 * smoothstep( 0.86, 1.0, 1.0 - abs( wRy - 0.22 ) );
	if ( car ) {
		// lapis bening: garis cakrawala tegas dan bayangan kota yang bergeser di bodi
		vec3 wR = ( vec4( R, 0.0 ) * viewMatrix ).xyz;
		vec2 q = texture2D( uNz, ( wR.xz / ( abs( wR.y ) + 0.45 ) * 34.0 + vWp.xz * 0.7 ) * K ).ra;
		float sky = smoothstep( - 0.05, 0.12, wR.y - 0.14 + ( q.x - 0.5 ) * 1.1 );
		env = mix( uG[ 4 ].rgb * 0.5, uG[ 5 ].rgb * mix( 1.7, 0.75, saturate( wR.y ) ), sky ) * ( 0.55 + 0.9 * smoothstep( 0.4, 0.62, q.y ) );
	}
	float fr = 1.0 - nv; fr *= fr * fr;
	vec3 Fe = F0 + max( vec3( gloss ) - F0, vec3( 0.0 ) ) * fr;
	if ( car ) Fe += pane ? 0.17 : 0.09;
	vec3 spcEnv = env * Fe * uG[ 4 ].w * ( 0.25 + 0.75 * gloss ) * mix( 0.6, 1.0, contact );

	// cahaya lembut yang mengikuti pemain, supaya ia terbaca di stage gelap
	if ( uG[ 9 ].w > 0.001 ) {
		vec3 hv = uG[ 9 ].xyz - vWp;
		float hk = saturate( 1.0 - dot( hv, hv ) * 0.00009 );
		hk *= hk * uG[ 9 ].w;
		#ifdef GFX_RIG
			hk *= 0.4;
		#endif
		cDif += vec3( 1.0, 0.84, 0.62 ) * hk * ( 0.3 + 0.7 * saturate( dot( wN, normalize( hv ) ) ) );
	}

	cSpc *= mix( F0, vec3( 1.0 ), fr * 0.4 );
	cSpc /= 1.0 + 0.6 * max( cSpc.r, max( cSpc.g, cSpc.b ) );
	vec3 col = dif * ( cDif + amb ) + cSpc + spcEnv;
	#ifdef GFX_RIG
		col += uG[ 5 ].rgb * fr * uG[ 8 ].z * saturate( up * 0.6 + 0.65 );
	#else
		col += env * alb * fr * 0.7;
	#endif
	col += totalEmissiveRadiance * uG[ 1 ].w;
	gl_FragColor = vec4( col, diffuseColor.a );
	#include <tonemapping_fragment>
	#include <encodings_fragment>
	#ifdef USE_FOG
		float ff = smoothstep( fogNear, fogFar, fogDepth );
		vec3 fc = fogColor;
		#if NUM_DIR_LIGHTS > 0
			float sd = saturate( dot( - V, directionalLights[ 0 ].direction ) );
			fc += uG[ 7 ].rgb * sd * sd * sd;
		#endif
		float mist = uG[ 0 ].w;
		if ( mist > 0.001 ) {
			float h = max( vWp.y - uG[ 1 ].z, 0.0 );
			float m0 = texture2D( uNz, vWp.xz * 2.0 * K + uG[ 0 ].x * vec2( 0.0052, - 0.0033 ) ).r;
			#ifdef GFX_FAST
				float m1 = m0;
			#else
				float m1 = texture2D( uNz, vWp.xz * 6.0 * K - uG[ 0 ].x * vec2( 0.0041, 0.0062 ) ).r;
			#endif
			float mk = mist * exp( - h * uG[ 6 ].w ) * smoothstep( 0.30, 0.85, m0 * 0.65 + m1 * 0.45 );
			gl_FragColor.rgb = mix( gl_FragColor.rgb, uG[ 6 ].rgb, saturate( mk ) );
		}
		gl_FragColor.rgb = mix( gl_FragColor.rgb, fc, ff );
	#endif
	#include <premultiplied_alpha_fragment>
}
`.replace(/TEX_RS/, TEX_TILE.map(s => (Math.round(1024 / s) / 1024).toFixed(8)).join(', ')).replace(/TEX_N/g, String(TEX_N));

function hsl(c) {
    const { r, g, b } = c, mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn, l = (mx + mn) / 2;
    const s = d < 1e-5 ? 0 : d / (1 - Math.abs(2 * l - 1) || 1);
    let h = 0;
    if (d > 1e-5) h = (mx === r ? ((g - b) / d + 6) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4) / 6;
    return [h, s, l];
}

// sifat permukaan ditebak dari warna & tipe; material boleh menimpa lewat userData.surf
// [kilap, logam, aus/bevel, kotor]
export function surfaceOf(m) {
    if (m.userData && m.userData.surf) return m.userData.surf;
    const [h, s, l] = m.color ? hsl(m.color) : [0, 0, 0.5];
    let gloss = 0.4, metal = 0.12, wear = 0.55, grime = 0.55;
    if (s < 0.24) { metal = l < 0.62 ? 0.5 : 0.12; gloss = l < 0.62 ? 0.52 : 0.42; }
    else if (h > 0.17 && h < 0.46) { gloss = 0.2; metal = 0; wear = 0; grime = 0.35; }
    else if (h < 0.12 && l < 0.42) { gloss = 0.26; metal = 0.05; wear = 0.35; }
    if (m.isMeshStandardMaterial) { gloss = 1 - m.roughness; metal = m.metalness; }
    else if (m.isMeshPhongMaterial) gloss = Math.min(0.75, 0.24 + (m.shininess || 0) / 130);
    if (m.map) { metal = 0; wear = 0.12; gloss = Math.min(gloss, 0.34); grime = 0.4; }
    if (m.flatShading) { wear = 0; }
    if (m.transparent) { wear = Math.min(wear, 0.2); grime *= 0.4; gloss = Math.max(gloss, 0.62); }
    const q = MATTE[layersOf(m)[0]];
    if (q) { gloss = q[0]; metal = q[1]; if (q[2] !== undefined) wear = q[2]; }
    return [gloss, metal, wear, grime];
}
// bahan yang pasti bukan logam mengkilap, apa pun warnanya
const MATTE = {
    [TEX.concrete]: [0.3, 0], [TEX.plaster]: [0.3, 0], [TEX.asphalt]: [0.3, 0], [TEX.paver]: [0.3, 0],
    [TEX.wood]: [0.3, 0], [TEX.fabric]: [0.18, 0, 0.1], [TEX.rubber]: [0.34, 0], [TEX.roof]: [0.3, 0], [TEX.leaf]: [0.3, 0, 0],
    [TEX.bark]: [0.16, 0, 0], [TEX.cloth]: [0.2, 0, 0.12], [TEX.brick]: [0.24, 0], [TEX.facade]: [0.3, 0, 0.2], [TEX.grass]: [0.2, 0, 0], [TEX.soil]: [0.16, 0, 0],
};

// pola bidang mendatar yang lebar: 1 beton, 2 aspal, 3 rumput, 4 tanah, 5 air, 0 polos
export function kindOf(m) {
    if (m.userData && m.userData.kind !== undefined) return m.userData.kind;
    if (m.map || m.transparent || !m.color) return 0;
    const { r, g, b } = m.color, mx = Math.max(r, g, b), [, s, l] = hsl(m.color);
    if (g === mx && s > 0.16) return 3;
    if (b === mx && s > 0.34) return 0;
    if (s < 0.3) return l < 0.36 ? 2 : 1;
    return r === mx && l < 0.5 ? 4 : 1;
}
const TOP = [-1, TEX.concrete, TEX.asphalt, TEX.grass, TEX.soil, TEX.water];
const BY_HEX = {
    0x161618: TEX.rubber, 0x6b4a29: TEX.wood, 0x8a8378: TEX.concrete, 0x3a4046: TEX.panel, 0x23262b: TEX.paint,
    0x7c848c: TEX.steel, 0xb8b2a6: TEX.plaster, 0xd8d2c4: TEX.paint, 0x3e6b2a: TEX.leaf,
};
const id = (v) => typeof v === 'string' ? TEX[v] : v;

// lapis tekstur [sisi, bidang datar lebar]. material memilih sendiri lewat
// userData.tex / userData.top; selain itu ditebak dari token warnanya
export function layersOf(m) {
    const u = m.userData || {}, c = m.color;
    let a = u.tex === undefined ? undefined : id(u.tex), top = u.top === undefined ? undefined : id(u.top);
    const em = m.isMeshBasicMaterial ? c : m.emissive;
    const ei = m.isMeshBasicMaterial ? (m.toneMapped === false ? 1 : 0) : m.emissiveIntensity === undefined ? 1 : m.emissiveIntensity;
    if (a === undefined && em && ei * Math.max(em.r, em.g, em.b) > 0.22 && em.r > em.b * 1.12 && em.g > em.r * 0.6 && em.b > em.r * 0.3) a = TEX.window;
    // kaca jendela: warna layar mati tanpa pijar, atau berpijar hangat
    if (a === undefined && !m.isMeshBasicMaterial && c && c.getHex && c.getHex() === 0x0d2320 && (!em || em.r >= em.b)) a = TEX.window;
    if (a === undefined && !m.isMeshBasicMaterial && c) {
        a = BY_HEX[c.getHex ? c.getHex() : -1];
        if (a === undefined) {
            const [h, s, l] = hsl(c);
            if (s < 0.22) a = c.r > c.b + 0.012 ? (l < 0.12 ? TEX.paint : l < 0.6 ? TEX.concrete : TEX.plaster) : l < 0.12 ? TEX.paint : l < 0.42 ? TEX.panel : TEX.steel;
            else if (h > 0.17 && h < 0.46 && s > 0.16) a = TEX.leaf;
            else if (h > 0.05 && h < 0.13 && l < 0.42 && s < 0.6) a = TEX.wood;
            else a = TEX.paint;
        }
    }
    if (m.map && u.tex === undefined) a = -1;
    if (a === undefined) a = -1;
    if (top === undefined) { top = m.isMeshBasicMaterial || a === TEX.window ? -1 : u.tex !== undefined && u.kind === undefined ? a : TOP[kindOf(m)]; if (top < 0) top = a; }
    return [a, top];
}

let bump = 1, fast = false;
export const setGfxDetail = (b, f) => { bump = b; fast = !!f; };

function surfHook(shader) {
    const u = this.userData || {}, pre = (u.pack ? '#define GFX_PACK\n' : '') + (lite ? '#define GFX_LITE\n#define GFX_FAST\n' : fast ? '#define GFX_FAST\n' : '');
    shader.vertexShader = pre + VERT;
    shader.fragmentShader = pre + FRAG;
    const s = surfaceOf(this), l = layersOf(this);
    if (!this.isMeshLambertMaterial) Object.assign(shader.uniforms, {
        specular: { value: new THREE.Color() }, shininess: { value: 30 }, roughness: { value: 1 }, metalness: { value: 0 },
        roughnessMap: { value: null }, metalnessMap: { value: null }, bumpMap: { value: null }, bumpScale: { value: 1 },
        normalMap: { value: null }, normalScale: { value: new THREE.Vector2(1, 1) },
        displacementMap: { value: null }, envMapIntensity: { value: 1 },
    });
    shader.uniforms.uG = gfxGlobals;
    shader.uniforms.uNz = noiseTex;
    shader.uniforms.uTx = surfTex;
    shader.uniforms.uLk = lookTex;
    shader.uniforms.uLy = { value: new THREE.Vector3(l[0], l[1], bump) };
    shader.uniforms.uRd = { value: u.ride || 0 };
    shader.uniforms.uSf = { value: new THREE.Vector4(s[0], s[1], s[2], s[3]) };
}

// material pijar (toneMapped:false) dinaikkan ke rentang hdr agar bloom menangkapnya
function basicHook(shader) {
    shader.uniforms.uGk = { value: this.toneMapped === false ? 1.9 : 1 };
    shader.fragmentShader = 'uniform float uGk;\n' + shader.fragmentShader.replace(
        'gl_FragColor = vec4( outgoingLight, diffuseColor.a );',
        'gl_FragColor = vec4( outgoingLight * uGk, diffuseColor.a );');
}

// Matriks lokal hanya disusun ulang bila posisi/rotasi/skala/induk berubah.
// Ribuan dekor statis per dunia jadi cukup dibandingkan, tidak dihitung ulang.
function lazyMatrices() {
    const O = THREE.Object3D.prototype;
    O.updateMatrixWorld = function (force) {
        if (this.matrixAutoUpdate) {
            const p = this.position, q = this.quaternion, s = this.scale, c = this._trs;
            if (!c) {
                this._trs = [p.x, p.y, p.z, q._x, q._y, q._z, q._w, s.x, s.y, s.z];
                this.updateMatrix();
            } else if (c[0] !== p.x || c[1] !== p.y || c[2] !== p.z || c[3] !== q._x || c[4] !== q._y
                || c[5] !== q._z || c[6] !== q._w || c[7] !== s.x || c[8] !== s.y || c[9] !== s.z) {
                c[0] = p.x; c[1] = p.y; c[2] = p.z; c[3] = q._x; c[4] = q._y; c[5] = q._z; c[6] = q._w;
                c[7] = s.x; c[8] = s.y; c[9] = s.z;
                this.updateMatrix();
            }
        }
        if (this._mp !== this.parent) { this._mp = this.parent; force = true; }
        if (this.matrixWorldNeedsUpdate || force) {
            if (this.parent === null) this.matrixWorld.copy(this.matrix);
            else this.matrixWorld.multiplyMatrices(this.parent.matrixWorld, this.matrix);
            this.matrixWorldNeedsUpdate = false;
            force = true;
        }
        const ch = this.children;
        for (let i = 0, l = ch.length; i < l; i++) ch[i].updateMatrixWorld(force);
    };
}

// phong dan standard memakai shader yang sama dengan lambert, jadi keduanya
// didaftarkan sebagai lambert: satu set program, bukan tiga. peta normal dilepas
// karena relief sudah datang dari lapis tekstur bahan.
function oneLook(name) {
    const fix = (m) => { m.type = 'MeshLambertMaterial'; m.defines = undefined; m.normalMap = null; m.normalMapType = -1; m.combine = 0; return m; };
    THREE[name] = class extends THREE[name] {
        constructor(params) { super(params); fix(this); }
        copy(src) { return fix(super.copy(src)); }
    };
}

// shader ini butuh webgl2 (tekstur berlapis); tanpa itu jalur lama three dipakai
function hasGL2() {
    if (typeof document === 'undefined' || typeof WebGL2RenderingContext === 'undefined') return false;
    try {
        const gl = document.createElement('canvas').getContext('webgl2');
        if (!gl) return false;
        const x = gl.getExtension('WEBGL_lose_context');
        if (x) x.loseContext();
        return true;
    } catch { return false; }
}

export function installGfx() {
    if (installed || typeof THREE === 'undefined' || !THREE.ShaderChunk || !THREE.DataTexture || !hasGL2()) return false;
    installed = true;
    noiseTex.value = buildNoise();
    lazyMatrices();
    const KEY = 'gfx-surf', KEYB = 'gfx-basic';
    oneLook('MeshPhongMaterial');
    oneLook('MeshStandardMaterial');
    for (const K of ['MeshLambertMaterial', 'MeshPhongMaterial', 'MeshStandardMaterial']) {
        const p = THREE[K].prototype;
        p.onBeforeCompile = surfHook;
        p.customProgramCacheKey = function () { return this.userData && this.userData.pack ? KEY + 'p' : KEY; };
    }
    // r128 tak mengenal flatShading pada lambert; shader ini mengenalnya
    THREE.MeshLambertMaterial.prototype.flatShading = false;
    THREE.MeshBasicMaterial.prototype.onBeforeCompile = basicHook;
    THREE.MeshBasicMaterial.prototype.customProgramCacheKey = () => KEYB;
    // semua SkinnedMesh di game ini rig gabungan kaku: satu tulang per titik,
    // 4 ketuk tekstur alih-alih 16
    THREE.ShaderChunk.skinbase_vertex = '#ifdef USE_SKINNING\n\tmat4 boneMatX = getBoneMatrix( skinIndex.x );\n#endif\n';
    THREE.ShaderChunk.skinning_vertex = '#ifdef USE_SKINNING\n\ttransformed = ( boneMatX * vec4( transformed, 1.0 ) ).xyz;\n#endif\n';
    THREE.ShaderChunk.skinnormal_vertex = '#ifdef USE_SKINNING\n\tobjectNormal = mat3( boneMatX ) * objectNormal;\n#endif\n';
    // bayangan: 5 ketuk pcf bilinear murah menggantikan 17 ketuk bawaan
    THREE.ShaderChunk.shadowmap_pars_fragment = THREE.ShaderChunk.shadowmap_pars_fragment.replace(
        /#if defined\( SHADOWMAP_TYPE_PCF \)[\s\S]*?#elif defined\( SHADOWMAP_TYPE_PCF_SOFT \)/,
        `#if defined( SHADOWMAP_TYPE_PCF )
			vec2 texelSize = vec2( 1.0 ) / shadowMapSize;
			vec2 uv = shadowCoord.xy;
			vec2 f = fract( uv * shadowMapSize + 0.5 );
			uv -= f * texelSize;
			float s00 = texture2DCompare( shadowMap, uv, shadowCoord.z );
			float s10 = texture2DCompare( shadowMap, uv + vec2( texelSize.x, 0.0 ), shadowCoord.z );
			float s01 = texture2DCompare( shadowMap, uv + vec2( 0.0, texelSize.y ), shadowCoord.z );
			float s11 = texture2DCompare( shadowMap, uv + texelSize, shadowCoord.z );
			shadow = mix( mix( s00, s10, f.x ), mix( s01, s11, f.x ), f.y );
		#elif defined( SHADOWMAP_TYPE_PCF_SOFT )`);
    return true;
}
