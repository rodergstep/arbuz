// Physically lit stand-in for painted.gdshader (same uniforms), for models that have only a colour or a
// painted image and aren't rebuilt yet: normal light, shadows and sky reflections instead of toon bands.
shader_type spatial;

uniform vec4 base_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float tex_mix = 0.0;
uniform float gradient = 0.12;
uniform float gradient_scale = 0.35;
uniform float variation = 0.0;
uniform float detail = 0.0;
uniform float sway = 0.0;
instance uniform float occlude = 0.0;
global uniform vec3 view_cam;
global uniform vec3 view_focus;

varying float v_height;
varying vec3 v_world;
varying vec3 v_local;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_height = VERTEX.y;
	v_local = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float wave = sin(TIME * 1.4 + v_world.x * 0.35 + v_world.z * 0.2) + 0.4 * sin(TIME * 2.3 + v_world.z * 0.6);
		VERTEX.x += wave * sway * max(VERTEX.y, 0.0);
		VERTEX.z += wave * sway * 0.4 * max(VERTEX.y, 0.0);
	}
}

void fragment() {
	if (occlude > 0.5) {
		vec3 ab = view_focus - view_cam;
		float t = clamp(dot(v_world - view_cam, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float d = length(v_world - (view_cam + ab * t));
		float clear = smoothstep(2.6, 0.9, d) * step(t, 0.96) * step(0.12, t) * 0.94;
		float close = distance(v_world, view_cam);
		clear = max(clear, smoothstep(4.6, 2.4, close)); // the camera itself stands among them
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (dither < clear) {
			discard;
		}
	}
	vec3 base = tex_mix > 0.5 ? texture(albedo_tex, UV).rgb : base_color.rgb;
	float g = clamp(v_height * gradient_scale + 0.5, 0.0, 1.0);
	// Cloth, clay and paint are never one even tone or one even shine.
	float mottle = noise3(v_local * 9.0) * 0.6 + noise3(v_local * 31.0) * 0.4;
	ALBEDO = base * COLOR.rgb * mix(1.0 - gradient, 1.0, g) * (0.92 + 0.16 * mottle);
	ROUGHNESS = 0.66 + 0.26 * mottle;
	SPECULAR = 0.35;
	RIM = 0.12;
	RIM_TINT = 0.6;
}
