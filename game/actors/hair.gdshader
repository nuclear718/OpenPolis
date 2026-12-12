shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Each tapered strip is a clump of fibers. UV is in millimeters and the
// tangent follows growth. UV2.x separates the textile visor and crown.
varying vec3 local;
varying vec3 fiber;

void vertex() {
	local = VERTEX;
	fiber = MODELVIEW_NORMAL_MATRIX * TANGENT;
}

float hash(float x) {
	return fract(sin(x * 37.41) * 4471.06);
}

void fragment() {
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	if (UV2.x > 0.5) {
		vec2 warp = local.xy + vec2(0.78, -0.52) * local.z;
		float fade = 1.0 - smoothstep(0.0003, 0.0016, length(fwidth(warp)));
		float threads = sin(warp.x * 3570.0) * sin(warp.y * 4410.0);
		ALBEDO = dye * (1.0 + threads * fade * 0.14);
		ROUGHNESS = 0.81;
		SPECULAR = 0.23;
	} else {
		float along = UV.y;
		float across = UV.x + 0.22 * sin(UV.x * 0.24 + along * 0.08);
		float pixel = fwidth(across);
		float detail = 1.0 - smoothstep(0.25, 1.5, pixel);
		float fine = (hash(floor(across * 2.7)) - 0.5) * detail;
		float coarse = (hash(floor(across * 0.59)) - 0.5) * (1.0 - smoothstep(1.4, 4.0, pixel));
		vec3 side = normalize(cross(fiber, n));
		n = normalize(n + side * (fine * 0.29 + coarse * 0.15));
		ALBEDO = dye * (1.0 + 0.91 * fine + 0.64 * coarse);
		float rim = 1.0 - max(dot(VIEW, n), 0.0);
		EMISSION = dye * (0.14 + 0.24 * rim + 0.12 * coarse);
		BACKLIGHT = dye * 0.24 + vec3(0.021, 0.012, 0.007) * rim * rim;
		SPECULAR = 0.21 + 0.10 * fine;
		ROUGHNESS = 0.49 + 0.12 * fine + 0.06 * coarse;
		TANGENT = normalize(cross(n, side));
		BINORMAL = side;
		ANISOTROPY = 0.79;
		ANISOTROPY_FLOW = vec2(0.0, 1.0);
	}
	NORMAL = n;
}
