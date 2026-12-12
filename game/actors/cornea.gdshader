shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 iris : source_color;
uniform vec2 focus;
uniform float blink;
varying vec3 position;

void vertex(){
	position = VERTEX;
	VERTEX.z += 0.005 * blink;
}

void fragment() {
	vec2 p = (position.xy * vec2(1.045,.95) - focus) / 0.0065;
	float r = length(p);
	float a = atan(p.y,p.x);
	float fibre = 0.18*sin(a*45.0 + sin(r*15.0)) + 0.15*sin(a*94.0 + cos(r*10.0));
	vec3 pigment = iris.rgb * (1.1 + fibre + 0.55 * smoothstep(0.1,0.85,-p.y));
	pigment *= 1.0 - 0.7 * smoothstep(0.70,0.98,r);
	pigment = mix(vec3(0.004),pigment,smoothstep(0.37,0.45,r));
	vec3 sclera = vec3(0.25,0.217,0.198) * (1.0 - 0.62*smoothstep(1.0,2.1,r));
	ALBEDO = mix(pigment,sclera,smoothstep(0.90,1.03,r))*(1.0-0.77*smoothstep(-.46,.78,p.y));
	ROUGHNESS = 0.24;
	SPECULAR = 0.27;
	EMISSION = vec3(0.44) * (1.0 - smoothstep(0.055,0.14,length(p-vec2(.29,.32))));
}
