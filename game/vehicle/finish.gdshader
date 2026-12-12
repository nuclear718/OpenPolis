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
	float footprint = max(length(dFdx(local_position)), length(dFdy(local_position)));
	float cone = length(fwidth(reflect(-VIEW, NORMAL)));
	ALBEDO = base;
	METALLIC = UV.x;
	ROUGHNESS = UV.y;
	CLEARCOAT = UV2.x;
	CLEARCOAT_ROUGHNESS = 0.11;
	if (COLOR.a < .5) {
		// The transparent binder filters light travelling to and from the
		// metal flakes. Its longer path at grazing incidence deepens the tint.
		float nv = clamp(dot(NORMAL, VIEW), 0., 1.);
		float path = inversesqrt(1. - (1. - nv*nv) / 2.25);
		// Compress the brightest pigment values into a plausible reflectance
		// range without crushing the darker lagoon paint. Part of the flake
		// bed is untinted aluminium, preserving the reflected light's hue.
		float peak = max(max(base.r, base.g), base.b);
		vec3 pigment = base / (1. + .48 * peak);
		pigment = mix(pow(pigment, vec3(path)), vec3(.59), .035);
		// Average the flake distribution once it falls below a pixel.
		float resolved = 1. - smoothstep(.001, .004, footprint);
		float flakes = (fleck(floor(local_position * 620.)) - .5) * resolved;
		ALBEDO = pigment * (1. + .18 * flakes);
		METALLIC = UV.x + .05 + .08 * flakes;
		ROUGHNESS = UV.y - .015 - .08 * flakes;
		// Small variations in the cured clearcoat soften reflections at
		// inspection distance. Keep the perturbation fixed to the panel.
		vec3 phase = local_position * vec3(24., 32., 17.);
		vec3 ripple = sin(phase.yzx + 1.5 * sin(phase.zxy));
		float resolved_coat = 1. - smoothstep(.015,.08,footprint);
		vec3 slope = ripple * (.0017 * resolved_coat);
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * slope);
		CLEARCOAT_ROUGHNESS = .082 + .013 * ripple.x * resolved_coat + .017 * flakes;
	}
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	float light = UV2.y;
	if (light < -1.5) {
		light = reversing * 5.0;
	} else if (light < 0.0) {
		light = 0.08 + braking * 6.0;
	}
	EMISSION = base * light;

	// SDFGI can replace RADIANCE with its probe result. Use AO to reserve
	// part of the indirect light for the traced reflection. Direct lights
	// stay in Godot's GGX pass and a miss leaves the full probe.
	if (ROUGHNESS < .46 && (building_count > 0 || interior_weight > 0.)) {
		vec4 hit = street_ray(origin, ray, mix(ROUGHNESS, CLEARCOAT_ROUGHNESS, CLEARCOAT));
		float edge = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 5.);
		vec3 f0 = mix(vec3(.04), ALBEDO, METALLIC);
		vec3 fresnel = mix(f0, vec3(1.), edge);
		float coat = CLEARCOAT * mix(.04, 1., edge);
		vec3 reflectance = mix(fresnel, vec3(1.), coat);
		// Blend toward the filtered probe on strongly curved, subpixel details.
		float share = hit.a * .67 / (1. + 9. * cone);
		AO = 1. - share;
		EMISSION += hit.rgb * reflectance * share;
	}
}
