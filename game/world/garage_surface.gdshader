// Poured formwork and a worn epoxy screed, mapped in local metres.
// Grain is the district's tileable, mipmapped aggregate, not a screen effect.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool slab = false;
uniform bool rear = false;
varying vec2 uv_m;

void vertex() {
	uv_m = slab ? vec2(VERTEX.x, 6. + VERTEX.y) : VERTEX.xy + vec2(0., 2.1);
}

float noise_at(vec2 uv) {
	return texture(grain, uv).r;
}

float rect(vec2 p, vec2 extent) {
	vec2 d = abs(p) - extent;
	float aa = max(max(fwidth(p.x), fwidth(p.y)) * .56, .0008);
	return 1. - smoothstep(-aa, aa, max(d.x, d.y));
}

// Stencil painted through the same wear mask as the lane lines.
float bay_number(vec2 p) {
	p -= vec2(-.075, 1.03);
	vec2 zero = p + vec2(.128, 0.);
	float shape = length(vec2(max(abs(zero.x) - .087, 0.), max(abs(zero.y) - .264, 0.)));
	float rim = 1. - smoothstep(.054, .072, abs(shape - .095));
	float bridges = 1. - rect(zero, vec2(.021, .54));
	float one = rect(p - vec2(.36, 0.), vec2(.068, .421));
	float tip = rect(vec2(p.x, p.y - p.x * .78) - vec2(.262, .10), vec2(.099, .068));
	return max(max(one, tip), rim * bridges);
}

// A car rarely arrives perfectly straight. Each track fades over different
// portions of the bay; the grooves are negative space between tread ribs.
float tyre(vec2 p, float wear, float side) {
	float x = abs(p.x - .82 * side);
	float edge = 1. - smoothstep(.104, .143, x);
	float rib = smoothstep(.001, .012, abs(fract(x / .048) - .5) * .048);
	rib = mix(rib, .8, smoothstep(.007, .029, fwidth(x)));
	return edge * (.36 + .64 * rib) * smoothstep(.30, .68, wear);
}

void fragment() {
	vec2 p = uv_m;
	vec2 q = mat2(vec2(.8, .6), vec2(-.6, .8)) * p;
	float cloud = noise_at(q * .13);
	float grit = noise_at(p * 1.63);
	float pores = noise_at(q * 5.1);
	float mottled = noise_at(p * .49);
	float streak = noise_at(p * vec2(1.76, .103));
	float dust = smoothstep(.51, .84, grit * .52 + pores * .48);
	float aggregate = .36 * (cloud - .5) + .48 * (mottled - .5) + .42 * (grit - .5);
	vec2 delta = (fract((p + vec2(.08, .04)) / vec2(2., 1.38)) - .5) * vec2(2., 1.38);
	float groove;
	vec3 base;
	float rough;
	float shade;
	float polish;
	if (slab) {
		float x = abs(p.x);
		// Independent sealed pours with control joints and finely chipped paint.
		vec2 pitch = vec2(4.6, 3.52);
		vec2 grid = abs(fract((p + vec2(0., .53)) / pitch) - .5) * pitch;
		groove = 1. - smoothstep(.002, .009 + max(fwidth(p.x), fwidth(p.y)) * .45, min(grid.x, grid.y));
		base = vec3(.183, .194, .193) * (1. + aggregate + .16 * (pores - .5));
		base *= mix(vec3(1.), vec3(.47, .58, .62), smoothstep(1.50, 1.53, x));
		vec2 lane = vec2(x - 1.55, p.y - 4.25);
		float path = rect(lane, vec2(.054, 3.84));
		float ends = rect(vec2(x, abs(p.y - 4.25) - 3.795), vec2(1.57, .047));
		float hatching = rect(vec2(x - 1.821, p.y - 4.25), vec2(.174, 3.84));
		float hazard = smoothstep(.43, .48, fract((p.y - x) / .57));
		float apron = rect(vec2(x - 3.37, p.y - 4.88), vec2(.72, 1.79));
		float rim = rect(vec2(x - 3.37, p.y - 4.88), vec2(.81, 1.88)) - apron;
		float loss = 1. - smoothstep(.54, .82, .47 * grit + .30 * pores + .23 * mottled);
		base = mix(base, vec3(.028, .040, .046), hatching * .82 + apron * .5);
		base = mix(base, vec3(.81, .47, .06), loss * max(hatching * hazard, rim) * .87);
		base = mix(base, vec3(.76, .79, .72), loss * max(max(path, ends), bay_number(p)) * .92);
		// Scuffed alternate approaches, oily patches and small mineral inclusions.
		float marks = 0.;
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? -1. : 1.;
			marks += tyre(p, streak*.65 + mottled*.35, s);
			marks += .64 * tyre(p + vec2(.33 - p.y*.089 + .004*p.y*p.y, 0.), grit*.45 + cloud*.55, s);
			marks += .48 * tyre(p - vec2(.78*exp(-p.y*.79), 0.), mottled, s);
		}
		marks *= 1. - smoothstep(6.43, 8.31, p.y);
		float oil = smoothstep(.586, .659, cloud*.29 + mottled*.52 + grit*.19);
		base *= 1. - .49 * min(1., marks) - .28 * oil;
		rough = clamp(.32 + .26 * (grit - .5) + .16 * (cloud - .5) + .12 * marks - .13 * oil, .175, .67);
		shade = smoothstep(0., .78, min(7. - x, 12. - p.y));
		float desk = max(x - 3.78, abs(p.y - 9.8) - .55);
		float posts = max(abs(x - 3.53) - .39, abs(p.y - 4.85) - .46);
		shade *= smoothstep(-.03, .39, min(desk, posts));
		polish = .23;
	} else {
		// Rough panel joints, tie-rod marks and flaking paint at floor level.
		vec2 seam = vec2(1., .69) - abs(delta);
		groove = 1. - smoothstep(.003, .012, min(seam.x, seam.y));
		float tie = length(abs(delta) - vec2(.74, .50));
		groove += .76 * (1. - smoothstep(.018, .029, tie));
		base = mix(vec3(.15, .17, .176), vec3(.255, .256, .24), cloud);
		base *= 1. + aggregate + .26 * (streak - .5);
		float skirt = 1. - smoothstep(1.18, 1.19, p.y);
		float stripe = 1. - smoothstep(.055, .062, abs(p.y - 1.33));
		float dark = rear ? 1. : skirt;
		base = mix(base, vec3(.037,.048,.054) * (1. + aggregate), dark);
		if (rear) {
			float race = p.x - p.y * .71;
			stripe = rect(vec2(race + .32, 0.), vec2(.135, 5.));
			stripe += rect(vec2(race - .12, 0.), vec2(.22, 5.));
			stripe += rect(vec2(race - .99, 0.), vec2(.54, 5.));
			stripe *= .78 * smoothstep(.06, .47, grit);
		}
		base = mix(base, vec3(.012, .247, .236) * (1. + aggregate), stripe);
		rough = .69 + .18 * (pores - .5) - .18 * stripe;
		shade = smoothstep(.01, .96, min(p.y, 4.2 - p.y));
		polish = .0;
	}
	ALBEDO = max(vec3(.002), base * (.98 - .51 * groove - .23 * dust) * (.62 + .38 * shade));
	ROUGHNESS = clamp(rough + .09 * groove, .11, .93);
	AO = (.64 + .36 * shade) * (1. - .33 * groove);
	CLEARCOAT = polish;
	CLEARCOAT_ROUGHNESS = rough;
	vec2 flecks = vec2(grit - .5, pores - .5) * (slab ? .037 : .096);
	NORMAL_MAP = vec3(.5 + flecks, 1.);
}
