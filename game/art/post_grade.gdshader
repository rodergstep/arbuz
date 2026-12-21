// Final colour grade over the 3D picture (under the UI): split-toning (cool violet shadows, warm
// golden highlights), a soft vignette and a hint of film grain-free sparkle. Cheap: one texture read.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 shadow_tint : source_color = vec3(0.80, 0.82, 1.0);
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.95, 0.82);
uniform float tint_strength = 0.55;
uniform float vignette = 0.32;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.15, 0.85, l));
	col = mix(col, col * tint * 1.04, tint_strength);
	vec2 q = SCREEN_UV - 0.5;
	float v = smoothstep(0.35, 0.95, length(q * vec2(1.0, 1.15)));
	col *= 1.0 - v * vignette;
	COLOR = vec4(col, 1.0);
}
