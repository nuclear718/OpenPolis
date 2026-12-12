shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/world/street_ray.gdshaderinc"

// Each vertex carries a finish: metal, roughness, clearcoat and light channel.
// All opaque bodywork can use one draw even as the brake and reverse lamps change.
instance uniform float braking = 0.0;
instance uniform float reversing = 0.0;
instance uniform vec4 paint_override = vec4(0.0);
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
	COLOR.rgb = mix(COLOR.rgb, paint_override.rgb, paint_override.a * (1.0 - COLOR.a));
}

float fleck(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float grain = fleck(floor(local_position * 620.0)) - 0.5;
	float scale = max(length(dFdx(local_position)), length(dFdy(local_position)));
	float sparkle = grain * (1.0 - smoothstep(0.001, 0.007, scale)) * UV2.x;
	ALBEDO = base * (1.0 + 0.10 * sparkle);
	METALLIC = UV.x;
	ROUGHNESS = clamp(UV.y + 0.08 * sparkle, 0.065, 1.0);
	CLEARCOAT = UV2.x;
	CLEARCOAT_ROUGHNESS = 0.11;
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	RADIANCE = street_ray(origin, ray, ROUGHNESS);
	float light = UV2.y;
	if (light < -1.5) {
		light = reversing * 5.0;
	} else if (light < 0.0) {
		light = 0.08 + braking * 6.0;
	}
	EMISSION = base * light;
}
