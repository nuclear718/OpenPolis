shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// These short cloth sections span both sides of an elbow or knee. The pivot is
// expressed in the parent bone's space. All hand and foot geometry stays rigid.
uniform float pivot_y = 0.0;
uniform mat3 limb_rotation;
uniform mat3 pelvis_rotation;
uniform float hand_side = 0.;
varying vec3 point;

void vertex() {
	point = VERTEX;
	if (pivot_y < 0.0) {
		vec3 pivot = vec3(0.0, pivot_y, 0.0);
		float w = 1.0 - smoothstep(-0.075, 0.075, VERTEX.y - pivot_y);
		vec3 offset = VERTEX - pivot;
		VERTEX = pivot + mix(offset, limb_rotation * offset, w);
		vec3 normal = mix(NORMAL, limb_rotation * NORMAL, w);
		// Retain some fabric volume over the bend.
		VERTEX += normal * (1.0 - length(normal)) * 0.033;
		NORMAL = normalize(normal);
		if (pivot_y < -0.4) {
			float top = smoothstep(-0.133, -0.016, point.y);
			VERTEX = mix(VERTEX, pelvis_rotation * VERTEX, top);
			NORMAL = normalize(mix(NORMAL, pelvis_rotation * NORMAL, top));
		}
	} else if (hand_side != 0.0 && point.y < -0.342) {
		// Curl the fingers inward with the arm swing. The thumb stays free.
		float curl = 1.0 - smoothstep(-0.4, 0.95, limb_rotation[1].y);
		float t = smoothstep(0.0, 0.085, -point.y - 0.342);
		float angle = -hand_side * curl * (0.42 + 0.92*t);
		mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		vec2 base = vec2(0.0,-0.342);
		VERTEX.xy = mix(VERTEX.xy, base + turn*(VERTEX.xy - base), smoothstep(0.,0.019,-point.y-.342));
		NORMAL.xy = turn * NORMAL.xy;
	}
}

float noise3(vec3 p) {
	vec3 a = fract(p * vec3(0.1031, 0.11369, 0.13787));
	a += dot(a, a.yzx + 19.19);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec3 dye = COLOR.rgb;
	float rough = UV.x;
	float grain = noise3(floor(point * 680.0)) - 0.5;
	float span = length(fwidth(point));
	float fade = 1.0 - smoothstep(0.001, 0.0045, span);
	float metal = max(0.0, UV.y);
	if (UV.y < -0.5) {
		// Woven cloth, directional twill and narrow rib-knit cuffs. Filter the
		// yarn at distance instead of allowing it to shimmer in a moving shot.
		vec2 fabric = point.xy + point.z * vec2(0.81, 0.32);
		float yarn = sin(dot(fabric, vec2(1610.0, 540.0))) * sin(dot(fabric, vec2(-440.0, 1900.0)));
		if (UV.y < -1.5) {
			float rib = point.x + point.z;
			yarn = sin(1080.0 * rib) * (1.0 - smoothstep(.0014,.0034,fwidth(rib)));
		}
		float fleck = (grain * 0.34 + yarn * 0.16) * fade;
		float soft = sin(251.0 * fabric.x + 5.0 * sin(fabric.y * 67.0)) * sin(fabric.y * 233.0);
		dye *= 1.0 + fleck + soft * 0.044;
		rough = clamp(rough - fleck * 0.42, 0.36, 1.0);
		float sheen = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		dye += vec3(0.035) * sheen * sheen * sheen;
	} else if (UV.y < 0.5 && UV.x > 0.35) {
		dye *= 1.0 + grain * fade * 0.13;
		rough += grain * fade * 0.18;
	}
	ALBEDO = dye;
	ROUGHNESS = rough;
	SPECULAR = 0.37;
	METALLIC = metal;
}
