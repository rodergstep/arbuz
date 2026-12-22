// The open sea of a shaped town, to the horizon. It mirrors a sky of its own (mirror_low, mirror_high):
// the bounced light ends some 50 m from the camera, and the water would change its colour there in a line.
shader_type spatial;
render_mode ambient_light_disabled;

uniform vec3 deep : source_color = vec3(0.035, 0.115, 0.150);
uniform vec3 shallow : source_color = vec3(0.10, 0.23, 0.23);
uniform vec3 mirror_low : source_color = vec3(0.70, 0.79, 0.88);
uniform vec3 mirror_high : source_color = vec3(0.24, 0.42, 0.70);
// Evening and night, from DayNight's sky.
uniform vec3 sky_tint = vec3(1.0);
uniform float night = 0.0;
uniform sampler2D coast : filter_linear, repeat_disable; // LandField.masks: b is metres outside the water
uniform float reach = 60.0; // half the side of the mapped square
uniform float cells = 241.0;
uniform sampler2D dice : filter_nearest, repeat_enable;

varying vec3 v_world;

float hash(vec2 p) {
	return texelFetch(dice, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Each layer of ripples is turned and drifts its own way, smaller and quicker than the last.
float waves(vec2 p, float detail) {
	mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float h = 0.0;
	float size = 0.5;
	p *= 0.45;
	for (int i = 0; i < 4; i++) {
		h += (noise(p + vec2(TIME * 0.22, TIME * 0.35)) - 0.5) * size * (i < 2 ? 1.0 : detail);
		p = turn * p * 2.05 + 17.0;
		size *= 0.55;
	}
	return h;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz * vec2(0.8, 1.25);
	float near = smoothstep(70.0, 12.0, -VERTEX.z);
	float e = mix(0.35, 0.09, near);
	float h = waves(w, near);
	vec2 slope = vec2(waves(w + vec2(e, 0.0), near) - h, waves(w + vec2(0.0, e), near) - h) / e;
	vec3 up = normalize(vec3(-slope.x * 0.30, 1.0, -slope.y * 0.30));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	vec2 p = v_world.xz;
	float inside = smoothstep(reach, reach - 14.0, max(abs(p.x), abs(p.y)));
	float bank = mix(30.0, -texture(coast, ((p + reach) / (2.0 * reach) * (cells - 1.0) + 0.5) / cells).b, inside);
	float wall = smoothstep(2.2, 0.0, bank);
	float foam = smoothstep(0.62, 0.80, wall * 0.62 + h * 0.8 + noise(w * 6.0) * 0.22);
	ALBEDO = mix(mix(deep, shallow, clamp(wall * 0.7 + h * 0.9, 0.0, 1.0)), vec3(0.75, 0.80, 0.80), foam * 0.6);
	ROUGHNESS = mix(mix(0.22, 0.07, near), 0.6, foam);
	SPECULAR = 0.55;
	// Lighter over the sand.
	ALBEDO = mix(ALBEDO, vec3(0.20, 0.36, 0.33), smoothstep(9.0, 0.0, bank) * 0.5 * (1.0 - foam));
	vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec3 back = reflect(look, up);
	float rise = clamp(back.y, 0.0, 1.0);
	vec3 mirror = mix(mirror_low, mirror_high, pow(rise, 0.55));
	mirror = mix(mirror * sky_tint, vec3(0.05, 0.08, 0.17), night);
	float grazing = pow(1.0 - clamp(dot(-look, up), 0.0, 1.0), 5.0);
	vec3 body = ALBEDO * mix(vec3(0.62, 0.72, 0.85) * sky_tint, vec3(0.10, 0.13, 0.22), night);
	EMISSION = mix(body, mirror, 0.03 + 0.80 * grazing * (1.0 - foam));
}
