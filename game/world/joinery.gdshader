// Simulate a rolled highlight on painted or anodised box edges without
// subdividing every railing and awning in the district.
shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool aluminum = false;
varying flat vec3 tint;
varying flat vec3 along;
varying flat vec3 across;
varying flat vec2 extent;
varying vec2 st;

void vertex() {
	vec3 x = abs(NORMAL.x) > .5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz;
	vec3 y = abs(NORMAL.y) > .5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[1].xyz;
	along = normalize(x);
	across = normalize(y);
	extent = vec2(length(x), length(y));
	st = vec2(abs(NORMAL.x) > .5 ? VERTEX.z : VERTEX.x,
		abs(NORMAL.y) > .5 ? VERTEX.z : VERTEX.y) * extent;
	tint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec2 d = extent * .5 - abs(st);
	float radius = min(min(extent.x, extent.y) * .17, aluminum ? .009 : .021);
	vec2 pixel = fwidth(st);
	vec2 roll = 1. - smoothstep(vec2(0.), vec2(radius) + .5 * pixel, d);
	roll *= sign(st) * radius / (radius + pixel);
	NORMAL = normalize(NORMAL + along * roll.x + across * roll.y);
	float texture_scale = aluminum ? .82 : .18;
	float fine = texture(grain, st * texture_scale).r;
	ALBEDO = tint * (.88 + fine * .23);
	ROUGHNESS = (aluminum ? .21 : .54) + fine * .16;
	METALLIC = aluminum ? .68 : .045;
}
