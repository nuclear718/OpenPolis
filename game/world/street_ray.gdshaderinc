#include "res://game/world/garage_ray.gdshaderinc"

// One reflected ray against nearby axis-aligned buildings, in world space.
// A miss leaves the HDR environment intact. The hit material approximates
// window bays, soffits and the shop fascia at their original storey heights.
uniform int building_count;
uniform vec3 corner_min[12];
uniform vec3 corner_max[12];
uniform vec4 fascia[12];
uniform vec3 sun_direction;

vec4 exterior_ray(vec3 origin, vec3 ray, float blur) {
	vec3 inv = mix(vec3(-1.), vec3(1.), step(vec3(0.), ray)) / max(abs(ray), vec3(.00001));
	float depth = 72.;
	int hit = -1;
	vec3 slab = vec3(0.);
	for (int i = 0; i < building_count; i++) {
		vec3 a = (corner_min[i] - origin) * inv;
		vec3 b = (corner_max[i] - origin) * inv;
		vec3 near = min(a, b);
		vec3 far = max(a, b);
		float t = max(max(near.x, near.y), near.z);
		if (t > 0. && t < depth && t < min(min(far.x, far.y), far.z)) {
			depth = t;
			slab = near;
			hit = i;
		}
	}
	if (hit < 0) {
		return vec4(0.);
	}
	vec3 p = origin + depth * ray - corner_min[hit];
	vec3 face = -sign(ray) * step(vec3(depth), slab);
	float side = abs(face.x) > .5 ? p.z : p.x;
	float row = fract((p.y - 4.8) / 3.4);
	float pane = smoothstep(.11,.19,row) * (1. - smoothstep(.75,.83,row));
	pane *= smoothstep(.035,.12,abs(fract(side / 2.6) - .5));
	float light = max(0., dot(face, sun_direction));
	vec3 illumination = vec3(.28,.35,.46) + vec3(2.81,2.47,2.08) * light;
	vec3 tint = vec3(.42,.43,.43) * illumination;
	tint = mix(tint, vec3(.048,.097,.16) * (1. + light), pane);
	if (fascia[hit].w > 0. && p.y > fascia[hit].w) {
		float rise = p.y - fascia[hit].w - 3.1;
		float level = fract(rise / 3.6);
		float trim = 1. - smoothstep(.04,.113, min(level, 1. - level));
		trim = max(trim, smoothstep(.46, .49, abs(fract(side / 1.68) - .5)));
		vec3 glass = mix(vec3(.048,.083,.114), vec3(.19,.34,.48), smoothstep(.0,.65,ray.y));
		tint = rise < 0. ? vec3(.054,.075,.086) : mix(glass, vec3(.325,.34,.36) * illumination, trim);
	} else if (p.y < 4.8) {
		tint = p.y > 3.3 ? fascia[hit].rgb * illumination : vec3(.073,.09,.12);
		tint += vec3(2.,1.55,.97) * (1. - smoothstep(.0,.085,abs(3.3 - p.y)));
	}
	float fade = (1. - smoothstep(40.,72.,depth)) * (1. - smoothstep(.23,.46,blur));
	return vec4(tint, fade);
}

vec4 street_ray(vec3 origin, vec3 ray, float blur) {
	if (interior_weight <= 0.) {
		return exterior_ray(origin, ray, blur);
	}
	vec4 inside = garage_ray(origin, ray, blur);
	if (interior_weight >= 1.) {
		return inside;
	}
	// Sample both environments only while crossing the doorstep. Interpolate
	// premultiplied colour so a sky miss never darkens the opposite hit.
	vec4 outside = exterior_ray(origin, ray, blur);
	float a = outside.a * (1. - interior_weight);
	float b = inside.a * interior_weight;
	return vec4((outside.rgb * a + inside.rgb * b) / max(.0001, a + b), a + b);
}
