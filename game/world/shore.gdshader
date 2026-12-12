shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 stone;
varying vec3 p;

void vertex() {
	stone = pow(COLOR.rgb, vec3(2.2));
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec2 uv = p.xz + p.y * vec2(.58, 1.62);
	float sediment = texture(grain, uv * .021).r;
	float grain_fine = texture(grain, uv * .26).r;
	float damp = 1. - smoothstep(-1.2, -.05 + sediment, p.y);
	ALBEDO = stone * (.46 + .52 * sediment + .62 * grain_fine) * (1. - damp * .56);
	ROUGHNESS = .83 - damp * .55;
}
