// tekstur permukaan hd: satu sampler2DArray berisi satu lapis per jenis bahan,
// digambar gpu sekali saat renderer dibuat (tanpa file gambar, tanpa unduhan).
// tiap lapis berulang mulus. R,G = kemiringan, B = pengali warna / 2, A = kilap (0.5 netral).

export const TEX = {
    paint: 0, panel: 1, steel: 2, concrete: 3, plaster: 4, asphalt: 5, paver: 6, terrazzo: 7,
    wood: 8, fabric: 9, rubber: 10, corrugated: 11, roof: 12, grass: 13, soil: 14, facade: 15,
    leaf: 16, bark: 17, armor: 18, cloth: 19, window: 20, water: 21, plate: 22, brick: 23,
    carpaint: 24, carglass: 25,   // tanpa lapis bakar: digambar langsung oleh shader
};
// panjang satu ulangan dalam unit dunia (7 unit = 1 m)
export const TEX_TILE = [36, 44, 30, 56, 48, 44, 30, 26, 26, 14, 10, 30, 26, 25, 42, 42, 10, 18, 13, 11, 30, 52, 14, 28];
export const TEX_N = TEX_TILE.length;

const LIB = /* glsl */`#version 300 es
precision highp float;
precision highp int;
in vec2 vUv;
out vec4 o;
uniform float uS;
float h1( vec2 p ) { p = fract( p * vec2( 0.1031, 0.1030 ) + 0.071 ); p += dot( p, p.yx + 33.33 ); return fract( ( p.x + p.y ) * p.x * 7.31 ); }
vec2 h2( vec2 p ) { vec3 q = fract( vec3( p.xyx ) * vec3( 0.1031, 0.1030, 0.0973 ) ); q += dot( q, q.yzx + 33.33 ); return fract( ( q.xx + q.yz ) * q.zy ); }
float vn( vec2 p, vec2 per ) {
	vec2 i = floor( p ), f = fract( p ); f = f * f * ( 3.0 - 2.0 * f );
	vec2 j = mod( i, per ), k = mod( i + 1.0, per );
	return mix( mix( h1( j ), h1( vec2( k.x, j.y ) ), f.x ), mix( h1( vec2( j.x, k.y ) ), h1( k ), f.x ), f.y );
}
float n2( vec2 u, float a, float b ) { return vn( u * vec2( a, b ), vec2( a, b ) ); }
float fbm( vec2 u, float p ) { return n2( u, p, p ) * 0.5 + n2( u + 0.37, p * 2.0, p * 2.0 ) * 0.26 + n2( u + 0.11, p * 4.0, p * 4.0 ) * 0.14 + n2( u + 0.73, p * 8.0, p * 8.0 ) * 0.1; }
vec3 vor( vec2 u, vec2 per ) {
	vec2 p = u * per, i = floor( p ), f = fract( p );
	float a = 9.0, b = 9.0, id = 0.0;
	for ( int y = -1; y <= 1; y ++ ) for ( int x = -1; x <= 1; x ++ ) {
		vec2 g = vec2( x, y ), c = mod( i + g, per );
		float d = length( g + 0.12 + h2( c ) * 0.76 - f );
		if ( d < a ) { b = a; a = d; id = h1( c + 3.7 ); } else if ( d < b ) b = d;
	}
	return vec3( a, b, id );
}
float line( float d, float w ) { return 1.0 - smoothstep( w * 0.5, w, abs( d ) ); }
float box( vec2 p, vec2 b ) { vec2 d = abs( p ) - b; return max( d.x, d.y ); }
float scratch( vec2 u, float k ) {
	float a = vn( vec2( u.x * 6.0 + u.y * 6.0, u.y * 210.0 ), vec2( 6.0, 210.0 ) );
	float b = vn( vec2( u.x * 230.0, u.y * 5.0 + u.x * 5.0 ), vec2( 230.0, 5.0 ) );
	return ( smoothstep( 0.9, 1.0, a ) + smoothstep( 0.93, 1.0, b ) ) * smoothstep( 0.45, 0.75, n2( u, k, k ) );
}
// tiap resep: x = tinggi, y = warna, z = kilap
`;

const R = {
    paint: `vec3 R( vec2 u ) {
	float big = fbm( u, 3.0 ), s = scratch( u, 5.0 ), fine = n2( u, 128.0, 128.0 );
	float chip = smoothstep( 0.88, 0.93, n2( u, 11.0, 11.0 ) * 0.62 + n2( u + 0.2, 97.0, 97.0 ) * 0.46 );
	float dust = smoothstep( 0.45, 0.8, big );
	return vec3( fine * 0.02 - s * 0.08 - chip * 0.2, 1.02 - dust * 0.14 + s * 0.12 - chip * 0.3 + ( fine - 0.5 ) * 0.05, 0.56 - dust * 0.2 - chip * 0.14 + s * 0.1 );
}`,
    panel: `vec3 R( vec2 u ) {
	vec2 c = floor( u * 2.0 ), f = fract( u * 2.0 );
	float k = h1( mod( c, 2.0 ) + 5.0 ), id = k;
	vec2 sz = vec2( 0.5 );
	if ( k < 0.36 ) { float t = step( 0.38, f.y ); id += t * 3.1; f.y = t > 0.5 ? ( f.y - 0.38 ) / 0.62 : f.y / 0.38; sz.y *= t > 0.5 ? 0.62 : 0.38; }
	else if ( k < 0.72 ) { float t = step( 0.6, f.x ); id += t * 2.3; f.x = t > 0.5 ? ( f.x - 0.6 ) / 0.4 : f.x / 0.6; sz.x *= t > 0.5 ? 0.4 : 0.6; }
	vec2 e = min( f, 1.0 - f ) * sz;
	float d = min( e.x, e.y ), h = fract( id * 17.31 );
	float seam = 1.0 - smoothstep( 0.0035, 0.0075, d ), lip = smoothstep( 0.0075, 0.016, d );
	vec2 q = abs( e - 0.028 );
	float bolt = 1.0 - smoothstep( 0.0065, 0.0095, length( q ) );
	vec2 g = ( f - 0.5 ) * sz;
	float vent = step( 0.66, h ) * step( box( g, sz * 0.27 ), 0.0 ), slat = 0.5 + 0.5 * sin( g.y * 6.2832 * 46.0 );
	float hatch = step( 0.36, h ) * step( h, 0.66 ) * line( box( g, sz * 0.30 ), 0.006 );
	float s = scratch( u, 6.0 ), big = fbm( u, 4.0 ), run = n2( u, 60.0, 4.0 );
	float grime = smoothstep( 0.05, 0.0, d ) * 0.24 + smoothstep( 0.5, 0.8, big ) * 0.16;
	float wear = ( 1.0 - lip ) * ( 1.0 - seam ) * smoothstep( 0.4, 0.6, n2( u, 34.0, 34.0 ) );
	return vec3( lip * 0.5 - seam * 0.8 + bolt * 0.55 + vent * ( slat - 1.0 ) * 0.7 - hatch * 0.5 - s * 0.1,
		1.02 + ( h - 0.5 ) * 0.14 - seam * 0.42 - grime - vent * ( 1.0 - slat ) * 0.4 - hatch * 0.16 + wear * 0.22 + s * 0.14 - smoothstep( 0.62, 0.9, run ) * 0.1,
		0.54 - grime * 0.6 + wear * 0.3 - seam * 0.3 + s * 0.12 );
}`,
    steel: `vec3 R( vec2 u ) {
	float a = n2( u, 3.0, 256.0 ), b = n2( u + 0.3, 9.0, 150.0 ), c = n2( u, 2.0, 40.0 );
	float s = scratch( u, 4.0 ), st = smoothstep( 0.52, 0.8, fbm( u, 4.0 ) );
	float pit = smoothstep( 0.86, 0.93, n2( u, 90.0, 90.0 ) ) * st;
	return vec3( ( a + b ) * 0.09 - s * 0.14 - pit * 0.3, 0.98 + ( a - 0.5 ) * 0.2 + ( b - 0.5 ) * 0.16 + ( c - 0.5 ) * 0.12 + s * 0.24 - st * 0.18 - pit * 0.25, 0.58 + ( b - 0.5 ) * 0.2 - st * 0.26 + s * 0.12 );
}`,
    concrete: `vec3 R( vec2 u ) {
	float big = fbm( u, 3.0 ), mid = fbm( u + 0.4, 12.0 ), fine = n2( u, 200.0, 200.0 );
	vec3 v = vor( u, vec2( 34.0 ) );
	float pore = ( 1.0 - smoothstep( 0.08, 0.16, v.x ) ) * step( 0.86, v.z );
	float ck = abs( fbm( u + 0.21, 4.0 ) - 0.5 + ( mid - 0.5 ) * 0.1 );
	float crack = ( 1.0 - smoothstep( 0.0015, 0.0055, ck ) ) * smoothstep( 0.5, 0.66, n2( u + 0.6, 3.0, 3.0 ) );
	vec2 e = min( fract( u * vec2( 1.0, 2.0 ) ), 1.0 - fract( u * vec2( 1.0, 2.0 ) ) ) / vec2( 1.0, 2.0 );
	float form = 1.0 - smoothstep( 0.0015, 0.005, min( e.x, e.y ) );
	vec2 q = abs( fract( u * vec2( 2.0, 2.0 ) ) - 0.5 ) - vec2( 0.0 );
	float hole = 1.0 - smoothstep( 0.014, 0.02, length( q ) );
	float run = smoothstep( 0.55, 0.95, n2( u, 30.0, 2.0 ) ) * smoothstep( 0.4, 0.7, big );
	return vec3( mid * 0.22 + fine * 0.06 - pore * 0.5 - crack * 0.3 - form * 0.45 - hole * 0.8,
		0.84 + big * 0.26 + ( mid - 0.5 ) * 0.26 + ( fine - 0.5 ) * 0.1 - pore * 0.28 - crack * 0.16 - form * 0.24 - hole * 0.4 - run * 0.14,
		0.44 + ( big - 0.5 ) * 0.3 - pore * 0.2 );
}`,
    plaster: `vec3 R( vec2 u ) {
	float big = fbm( u, 3.0 ), tr = fbm( u + vec2( n2( u, 5.0, 5.0 ) * 0.03, 0.0 ), 9.0 ), fine = n2( u, 180.0, 180.0 );
	float run = smoothstep( 0.6, 1.0, n2( u, 38.0, 3.0 ) ) * smoothstep( 0.42, 0.7, big );
	float ck = abs( fbm( u + 0.53, 5.0 ) - 0.5 );
	float crack = ( 1.0 - smoothstep( 0.001, 0.004, ck ) ) * smoothstep( 0.6, 0.72, n2( u + 0.2, 4.0, 4.0 ) );
	float scuff = smoothstep( 0.74, 0.86, n2( u + 0.5, 14.0, 26.0 ) );
	return vec3( tr * 0.24 + fine * 0.05 - crack * 0.5, 0.93 + ( big - 0.4 ) * 0.16 + ( fine - 0.5 ) * 0.05 - run * 0.13 - crack * 0.3 - scuff * 0.09, 0.46 + ( tr - 0.5 ) * 0.2 - run * 0.1 );
}`,
    asphalt: `vec3 R( vec2 u ) {
	vec3 v = vor( u, vec2( 104.0 ) );
	float big = fbm( u, 3.0 ), mid = fbm( u + 0.3, 14.0 );
	float dome = 1.0 - smoothstep( 0.12, 0.5, v.x ), stone = dome * step( 0.3, v.z );
	float ck = abs( fbm( u + 0.17, 3.0 ) - 0.5 + ( mid - 0.5 ) * 0.09 );
	float m = smoothstep( 0.52, 0.64, n2( u + 0.8, 3.0, 3.0 ) );
	float crack = ( 1.0 - smoothstep( 0.0012, 0.005, ck ) ) * m, seal = ( 1.0 - smoothstep( 0.007, 0.011, ck ) ) * m * 0.7;
	return vec3( stone * 0.34 + mid * 0.2 - crack * 0.45 + seal * 0.05,
		mix( 0.74 + stone * ( 0.18 + v.z * 0.36 ) + ( big - 0.45 ) * 0.42 + ( mid - 0.5 ) * 0.2, 0.6, seal * 0.45 ) - crack * 0.16,
		mix( 0.42 + stone * 0.1 + ( big - 0.5 ) * 0.24, 0.72, seal ) );
}`,
    paver: `vec3 R( vec2 u ) {
	vec2 g = vec2( 8.0, 16.0 ), p = u * g; p.x += 0.5 * mod( floor( p.y ), 2.0 );
	vec2 c = mod( floor( p ), g ), f = fract( p ), e = min( f, 1.0 - f ) / g;
	float d = min( e.x, e.y ), h = h1( c + 2.0 ), h3 = h1( c + 9.0 );
	float gap = 1.0 - smoothstep( 0.002, 0.0045, d ), lip = smoothstep( 0.003, 0.011, d );
	float fine = n2( u, 190.0, 190.0 ), big = fbm( u, 4.0 );
	float moss = gap * smoothstep( 0.46, 0.66, big );
	return vec3( lip * 0.5 + h3 * 0.18 * lip + fine * 0.12, 0.88 + ( h - 0.5 ) * 0.3 + ( fine - 0.5 ) * 0.2 + ( big - 0.45 ) * 0.26 - gap * 0.42 - moss * 0.1, 0.44 + ( h3 - 0.5 ) * 0.16 - gap * 0.2 );
}`,
    terrazzo: `vec3 R( vec2 u ) {
	vec3 v = vor( u, vec2( 46.0 ) ), w = vor( u + 0.31, vec2( 92.0 ) );
	float a = ( 1.0 - smoothstep( 0.22, 0.27, v.x ) ) * step( 0.45, v.z ), b = ( 1.0 - smoothstep( 0.2, 0.26, w.x ) ) * step( 0.55, w.z );
	float big = fbm( u, 3.0 ), s = scratch( u, 4.0 );
	return vec3( ( a + b ) * 0.02 + big * 0.05 - s * 0.05, 0.97 + a * ( v.z - 0.76 ) * 0.7 + b * ( w.z - 0.8 ) * 0.5 - smoothstep( 0.5, 0.8, big ) * 0.1 + s * 0.05, 0.66 - smoothstep( 0.45, 0.8, big ) * 0.26 - s * 0.1 );
}`,
    wood: `vec3 R( vec2 u ) {
	float n = 7.0, r = floor( u.y * n ), f = fract( u.y * n ), h = h1( vec2( r, 4.0 ) );
	float x = u.x + h, w = n2( vec2( x, u.y ), 5.0, 42.0 ) * 0.5 + n2( vec2( x, u.y ), 11.0, 91.0 ) * 0.5;
	vec2 kn = vec2( fract( x ) - 0.5, ( f - 0.5 ) / n * 0.6 ); float kd = length( kn ) * step( 0.45, h );
	float knot = step( 0.45, h ) * ( 1.0 - smoothstep( 0.0, 0.05, kd ) );
	float ring = 0.5 + 0.5 * sin( ( f * 2.2 + w * 2.6 + knot * 3.0 ) * 6.2832 );
	float fine = n2( vec2( x, u.y ), 14.0, 256.0 );
	float gap = 1.0 - smoothstep( 0.03, 0.07, min( f, 1.0 - f ) );
	float bx = abs( fract( x + 0.5 ) - 0.5 ), butt = 1.0 - smoothstep( 0.0015, 0.004, bx );
	float nail = 1.0 - smoothstep( 0.004, 0.0075, length( vec2( bx - 0.02, ( abs( f - 0.5 ) - 0.27 ) / n ) ) );
	return vec3( ring * 0.1 + fine * 0.14 - gap * 0.8 - butt * 0.7 - nail * 0.4,
		0.88 + ( h - 0.5 ) * 0.34 + ( ring - 0.5 ) * 0.2 + ( fine - 0.5 ) * 0.34 - knot * 0.45 - gap * 0.5 - butt * 0.45 - nail * 0.5,
		0.46 + ( fine - 0.5 ) * 0.2 - gap * 0.2 );
}`,
    fabric: `vec3 R( vec2 u ) {
	vec2 p = u * 56.0; float a = 0.5 + 0.5 * sin( p.x * 6.2832 ), b = 0.5 + 0.5 * sin( p.y * 6.2832 );
	float k = mod( floor( p.x ) + floor( p.y ), 2.0 ), t = mix( a, b, k ), fold = fbm( u, 3.0 );
	return vec3( t * 0.16 + fold * 1.1, 0.88 + ( t - 0.5 ) * 0.18 + ( fold - 0.45 ) * 0.42 + ( n2( u, 56.0, 56.0 ) - 0.5 ) * 0.14, 0.34 );
}`,
    rubber: `vec3 R( vec2 u ) {
	vec2 p = u * vec2( 6.0, 12.0 ); p.x += 0.5 * mod( floor( p.y ), 2.0 );
	vec2 f = abs( fract( p ) - 0.5 ); float blk = smoothstep( 0.5, 0.4, max( f.x + f.y * 0.22, f.y ) );
	float dust = fbm( u, 5.0 ), fine = n2( u, 150.0, 150.0 );
	return vec3( blk * 0.7 + fine * 0.05, 0.72 + blk * 0.26 + smoothstep( 0.4, 0.75, dust ) * 0.5 * ( 1.25 - blk ) + ( fine - 0.5 ) * 0.12, 0.42 + blk * 0.08 - dust * 0.1 );
}`,
    corrugated: `vec3 R( vec2 u ) {
	float x = fract( u.x * 9.0 ), p = smoothstep( 0.06, 0.24, x ) - smoothstep( 0.54, 0.72, x );
	float seam = 1.0 - smoothstep( 0.002, 0.006, abs( fract( u.y + 0.5 ) - 0.5 ) );
	float big = fbm( u, 4.0 ), run = n2( u, 70.0, 3.0 ), rust = smoothstep( 0.56, 0.78, big * 0.6 + run * 0.5 );
	vec2 q = vec2( ( x - 0.39 ) / 9.0, abs( fract( u.y + 0.5 ) - 0.5 ) - 0.018 );
	float bolt = 1.0 - smoothstep( 0.005, 0.008, length( q ) ), s = scratch( u, 5.0 );
	return vec3( p * 2.1 - seam * 0.5 + bolt * 0.5, 0.86 + p * 0.2 - rust * 0.34 - seam * 0.35 + ( big - 0.45 ) * 0.2 + s * 0.16, 0.52 - rust * 0.3 + p * 0.06 );
}`,
    roof: `vec3 R( vec2 u ) {
	vec2 g = vec2( 9.0, 9.0 ), p = u * g; p.x += 0.5 * mod( floor( p.y ), 2.0 );
	vec2 c = mod( floor( p ), g ), f = fract( p );
	float h = h1( c + 1.0 ), arch = sin( f.x * 3.14159 ), drop = 1.0 - f.y;
	float edge = 1.0 - smoothstep( 0.0, 0.16, f.y ), side = 1.0 - smoothstep( 0.0, 0.1, min( f.x, 1.0 - f.x ) );
	float big = fbm( u, 4.0 ), fine = n2( u, 120.0, 120.0 ), moss = smoothstep( 0.56, 0.76, big );
	return vec3( arch * 1.3 + drop * 1.2 - edge * 0.5, 0.72 + arch * 0.3 + ( h - 0.5 ) * 0.36 + ( fine - 0.5 ) * 0.14 - edge * 0.44 - side * 0.3 - moss * 0.26, 0.42 - moss * 0.2 + ( h - 0.5 ) * 0.1 );
}`,
    grass: `vec2 gb( vec2 u, float n, float s ) {
	vec2 p = u * n, i = floor( p ), f = fract( p ); float best = 0.0, hue = 0.0;
	for ( int y = -1; y <= 1; y ++ ) for ( int x = -1; x <= 1; x ++ ) {
		vec2 g = vec2( x, y ), c = mod( i + g, vec2( n ) ), r = h2( c + s );
		float a = r.x * 6.2832, z = h1( c + s + 4.0 ); vec2 q = f - g - r.yx;
		q = vec2( cos( a ) * q.x + sin( a ) * q.y, cos( a ) * q.y - sin( a ) * q.x ); q.y += q.x * q.x * ( z - 0.5 );
		float t = q.x / 0.95, w = 0.085 * ( 1.0 - t ) * step( abs( t ), 1.0 ), v = smoothstep( 0.0, 0.05, w - abs( q.y ) ) * ( 0.45 + 0.4 * z + 0.3 * t );
		if ( v > best ) { best = v; hue = z; }
	}
	return vec2( best, hue );
}
vec3 R( vec2 u ) {
	vec2 a = gb( u, 19.0, 1.0 ), b = gb( u + 0.31, 27.0, 7.0 ), c = gb( u + 0.67, 36.0, 13.0 );
	float m = max( a.x, max( b.x * 0.85, c.x * 0.7 ) ), big = fbm( u, 3.0 ), mid = fbm( u + 0.5, 9.0 );
	return vec3( m * 1.3 + mid * 0.7, 0.5 + m * 0.78 + ( big - 0.45 ) * 0.4 + ( mid - 0.5 ) * 0.34, 0.34 + m * 0.16 );
}`,
    soil: `vec3 R( vec2 u ) {
	vec3 v = vor( u, vec2( 26.0 ) ), w = vor( u + 0.4, vec2( 70.0 ) );
	float a = ( 1.0 - smoothstep( 0.1, 0.36, v.x ) ) * step( 0.66, v.z ), b = ( 1.0 - smoothstep( 0.1, 0.4, w.x ) ) * step( 0.5, w.z );
	float big = fbm( u, 4.0 ), mid = fbm( u + 0.2, 18.0 );
	return vec3( big * 0.8 + mid * 0.5 + a * 0.8 + b * 0.3, 0.74 + ( big - 0.45 ) * 0.62 + ( mid - 0.5 ) * 0.4 + a * ( v.z - 0.5 ) * 0.9 + b * ( w.z - 0.62 ) * 0.7, 0.34 + ( 0.5 - big ) * 0.2 );
}`,
    facade: `vec3 R( vec2 u ) {
	vec2 c = floor( u * 2.0 ), f = fract( u * 2.0 ); float h = h1( mod( c, 2.0 ) + 3.0 ), h3 = h1( mod( c, 2.0 ) + 11.0 );
	vec2 g = f - vec2( 0.5, 0.54 );
	float win = box( g, vec2( 0.33, 0.27 ) ), fr = line( win, 0.018 );
	float in1 = 1.0 - step( 0.0, win ), mul = in1 * ( 1.0 - smoothstep( 0.008, 0.014, min( abs( g.x ), abs( g.y - 0.13 ) ) ) );
	float glass = in1 * ( 1.0 - mul ), blind = glass * step( 0.27 - h * 0.42, g.y ), slat = 0.5 + 0.5 * sin( g.y * 6.2832 * 34.0 );
	float sill = step( abs( g.x ), 0.37 ) * step( abs( g.y + 0.30 ), 0.022 );
	float slab = 1.0 - smoothstep( 0.012, 0.02, abs( f.y - 0.02 ) );
	float ac = step( 0.5, h3 ) * step( box( f - vec2( 0.72, 0.13 ), vec2( 0.12, 0.075 ) ), 0.0 ), fan = 1.0 - smoothstep( 0.045, 0.055, length( f - vec2( 0.69, 0.13 ) ) );
	float big = fbm( u, 4.0 ), run = n2( u, 54.0, 3.0 ) * ( 1.0 - in1 ), refl = smoothstep( 0.4, 0.6, fract( ( g.x + g.y * 0.7 ) * 1.4 + h ) );
	float wall = 0.98 + ( big - 0.45 ) * 0.24 - smoothstep( 0.55, 0.95, run ) * 0.16;
	float col = mix( wall, 0.16 + refl * 0.16 + blind * ( 0.42 + slat * 0.16 ), glass );
	col = mix( col, 0.62, max( fr, mul ) ); col += sill * 0.22 + ac * ( 0.12 - fan * 0.42 ) - slab * 0.2;
	return vec3( in1 * -1.2 + max( fr, mul ) * 0.6 + sill * 0.9 + ac * 1.2 - fan * ac * 0.5 + slab * 0.5 + big * 0.1, col, mix( 0.42, 0.98 - blind * 0.4, glass ) );
}`,
    leaf: `vec3 lf( vec2 u, float n, float s ) {
	vec2 p = u * n, i = floor( p ), f = fract( p ); vec3 best = vec3( 0.0 );
	for ( int y = -1; y <= 1; y ++ ) for ( int x = -1; x <= 1; x ++ ) {
		vec2 g = vec2( x, y ), c = mod( i + g, vec2( n ) ), r = h2( c + s );
		float a = r.x * 6.2832, z = h1( c + s + 4.0 ); vec2 q = f - g - 0.2 - r.yx * 0.6;
		q = vec2( cos( a ) * q.x + sin( a ) * q.y, cos( a ) * q.y - sin( a ) * q.x );
		float t = q.x / 0.74, w = 0.25 * ( 1.0 - t * t ) * ( 1.0 - 0.35 * t ), in1 = smoothstep( 0.0, 0.03, w - abs( q.y ) ) * step( abs( t ), 1.0 );
		if ( in1 > 0.4 && z > best.x ) best = vec3( z, 1.0 - abs( q.y ) * 2.2, 1.0 - smoothstep( 0.008, 0.03, abs( q.y ) ) );
	}
	return best;
}
vec3 R( vec2 u ) {
	vec3 a = lf( u, 7.0, 1.0 ), b = lf( u + 0.31, 11.0, 7.0 );
	float t = a.x > 0.25 ? 1.0 : 0.0; vec3 v = mix( vec3( b.x * 0.45, b.yz ), a, t ); float on = step( 0.02, v.x );
	return vec3( on * ( v.x * 0.9 + v.y * 0.7 + v.z * 0.18 ), 0.3 + on * ( 0.22 + v.x * 0.72 + ( v.y - 0.6 ) * 0.3 + v.z * 0.14 ), 0.4 + on * 0.2 );
}`,
    bark: `vec3 R( vec2 u ) {
	float w = n2( u, 5.0, 5.0 ) * 0.06, r = n2( u + vec2( w, 0.0 ), 20.0, 4.0 ), q = n2( u + vec2( w, 0.0 ), 44.0, 9.0 ), fine = n2( u, 120.0, 40.0 );
	float ridge = 1.0 - abs( r * 2.0 - 1.0 ), cr = smoothstep( 0.7, 0.95, ridge );
	return vec3( ( 1.0 - ridge ) * 1.1 + q * 0.5 + fine * 0.12, 1.06 - cr * 0.5 + ( q - 0.5 ) * 0.4 + ( fine - 0.5 ) * 0.2, 0.34 );
}`,
    armor: `vec3 R( vec2 u ) {
	vec2 c = floor( u * 2.0 ), f = fract( u * 2.0 ); float k = h1( mod( c, 2.0 ) + 8.0 ), id = k; vec2 sz = vec2( 0.5 );
	float t = step( 0.42, f.y ); id += t * 3.7; f.y = t > 0.5 ? ( f.y - 0.42 ) / 0.58 : f.y / 0.42; sz.y *= t > 0.5 ? 0.58 : 0.42;
	if ( fract( id * 7.7 ) > 0.45 ) { float s = 0.3 + 0.4 * fract( id * 5.3 ), w = step( s, f.x ); id += w * 1.9; f.x = w > 0.5 ? ( f.x - s ) / ( 1.0 - s ) : f.x / s; sz.x *= w > 0.5 ? 1.0 - s : s; }
	vec2 e = min( f, 1.0 - f ) * sz; float h = fract( id * 13.7 ), d = min( min( e.x, e.y ), ( e.x + e.y ) * 0.7071 - 0.026 );
	float seam = 1.0 - smoothstep( 0.004, 0.011, d ), lip = smoothstep( 0.010, 0.030, d );
	float bolt = 1.0 - smoothstep( 0.012, 0.018, length( e - 0.055 ) );
	float slot = step( 0.7, h ) * step( 0.055, e.y ) * step( 0.06, e.x ) * step( 0.5, fract( f.y * sz.y * 26.0 ) );
	float s = scratch( u, 5.0 ), chip = smoothstep( 0.42, 0.62, n2( u, 26.0, 26.0 ) ) * ( 1.0 - lip ) * ( 1.0 - seam ), big = fbm( u, 4.0 ), dirt = smoothstep( 0.46, 0.8, big );
	return vec3( lip * 0.7 - seam * 0.9 + bolt * 0.5 - slot * 0.8 - s * 0.12, 0.8 + ( h - 0.5 ) * 0.24 - seam * 0.55 + chip * 0.55 - slot * 0.4 + s * 0.24 - dirt * 0.26 + bolt * 0.1, 0.6 + chip * 0.24 - seam * 0.3 - dirt * 0.32 );
}`,
    cloth: `vec3 R( vec2 u ) {
	vec2 p = floor( u * 44.0 ) / 44.0; float a = fbm( p, 4.0 ), b = fbm( p + 0.47, 5.0 );
	float tone = a > 0.54 ? 1.26 : b > 0.56 ? 0.66 : 0.96, fold = fbm( u * vec2( 1.0, 1.0 ), 4.0 ), th = 0.5 + 0.5 * sin( ( u.x + u.y ) * 6.2832 * 70.0 );
	vec2 q = u * vec2( 2.0, 3.0 ), e = min( fract( q ), 1.0 - fract( q ) ) / vec2( 2.0, 3.0 ); float hem = 1.0 - smoothstep( 0.006, 0.014, min( e.x, e.y ) );
	return vec3( fold * 1.5 + th * 0.06 - hem * 0.5, tone + ( fold - 0.45 ) * 0.34 + ( th - 0.5 ) * 0.08 - hem * 0.26, 0.36 );
}`,
    window: `vec3 R( vec2 u ) {
	vec2 g = vec2( 7.0, 4.0 ), p = u * g, c = mod( floor( p ), g ), f = fract( p ); float h = h1( c + 1.0 ), k = h1( vec2( c.x, floor( c.y / 2.0 ) ) + 21.0 );
	float mul = 1.0 - smoothstep( 0.035, 0.055, min( f.x, 1.0 - f.x ) ), tr = 1.0 - smoothstep( 0.03, 0.06, abs( f.y - 0.72 ) );
	float room = 0.42 + 0.66 * k, blind = step( f.y, h * 0.9 - 0.1 ), slat = 0.5 + 0.5 * sin( f.y * 6.2832 * 7.0 );
	float obj = step( 0.5, h1( c + 31.0 ) ) * step( f.y, 0.16 + 0.2 * h ) * step( abs( f.x - 0.3 - h * 0.4 ), 0.2 );
	float lit = room * ( 0.8 + 0.34 * f.y ) * mix( 1.0, 0.62 + slat * 0.22, blind ) * ( 1.0 - obj * 0.3 );
	return vec3( mul * 0.8, mix( lit, 0.05, max( mul, tr * 0.7 ) ), 0.7 );
}`,
    water: `vec3 R( vec2 u ) {
	float a = fbm( u + vec2( n2( u, 4.0, 4.0 ) ) * 0.05, 6.0 ), b = 1.0 - abs( fbm( u + 0.4, 9.0 ) * 2.0 - 1.0 );
	return vec3( a * 1.6 + b * 0.7, 0.8 + a * 0.4, 0.9 );
}`,
    plate: `vec3 R( vec2 u ) {
	vec2 p = u * 7.0, c = floor( p ), f = fract( p ) - 0.5; float k = mod( c.x + c.y, 2.0 ), a = k > 0.5 ? 0.7854 : -0.7854;
	f = vec2( cos( a ) * f.x + sin( a ) * f.y, cos( a ) * f.y - sin( a ) * f.x );
	float bar = 1.0 - smoothstep( 0.10, 0.16, length( vec2( max( abs( f.x ) - 0.3, 0.0 ), f.y ) ) ), big = fbm( u, 4.0 ), s = scratch( u, 5.0 );
	return vec3( bar * 0.8, 0.84 + bar * 0.4 - smoothstep( 0.45, 0.8, big ) * 0.28 + s * 0.2, 0.52 + bar * 0.2 - big * 0.1 );
}`,
    brick: `vec3 R( vec2 u ) {
	vec2 g = vec2( 5.0, 12.0 ), p = u * g; p.x += 0.5 * mod( floor( p.y ), 2.0 );
	vec2 c = mod( floor( p ), g ), f = fract( p ), e = min( f, 1.0 - f ) / g; float h = h1( c + 2.0 ), d = min( e.x, e.y );
	float mor = 1.0 - smoothstep( 0.004, 0.009, d ), fine = fbm( u, 24.0 ), big = fbm( u, 4.0 );
	return vec3( ( 1.0 - mor ) * 0.8 + fine * 0.4, mix( 0.84 + ( h - 0.5 ) * 0.44 + ( fine - 0.5 ) * 0.4, 1.12, mor ) - smoothstep( 0.5, 0.8, big ) * 0.2, 0.4 );
}`,
};
// kekuatan relief tiap lapis
const BUMP = { paint: 0.55, asphalt: 0.6, grass: 1.1, soil: 1.2, leaf: 1.3, water: 0.8, fabric: 0.8, cloth: 0.9, corrugated: 1.0, roof: 1.2, facade: 0.8, window: 0.2 };

// dua tahap: resep menulis tinggi/warna/kilap, lalu satu shader umum membuat reliefnya
const MAIN = '\nvoid main() { o = vec4( R( vUv ), 1.0 ); }';
const RELIEF = LIB.slice(0, LIB.indexOf('float h1(')) + `
uniform sampler2D uH;
uniform float uB;
void main() {
	vec2 e = vec2( 1.0 / uS, 0.0 ); vec3 a = texture( uH, vUv ).xyz;
	vec2 n = vec2( texture( uH, vUv + e ).x - texture( uH, vUv - e ).x, texture( uH, vUv + e.yx ).x - texture( uH, vUv - e.yx ).x ) * uS * 0.0062 * uB;
	n /= sqrt( 1.0 + dot( n, n ) );
	o = vec4( 0.5 - n * 0.5, clamp( a.y * 0.5, 0.0, 1.0 ), clamp( a.z, 0.0, 1.0 ) );
}`;
const VS = '#version 300 es\nout vec2 vUv; void main() { vec2 p = vec2( ( gl_VertexID << 1 ) & 2, gl_VertexID & 2 ); vUv = p; gl_Position = vec4( p * 2.0 - 1.0, 0.0, 1.0 ); }';

export const surfTex = { value: null };
const baked = new WeakMap();
export const dropSurfaces = (renderer) => { baked.delete(renderer); };

// pasang tekstur ke sebuah renderer. size 0 = netral 1 piksel (renderer menu/ascii).
export function bakeSurfaces(renderer, size = 512, aniso = 2) {
    if (!renderer || !renderer.properties || !THREE.DataTexture2DArray) return false;
    const gl = renderer.getContext();
    if (!gl || !gl.texStorage3D || !gl.framebufferTextureLayer) return false;
    if (!surfTex.value) {
        surfTex.value = new THREE.DataTexture2DArray(null, 1, 1, TEX_N);
        surfTex.value.version = 0;
    }
    const had = baked.get(renderer);
    if (had && had.size === size) return true;
    if (had) gl.deleteTexture(had.tex);
    const S = Math.max(1, size), T = gl.TEXTURE_2D_ARRAY, tex = gl.createTexture();
    gl.activeTexture(gl.TEXTURE1);
    gl.bindTexture(T, tex);
    gl.texStorage3D(T, Math.floor(Math.log2(S)) + 1, gl.RGBA8, S, S, TEX_N);
    gl.texParameteri(T, gl.TEXTURE_WRAP_S, gl.REPEAT);
    gl.texParameteri(T, gl.TEXTURE_WRAP_T, gl.REPEAT);
    gl.texParameteri(T, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.texParameteri(T, gl.TEXTURE_MIN_FILTER, size ? gl.LINEAR_MIPMAP_LINEAR : gl.LINEAR);
    const ext = gl.getExtension('EXT_texture_filter_anisotropic');
    if (ext && aniso > 1) gl.texParameterf(T, ext.TEXTURE_MAX_ANISOTROPY_EXT, Math.min(aniso, gl.getParameter(ext.MAX_TEXTURE_MAX_ANISOTROPY_EXT)));
    const fb = gl.createFramebuffer(), vao = gl.createVertexArray();
    gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
    gl.viewport(0, 0, S, S);
    for (const c of [gl.BLEND, gl.DEPTH_TEST, gl.CULL_FACE, gl.SCISSOR_TEST, gl.STENCIL_TEST]) gl.disable(c);
    gl.colorMask(true, true, true, true);
    if (!size) {
        for (let i = 0; i < TEX_N; i++) {
            gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, tex, 0, i);
            gl.clearColor(0.5, 0.5, 0.5, 0.5); gl.clear(gl.COLOR_BUFFER_BIT);
        }
    } else {
        const sh = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); return s; };
        const vs = sh(gl.VERTEX_SHADER, VS);
        const link = (src) => {
            const p = gl.createProgram(), fs = sh(gl.FRAGMENT_SHADER, src);
            gl.attachShader(p, vs); gl.attachShader(p, fs); gl.linkProgram(p);
            return { p, fs };
        };
        const jobs = Object.keys(TEX).filter(n => R[n]).map(name => ({ name, ...link(LIB + R[name] + MAIN) })), rel = link(RELIEF);
        gl.getExtension('EXT_color_buffer_float');
        gl.activeTexture(gl.TEXTURE0);
        const ht = gl.createTexture(), hf = gl.createFramebuffer();
        gl.bindTexture(gl.TEXTURE_2D, ht);
        gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA16F, S, S);
        for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, k, gl.NEAREST);
        for (const k of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, k, gl.REPEAT);
        gl.bindFramebuffer(gl.FRAMEBUFFER, hf);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, ht, 0);
        gl.bindVertexArray(vao);
        const good = gl.getProgramParameter(rel.p, gl.LINK_STATUS);
        for (const j of jobs) {
            const ok = good && gl.getProgramParameter(j.p, gl.LINK_STATUS);
            if (!ok && globalThis.__gfxDebug) console.error('[surfaces]', j.name, gl.getShaderInfoLog(j.fs));
            if (ok) {
                gl.bindFramebuffer(gl.FRAMEBUFFER, hf);
                gl.useProgram(j.p);
                gl.uniform1f(gl.getUniformLocation(j.p, 'uS'), S);
                gl.drawArrays(gl.TRIANGLES, 0, 3);
            }
            gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
            gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, tex, 0, TEX[j.name]);
            if (ok) {
                gl.useProgram(rel.p);
                gl.uniform1i(gl.getUniformLocation(rel.p, 'uH'), 0);
                gl.uniform1f(gl.getUniformLocation(rel.p, 'uS'), S);
                gl.uniform1f(gl.getUniformLocation(rel.p, 'uB'), BUMP[j.name] || 1);
                gl.drawArrays(gl.TRIANGLES, 0, 3);
            } else { gl.clearColor(0.5, 0.5, 0.5, 0.5); gl.clear(gl.COLOR_BUFFER_BIT); }
            gl.deleteShader(j.fs); gl.deleteProgram(j.p);
        }
        gl.deleteShader(rel.fs); gl.deleteProgram(rel.p);
        gl.deleteFramebuffer(hf); gl.deleteTexture(ht);
        gl.deleteShader(vs);
        gl.activeTexture(gl.TEXTURE1);
        gl.generateMipmap(T);
    }
    gl.bindVertexArray(null);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.deleteFramebuffer(fb); gl.deleteVertexArray(vao);
    gl.activeTexture(gl.TEXTURE1); gl.bindTexture(T, null);
    gl.activeTexture(gl.TEXTURE0);
    gl.useProgram(null);
    if (renderer.resetState) renderer.resetState();
    const pr = renderer.properties.get(surfTex.value);
    pr.__webglInit = true; pr.__webglTexture = tex; pr.__version = 0;
    baked.set(renderer, { size, tex });
    return true;
}
