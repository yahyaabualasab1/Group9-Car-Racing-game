shader_type canvas_item;

uniform vec4 paint : source_color = vec4(0.0, 0.8, 1.0, 1.0);
uniform float source_hue = 0.5;
uniform bool racing_stripes = false;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float high = max(max(pixel.r, pixel.g), pixel.b);
	float low = min(min(pixel.r, pixel.g), pixel.b);
	float chroma = high - low;
	float hue = 0.0;

	if (chroma > 0.001) {
		if (high == pixel.r) {
			hue = (pixel.g - pixel.b) / chroma;
		} else if (high == pixel.g) {
			hue = 2.0 + (pixel.b - pixel.r) / chroma;
		} else {
			hue = 4.0 + (pixel.r - pixel.g) / chroma;
		}
		hue = fract(hue / 6.0);
	}

	float distance_from_paint = abs(fract(hue - source_hue + 0.5) - 0.5);

	float mask = smoothstep(0.055, 0.19, chroma)
		* (1.0 - smoothstep(0.065, 0.20, distance_from_paint));

	float painted_value = 0.35 + high * 0.64;

	vec3 replacement = paint.rgb * painted_value
		+ vec3(0.20 * pow(high, 5.0));

	if (racing_stripes) {
		float stripe_left = step(0.38, UV.x) * step(UV.x, 0.46);
		float stripe_right = step(0.54, UV.x) * step(UV.x, 0.62);

		float stripes = max(stripe_left, stripe_right);

		replacement = mix(
			replacement,
			vec3(0.025, 0.025, 0.025),
			stripes
		);
	}

	COLOR = vec4(mix(pixel.rgb, replacement, mask), pixel.a) * tint;
}