// Ray from a paint, glass or polished alloy fragment in the APEX garage.
// Project into the local room box, including the open side facing the street.
// Light positions share the same metre scale as GarageRoom._ceiling().
uniform mat4 garage_frame;
uniform float interior_weight = 0.;

vec4 garage_ray(vec3 origin, vec3 ray, float blur) {
	vec3 p = (garage_frame * vec4(origin, 1.)).xyz;
	vec3 r = mat3(garage_frame) * ray;
	vec3 wall = mix(vec3(-6.9, .01, -11.91), vec3(6.9, 3.47, 0.), step(vec3(0.), r));
	vec3 lengths = abs(wall - p) / max(abs(r), vec3(.00001));
	float d = min(min(lengths.x, lengths.y), lengths.z);
	vec3 at = p + r * d;
	float fade = 1. - smoothstep(-.12, .05, p.z);
	fade *= 1. - smoothstep(.23, .47, blur);
	if (d == lengths.z && r.z > 0.) {
		// Leave the sky in the open doorway.
		return vec4(0.);
	}
	vec3 light = vec3(.056, .077, .098);
	float feather = clamp(d * blur * .29, .027, .51);
	if (d == lengths.y && r.y > 0.) {
		float x = abs(at.x);
		float y = -at.z;
		float strip = abs(abs(x - 3.115) - 1.525) - .129;
		float ends = abs(abs(y - 4.645) - 2.255) - 1.48;
		float bar = max(abs(x - 1.91) - 1.48, abs(y - 9.64) - .129);
		float rim = min(max(strip, ends), bar);
		vec3 lamp = y > 8.64 ? vec3(1., .83, .65) : vec3(.78, .91, 1.);
		float energy = .138 / (.10 + feather);
		light += lamp * energy * (3.28 - 3.28 * smoothstep(-feather, feather, rim));
	} else if (d == lengths.x) {
		float task = abs(at.y - 2.52);
		float span = abs(at.z + 4.93) - 3.44;
		light += vec3(.78, .91, 1.) * (1. - smoothstep(.02, .05 + feather, max(task, span)));
	} else if (d == lengths.z) {
		float liner = abs(abs(at.x) - 4.06);
		light += vec3(.06, .76, .66) * (1. - smoothstep(.01, .03 + feather, liner));
	} else {
		light = vec3(.095, .128, .163);
	}
	return vec4(light, fade);
}
