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

// 0 day, 1 a clear night: stars, a big soft moon, and only a breath of the clouds.
uniform float night = 0.0;
uniform vec3 moon_dir = vec3(-0.05, 0.158, -0.98);

float star_hash(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

vec3 night_sky(vec3 d, float up, float cloud) {
	vec3 col = mix(vec3(0.115, 0.170, 0.320), vec3(0.022, 0.042, 0.125), sqrt(up));
	col += vec3(0.05, 0.07, 0.11) * cloud;
	// Steady stars, no twinkle: a few big ones he can count, many small.
	vec3 cell = floor(d * 70.0);
	float pick = star_hash(cell);
	vec3 at = (cell + 0.5 + 0.35 * (vec3(star_hash(cell + 3.0), star_hash(cell + 7.0), star_hash(cell + 11.0)) - 0.5)) / 70.0;
	float size = mix(0.0012, 0.0030, fract(pick * 91.0));
	float star = step(0.972, pick) * smoothstep(size, size * 0.3, length(d - normalize(at)));
	col += vec3(1.0, 0.95, 0.82) * star * 0.9 * smoothstep(0.03, 0.25, up) * (1.0 - cloud);
	vec3 m = normalize(moon_dir);
	float away = acos(clamp(dot(d, m), -1.0, 1.0));
	vec3 side = normalize(cross(m, vec3(0.0, 1.0, 0.0)));
	vec2 face = vec2(dot(d, side), dot(d, cross(side, m))) / 0.055;
	float seas = smoothstep(0.55, 0.1, length(face - vec2(-0.30, 0.25))) + smoothstep(0.4, 0.05, length(face - vec2(0.25, -0.2))) + smoothstep(0.3, 0.05, length(face - vec2(0.3, 0.45)));
	col = mix(col, vec3(1.0, 0.94, 0.76) * (1.15 - 0.22 * clamp(seas, 0.0, 1.0)), smoothstep(0.057, 0.053, away));
	col += vec3(0.55, 0.60, 0.75) * exp(-away * 9.0) * 0.30;
	return col;
}

void sky() {
	vec3 d = EYEDIR;
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.5 + yaw, acos(clamp(max(d.y, 0.004), -1.0, 1.0)) / PI);
	vec3 col = min(textureLod(panorama, uv, 0.0).rgb, vec3(brightest)) * energy;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 tint = mix(horizon_color / max(day_horizon, vec3(0.01)), top_color / max(day_top, vec3(0.01)), sqrt(up));
	col = mix(col, haze * energy, smoothstep(0.16, 0.0, up) * 0.55) * tint;
	col = mix(col, ground_color * energy * tint, smoothstep(0.0, -0.12, d.y));
	if (night > 0.0) {
		float cloud = smoothstep(0.55, 1.3, dot(textureLod(panorama, uv, 0.0).rgb, vec3(0.33))) * 0.6;
		vec3 dark = night_sky(d, up, cloud);
		dark = mix(dark, vec3(0.03, 0.05, 0.08), smoothstep(0.0, -0.12, d.y));
		col = mix(col, dark, night);
	}
	COLOR = col;
}
