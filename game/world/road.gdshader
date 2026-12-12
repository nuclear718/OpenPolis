// Dry aggregate, sealed repairs and worn thermoplastic. Coordinates in metres.
shader_type spatial;
#include "res://game/world/street_ray.gdshaderinc"

uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool paving;
uniform bool marking;
uniform float axes[17];
uniform int axis_count;
varying vec2 street;
varying vec3 tint;

void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	tint = pow(COLOR.rgb, vec3(2.2));
}

// Traffic polishes the same two paths in each lane.
float wheel_paths(vec2 pos, float drift) {
	vec2 distance_to_line = vec2(1e3);
	for (int i = 0; i < axis_count; i++) {
		distance_to_line = min(distance_to_line, abs(pos - axes[i]));
	}
	vec2 rut = abs(abs(distance_to_line - 3.6 + drift) - .82);
	return 1. - smoothstep(.125, .51, min(rut.x, rut.y));
}

void fragment() {
	// Skew the aggregate gently to avoid a repeating line of cracks.
	vec2 warp = vec2(texture(grain, street * .0017).r, texture(grain, street.yx * .0022).r) - .5;
	vec2 st = paving ? street / 2.8 : (street + warp * 1.23) / 5.12;
	vec3 rock = texture(base, st).rgb;
	vec2 relief = texture(normal_gl, st).rg - .5;
	vec2 properties = texture(arm, st).rg;
	float fine = texture(grain, street * .125).r;
	float cloud = texture(grain, street * .0076).r;
	float soil = texture(grain, street * .021).r;
	float patina = .52*cloud + .36*soil + .12*fine;
	float strength = .64;
	AO = properties.x;
	if (paving) {
		vec2 cut = abs(fract(street / 1.5 + .5) - .5) * 1.5;
		float pixel = max(fwidth(street.x),fwidth(street.y));
		float groove = (1.-smoothstep(.003, .011 + pixel, min(cut.x,cut.y))) * .018/(.018+pixel);
		float panel = fract(dot(floor(street / 1.5 + .5), vec2(.319, .859)));
		ALBEDO = tint * (rock * 1.11 + .17) * (.96 - .64*groove - .27*soil + .09*panel);
		ROUGHNESS = .43 + .32*properties.y - .12*patina + .16*groove;
	} else {
		float tyre = wheel_paths(street, (cloud-.5)*.33);
		// Repaired seams have a narrow darker bead of bitumen. Stagger
		// the two cut lines and break up the edges with the same aggregate.
		vec2 cut = abs(fract((street + warp * .23) / vec2(17.6, 27.1) + vec2(.46, .27)) - .5);
		float edge_m = min(cut.x * 17.6, cut.y * 27.1) + .029 * (fine - .5);
		float width = max(fwidth(edge_m), .002);
		float seam = (1. - smoothstep(.009, .03 + width, edge_m)) * .034 / (.034 + width);
		float seal = smoothstep(.49, .76, patina + .052 * tyre + .023 * (properties.x - .5));
		float grit = smoothstep(.52, .79, fine * .45 + soil * .55);
		float dust = smoothstep(.61, .81, soil) * (1. - tyre);
		vec3 stone = rock * vec3(.44, .516, .625) * (1. - .24*seal - .22*tyre - .47*seam);
		stone += dust * vec3(.021, .017, .012);
		float rough = .28 + properties.y * .43 - .25 * seal - .069 * tyre - .086 * seam;
		if (marking) {
			float edge = min(min(UV.x,1.-UV.x), min(UV.y,1.-UV.y));
			float chips = .45*properties.x + .35*fine + .2*soil + .12*smoothstep(0.,.085,edge);
			float cover = smoothstep(.55, .80, chips - .034 * tyre - .056 * seam);
			stone = mix(stone, tint * (.36+.18*soil+.24*properties.x), cover);
			rough = mix(rough, .47 - .085*seal + .087*grit, cover);
		}
		ALBEDO = stone * (.83+.29*cloud);
		ROUGHNESS = clamp(rough + .071*grit, .18, .94);
		strength = mix(.64, .23, seal);
		// A grazing reflection on polished aggregate falls away on rough patches.
		if (building_count > 0 && ROUGHNESS < .44 && -VERTEX.z < 38.) {
			vec3 view_ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
			view_ray.xz += relief * .108;
			vec4 wall = exterior_ray(vec3(street.x, 0., street.y), view_ray, ROUGHNESS);
			float share = .36 * wall.a * (1. - smoothstep(26., 38., -VERTEX.z));
			float edge = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 5.);
			AO *= 1. - share;
			EMISSION = wall.rgb * mix(.04, .65, edge) * share;
		}
		relief += vec2(soil-.5, fine-.5) * .045;
	}
	NORMAL_MAP = vec3(.5 + relief * strength, 1.);
}
