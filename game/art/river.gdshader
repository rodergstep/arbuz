// The river: clear over the shallows, blue and deep in the middle, with ripples drawn out along the
// stream. What lies under it shows through by the real depth of the water, so every bank and pile gets
// its own soft edge.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 deep : source_color = vec3(0.035, 0.20, 0.36);
uniform vec3 shallow : source_color = vec3(0.16, 0.42, 0.50);
uniform float clearness = 0.55; // metres of water until the bed is gone
uniform float flow = 0.55;
uniform float river_x = 12.0;
uniform bool ribbon = false; // the mesh follows a winding river: UV is metres across and along the stream
uniform bool quiet = false; // a small inland stream: no white line along the banks, foam only at `breaks`
uniform vec3 breaks[24]; // stones and posts in the stream: x, z, radius
uniform int break_count = 0;
uniform sampler2D dice : filter_nearest, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec2 v_stream;
varying vec2 v_place;
varying vec2 v_down; // which way the stream runs here (x, z)

float hash(vec2 p) {
	return texelFetch(dice, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Three layers of ripples, all carried down the stream (towards +z), the small ones faster.
float waves(vec2 p, float detail) {
	float t = TIME * flow;
	float h = (noise(p * vec2(1.5, 0.70) - vec2(0.0, t * 0.9)) - 0.5) * 0.55;
	mat2 turn = mat2(vec2(0.93, 0.37), vec2(-0.37, 0.93));
	h += (noise(turn * p * vec2(3.3, 1.7) - vec2(t * 0.3, t * 1.9) + 17.0) - 0.5) * 0.30;
	h += (noise(p * turn * vec2(7.0, 4.2) - vec2(-t * 0.4, t * 3.6) + 41.0) - 0.5) * 0.15 * detail;
	return h;
}

void vertex() {
	v_place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_down = UV2;
	v_stream = ribbon ? UV : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float bed_behind(vec2 uv, mat4 inv_projection) {
	vec4 there = inv_projection * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return -there.z / there.w;
}

void fragment() {
	vec2 w = v_stream;
	float near = smoothstep(45.0, 8.0, -VERTEX.z);
	float e = mix(0.30, 0.06, near);
	float h = waves(w, near);
	vec2 slope = vec2(waves(w + vec2(e, 0.0), near) - h, waves(w + vec2(0.0, e), near) - h) / e;
	vec3 up = normalize(vec3(-slope.x * 0.16, 1.0, -slope.y * 0.16));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	// How much water the eye looks through, turned into depth straight down.
	float down = max(0.12, abs(dot(VIEW, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz))));
	float here = -VERTEX.z;
	vec2 bent = SCREEN_UV + slope * 0.010 * clamp(8.0 / here, 0.0, 1.0);
	// Never past the edge of the picture: there is nothing to see there.
	bent = clamp(bent, vec2(0.004), vec2(0.996));
	float behind = bed_behind(bent, INV_PROJECTION_MATRIX);
	if (behind < here) {
		bent = clamp(SCREEN_UV, vec2(0.004), vec2(0.996));
		behind = bed_behind(bent, INV_PROJECTION_MATRIX);
	}
	float water = max(0.0, behind - here) * down;
	float cover = 1.0 - exp(-water / clearness * 1.9);
	vec3 bed = textureLod(screen_tex, bent, 0.0).rgb;
	vec3 body = mix(shallow, deep, smoothstep(0.10, 0.62, water + h * 0.18));
	// A thin bright line laps at the bank.
	float lap = smoothstep(0.075, 0.02, water + h * 0.07) * smoothstep(0.0, 0.012, water);
	if (quiet) {
		lap = 0.0;
		for (int i = 0; i < break_count; i++) {
			float ring = distance(v_place, breaks[i].xy) - breaks[i].z;
			float torn = noise(w * 5.0 - vec2(0.0, TIME * flow * 3.0)) * 0.6 + noise(w * 13.0) * 0.4;
			vec2 out_of = normalize(v_place - breaks[i].xy + vec2(0.0001));
			float against = smoothstep(0.1, 0.8, -dot(out_of, v_down));
			lap = max(lap, 0.55 * smoothstep(0.16, 0.0, ring) * smoothstep(0.30, 0.60, torn) * against);
		}
	}
	ALBEDO = mix(body * cover, vec3(0.72, 0.78, 0.78), lap * 0.45);
	EMISSION = bed * (1.0 - cover) * (1.0 - lap * 0.45) * vec3(0.80, 0.90, 0.92);
	ROUGHNESS = mix(0.16, 0.06, near);
	SPECULAR = 0.55;
	if (quiet) {
		// Far off, trees and banks stand in a small stream's mirror, not the open sky.
		ROUGHNESS = mix(0.42, 0.10, near);
		SPECULAR = mix(0.16, 0.45, near);
	}
	ALPHA = smoothstep(0.0, 0.03, water);
}
