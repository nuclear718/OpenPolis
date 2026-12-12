shader_type sky;

// Match the panorama's western cloud bank to the directional light. A small
// high-radiance disk gives polished materials a distinct specular highlight.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_direction = vec3(-0.4, 0.4, -0.82);
uniform float sun_u = 0.60547;
uniform float radiance = 1.0;

void sky() {
	vec3 eye = normalize(EYEDIR);
	vec2 north = normalize(sun_direction.xz);
	float azimuth = atan(dot(eye.xz, vec2(-north.y, north.x)), dot(eye.xz, north));
	float altitude = asin(clamp(eye.y, -1.0, 1.0));
	float u = sun_u + azimuth / TAU;
	float v = 0.5 - max(altitude, 0.0) / PI;
	vec3 sky = textureLod(clouds, vec2(u, v), 0.0).rgb;
	float sun = max(0.0, dot(eye, sun_direction));
	float low = 1.0 - smoothstep(0.0, 0.26, eye.y);
	vec3 amber = vec3(1.0, 0.58, 0.26);
	sky *= mix(vec3(.15, .42, .85), vec3(1.04, .77, .7), low);
	// Compress the bright band above the horizon before adding the sun.
	sky *= .74 / (1.0 + .24 * max(sky.r, max(sky.g, sky.b)));
	sky += amber * (pow(sun, 14.0)*0.18 + pow(sun, 320.0)*1.45);
	sky += vec3(1.0, 0.84, 0.56) * smoothstep(0.99995, 0.999976, sun) * 38.0;
	// Darker lower hemisphere for metal reflections below the horizon.
	COLOR = mix(vec3(.125,.133,.15), sky, smoothstep(-0.12,0.01,eye.y)) * radiance;
}
