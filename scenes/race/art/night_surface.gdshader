shader_type canvas_item;
render_mode unshaded;

uniform int district : hint_range(0,2) = 0;
varying vec2 xy;
void vertex() {
	xy = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.,0.)), f.x),
		mix(hash(i + vec2(0.,1.)), hash(i + 1.), f.x), f.y);
}

void fragment() {
	vec2 p = xy;
	float speck = hash(floor(p)) - 0.5;
	vec3 c;
	if (district == 2) {
		vec2 q = mat2(vec2(0.82,0.57), vec2(-0.57,0.82)) * p * vec2(0.004,0.009);
		float h = noise(q) * 0.56 + noise(q * 2.2) * 0.25 + noise(q * 5.) * 0.12 + noise(q * 11.) * 0.07;
		float ridge = 1.0 - abs(h * 2.0 - 1.0);
		float bands = smoothstep(0.93,1.,fract(h * 18.0));
		c = mix(vec3(0.021,0.026,0.081), vec3(0.135,0.098,0.23), ridge * ridge);
		c += vec3(0.065,0.042,0.10) * bands * ridge + 0.019 * speck;
		c += vec3(0.04,0.026,0.09) * noise(p / 76.0);
	} else if (district == 1 && p.x > 1670.) {
		float w = noise(p * vec2(0.04,0.48));
		float beam = pow(max(0.,cos(0.037 * (p.y + 6.0 * w))), 12.);
		c = vec3(0.013,0.064,0.108) + vec3(0.02,0.10,0.14)*w*w;
		c += (0.1+0.9*beam)*vec3(0.98,0.51,0.17)*pow(w,3.) * exp((1670.-p.x)*0.012);
	} else {
		vec2 cell = fract(p / vec2(90.,72.));
		float grout = step(min(cell.x,cell.y),0.015);
		c = district == 0 ? vec3(0.045,0.078,0.147) : vec3(0.085,0.102,0.129);
		c += 0.025 * speck + 0.04 * noise(p / 95.) - grout * 0.025;
	}
	COLOR = vec4(c, 1.);
}
