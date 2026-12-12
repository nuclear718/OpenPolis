shader_type sky;

// Use the HDR cloud shapes over clear air. Neutralising the low western
// bank keeps the horizon and the diffuse sky from picking up sunset orange.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_direction;
uniform float sun_u = 0.60547;

void sky() {
	vec3 eye = normalize(EYEDIR);
	vec2 north = normalize(sun_direction.xz);
	float azimuth = atan(dot(eye.xz, vec2(-north.y, north.x)), dot(eye.xz, north));
	float altitude = asin(clamp(eye.y, 0., 1.));
	vec3 hdr = textureLod(clouds, vec2(sun_u + azimuth / TAU, .5 - altitude / PI), 0.).rgb;
	float height = max(eye.y, 0.);
	float haze = exp(-height * 5.7);
	vec3 air = mix(vec3(.067, .285, .61), vec3(.82, 1.08, 1.30), haze);
	float sun = clamp(dot(eye, sun_direction), 0., 1.);
	float brightness = dot(hdr, vec3(.39, .49, .12));
	float bank = smoothstep(.71, 1.62, brightness) * (.91 - .74 * haze);
	vec3 cloud = mix(vec3(.78, .91, 1.06), vec3(2.8, 2.77, 2.63), brightness / (brightness + 2.6));
	vec3 sky = mix(air, cloud, bank);
	sky += vec3(1., .921, .79) * (.39 * pow(sun, 8.) + 2.25 * pow(sun, 145.));
	// Direct lighting supplies the sun's specular lobe in the cubemap.
	if (!AT_CUBEMAP_PASS) {
		sky += vec3(1., .91, .74) * smoothstep(.999975, .999988, sun) * 46.;
	}
	COLOR = mix(vec3(.157, .169, .18), sky, smoothstep(-.14, 0., eye.y));
}
