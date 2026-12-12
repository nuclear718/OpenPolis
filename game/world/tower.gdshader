// UV.x measures distance around the rounded plate. Window bays stay aligned
// around the corners and at the closing seam, even on a scaled floor plan.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool band = false;
varying vec3 tint;
varying vec2 metres;
varying vec2 tiles;
varying flat float roof;
varying flat float seed;

float random_cell(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1591, .1193, .1277));
	q += dot(q, q.yzx + 31.71);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	vec3 scale_m = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float perimeter = 1.73 * (scale_m.x + scale_m.z);
	metres = UV * vec2(perimeter, scale_m.y);
	tiles = UV * round(vec2(perimeter / 1.68, max(1., scale_m.y / 3.6)));
	tint = pow(COLOR.rgb, vec3(2.2));
	seed = random_cell(MODEL_MATRIX[3].xz);
	roof = abs(NORMAL.y);
	if (roof > .5) {
		metres = VERTEX.xz * scale_m.xz;
	}
}

void fragment() {
	float streak = texture(grain, metres * vec2(.088, .008) + seed).r;
	float brush = texture(grain, metres * vec2(.045, 2.6)).r;
	float runoff = texture(grain, metres * vec2(.57, .024)).r;
	vec2 cell = floor(tiles);
	vec2 pos = fract(tiles);
	vec2 edge = min(pos, 1. - pos);
	vec2 px = clamp(fwidth(tiles), vec2(.003), vec2(.55));
	vec2 frame = 1. - smoothstep(vec2(.017, .068) - .55 * px, vec2(.032, .104) + .55 * px, edge);
	float joint = (1. - smoothstep(.005, .016 + px.x, edge.x)) * .018 / (.018 + px.x);
	if (band || roof > .5) {
		float lip = 1. - smoothstep(.018, .19, edge.y);
		ALBEDO = tint * (.74 + .26 * brush + .24 * streak - .37 * joint + .24 * lip);
		METALLIC = .86 - .14 * runoff;
		ROUGHNESS = .14 + .17 * brush + .135 * streak + .24 * joint;
		AO = 1. - .37 * joint;
	} else {
		float pane = random_cell(cell + 65. * seed);
		float office = random_cell(vec2(floor(cell.x / 4.), cell.y) + seed);
		float shade = (1. - smoothstep(.2, .2 + px.y, edge.y)) * .32;
		float blind = smoothstep(.96 - .65 * office, 1. - .65 * office + px.y, pos.y) * step(.66, pane);
		vec3 glass = mix(vec3(.029, .069, .092), vec3(.087, .137, .157), seed);
		glass *= (.58 + .46 * pane + .21 * office - shade) * (.79 + .36 * streak);
		glass += vec3(.106, .109, .099) * blind;
		float rib = max(frame.x, frame.y);
		vec3 spandrel = tint * (.43 + .17 * brush + .22 * frame.x - .26 * joint);
		ALBEDO = mix(glass, spandrel, rib);
		ROUGHNESS = mix(.077 + .061 * runoff + .035 * pane, .21 + .11 * streak, rib);
		METALLIC = mix(.38, .82, rib);
		SPECULAR = mix(.87, .48, rib);
		AO = 1. - .19 * rib - .3 * joint;
		// Panel bow and slightly different glazing normals catch moving highlights.
		vec2 bow = sin(pos * TAU) * (.008 + .009 * pane) * (1. - rib) * (1. - px.x);
		vec3 up = VIEW_MATRIX[1].xyz;
		vec3 along = normalize(cross(NORMAL, up));
		NORMAL = normalize(NORMAL + along * bow.x + up * bow.y);
		float lamp = step(.91, office) * (1. - rib) * (1. - smoothstep(.11, .18 + px.y, abs(pos.y - .72)));
		EMISSION = vec3(.62, .46, .29) * lamp * .51;
	}
}
