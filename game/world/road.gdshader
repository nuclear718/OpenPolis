// Pavement after a passing shower. Distances in metres.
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

// Tyre tracks cut through the film of water along the travel lanes.
float wheel_paths(vec2 pos, float drift) {
	vec2 distance_to_line = vec2(1e3);
	for (int i = 0; i < axis_count; i++) {
		distance_to_line = min(distance_to_line, abs(pos - axes[i]));
	}
	vec2 rut = abs(abs(distance_to_line - 3.6 + drift) - .82);
	return 1. - smoothstep(.11, .48, min(rut.x, rut.y));
}

void fragment() {
	// Skew the aggregate gently to avoid a repeating line of cracks.
	vec2 warp = texture(grain, street * .0017).rr - .5;
	vec2 st = paving ? street / 2.8 : (street + warp * 1.04) / 4.6;
	RADIANCE = vec4(0.);
	vec3 rock = texture(base, st).rgb;
	vec2 relief = texture(normal_gl, st).rg - .5;
	vec2 properties = texture(arm, st).rg;
	float fine = texture(grain, street * .125).r;
	float cloud = texture(grain, street * .0076).r;
	float soil = texture(grain, street * .021).r;
	float damp = .52*cloud + .36*soil + .12*fine;
	float strength = .64;
	if (paving) {
		vec2 cut = abs(fract(street / 1.5 + .5) - .5) * 1.5;
		float pixel = max(fwidth(street.x),fwidth(street.y));
		float groove = (1.-smoothstep(.003, .011 + pixel, min(cut.x,cut.y))) * .018/(.018+pixel);
		ALBEDO = tint * (rock * 1.23 + .21) * (.94 - .62*groove - .3*soil);
		ROUGHNESS = .32 + .37*properties.y - .13*damp + .16*groove;
	} else {
		float tyre = wheel_paths(street, (cloud-.5)*.4);
		float wet = smoothstep(.31,.62,damp);
		float pool = smoothstep(.495,.586,damp - .045*tyre + .018*(properties.x-.5));
		vec3 stone = rock * vec3(.60,.73,.91) * (1.-.55*wet-.21*tyre);
		float rough = .29 + properties.y*.43 - .24*wet - .055*tyre;
		if (marking) {
			float edge = min(min(UV.x,1.-UV.x), min(UV.y,1.-UV.y));
			float chips = .47*properties.x + .33*fine + .2*soil + .13*smoothstep(0.,.085,edge);
			float cover = smoothstep(.55,.83,chips);
			stone = mix(stone, tint * (.32+.31*soil+.23*properties.x), cover);
			rough = mix(rough, .52-.23*wet, cover);
		}
		ALBEDO = stone * (.93+.24*cloud);
		ROUGHNESS = mix(rough, .062 + .052*fine, pool);
		// A smooth water-air interface hides most of the underlying relief.
		strength = mix(.73, .027, pool);
		// The sky stays visible where neither SSR nor a local ray finds a wall.
		if (building_count > 0 && pool > .14 && -VERTEX.z < 42.) {
			vec3 view_ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
			view_ray.xz += relief * .035;
			vec4 wall = street_ray(vec3(street.x, 0., street.y), view_ray, .16);
			wall.a *= .83 * pool * (1. - smoothstep(27.,42.,-VERTEX.z));
			RADIANCE = wall;
		}
		relief += vec2(soil-.5, fine-.5) * .045;
	}
	AO = properties.x;
	NORMAL_MAP = vec3(.5 + relief * strength, 1.);
}
