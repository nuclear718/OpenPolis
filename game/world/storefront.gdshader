// Intersect the view ray with a room behind each opaque pane. Local XY is
// the shopfront, Z is depth. All panes in one block share a single draw.
shader_type spatial;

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
	vec3 t = (signs - origin) / (dir + vec3(.00001));
	float d = min(t.x, min(t.y, t.z));
	vec3 room = origin + dir * d;
	vec2 wall = t.x < t.z ? vec2(room.z, room.y) : room.xy;
	float warm = retail ? .43 + .46 * seed : smoothstep(.67, .75, seed);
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
		float h = .1 + .27 * product;
		float item = rect(shelf, vec2(.5, .07 + h), vec2(.36, h), .08);
		backdrop *= 1. - rows * .78;
		backdrop += rows * item * hue * .44;
		fixtures = rows * (1. - smoothstep(.045, .085 + px, shelf.y)) * .27;
	} else if (retail && style < .5) {
		// Timber slats, a marble service desk and pendant.
		float timber = .62 + .26 * sin(wall.x * 119.);
		backdrop *= vec3(.8, .54, .38) * timber;
		float counter = 1. - smoothstep(.32, .33 + px, wall.y);
		backdrop = mix(backdrop, vec3(.049, .056, .066), counter);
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
	float sheen = smoothstep(.0, .36, normalize(ray).z);
	float warp = sin(position_ws.x * 2. + position_ws.y * .7 + position_ws.z * .8);
	float runoff = texture(grain, uv * vec2(.69, .145)).r;
	NORMAL_MAP = vec3(.5 + .012 * warp, .5 + .008 * cos(uv.y * 6.28), 1.);
	ALBEDO = pane * vec3(.21, .24, .27) * sill;
	EMISSION = (backdrop + amber * warm * (ceiling * spot * 2.8 + fixtures)) * sill * (.12 + .88 * sheen);
	ROUGHNESS = .062 + seed * .057 + runoff * .064;
	METALLIC = .35;
	SPECULAR = .91;
}
