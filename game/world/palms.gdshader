shader_type spatial;
render_mode cull_disabled;
uniform bool trunk = false;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 tint;
varying float height;
void vertex() {
	tint = pow(COLOR.rgb, vec3(2.2));
	height = length(MODEL_MATRIX[1].xyz);
	if (!trunk) {
		// Every pinna follows the crown. Flex grows towards the end of the blade.
		float phase = dot(MODEL_MATRIX[3].xz, vec2(.065, .15));
		float wind = sin(phase + TIME * 1.05 + UV.y * 2.);
		VERTEX.y += wind * .021 * UV.y;
	}
}

void fragment() {
	if (trunk) {
		float rough = texture(grain, UV * vec2(1., UV.x > 1. ? .78 : 7.)).r;
		// Forking street trees have vertical fissures, palms have raised rings.
		if (UV.x > 1.) {
			float fissure = texture(grain, UV * vec2(2., .14)).r;
			float bark = smoothstep(.34, .62, fissure + .14 * rough);
			ALBEDO = tint * (.36 + .53 * bark + .43 * rough);
			AO = .67 + .33 * smoothstep(0., .65, UV.y);
		} else {
			float vestige = fract(UV.y * height * 6.7 + .17 * sin(UV.x * 17.) + rough * .32);
			float ring = .52 + .48 * smoothstep(.07, .27 + fwidth(vestige), vestige);
			ALBEDO = tint * ring * (.71 + .51 * rough);
		}
		ROUGHNESS = .69 + .2 * rough;
	} else {
		float wax = texture(grain, UV * vec2(.048, .76)).r;
		vec3 green = tint * (.45 + .62 * UV.y) * (.73 + .2 * UV.x + .26 * wax);
		ALBEDO = green;
		BACKLIGHT = green * vec3(1.24, 1., .48);
		ROUGHNESS = .39 + .21 * wax;
		SPECULAR = .27;
	}
}
