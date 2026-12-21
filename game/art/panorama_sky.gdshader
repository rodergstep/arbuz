// A photographed sky (HDRI) for the background, the ambient light and the reflections. horizon_color and
// top_color tint it relative to the day, so DayNight can still bring the evening and the night.
shader_type sky;

uniform sampler2D panorama : filter_linear, source_color, hint_default_black, repeat_enable;
uniform float energy = 1.0;
uniform float yaw = 0.0;
// The sun disc is far brighter than the sky; our own sun lights the world, so it is held back here.
uniform float brightest = 6.0;
uniform vec3 horizon_color : source_color = vec3(1.0);
uniform vec3 top_color : source_color = vec3(1.0);
uniform vec3 day_horizon : source_color = vec3(1.0);
uniform vec3 day_top : source_color = vec3(1.0);
uniform vec3 ground_color : source_color = vec3(0.30, 0.34, 0.18);
uniform vec3 haze : source_color = vec3(0.80, 0.87, 0.93);

void sky() {
	vec3 d = EYEDIR;
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.5 + yaw, acos(clamp(max(d.y, 0.004), -1.0, 1.0)) / PI);
	vec3 col = min(textureLod(panorama, uv, 0.0).rgb, vec3(brightest)) * energy;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 tint = mix(horizon_color / max(day_horizon, vec3(0.01)), top_color / max(day_top, vec3(0.01)), sqrt(up));
	col = mix(col, haze * energy, smoothstep(0.16, 0.0, up) * 0.55) * tint;
	COLOR = mix(col, ground_color * energy * tint, smoothstep(0.0, -0.12, d.y));
}
