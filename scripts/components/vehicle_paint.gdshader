shader_type canvas_item;

uniform float source_hue = 0.50;
uniform float hue_tolerance = 0.24;
uniform float target_hue = 0.51;
uniform float target_saturation = 0.91;
uniform float target_value = 0.96;

vec3 rgb_to_hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv_to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 source = texture(TEXTURE, UV) * COLOR;
	vec3 hsv = rgb_to_hsv(source.rgb);
	float hue_distance = abs(fract(hsv.x - source_hue + 0.5) - 0.5);
	float body_mask = (1.0 - smoothstep(hue_tolerance * 0.55, hue_tolerance, hue_distance)) * smoothstep(0.12, 0.40, hsv.y);
	// Neutral highlights are handled by the saturation gate. Deep shadows retain their original contrast.
	body_mask *= smoothstep(0.12, 0.32, hsv.z);
	float output_value = hsv.z * mix(0.84, 1.0, target_value);
	if (target_saturation < 0.10) {
		output_value = target_value * mix(0.34, 1.0, hsv.z);
	}
	vec3 recolored = hsv_to_rgb(vec3(target_hue, target_saturation, output_value));
	COLOR = vec4(mix(source.rgb, recolored, body_mask), source.a);
}
