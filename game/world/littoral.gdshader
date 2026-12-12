shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	vec2 swell = vec2(.006, -.001) * TIME;
	vec2 a = texture(grain, pos * vec2(.008, .018) + swell).rg;
	float b = texture(grain, pos * vec2(.018, .041) - swell.yx).r;
	float c = texture(grain, pos * vec2(.078, .13) + swell * 2.).r;
	vec2 ripples = vec2((a.r + b) * .5, (b + c) * .5);
	NORMAL_MAP = vec3(.5 + (ripples - .5) * vec2(.39, .6), 1.);
	ALBEDO = mix(vec3(.008, .083, .105), vec3(.045, .25, .255), a.r);
	ROUGHNESS = .19 + .098 * c;
	SPECULAR = .74;
}
