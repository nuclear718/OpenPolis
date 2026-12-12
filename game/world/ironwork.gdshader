// Flush access cover. The annular channels, radial bolts and raised cast
// pattern are evaluated on the same small patch of road, in metres.
shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = UV - .5;
	float r = length(p);
	float px = max(.001, fwidth(r));
	float cast = texture(grain, p * .32).r;
	float oxide = texture(grain, p * .052).r;
	float rim = min(abs(r - .391), abs(r - .321));
	float seat = 1. - smoothstep(.004, .01 + px, rim);
	float edge = 1. - smoothstep(.005, .012 + px, abs(r - .417));
	vec2 q = abs(p);
	float bolt = min(length(q - vec2(.276, .112)), length(q - vec2(.112, .276)));
	float socket = 1. - smoothstep(.011, .02 + px, bolt);
	// Resolve the diamond tread into its average tone down the street.
	vec2 diamond = abs(fract(vec2(p.x+p.y, p.x-p.y) * 11.) - .5);
	float ridge = 1. - smoothstep(.045, .098 + 3. * px, min(diamond.x, diamond.y));
	ridge *= (1. - smoothstep(.245, .259, r)) * (1. - smoothstep(.022, .063, px));
	float stud = 1. - smoothstep(.005, .008 + px, bolt);
	float wear = .45*ridge + .46*stud + .31*edge;
	float gap = max(seat, socket - stud);
	vec3 steel = mix(vec3(.028, .041, .048), vec3(.109, .083, .067), oxide);
	ALBEDO = steel * (.58 + .78*cast + 1.5*wear) * (1. - .79*gap);
	AO = 1. - .67 * gap;
	METALLIC = .79 - .32*oxide;
	ROUGHNESS = .35 + .32*cast + .21*gap - .23*wear;
	ALPHA = 1. - step(.432, r);
	ALPHA_SCISSOR_THRESHOLD = .5;
}
