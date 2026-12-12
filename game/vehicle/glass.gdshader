shader_type spatial;
#include "res://game/world/street_ray.gdshaderinc"

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	RADIANCE = street_ray(origin, ray, .095);
	ALBEDO = vec3(.008,.027,.045);
	ROUGHNESS = .095;
	METALLIC = .07;
	SPECULAR = .81;
	CLEARCOAT = 1.;
	CLEARCOAT_ROUGHNESS = .07;
	// Keep occupants legible head-on and favor reflections at glancing angles.
	ALPHA = mix(.49, .86, pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.));
}
