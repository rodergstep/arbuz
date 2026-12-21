shader_type canvas_item;
// Softly blurs and dims the world behind a card, so the card is the only thing to look at.

// TEXTURE is a small still of the world with mipmaps.
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform vec3 tint : source_color = vec3(0.16, 0.12, 0.08);

void fragment() {
	vec2 pixel = TEXTURE_PIXEL_SIZE * 3.5 * amount;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.39996;
		sum += textureLod(TEXTURE, UV + vec2(cos(a), sin(a)) * pixel * sqrt(float(i) + 0.5), 2.0 * amount).rgb;
	}
	COLOR = vec4(mix(sum / 12.0, tint, 0.38 * amount), 1.0);
}
