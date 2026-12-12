// A distant tower uses one box and a grid of window bays in real-world metres.
shader_type spatial;
varying vec3 world_pos;
varying vec3 face;
varying vec3 stone;
varying flat float block;

float rnd(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1931, .157, .131));
	q += dot(q, q.yzx + 33.3);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	face = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	stone = pow(COLOR.rgb, vec3(2.2));
	block = rnd(MODEL_MATRIX[3].xz);
}

void fragment() {
	vec2 grid = vec2(dot(world_pos.xz, face.zx), world_pos.y) / vec2(2. + block, 3.6);
	vec2 bay = abs(fract(grid) - .5);
	vec2 pixels = clamp(fwidth(grid), vec2(.005), vec2(.45));
	vec2 opening = block < .33 ? vec2(.43, .454) : vec2(.471, .31);
	vec2 frame = smoothstep(opening - pixels * .52, opening + pixels * .48, bay);
	float glass = (1. - max(frame.x, frame.y)) * (1. - face.y);
	float unit = rnd(floor(grid) + block);
	vec3 blue = mix(vec3(.032, .095, .117), vec3(.041, .058, .133), block) * (.64 + .53 * unit);
	float fin = smoothstep(.41, .49, abs(fract(grid.x * .25) - .5)) * step(.73, block);
	glass *= 1. - fin;
	blue += .05 * step(.5, fract(grid.y * .5)) * step(.55, block);
	ALBEDO = mix(stone, blue, glass);
	METALLIC = glass * .27;
	ROUGHNESS = .53 - glass * .35;
	SPECULAR = .41 + glass * .28;
	EMISSION = vec3(1., .51, .24) * step(.93, unit) * glass * .51;
}
