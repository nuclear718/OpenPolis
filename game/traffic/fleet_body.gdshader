shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://game/world/street_ray.gdshaderinc"
#include "res://game/traffic/crush.gdshaderinc"

instance uniform vec4 paint : source_color = vec4(1.);
instance uniform vec4 lights = vec4(0.); // Brake, left, right, power.

// Tiny 3x5 registration digits in rest space, shared by both plates.
instance uniform vec2 registration = vec2(0.);
const int DIGITS[10] = {31599, 29850, 29671, 31207, 18925, 31183, 31695, 18727, 31727, 31215};

vec3 plate(vec3 base) {
	vec2 p = vec2(rest.x * sign(rest.z), rest.y - registration.y);
	if (p.x < -.126) { return vec3(.022, .077, .21); }
	vec2 q = (p - vec2(.021,0.)) * vec2(20.,-13.) + vec2(2.,.5);
	if (q.x >= 0. && q.x < 4. && q.y >= 0. && q.y < 1.) {
		int digit = int(mod(floor(registration.x / pow(10., 3. - floor(q.x)) + .0001), 10.));
		int u = int(fract(q.x) * 4.);
		int v = int(q.y * 5.);
		if (u < 3 && (DIGITS[digit] & (1 << (v * 3 + u))) != 0) { return vec3(.012,.018,.027); }
	}
	return base;
}

void vertex() {
	rest = VERTEX;
	vec4 hit = crush(VERTEX);
	VERTEX = hit.xyz;
	strain = hit.w;
}

void fragment() {
	float channel = UV2.y;
	vec3 base = channel > 7.5 ? paint.rgb : pow(COLOR.rgb,vec3(2.2));
	if (channel > 5.5 && channel < 6.5) { base = plate(base); }
	float rough = UV.y;
	float coat = UV2.x;
	float metal = UV.x;
	if (strain > .045) {
		// Broken paint comes away first on narrow lateral scrapes.
		float dist = mix(rest.z,rest.x,smoothstep(.7,.9,abs(rest.z/limits.z)));
		float score = rest.y + .06*sin(3.*dist) + .018*sin(6.8*rest.z + 2.5*rest.x);
		float gouge = grain(vec3(floor(dist*3.),floor(score*105.),0.));
		float flake = grain(floor(rest * 110.));
		float rub = 1. - smoothstep(.02,.125,abs(score-.57));
		float scrape = smoothstep(.83,1.,gouge*.65 + flake*.175 + strain*.46 + rub*.21);
		base = mix(base * (1. - .6*strain), vec3(.21,.219,.23), scrape);
		rough = mix(rough,.68,min(1.,scrape + strain*.45));
		metal = mix(metal,.86,scrape);
		coat *= 1. - scrape;
		vec3 facet = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
		NORMAL = normalize(mix(NORMAL, faceforward(facet, -VIEW, facet), .56*strain));
	}
	ALBEDO = base;
	METALLIC = metal;
	ROUGHNESS = rough;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = .125;
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	vec3 origin = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	RADIANCE = street_ray(origin, ray, rough);
	float lamp = 0.;
	if (channel < -1.5) {
		lamp = 5.2*(rest.x < 0. ? lights.y : lights.z);
	} else if (channel < -.5) {
		lamp = .17 + lights.x * 5.;
	} else if (channel < 5.5) {
		lamp = channel * lights.w;
	}
	EMISSION = base * lamp * (1. - smoothstep(.24,.5,strain));
}
