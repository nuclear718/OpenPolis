// Fair-faced precast concrete. Keep joints and tie holes continuous where the
// solid building shell is split into separate meshes around a shop entrance.
shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 face_m;
varying vec3 concrete;
varying float height;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 n = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	height = p.y;
	face_m = n.y > .5 ? p.xz : vec2(n.x > .5 ? p.z : p.x, height);
	concrete = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 panel = vec2(2.8, 1.7);
	vec2 grid = (face_m - vec2(0., 4.94)) / panel;
	vec2 edge = (.5 - abs(fract(grid) - .5)) * panel;
	float pixel = max(fwidth(face_m.x), fwidth(face_m.y));
	float dist = min(edge.x, edge.y);
	float seam = (1. - smoothstep(.004, .012 + pixel, dist)) * .014 / (.014 + pixel);
	float tie = (1. - smoothstep(.012, .021 + pixel, length(edge - vec2(.24,.17)))) * .027 / (.027 + pixel);
	float pore = texture(grain, face_m * 1.85).r;
	float grainy = texture(grain, face_m * .17).r;
	float bleed = texture(grain, face_m * vec2(.058, .006)).r;
	float batch = textureLod(grain, floor(grid) * .164, 1.).r;
	float runoff = (1. - smoothstep(.0,.17,edge.x)) * bleed;
	float base = 1. - smoothstep(.12, 1.6 + bleed, height);
	float recess = seam + tie;
	ALBEDO = concrete * (.696 + .23*grainy + .14*batch + .21*pore - .22*runoff - .2*base - .48*recess);
	ROUGHNESS = clamp(.62 + .19*grainy + .19*pore - .085*runoff, .56, .97);
	AO = 1. - .54*recess - .15*base;
	NORMAL_MAP = vec3(.5 + (pore - .5) * .135, .5 + (grainy - .5) * .091, 1.);
}
