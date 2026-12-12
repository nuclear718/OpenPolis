shader_type spatial;
#include "res://game/world/street_ray.gdshaderinc"
#include "res://game/traffic/crush.gdshaderinc"

void vertex() {
	rest = VERTEX;
	vec4 hit = crush(VERTEX);
	VERTEX = hit.xyz;
	// Transmitted load reaches a recessed windshield before the bonnet
	// physically folds up to it. The opposite corner keeps clear glass.
	vec3 n = rest / limits;
	float across = smoothstep(-.75,.75,n.x);
	vec2 end = rest.z < 0. ? forward_flanks.xy : tail;
	float transmitted = mix(end.x, end.y, across) * smoothstep(.16,.55,abs(n.z));
	strain = max(hit.w, transmitted);
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,NORMAL);
	vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	RADIANCE = street_ray(origin, ray, .095);
	float fracture = smoothstep(.29, .69, strain);
	float line = 0.;
	if (fracture > .0) {
		// Fine irregular cell boundaries in the plane of each pane.
		vec2 point = vec2(rest.x+rest.z,rest.y)*10.;
		float first = 8.;
		float second = 8.;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 cell = floor(point)+vec2(float(i),float(j));
				vec2 site = cell + vec2(grain(vec3(cell,.6)),grain(vec3(cell,4.)));
				float dist = distance(site, point);
				second = min(second, max(first, dist));
				first = min(first,dist);
			}
		}
		line = (1. - smoothstep(.012,.053,second-first))*fracture;
	}
	ALBEDO = vec3(.006,.017,.026) + vec3(.44,.59,.68)*line;
	ROUGHNESS = .105 + .34*fracture;
	SPECULAR = .78;
	METALLIC = .12;
	CLEARCOAT = .84;
	ALPHA = mix(.56,.88,pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.)) + .1*line;
}
