// mesin permukaan: semua material lambert/phong/standard memakai satu shader
// per-piksel (bevel semu, kotoran, goresan, kilap, pantulan, basah, kabut).
// murni visual; di harness tanpa ShaderChunk modul ini tidak berbuat apa-apa.

const G = new Float32Array(4 * 10);
export const gfxGlobals = { value: G };
const noiseTex = { value: null };
let installed = false, lite = false;

export const setGfxLite = (v) => { lite = !!v; };
export const gfxReady = () => installed;
export const gfxNoise = () => noiseTex;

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
varying vec3 vViewPosition;
#ifndef FLAT_SHADED
	varying vec3 vNormal;
#endif
varying vec2 vGuv;
varying vec3 vTp;
varying vec3 vWp;
uniform vec4 uG[10];
#ifdef GFX_RIG
	varying vec4 vRigC;
	varying vec4 vRigE;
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
	vTp = position * vec3( length( gxM[ 0 ].xyz ), length( gxM[ 1 ].xyz ), length( gxM[ 2 ].xyz ) ) + gxOff;
	#ifdef GFX_RIG
		vTp = position * sqrt( gxSq ) * length( modelMatrix[ 1 ].xyz ) + skinIndex.y * 13.7;
	#endif
	vWp = ( gxM * vec4( transformed, 1.0 ) ).xyz - vec3( uG[ 1 ].x, 0.0, uG[ 1 ].y );
	vGuv = uv;
	#ifdef GFX_RIG
		{
			float gxS = float( boneTextureSize );
			float gxI = gxS * gxS - 2.0 * ( skinIndex.y + 1.0 );
			vec2 gxA = vec2( mod( gxI, gxS ), floor( gxI / gxS ) );
			vec2 gxB = vec2( mod( gxI + 1.0, gxS ), floor( ( gxI + 1.0 ) / gxS ) );
			vRigC = texture2D( boneTexture, ( gxA + 0.5 ) / gxS );
			vRigE = texture2D( boneTexture, ( gxB + 0.5 ) / gxS );
		}
	#endif
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}
`;

const FRAG = /* glsl */`
#define GFX
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
uniform vec4 uG[10];
uniform vec4 uSf;
uniform float uKd;
uniform sampler2D uNz;
varying vec2 vGuv;
varying vec3 vTp;
varying vec3 vWp;
#ifdef GFX_RIG
	varying vec4 vRigC;
	varying vec4 vRigE;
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
	#ifdef GFX_RIG
		diffuseColor = vRigC;
		totalEmissiveRadiance = vRigE.rgb;
		sf = vec4( fract( vRigE.w ), floor( vRigE.w ) * 0.1, uSf.z, uSf.w );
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
	#ifndef USE_MAP
		alb = pow( max( alb, vec3( 0.0 ) ), vec3( uG[ 5 ].w ) );
	#endif
	float gloss = sf.x, metal = sf.y;
	vec3 dpx = - dFdx( vViewPosition ), dpy = - dFdy( vViewPosition );
	float px = max( length( dpx ), length( dpy ) );
	float edge = 0.0, cav = 0.0, faceSz = 0.0;
	float faceUp = ( vec4( normal, 0.0 ) * viewMatrix ).y;

	// bevel semu dari uv muka: memberi kilat tepi pada setiap kotak
	{
		vec2 ux = dFdx( vGuv ), uy = dFdy( vGuv );
		float det = ux.x * uy.y - ux.y * uy.x;
		if ( abs( det ) > 1e-10 ) {
			vec3 Tu = ( dpx * uy.y - dpy * ux.y ) / det;
			vec3 Tv = ( dpy * ux.x - dpx * uy.x ) / det;
			float lu = length( Tu ), lv = length( Tv );
			vec2 uvq = clamp( vGuv, 0.0, 1.0 );
			vec2 ed = min( uvq, 1.0 - uvq ) * vec2( lu, lv );
			float sz = min( lu, lv );
			faceSz = max( lu, lv );
			float bw = clamp( sz * 0.09, 0.06, 0.5 );
			bw = max( bw, min( px * 1.15, sz * 0.22 ) );
			float big = ( 1.0 - smoothstep( 46.0, 110.0, sz ) ) * step( 0.001, sf.z );
			vec2 b = ( 1.0 - smoothstep( vec2( 0.0 ), vec2( bw ), ed ) ) * big;
			vec2 c = ( smoothstep( vec2( bw ), vec2( bw * 1.6 ), ed ) - smoothstep( vec2( bw * 1.6 ), vec2( bw * 3.4 ), ed ) ) * big;
			N = normalize( N + ( Tu / max( lu, 1e-5 ) * b.x * sign( uvq.x - 0.5 ) + Tv / max( lv, 1e-5 ) * b.y * sign( uvq.y - 0.5 ) ) * 0.85 * min( 1.0, sf.z * 2.0 ) );
			edge = max( b.x, b.y );
			cav = max( c.x, c.y );
		}
	}

	// detail permukaan pada bidang dominan
	vec3 tx = dFdx( vTp ), ty = dFdy( vTp );
	vec3 an = abs( cross( tx, ty ) );
	vec2 tp, tdx, tdy;
	if ( an.y > max( an.x, an.z ) ) { tp = vTp.xz; tdx = tx.xz; tdy = ty.xz; }
	else if ( an.x > an.z ) { tp = vTp.zy; tdx = tx.zy; tdy = ty.zy; }
	else { tp = vTp.xy; tdx = tx.xy; tdy = ty.xy; }
	vec4 n0 = texture2D( uNz, tp * 0.0121 );
	float kind = 0.0;
	#ifndef GFX_RIG
		#ifndef USE_MAP
			kind = floor( uKd + 0.5 );
		#endif
	#endif
	#ifndef GFX_LITE
		vec4 n1 = texture2D( uNz, tp * 0.071 );
		{
			float dd = tdx.x * tdy.y - tdx.y * tdy.x;
			if ( abs( dd ) > 1e-10 ) {
				vec3 A = ( dpx * tdy.y - dpy * tdx.y ) / dd;
				vec3 B = ( dpy * tdx.x - dpx * tdy.x ) / dd;
				vec2 nn = ( n1.gb * 2.0 - 1.0 ) + ( n0.gb * 2.0 - 1.0 ) * 0.6;
				N = normalize( N + ( A * nn.x + B * nn.y ) * ( 0.10 + 0.32 * sf.w ) );
			}
		}
	#else
		vec4 n1 = n0;
	#endif
	#ifndef GFX_RIG
	if ( kind > 0.5 && faceUp > 0.92 && ( faceSz > 40.0 || kind > 2.5 ) ) {
		vec2 wp = vWp.xz;
		#ifndef GFX_LITE
			vec4 n2 = texture2D( uNz, wp * 0.33 );
		#else
			vec4 n2 = n1;
		#endif
		vec4 nm = texture2D( uNz, wp * 0.0047 );
		float fw = max( length( fwidth( wp ) ), 0.02 );
		if ( kind < 1.5 ) {
			// lantai pelat beton: nat, beda warna tiap pelat, noda
			vec2 cell = wp / 42.0, id = floor( cell ), f = abs( fract( cell ) - 0.5 ) * 42.0;
			float jd = 21.0 - max( f.x, f.y );
			float h = fract( sin( dot( id, vec2( 41.3, 289.1 ) ) ) * 43758.5 );
			float joint = 1.0 - smoothstep( 0.18, 0.32 + fw, jd );
			float lip = ( 1.0 - smoothstep( 0.4, 1.7 + fw, jd ) ) * ( 1.0 - joint );
			alb *= 0.88 + 0.2 * h + 0.16 * ( n2.a - 0.5 );
			alb *= 1.0 - 0.62 * joint;
			alb *= 1.0 - 0.12 * lip;
			gloss += 0.12 * ( h - 0.4 ) - joint * 0.3;
			float ck = abs( nm.r - 0.5 ) + abs( n0.a - 0.5 ) * 0.22;
			alb *= 1.0 - 0.38 * ( 1.0 - smoothstep( 0.0, 0.012 + fw * 0.004, ck ) ) * step( 0.55, h );
		} else if ( kind < 2.5 ) {
			// aspal: butiran, jalur aus, retak, tambalan
			alb *= 0.74 + 0.52 * n2.a;
			alb += 0.05 * smoothstep( 0.74, 0.95, n2.a );
			alb *= 0.86 + 0.34 * nm.r;
			vec2 pc = wp / 58.0, pi = floor( pc ), pf = abs( fract( pc ) - 0.5 );
			float ph = fract( sin( dot( pi, vec2( 12.98, 78.23 ) ) ) * 43758.5 );
			vec2 ps = vec2( 0.16 + 0.24 * ph, 0.12 + 0.2 * fract( ph * 7.3 ) );
			float patch1 = step( 0.8, ph ) * step( pf.x, ps.x ) * step( pf.y, ps.y );
			alb *= 1.0 - 0.24 * patch1;
			gloss += 0.12 * patch1 + 0.1 * ( nm.r - 0.5 );
			float ck = abs( texture2D( uNz, wp * 0.0071 + 0.31 ).r - 0.52 ) + abs( n1.a - 0.5 ) * 0.05;
			alb *= 1.0 - 0.5 * ( 1.0 - smoothstep( 0.0, 0.010 + fw * 0.003, ck ) ) * smoothstep( 0.35, 0.6, n0.r );
		} else if ( kind < 3.5 ) {
			// rumput: rumpun, bilah, bercak tanah
			vec4 g3 = texture2D( uNz, vec2( wp.x * 0.62 + wp.y * 0.21, wp.y * 0.17 ) );
			float cl = n0.r * 0.5 + nm.r * 0.5;
			alb = mix( alb * vec3( 0.62, 0.78, 0.55 ), alb * vec3( 1.25, 1.16, 0.78 ), smoothstep( 0.25, 0.72, cl ) );
			alb *= 0.58 + 0.9 * g3.a * ( 0.6 + 0.6 * n2.a );
			float dirt = smoothstep( 0.62, 0.8, nm.r + ( n1.a - 0.5 ) * 0.3 );
			alb = mix( alb, vec3( 0.105, 0.07, 0.042 ) * ( 0.7 + 0.7 * n2.a ), dirt * 0.75 );
			N = normalize( N + ( viewMatrix * vec4( ( g3.gb * 2.0 - 1.0 ).x, 0.0, ( g3.gb * 2.0 - 1.0 ).y, 0.0 ) ).xyz * 0.5 );
			gloss = 0.16;
		} else if ( kind < 4.5 ) {
			// tanah: kerikil, alur
			alb *= 0.62 + 0.55 * n2.a + 0.3 * nm.r;
			alb = mix( alb, alb * 1.5 + 0.02, smoothstep( 0.78, 0.92, n2.a ) * 0.6 );
			gloss = 0.14;
		} else {
			// air
			vec2 w1 = texture2D( uNz, wp * 0.016 + uG[ 0 ].x * vec2( 0.011, 0.007 ) ).gb;
			vec2 w2 = texture2D( uNz, wp * 0.041 - uG[ 0 ].x * vec2( 0.013, 0.017 ) ).gb;
			vec2 wv = ( w1 + w2 - 1.0 );
			N = normalize( N + ( viewMatrix * vec4( wv.x, 0.0, wv.y, 0.0 ) ).xyz * 0.55 );
			alb *= 0.55 + 0.7 * nm.r;
			gloss = 0.93; metal = 0.0;
		}
	}
	#endif
	float grime = smoothstep( 0.42, 0.86, n0.r + ( n1.a - 0.5 ) * 0.35 ) * sf.w;
	float scr = smoothstep( 0.62, 0.95, n1.a ) * sf.z;
	alb *= 0.86 + 0.28 * n1.a;
	alb *= 1.0 - grime * 0.42;
	alb = mix( alb, alb * vec3( 0.82, 0.74, 0.66 ), grime * 0.6 );
	alb *= 1.0 - cav * 0.22 * sf.w;
	float wear = edge * smoothstep( 0.22, 0.62, n1.a + n0.r * 0.35 ) * sf.z;
	alb = mix( alb, alb * 1.55 + 0.05, wear );
	alb += scr * 0.035 * ( 1.0 + metal * 2.0 );
	gloss = clamp( gloss + scr * 0.16 + wear * 0.2 - grime * 0.22 + ( n0.r - 0.5 ) * 0.14, 0.03, 0.96 );

	vec3 wN = normalize( ( vec4( N, 0.0 ) * viewMatrix ).xyz );
	float up = wN.y;

	// genangan & lapisan basah pada permukaan datar
	#ifndef GFX_RIG
		float wet = uG[ 0 ].y;
		if ( wet > 0.001 && up > 0.6 ) {
			vec4 w0 = texture2D( uNz, vWp.xz * 0.0034 );
			float pud = smoothstep( 0.60 - wet * 0.2, 0.72 - wet * 0.12, w0.r + ( n1.a - 0.5 ) * 0.1 ) * smoothstep( 0.6, 0.95, up );
			float film = wet * 0.55;
			alb *= 1.0 - 0.42 * max( film, pud );
			gloss = mix( gloss, 0.62, film );
			gloss = mix( gloss, 0.955, pud );
			metal *= 1.0 - pud;
			vec3 flatN = normalize( ( viewMatrix * vec4( 0.0, 1.0, 0.0, 0.0 ) ).xyz );
			vec2 rp = texture2D( uNz, vWp.xz * 0.09 + vec2( uG[ 0 ].x * 0.05, - uG[ 0 ].x * 0.037 ) ).gb * 2.0 - 1.0;
			vec3 wv = normalize( flatN + ( viewMatrix * vec4( rp.x, 0.0, rp.y, 0.0 ) ).xyz * ( 0.03 + 0.14 * uG[ 8 ].w ) );
			N = normalize( mix( N, wv, pud ) );
			wN = normalize( ( vec4( N, 0.0 ) * viewMatrix ).xyz );
		}
	#endif

	float rough = 1.0 - gloss * 0.93;
	float a2 = rough * rough; a2 = max( a2 * a2, 0.0006 );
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
		if ( cl > 0.001 ) sh *= 1.0 - cl * smoothstep( 0.38, 0.66, texture2D( uNz, vWp.xz * 0.00115 + uG[ 0 ].x * vec2( 0.0046, 0.0021 ) ).r );
		vec3 lc = directionalLights[ 0 ].color * uG[ 3 ].rgb * nl * sh;
		cDif += lc; cSpc += lc * gxSpec( N, V, L, a2, rk );
	}
	#endif
	#if NUM_DIR_LIGHTS > 1
	{
		vec3 L = directionalLights[ 1 ].direction;
		vec3 lc = directionalLights[ 1 ].color * uG[ 3 ].w * saturate( dot( N, L ) );
		cDif += lc; cSpc += lc * gxSpec( N, V, L, a2, rk );
	}
	#endif
	#if NUM_POINT_LIGHTS > 0
	for ( int i = 0; i < NUM_POINT_LIGHTS; i ++ ) {
		vec3 L = pointLights[ i ].position - P;
		float d2 = dot( L, L ), cd = pointLights[ i ].distance;
		if ( d2 < cd * cd ) {
			float id = inversesqrt( max( d2, 1e-4 ) );
			float at = 1.0 - d2 * id / cd;
			at *= at * ( 0.55 + uG[ 7 ].w / ( 1.0 + d2 * 0.0011 ) );
			L *= id;
			float nl = dot( N, L );
			vec3 lc = pointLights[ i ].color * at;
			cDif += lc * max( nl, 0.0 );
			if ( nl > 0.0 ) cSpc += lc * nl * gxSpec( N, V, L, a2, rk );
		}
	}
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
	vec3 wR = ( vec4( R, 0.0 ) * viewMatrix ).xyz;
	vec3 env = mix( uG[ 4 ].rgb, uG[ 5 ].rgb, smoothstep( - 0.25, 0.75, wR.y + ( n0.r - 0.5 ) * 0.25 ) );
	env += uG[ 5 ].rgb * 1.6 * smoothstep( 0.86, 1.0, 1.0 - abs( wR.y - 0.22 ) );
	float fr = 1.0 - nv; fr *= fr * fr;
	vec3 Fe = F0 + max( vec3( gloss ) - F0, vec3( 0.0 ) ) * fr;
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

	vec3 col = dif * ( cDif + amb ) + cSpc * mix( F0, vec3( 1.0 ), fr * 0.4 ) + spcEnv;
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
			float m0 = texture2D( uNz, vWp.xz * 0.0021 + uG[ 0 ].x * vec2( 0.0052, - 0.0033 ) ).r;
			float m1 = texture2D( uNz, vWp.xz * 0.0063 - uG[ 0 ].x * vec2( 0.0041, 0.0062 ) ).r;
			float mk = mist * exp( - h * uG[ 6 ].w ) * smoothstep( 0.30, 0.85, m0 * 0.65 + m1 * 0.45 );
			gl_FragColor.rgb = mix( gl_FragColor.rgb, uG[ 6 ].rgb, saturate( mk ) );
		}
		gl_FragColor.rgb = mix( gl_FragColor.rgb, fc, ff );
	#endif
	#include <premultiplied_alpha_fragment>
}
`;

// sifat permukaan ditebak dari warna & tipe; material boleh menimpa lewat userData.surf
// [kilap, logam, aus/bevel, kotor]
export function surfaceOf(m) {
    if (m.userData && m.userData.surf) return m.userData.surf;
    const c = m.color;
    const r = c ? c.r : 0.5, g = c ? c.g : 0.5, b = c ? c.b : 0.5;
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn, l = (mx + mn) / 2;
    const s = d < 1e-5 ? 0 : d / (1 - Math.abs(2 * l - 1) || 1);
    let h = 0;
    if (d > 1e-5) h = mx === r ? ((g - b) / d + 6) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
    h /= 6;
    let gloss = 0.4, metal = 0.12, wear = 0.55, grime = 0.55;
    if (s < 0.24) { metal = l < 0.62 ? 0.5 : 0.12; gloss = l < 0.62 ? 0.52 : 0.42; }
    else if (h > 0.17 && h < 0.46) { gloss = 0.2; metal = 0; wear = 0; grime = 0.35; }
    else if (h < 0.12 && l < 0.42) { gloss = 0.26; metal = 0.05; wear = 0.35; }
    if (m.isMeshStandardMaterial) { gloss = 1 - m.roughness; metal = m.metalness; }
    else if (m.isMeshPhongMaterial) gloss = Math.min(0.75, 0.24 + (m.shininess || 0) / 130);
    if (m.map) { metal = 0; wear = 0.12; gloss = Math.min(gloss, 0.34); grime = 0.4; }
    if (m.flatShading) { wear = 0; }
    if (m.transparent) { wear = Math.min(wear, 0.2); grime *= 0.4; gloss = Math.max(gloss, 0.62); }
    return [gloss, metal, wear, grime];
}

// pola lantai/tanah untuk bidang besar mendatar:
// 1 pelat beton, 2 aspal, 3 rumput, 4 tanah, 5 air, 0 polos
export function kindOf(m) {
    if (m.userData && m.userData.kind !== undefined) return m.userData.kind;
    if (m.map || m.transparent || !m.color) return 0;
    const { r, g, b } = m.color, mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2;
    const s = mx - mn < 1e-5 ? 0 : (mx - mn) / (1 - Math.abs(2 * l - 1) || 1);
    if (g === mx && s > 0.16) return 3;
    if (b === mx && s > 0.34) return 0;
    if (s < 0.3) return l < 0.36 ? 2 : 1;
    return r === mx && l < 0.5 ? 4 : 1;
}

function surfHook(shader) {
    shader.vertexShader = VERT;
    shader.fragmentShader = lite ? '#define GFX_LITE\n' + FRAG : FRAG;
    const s = surfaceOf(this);
    shader.uniforms.uG = gfxGlobals;
    shader.uniforms.uNz = noiseTex;
    shader.uniforms.uKd = { value: kindOf(this) };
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

export function installGfx() {
    if (installed || typeof THREE === 'undefined' || !THREE.ShaderChunk || !THREE.DataTexture) return false;
    installed = true;
    noiseTex.value = buildNoise();
    lazyMatrices();
    const KEY = 'gfx-surf', KEYB = 'gfx-basic';
    for (const K of ['MeshLambertMaterial', 'MeshPhongMaterial', 'MeshStandardMaterial']) {
        const p = THREE[K].prototype;
        p.onBeforeCompile = surfHook;
        p.customProgramCacheKey = () => KEY;
    }
    // r128 tak mengenal flatShading pada lambert; shader ini mengenalnya
    THREE.MeshLambertMaterial.prototype.flatShading = false;
    THREE.MeshBasicMaterial.prototype.onBeforeCompile = basicHook;
    THREE.MeshBasicMaterial.prototype.customProgramCacheKey = () => KEYB;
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
