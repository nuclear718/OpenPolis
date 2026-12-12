// Intersect the view ray with a room behind each opaque pane. Local XY is
// the shopfront, Z is depth. All panes in one block share a single draw.
shader_type spatial;
#include "res://game/world/street_ray.gdshaderinc"

uniform bool retail = false;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 ray;
varying flat vec3 pane;
varying flat vec2 size_m;
varying flat float seed;
varying flat float style;
varying vec3 position_ws;

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void vertex() {
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	vec3 z = MODEL_MATRIX[2].xyz;
	size_m = vec2(length(x), length(y));
	position_ws = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 view_ray = position_ws - CAMERA_POSITION_WORLD;
	ray = vec3(dot(view_ray, x / size_m.x), dot(view_ray, y / size_m.y), -dot(view_ray, normalize(z)));
	seed = hash(MODEL_MATRIX[3].xz + MODEL_MATRIX[3].y);
	style = COLOR.a;
	pane = pow(COLOR.rgb, vec3(2.2));
}

float rect(vec2 uv, vec2 p, vec2 half_size, float feather) {
	vec2 d = abs(uv - p) - half_size;
	return 1. - smoothstep(.0, feather, max(d.x, d.y));
}

void fragment() {
	vec2 uv = vec2(UV.x, 1. - UV.y);
	float depth = retail ? 4.4 : 3.1;
	vec3 dir = ray / vec3(size_m, depth);
	vec3 signs = step(vec3(.0), dir);
	vec3 origin = vec3(uv, 0.);
	vec3 t = abs(signs - origin) / max(abs(dir), vec3(.00001));
	float d = min(t.x, min(t.y, t.z));
	vec3 room = origin + dir * d;
	vec2 wall = t.x < t.z ? vec2(room.z, room.y) : room.xy;
	float warm = retail ? .38 + .41 * seed : smoothstep(.78, .85, seed);
	float px = max(.004, min(.1, fwidth(uv.x) + fwidth(uv.y)));
	float ceiling = step(.999, room.y);
	float floor_plane = 1. - step(.001, room.y);
	float ao = smoothstep(.0, .35, min(room.y, 1. - room.y));
	vec3 amber = mix(vec3(1., .54, .26), vec3(1., .8, .49), fract(seed * 15.1));
	vec3 backdrop = mix(vec3(.012, .024, .036), amber * .168, warm) * (.42 + .58 * ao);
	float fixtures = 0.;
	if (retail && style < .25) {
		// Shelves of bottles, tins and boxes.
		vec2 rack = vec2(wall.x * 14. + seed, wall.y * 5.);
		vec2 shelf = fract(rack);
		float product = hash(floor(rack) + seed);
		vec3 hue = mix(vec3(.018, .19, .14), vec3(.49, .095, .03), product);
		hue = mix(hue, vec3(.79, .57, .32), step(.59, hash(floor(rack * .5))));
		float rows = step(.2, wall.y) * (1. - step(.8, wall.y));
		float h = .18 + .22 * product;
		float bottle = step(.43, hash(floor(rack) + 32.));
		float level = (shelf.y - .07) / (2. * h);
		float body = .36 - bottle * .23 * smoothstep(.68, .82, level);
		float item = rect(shelf, vec2(.5, .07 + h), vec2(body, h), .058 + px * 3.);
		float label = rect(vec2(shelf.x, level), vec2(.5, .41), vec2(.32, .145), .047);
		vec3 packaging = mix(hue, vec3(.74,.61,.40), label * .84);
		packaging *= .94 - abs(shelf.x - .43) * (.45 + .86 * bottle);
		packaging += .21 * bottle * (1. - smoothstep(.016, .08, abs(shelf.x - .36)));
		packaging = mix(packaging, vec3(.16,.09,.03), step(.91, level));
		backdrop *= 1. - rows * .82;
		backdrop += rows * item * packaging * .34;
		fixtures = rows * (1. - smoothstep(.034, .06 + px, shelf.y)) * .19;
	} else if (retail && style < .5) {
		// Timber slats, a marble service desk and pendant.
		float timber = .62 + .26 * sin(wall.x * 119.);
		backdrop *= vec3(.8, .54, .38) * timber;
		float counter = 1. - smoothstep(.32, .33 + px, wall.y);
		float veins = texture(grain, wall * vec2(.54,.16) + seed).r;
		backdrop = mix(backdrop, vec3(.049, .056, .066) * (.22 + veins), counter);
		fixtures = rect(wall, vec2(.5, .34), vec2(.5, .009), px) * .55;
		float pos = .23 + seed * .52;
		backdrop *= 1. - .86 * rect(wall, vec2(pos, .89), vec2(.004, .2), px);
		fixtures += rect(wall, vec2(pos, .693), vec2(.085, .034), px) * 2.;
		backdrop *= 1. - .91 * rect(wall, vec2(1. - pos, .42), vec2(.12, .062), px);
	} else {
		// Framed artwork and upholstered seating.
		vec2 center = vec2(.34 + .24 * seed, .58);
		vec2 extent = vec2(.13 + .1 * seed, .16);
		float picture = rect(wall, center, extent, px);
		vec3 art = mix(vec3(.07, .11, .15), amber, .52 + .39 * sin(wall.y * 11. + seed * 24.));
		backdrop *= 1. - .9 * rect(wall, center, extent + .026, px);
		backdrop += art * picture * (.09 + .32 * warm);
		backdrop *= 1. - .86 * rect(wall, vec2(.57, .15), vec2(.4, .18), px);
		float curtains = .08 + .54 * fract(seed * 4.67);
		float pleat = .65 + .25 * sin(uv.x * 92.);
		backdrop = mix(backdrop, vec3(.14, .13, .105) * (.4 + warm) * pleat,
			1. - smoothstep(curtains, curtains + px, uv.x));
	}
	vec2 tile = fract(room.xz * vec2(2., 3.));
	float spot = 1. - smoothstep(.06, .14 + px, length(tile - .5));
	backdrop = mix(backdrop, vec3(.034, .04, .043) + amber * .07 * warm, ceiling);
	backdrop *= 1. - floor_plane * .68;
	float sill = smoothstep(0., .036, min(min(uv.x, 1. - uv.x), min(uv.y, 1. - uv.y)));
	float blinds = .05 + .38 * fract(seed * 12.);
	if (style > .75 && seed < .61 && uv.y > 1. - blinds) {
		backdrop = vec3(.085, .086, .082) * (.9 + .2 * sin(uv.y * 172.));
	}
	// Laminated shop glass is clearer than the solar-control office glazing.
	// A shallow bow within each panel breaks up straight reflected lines.
	float sheen = smoothstep(.0, .86, normalize(ray).z);
	vec2 bow = sin(TAU * uv) * (.003 + .006 * seed);
	float runoff = texture(grain, uv * vec2(.85, .12) + seed).r;
	NORMAL = normalize(NORMAL + bow.x * TANGENT - bow.y * BINORMAL);
	ALBEDO = pane * (retail ? .072 : .13) * sill;
	EMISSION = (backdrop + amber * warm * (ceiling * spot * 1.74 + fixtures))
		* sill * (.07 + .93 * sheen) * (retail ? .84 : .36);
	ROUGHNESS = .055 + seed * .036 + .092 * runoff + .12 * (1. - sill);
	SPECULAR = retail ? .77 : .95;
	AO = .58 + .42 * sill;
	// The panel sits in front of the shell, so the outward ray cannot hit
	// the building it belongs to. Outside the budget, fall back to the sky.
	if (building_count > 0 && -VERTEX.z < 54.) {
		vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		vec4 street = exterior_ray(position_ws, reflected, ROUGHNESS);
		// Reserve the traced share before SDFGI resolves the rougher probe.
		float share = .64 * street.a * (1. - smoothstep(36., 54., -VERTEX.z));
		float edge = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 5.);
		float fresnel = mix(.16 * SPECULAR * SPECULAR, 1., edge);
		AO *= 1. - share;
		EMISSION += street.rgb * fresnel * share;
	}
}
