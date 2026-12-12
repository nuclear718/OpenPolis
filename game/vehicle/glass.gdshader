shader_type spatial;
#include "res://game/world/street_ray.gdshaderinc"

varying float transmission;

void vertex() {
	// The windscreen faces local -Z. Side and rear panes have a darker laminate.
	transmission = mix(.44, .62, smoothstep(.2, .5, -NORMAL.z));
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	ROUGHNESS = .077;
	vec4 hit = street_ray(origin, ray, ROUGHNESS);
	ALBEDO = vec3(.005,.014,.018);
	METALLIC = 0.;
	// The outer glass and the second laminated surface both reflect light.
	SPECULAR = .65;
	// Dielectric glass with a refractive index of 1.5. Account for the
	// longer absorption path and the loss of transmission near the edge.
	float nv = clamp(dot(NORMAL, VIEW), 0., 1.);
	float path = inversesqrt(1. - (1. - nv*nv) / 2.25);
	float edge = pow(1. - nv, 5.);
	ALPHA = 1. - pow(transmission, path) * (1. - edge);
	// Preserve reflected light through alpha blending; the remainder comes
	// from the engine's indirect specular pass, as on the body panels.
	float share = hit.a * .72;
	AO = 1. - share;
	EMISSION = hit.rgb * mix(.068, 1., edge) * share / ALPHA;
}
