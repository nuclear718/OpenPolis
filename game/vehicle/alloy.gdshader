shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://game/world/street_ray.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
	// Tangent follows the tool path around the axle, including on mirrored hubs.
	vec3 circum = vec3(0., -VERTEX.z, VERTEX.y);
	if (dot(circum, circum) < .000001) {
		circum = vec3(0., 0., 1.);
	}
	vec3 side = cross(NORMAL, circum);
	if (dot(side,side) < .000001) {
		side = cross(NORMAL, vec3(1.,0.,0.));
	}
	BINORMAL = normalize(side);
	TANGENT = cross(BINORMAL, NORMAL);
}

// Filter machining marks that are smaller than a screen pixel.
float tool_line(float radius, float pitch, float pixel) {
	return sin(radius * TAU / pitch) * (1. - smoothstep(.26, .68, pixel / pitch));
}

float ring(float d, float width, float pixel) {
	return 1. - smoothstep(width - pixel, width + pixel, abs(d));
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float radius = length(local.yz);
	float angle = atan(local.z, local.y + .000001);
	float px = max(max(length(dFdx(local)), length(dFdy(local))), .00001);
	float finish = UV2.y;
	float roughness = UV.y;
	float metal = UV.x;
	SPECULAR = .5;
	float brush = 0.;
	float occlusion = 1.;
	float grooves = tool_line(radius, .00135, px) + .52*tool_line(radius, .0031, px);
	if (finish > 3.5) {
		// A small enamel inlay in the shape of the OpenPolis emblem.
		vec2 point = vec2(-local.z,local.y) / .032;
		float size = px / .032;
		float band = ring(length(point)-.55, .167, size);
		float cut = ring(dot(point, vec2(-.66,.75)), .10, size);
		base = mix(base, vec3(.095,.66,.63), band*(1.-cut));
		float arrow = max(abs(point.x-.64)*1.75+abs(point.y-.53),.84-point.x*.85-point.y);
		base = mix(base, vec3(1.,.68,.11), 1.-smoothstep(.21-size,.21+size,arrow));
	} else if (finish > 2.5) {
		// Recessed tread channels, fine shoulder ribs and molded bead protector.
		float ribs = ring(radius-.258,.0013,px) + ring(radius-.263,.0007,px)
			+ ring(radius-.311,.0015,px) + ring(radius-.316,.0009,px);
		float tread = 1. - smoothstep(.003,.006+px,abs(mod(local.x+.029,.058)-.029));
		float cuts = ring(fract(angle*64./TAU+abs(local.x)*3.)-.5,.064,px*30.);
		float knurl = sin(angle*196.) * smoothstep(.284,.29,radius)
			* (1.-smoothstep(.307,.312,radius)) * (1.-smoothstep(.002,.005,px));
		float voids = max(tread,cuts) * smoothstep(.326,.348,radius);
		float seam = ring(radius-.273,.00065,px) + ring(radius-.305,.0008,px);
		float mold = smoothstep(.0, .24, abs(sin(angle*9.))) * ring(radius-.283,.004,px);
		base *= 1. - .19*seam + .08*mold;
		roughness -= .14*seam + .04*mold;
		base *= (1. + .31*ribs + .13*knurl) * (1.-.74*voids);
		roughness += .07*voids - .13*ribs - .045*knurl;
		SPECULAR = .315;
	} else if (finish > 1.5) {
		// Staggered drilled rotor vents. Dark bore with a narrow bevel.
		float row = clamp(floor((radius-.108)/.0188),0.,3.);
		float arc = fract(angle*24./TAU + row*.193)-.5;
		vec2 offset = vec2(arc*radius*TAU/24.,radius-(.119+row*.0188));
		float hole = length(offset);
		float fade = 1.-smoothstep(.003,.008,px);
		float core = (1.-smoothstep(.0031-px,.0031+px,hole))*fade;
		float rim = ring(hole-.00375,.0006,px)*fade;
		float shoulder = ring(radius-.183,.00085,px) + ring(radius-.111,.00085,px);
		float wear = .84 + .074*grooves + .042*tool_line(radius,.009,px) - .26*shoulder;
		base *= wear * (1. - .98*core + .42*rim);
		occlusion = .75-.66*core;
		roughness += .39*core + .045*grooves;
		NORMAL = normalize(NORMAL - (offset.y*BINORMAL + offset.x*TANGENT)*rim*95.);
		brush = .49;
	} else if (finish > .5) {
		base *= 1. + .035*grooves;
		roughness += .038*grooves;
		brush = .36;
	}
	ALBEDO = base;
	AO = occlusion;
	ROUGHNESS = clamp(roughness, .085, .96);
	METALLIC = metal;
	CLEARCOAT = UV2.x;
	CLEARCOAT_ROUGHNESS = .14;
	ANISOTROPY = brush;
	ANISOTROPY_FLOW = vec2(1.,0.);
	RADIANCE = vec4(0.);
	if (metal > .25 && roughness < .40) {
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz;
		RADIANCE = street_ray(origin,ray,roughness);
	}
}
