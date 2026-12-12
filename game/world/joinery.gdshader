// Rolled edges and directional brushing in local metres. All extrusions use a
// common box mesh, with the brush direction following the longest side.
shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool aluminum = false;
varying flat vec3 tint;
varying flat vec3 along;
varying flat vec3 across;
varying flat vec2 extent;
varying flat vec2 offset;
varying vec2 st;

void vertex() {
	vec3 x = abs(NORMAL.x) > .5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz;
	vec3 y = abs(NORMAL.y) > .5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[1].xyz;
	along = normalize(x);
	across = normalize(y);
	extent = vec2(length(x), length(y));
	st = vec2(abs(NORMAL.x) > .5 ? VERTEX.z : VERTEX.x,
		abs(NORMAL.y) > .5 ? VERTEX.z : VERTEX.y) * extent;
	offset = fract(MODEL_MATRIX[3].xz * .113 + MODEL_MATRIX[3].y * .49);
	tint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 d = extent * .5 - abs(st);
	float radius = min(min(extent.x, extent.y) * .17, aluminum ? .012 : .021);
	vec2 pixel = fwidth(st);
	vec2 roll = 1. - smoothstep(vec2(0.), vec2(radius) + .5 * pixel, d);
	roll *= radius / (radius + pixel);
	float wear = max(roll.x, roll.y);
	roll *= sign(st);
	NORMAL = normalize(NORMAL + along * roll.x + across * roll.y);
	float broad = texture(grain, st * .027 + offset).r;
	float fine = texture(grain, st * .29 + offset).r;
	float brush = 0.;
	if (aluminum) {
		bool vertical = extent.y > extent.x;
		vec2 uv = vertical ? st.yx : st;
		brush = texture(grain, uv * vec2(.14, 5.8) + offset).r - .5;
		ANISOTROPY = .42 + .2*brush;
		ANISOTROPY_FLOW = vertical ? vec2(0., 1.) : vec2(1., 0.);
	}
	ALBEDO = tint * (.835 + .19*fine + .14*broad + .31*brush) + vec3(.045*wear);
	ROUGHNESS = clamp((aluminum ? .18 : .46) + .13*broad + .11*fine + .19*brush - .12*wear, .12, .83);
	METALLIC = aluminum ? .87 : .035;
}
