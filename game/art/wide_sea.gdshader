// The open sea of a shaped town, to the horizon. It mirrors a sky of its own (mirror_low, mirror_high):
// the bounced light ends some 50 m from the camera, and the water would change its colour there in a line.
shader_type spatial;
render_mode ambient_light_disabled;

uniform vec3 deep : source_color = vec3(0.035, 0.115, 0.150);
uniform vec3 mirror_low : source_color = vec3(0.70, 0.79, 0.88);
uniform vec3 mirror_high : source_color = vec3(0.24, 0.42, 0.70);
// Evening and night, from DayNight's sky.
uniform vec3 sky_tint = vec3(1.0);
uniform float night = 0.0;
uniform sampler2D coast : filter_linear, repeat_disable; // LandField.masks: b is metres outside the water
uniform float reach = 60.0; // half the side of the mapped square
uniform float cells = 241.0;
uniform sampler2D wide_coast : filter_linear, repeat_disable; // the same distance, coarser, for the whole sea
uniform vec4 wide_part = vec4(-240.0, -210.0, 480.0, 240.0); // x, z, size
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
	vec2 p = v_world.xz;
	vec2 w = p * vec2(0.8, 1.25);
	float near = smoothstep(70.0, 12.0, -VERTEX.z);
	// Water left calm by the wind lies in long soft patches; between them the breeze roughens it.
	float breeze = smoothstep(0.30, 0.68, noise(p * vec2(0.022, 0.060) + TIME * 0.012) * 0.65 + noise(p * vec2(0.07, 0.16) + 9.0) * 0.35);
	float e = mix(0.35, 0.09, near);
	float h = waves(w, near);
	vec2 slope = vec2(waves(w + vec2(e, 0.0), near) - h, waves(w + vec2(0.0, e), near) - h) / e;
	float rough = mix(0.10, 0.34, breeze);
	vec3 up = normalize(vec3(-slope.x * rough, 1.0, -slope.y * rough));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);

	float inside = smoothstep(reach - 1.0, reach - 9.0, max(abs(p.x), abs(p.y)));
	float far_bank = -texture(wide_coast, (p - wide_part.xy) / wide_part.zw).r;
	float bank = mix(far_bank, -texture(coast, ((p + reach) / (2.0 * reach) * (cells - 1.0) + 0.5) / cells).b, inside);
	bank += (noise(p * 0.16) - 0.5) * 5.0 * smoothstep(1.0, 9.0, bank);

	// From clear green over the sand to dark blue, with weed and sandbanks showing through.
	float shelf = exp(-max(bank, 0.0) / 11.0);
	float weed = smoothstep(0.55, 0.72, noise(p * 0.21 + 31.0)) * smoothstep(1.5, 6.0, bank);
	vec3 water = mix(deep, vec3(0.050, 0.155, 0.175), smoothstep(0.02, 0.45, shelf));
	water = mix(water, vec3(0.135, 0.265, 0.235), smoothstep(0.40, 0.95, shelf));
	water *= mix(1.0, 0.72, weed * shelf);
	water *= mix(1.10, 0.92, breeze) * (1.0 + h * 0.7);

	// The swell runs up the shore in slow lines that fade as they come in; no hard white edge.
	float run = bank + noise(p * 0.5) * 1.6 + sin(TIME * 0.45 + p.x * 0.15) * 0.45;
	float lines = pow(0.5 + 0.5 * sin(run * 2.4 + TIME * 0.7), 6.0) * smoothstep(4.5, 0.6, bank) * 0.55;
	float lap = smoothstep(1.15, 0.15, run);
	float lace = smoothstep(0.30, 0.75, noise(p * 3.6 + TIME * 0.15) * 0.6 + noise(p * 8.0 - TIME * 0.1) * 0.4);
	float foam = clamp((lines + lap) * lace, 0.0, 1.0) * 0.75;
	// Here and there a wave breaks far out.
	foam = max(foam, smoothstep(0.80, 0.90, noise(p * vec2(0.35, 1.1) + vec2(TIME * 0.10, TIME * 0.18))) * breeze * smoothstep(0.10, 0.24, h) * 0.45);
	ALBEDO = mix(water, vec3(0.74, 0.80, 0.80), foam);
	ROUGHNESS = mix(mix(0.22, mix(0.04, 0.10, breeze), near), 0.7, foam);
	SPECULAR = 0.55;

	vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec3 back = reflect(look, up);
	float rise = clamp(back.y, 0.0, 1.0);
	vec3 mirror = mix(mirror_low, mirror_high, pow(rise, 0.55));
	mirror = mix(mirror * sky_tint, vec3(0.05, 0.08, 0.17), night);
	float grazing = pow(1.0 - clamp(dot(-look, up), 0.0, 1.0), 5.0);
	vec3 body = ALBEDO * mix(vec3(0.62, 0.72, 0.85) * sky_tint, vec3(0.10, 0.13, 0.22), night);
	EMISSION = mix(body, mirror, (0.03 + 0.74 * grazing * mix(1.0, 0.82, breeze)) * (1.0 - foam));
}
