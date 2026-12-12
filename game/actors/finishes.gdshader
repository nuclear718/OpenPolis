shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// UV.x encodes roughness. Negative UV.y selects fabric instead of metal.
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec3 dye = COLOR.rgb;
	if (UV.y < 0.0) {
		// Fade sub-pixel threads before they alias in the driving view.
		vec2 warp = point.xy + point.z * vec2(0.68, -0.32);
		float fade = 1.0 - smoothstep(0.001, 0.003, length(fwidth(warp)));
		dye *= 1.0 + 0.075 * fade * sin(1550.0 * warp.x) * sin(1500.0 * warp.y);
	}
	ALBEDO = dye;
	ROUGHNESS = UV.x;
	METALLIC = max(0.0, UV.y);
}
