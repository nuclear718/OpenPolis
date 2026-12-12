// The opaque and glazed meshes use the same rest-space displacement so a
// battered windscreen follows its pillars. +Z points toward the back bumper.
instance uniform vec3 limits = vec3(1.0);
instance uniform vec4 forward_flanks = vec4(0.);
instance uniform vec2 tail = vec2(0.);
varying vec3 rest;
varying float strain;

vec4 crush(vec3 p) {
	vec3 n = p / limits;
	float across = smoothstep(-.8,.8,n.x);
	float nose = mix(forward_flanks.x, forward_flanks.y, across) * smoothstep(.28,1.,-n.z);
	float rear = mix(tail.x, tail.y, across) * smoothstep(.31,1.,n.z);
	float flank = mix(forward_flanks.z, forward_flanks.w, across)
			* smoothstep(.25, .9, abs(n.x)) * (1. - smoothstep(.22,.86,abs(n.z)));
	float belt = 1. - .85*smoothstep(.50,1.02,n.y);
	float fold = min(1., (nose + rear + flank) * (.55 + .45*belt));
	float pleat = sin(dot(p,vec3(4.5,1.7,12.)) + n.z*n.z*8.) * .031
			+ sin(dot(p,vec3(14.,24.,5.))) * .024;
	vec3 shift;
	shift.z = (nose-rear) * min(.79, limits.z*.31) * belt;
	shift.x = -n.x * (flank*.43 + (nose + rear)*.115 + pleat*fold) * belt;
	shift.y = (nose+rear) * (.28*sin(9.5*abs(n.z)) + .085*n.x) * smoothstep(.18,.56,n.y);
	shift.y += fold * (pleat - .082*flank);
	return vec4(p+shift,fold);
}

float grain(vec3 p) {
	p = fract(p * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
