// Salt-weathered stucco, scored panel joints and rain streaks in world metres.
shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 normal_axis;
varying vec3 plaster;
varying float base;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	normal_axis = abs(mat3(MODEL_MATRIX) * NORMAL);
	base = MODEL_MATRIX[3].y - 0.5 * length(MODEL_MATRIX[1].xyz);
	plaster = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 st = vec2(normal_axis.z > normal_axis.x ? pos.x : pos.z, pos.y - base);
	float fine = texture(grain, st * 0.31).r;
	float stain = texture(grain, st * vec2(.032, .006)).r;
	float cast = texture(grain, st * .013).r;
	vec2 groove = abs(fract(st / vec2(2.75, 1.7)) - .5) * vec2(2.75, 1.7);
	float dist = min(groove.x, groove.y);
	float pixel = max(fwidth(st.x), fwidth(st.y));
	float joint = (1. - smoothstep(.003, .012 + pixel, dist)) * .012 / (.012 + pixel);
	float age = 1. - smoothstep(.0, 1.9 + stain, st.y);
	float edge = min(min(UV.x, 1. - UV.x), min(UV.y, 1. - UV.y));
	ALBEDO = plaster * (.55 + .36 * cast + .17 * stain + .24 * fine - .14 * age - .30 * joint);
	ROUGHNESS = .68 + .2 * stain - .23 * age;
	AO = .86 + .14 * smoothstep(.0, .035, edge);
	NORMAL_MAP = vec3(.5 + (fine - .5) * .075, .5 + (stain - .5) * .055, 1.);
}
