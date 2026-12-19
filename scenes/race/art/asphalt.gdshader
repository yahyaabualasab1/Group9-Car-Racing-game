shader_type canvas_item;
render_mode unshaded;

varying vec2 pavement;
void vertex() {
	pavement = VERTEX;
}

void fragment() {
	vec2 p = floor(pavement * 1.1);
	float grain = fract(52.982 * fract(dot(p, vec2(0.06711056, 0.00583715))));
	float seams = smoothstep(0.994, 1.0, fract((pavement.x + pavement.y * 0.23) / 137.0));
	float sheen = 0.5 + 0.5 * cos(dot(pavement, vec2(0.016, 0.012)));
	COLOR.rgb *= 0.91 + 0.15 * sheen + (grain - 0.5) * 0.22 - 0.12 * seams;
}
