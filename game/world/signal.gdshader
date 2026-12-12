// Signal lenses share a material across all approaches, including both faces.
shader_type spatial;

uniform ivec2 phase = ivec2(2, 0); // North/south, east/west.
varying flat vec3 tint;
varying flat float lit;
varying vec2 face;
varying flat vec3 sight;

void vertex() {
	// Local Y is the cylinder axis. MultiMesh rotates it along the street.
	vec3 axis = abs(MODEL_MATRIX[1].xyz);
	int active = axis.z > axis.x ? phase.x : phase.y;
	int lens = int(COLOR.g + COLOR.b * 2. + .5);
	lit = active == lens ? 1. : 0.;
	tint = lens == 0 ? vec3(1., .015, .006)
		: (lens == 1 ? vec3(1., .39, .012) : vec3(.008, 1., .39));
	face = VERTEX.xz * 2.;
	sight = normalize(MODELVIEW_MATRIX[1].xyz);
}

void fragment() {
	// Blend the LED grid into a solid disk as it falls below pixel size.
	vec2 grid = face * 8.;
	vec2 footprint = fwidth(grid);
	float fade = smoothstep(.15, .65, max(footprint.x, footprint.y));
	float led = 1. - smoothstep(.22, .46, length(fract(grid + .5) - .5));
	float rim = smoothstep(.82, 1., dot(face, face));
	float gain = mix(.29 + 1.75 * led, 1., fade) * (1. - .63 * rim);
	ALBEDO = vec3(.012) + tint * (.043 + .16 * lit);
	ROUGHNESS = .23 + .16 * rim;
	// Louvres keep the perpendicular signal from reading as a lane stop.
	float aperture = smoothstep(.62, .88, abs(dot(VIEW, sight)));
	EMISSION = tint * gain * lit * 2.75 * aperture;
}
