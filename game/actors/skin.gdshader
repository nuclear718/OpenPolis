shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D complexion : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint;
uniform vec3 eye;
uniform vec4 groom;
uniform float blink;
uniform float smile;
uniform vec4 neck_tone : source_color;
uniform vec4 brow_tone : source_color;
varying vec3 local;

void vertex() {
	local = VERTEX;
	vec3 socket = vec3(abs(VERTEX.x), VERTEX.yz) - eye;
	float weight = 1.0 - smoothstep(0.010, 0.019, length(socket.xy));
	float lid = weight * smoothstep(0.002, 0.009, -socket.z) * blink;
	VERTEX.y -= (socket.y + 0.002) * lid;
	VERTEX.z -= 0.0013 * lid;
	// Lift and widen the corners of the lips. Cheeks ride up under the lids.
	float front = smoothstep(0.052,0.085,-local.z);
	float cheek = length((abs(local.xy) - vec2(0.034,0.073))/vec2(0.033,0.032));
	float mouth = length((abs(local.xy) - vec2(0.027,0.052))/vec2(0.036,0.024));
	float corner = front * (1.0 - smoothstep(0.1,1.0,mouth));
	float lift = front * (1.0 - smoothstep(0.15,1.0,cheek)) * smile;
	VERTEX.x += local.x * (0.102+smile*0.118) * corner;
	VERTEX.y += corner * (0.0008 + smile * (0.0038+0.042*local.x)) + 0.0012*lift;
	VERTEX.z += corner * smile * 0.003 - 0.0018*lift;
	VERTEX.y -= 0.00073 * weight * smile * smoothstep(0.0,0.004,socket.y) * (1.0-blink);
	// The last neck loops disappear into the rotating joint below the jaw.
	float neck = (1.0 - smoothstep(-0.014,0.032,local.y)) * smoothstep(-0.065,-0.032,local.z);
	VERTEX.xz = mix(VERTEX.xz, vec2(0.0,0.022), 0.72 * neck);
}

float grain(vec2 p) {
	vec3 q = fract(vec3(floor(p).xy, floor(p.x)) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec3 skin = texture(complexion, UV).rgb * tint;
	vec3 p = vec3(abs(local.x), local.yz);
	vec3 delta = p - eye;
	float front = smoothstep(0.043,0.075,-p.z);
	float near_view = 1.0 - smoothstep(0.0006,0.0022,length(fwidth(local)));
	float pore = (grain((local.xy + local.z*vec2(0.4,-0.62))*2190.0) - 0.5) * near_view;
	float socket = (1.0 - smoothstep(0.005,0.020,length(delta.xy*vec2(0.88,1.18)))) * front;
	// Lid margin and lash roots follow the upper lid during blinks.
	float u = delta.x/0.0136;
	float line = 0.0046 - 0.0048*u*u + 0.0011*u;
	float lash = abs(delta.y - line);
	float rim = (1.0 - smoothstep(0.00055,0.0021,lash-0.00055*pore)) * (1.0-smoothstep(0.84,1.11,abs(u))) * front;
	float crease = (1.0-smoothstep(0.0001,0.0013,abs(delta.y-line-0.0036))) * socket;
	// Each brow tapers towards the temple. Break up its edge with slanted fibres.
	float t = (p.x - 0.011) / 0.046;
	float arch = smile * local.x * 0.03 + groom.z*sin(3.62*t-0.55) - 0.0048*smoothstep(0.58,1.0,t);
	float h = delta.y - groom.x - arch + local.x*0.011;
	float hair = grain(vec2(2150.0*(p.x-h*(0.42+t)),350.0*h));
	float width = groom.y * (1.0-smoothstep(0.35,1.12,t)*0.88);
	float brow = (1.0-smoothstep(width*0.56,width+0.0014,abs(h)+pore*0.0011));
	brow *= front * smoothstep(-0.04,0.087,t) * (1.0-smoothstep(0.88,1.02,t));
	brow *= 0.90 + (hair-0.5)*0.13*near_view;
	float lip = (1.0 - smoothstep(0.56,1.0,length((p.xy - vec2(0.0,0.052)) / vec2(0.026,0.010)))) * smoothstep(0.081,0.096,-p.z);
	float cheek = front * (1.0-smoothstep(0.1,1.0,length((p.xy-vec2(0.043,0.088))/vec2(0.027,0.018))));
	// Shaved cheek contour, moustache and stubble below the chin.
	float edge = 0.022 + 0.047*smoothstep(0.013,0.071,p.x);
	float jaw = (1.0-smoothstep(edge-0.007,edge+0.006,p.y)) * smoothstep(-0.003,0.019,-p.z);
	float sideburn = smoothstep(0.051,0.067,p.x) * (1.0-smoothstep(0.074,0.126,p.y)) * smoothstep(0.002,0.026,-p.z);
	float moustache = (1.0-smoothstep(0.002,0.006,abs(p.y-0.064+0.009*pow(p.x/0.026,2.0)))) * (1.0-smoothstep(0.017,0.029,p.x)) * front;
	float stubble = max(max(jaw,sideburn),moustache) * groom.w * (0.70+0.48*pore) * (1.0-lip);
	float ear = smoothstep(0.074,0.086,p.x);
	skin *= 1.0 + 0.102*pore + vec3(0.06,-0.077,-0.058)*(cheek+ear);
	skin *= vec3(1.0,1.0-0.32*lip,1.0-0.17*lip);
	skin *= (1.0 - 0.31*socket - 0.17*crease);
	skin = mix(skin,vec3(0.010,0.005,0.004),max(rim*0.88,stubble));
	skin = mix(skin,brow_tone.rgb,brow);
	float neck = (1.0 - smoothstep(0.008,0.051,p.y)) * smoothstep(-0.063,-0.022,p.z);
	skin = mix(skin,neck_tone.rgb,neck);
	ALBEDO = skin * mix(0.75,1.0,smoothstep(0.0,0.027,p.y));
	ROUGHNESS = 0.56 - 0.15*lip + pore*0.13 + 0.18*max(stubble,brow);
	// Local pore relief fades once several pores fall inside the same pixel.
	float pore_y = (grain(local.yz*2080.0 + local.x*981.0)-0.5) * near_view;
	NORMAL = normalize(NORMAL + 0.046 * vec3(pore,pore_y,0.0));
	SPECULAR = 0.28;
	EMISSION = ALBEDO*(1.0-neck)*0.135;
	BACKLIGHT = vec3(0.21,0.042,0.022) * (ear + 0.08);
	AO = 1.0 - socket * 0.36;
}
