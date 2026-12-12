// Opaque cutouts retain leaf silhouettes in the sun's shadow map and SSR.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D spray : filter_linear_mipmap, repeat_disable;
varying vec3 pigment;
varying vec2 exposure;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	// All of a twig bends together. Only the outermost leaves flutter.
	float breeze = sin(TIME * 1.55 + dot(p.xz, vec2(.67, .39)) + p.y * .34);
	float flutter = sin(4.4 * TIME + 12. * UV2.y + 1.6 * p.y);
	VERTEX.x += (.04 * breeze + .014 * flutter) * UV2.x * UV.y;
	VERTEX.y += .025 * flutter * UV.y;
	pigment = pow(COLOR.rgb, vec3(2.2));
	exposure = UV2;
}

void fragment() {
	vec4 twig = texture(spray, UV);
	ALPHA = twig.a;
	ALPHA_SCISSOR_THRESHOLD = mix(.46, .24, smoothstep(15., 118., -VERTEX.z));
	// Orient interpolated normals out of the crown on both sides of a spray.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float vein = twig.g - .5;
	float light = .55 + .46 * exposure.x;
	vec3 leaf = pigment * mix(vec3(.71, .84, .69), vec3(1.31, 1.12, .81), exposure.y);
	leaf *= light * (.34 + .97 * twig.r);
	ALBEDO = mix(leaf, vec3(.091, .055, .027) * light, twig.b);
	ROUGHNESS = .56 + .19 * twig.b - .14 * vein;
	SPECULAR = .27;
	BACKLIGHT = leaf * vec3(1.13, .95, .62) * (1. - twig.b);
	AO = .58 + .42 * exposure.x;
}
