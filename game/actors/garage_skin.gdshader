shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D complexion : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 neck_tone : source_color;
uniform vec3 eye;
uniform float blink;
uniform float smile;
uniform float speech;
uniform float brow_lift;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	vec3 p = vec3(abs(rest.x), rest.yz);
	vec3 socket = p - eye;
	float lid = (1. - smoothstep(.010,.019,length(socket.xy))) * smoothstep(.002,.009,-socket.z);
	VERTEX.y -= (socket.y+.002) * lid * blink;
	VERTEX.z -= .0013 * lid * blink;
	float front = smoothstep(.051,.086,-rest.z);
	// Broader jaw and temples, heavier cheekbones. Keep the orbital rim fixed.
	float jaw = (1.-smoothstep(.035,.092,p.y)) * smoothstep(.021,.053,-p.z);
	VERTEX.x *= 1.+.109*jaw + .036*smoothstep(.043,.068,p.x);
	VERTEX.z -= jaw*.0027;
	VERTEX.z += .005 * front * (1.-smoothstep(.009,.031,p.x)) * smoothstep(.042,.066,p.y);
	float cheek = 1. - smoothstep(.1,1.,length((p.xy-vec2(.036,.081))/vec2(.026,.026)));
	float corner = front * (1.-smoothstep(.1,1.,length((p.xy-vec2(.026,.048))/vec2(.035,.024))));
	VERTEX.x += rest.x * (.083+smile*.11-speech*.085) * corner;
	VERTEX.y += corner*(.001 + smile*(.004+.053*rest.x)) + .0013*smile*cheek;
	VERTEX.z += corner*smile*.003 - .0025*cheek;
	VERTEX.y += .0025*brow_lift*front*smoothstep(.122,.133,p.y)*(1.-smoothstep(.135,.168,p.y));
	// Rotate the jaw around the hinge just ahead of the ears. The lower lip
	// opens farther in the middle than at its corners, narrowing the vowels.
	float seam = .0454 + .0022*smoothstep(.0,.021,p.x);
	float lower = 1.-smoothstep(seam-.00035,seam+.00046,p.y);
	float part = speech * lower * front * (1.-smoothstep(.008,.034,p.x));
	VERTEX.y -= .006*speech*jaw*(1.-smoothstep(.022,.05,p.y)) + .0057*part;
	VERTEX.z += .0015*part + .0012*speech*jaw;
	float neck = (1.-smoothstep(-.014,.032,p.y))*smoothstep(-.065,-.032,p.z);
	VERTEX.xz = mix(VERTEX.xz, vec2(0.,.022), .72*neck);
}

float grain(vec2 p) {
	vec3 q = fract(vec3(floor(p).xy,floor(p.x))*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec3 skin = texture(complexion, UV).rgb * vec3(.84,.78,.73);
	vec3 p = vec3(abs(rest.x),rest.yz);
	vec3 d = p-eye;
	float front = smoothstep(.043,.075,-p.z);
	float detail = 1.-smoothstep(.0006,.0022,length(fwidth(rest)));
	float pore = (grain((rest.xy+rest.z*vec2(.4,-.62))*2220.)-.5)*detail;
	float socket = (1.-smoothstep(.006,.022,length(d.xy*vec2(.82,1.))))*front;
	float u = d.x/.0136;
	float lash = .0049-.0048*u*u+.0011*u;
	float rim = (1.-smoothstep(.00044,.00169,abs(d.y-lash)-.0005*pore))*(1.-smoothstep(.85,1.1,abs(u)))*front;
	float crease = (1.-smoothstep(.0001,.0013,abs(d.y-lash-.0042)))*socket;
	// Fine lines in the outer corners and a pair of soft forehead creases.
	float foot = 1.-smoothstep(.007,.018,length(d.xy-vec2(.02,-.003)));
	float lines = foot * (.5+.5*sin(d.y*1560.+d.x*365.+pore)) * smoothstep(.012,.022,d.x);
	float high = p.y + .0019*sin(p.x*127.);
	lines += (.5+.5*sin(high*779.))*(1.-smoothstep(.002,.010,abs(p.y-.153)))*(1.-smoothstep(.024,.057,p.x));
	float t = (p.x-.009)/.052;
	float arch = .0034*sin(t*3.61-.34) - .006*smoothstep(.59,1.,t);
	float h = d.y-.014-arch + rest.x*.017;
	float fibre = grain(vec2(2390.*(p.x-h*(.42+t)),350.*h));
	float width = .0049*(1.-smoothstep(.35,1.12,t)*.87);
	float brow = (1.-smoothstep(width*.55,width+.0015,abs(h)+pore*.0016));
	brow *= front*smoothstep(-.04,.087,t)*(1.-smoothstep(.88,1.02,t));
	float lip = (1.-smoothstep(.57,1.,length((p.xy-vec2(.0,.047))/vec2(.025,.011))))*smoothstep(.081,.096,-p.z);
	// Close-cropped beard, softer along the cheeks and flecked with silver.
	float edge = .029+.042*smoothstep(.014,.066,p.x);
	float lower = (1.-smoothstep(edge-.009,edge+.013,p.y+.002*pore))*smoothstep(-.002,.019,-p.z);
	float sideburn = smoothstep(.046,.066,p.x)*(1.-smoothstep(.085,.137,p.y))*smoothstep(.003,.026,-p.z);
	float moustache = (1.-smoothstep(.004,.008,abs(p.y-.061+.013*pow(p.x/.028,2.))))*(1.-smoothstep(.02,.029,p.x))*front;
	float growth = max(max(lower,sideburn),moustache)*(1.-lip);
	float whisker = grain(vec2(p.x+.4*p.y+p.z*.27, p.y*.42-p.z*.15)*2440.);
	float grey = smoothstep(.82,1.,whisker) * detail;
	vec3 beard = mix(vec3(.016,.011,.009),vec3(.23,.22,.19),grey);
	float ear = smoothstep(.074,.086,p.x);
	skin *= 1.+.102*pore+vec3(.04,-.055,-.058)*ear;
	skin *= vec3(1.,1.-.16*lip,1.-.06*lip);
	skin *= 1.-.31*socket-.21*crease-.17*front*lines;
	skin = mix(skin,beard,growth*(.68+(.58*whisker-.29)*detail));
	skin = mix(skin,vec3(.014,.009,.007),rim*.87);
	skin = mix(skin,vec3(.029,.018,.013),brow*(.89+.17*(fibre-.5)*detail));
	float neck = (1.-smoothstep(.008,.051,p.y))*smoothstep(-.063,-.022,p.z);
	ALBEDO = mix(skin,neck_tone.rgb,neck)*mix(.75,1.,smoothstep(.0,.027,p.y));
	ROUGHNESS = .56-.16*lip + pore*.13+.18*max(growth,brow);
	float relief = (grain(rest.yz*2080.+rest.x*981.)-.5)*detail;
	NORMAL = normalize(NORMAL + (.045+.058*growth)*vec3(pore,relief,0.));
	SPECULAR = .28;
	EMISSION = ALBEDO*(1.-neck)*.17;
	BACKLIGHT = vec3(.21,.042,.022)*(ear+.08);
	AO = 1.-socket*.36;
}
