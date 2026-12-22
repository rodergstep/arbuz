shader_type canvas_item;
// The live picture sits deep in its wooden frame: the moulding shades its upper left edges.

uniform vec2 size = vec2(694.0, 504.0);

void fragment() {
	vec2 p = UV * size;
	vec2 far = size - p;
	float shade = 0.55 * exp(-p.y / 9.0) + 0.45 * exp(-p.x / 7.0) + 0.2 * exp(-min(far.x, far.y) / 4.0);
	COLOR = vec4(texture(TEXTURE, UV).rgb * (1.0 - min(shade, 0.75)), COLOR.a);
}
