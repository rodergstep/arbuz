// The shared painted look (docs/design-system.md, Art direction): toon light in soft bands,
// shadows tinted cool blue-violet instead of black, a vertical painted gradient on every
// object, an optional low-frequency colour wash for big surfaces, a gentle rim light and an
// optional wind sway. One cheap shader for everything, so it holds 30 fps on the Intel MacBook.
shader_type spatial;
render_mode cull_back;

uniform vec4 base_color : source_color = vec4(1.0);
// shade.cool from the design system
uniform vec4 shade_color : source_color = vec4(0.486, 0.525, 0.722, 1.0);
// darker at the foot, lighter at the top (object space)
uniform float gradient = 0.22;
uniform float gradient_scale = 0.35;
// colour wash in world space for large surfaces such as the ground (0 = off)
// optional hand-painted image (UV-mapped, baked in Blender); replaces the flat base colour
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float tex_mix = 0.0;
uniform float variation = 0.0;
// meadow detail for the ground: deep-green and sun-bleached patches, fine mottling, tiny wild flowers
uniform float detail = 0.0;
uniform float rim_strength = 0.22;
// wind sway for leaves and grass (0 = still); stronger higher up
uniform float sway = 0.0;

// trees, hedges and tall flowers become see-through (dithered) where they stand between the camera
// and the hero, so a low camera never loses him behind a trunk (set per instance by Scenery/Blocks)
instance uniform float occlude = 0.0;
global uniform vec3 view_cam;
global uniform vec3 view_focus;

varying float v_height;
varying vec3 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_height = VERTEX.y;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		float bend = max(VERTEX.y, 0.0);
		float wave = sin(TIME * 1.4 + world.x * 0.35 + world.z * 0.2) + 0.4 * sin(TIME * 2.3 + world.z * 0.6);
		VERTEX.x += wave * sway * bend;
		VERTEX.z += wave * sway * 0.4 * bend;
	}
	v_world = world;
}

void fragment() {
	if (occlude > 0.5) {
		vec3 ab = view_focus - view_cam;
		float t = clamp(dot(v_world - view_cam, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float d = length(v_world - (view_cam + ab * t));
		float clear = smoothstep(2.6, 0.9, d) * step(t, 0.96) * step(0.3, t) * 0.92;
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (dither < clear) {
			discard;
		}
	}
	float g = clamp(v_height * gradient_scale + 0.5, 0.0, 1.0);
	// COLOR is the model's baked vertex shading (ambient occlusion-like darkening low down, a
	// little hand-painted noise); white for models without it.
	vec3 base = tex_mix > 0.5 ? texture(albedo_tex, UV).rgb : base_color.rgb;
	vec3 col = base * COLOR.rgb * mix(1.0 - gradient, 1.0 + gradient * 0.4, g);
	if (variation > 0.0) {
		float n = noise(v_world.xz * 0.08) * 0.7 + noise(v_world.xz * 0.31) * 0.3;
		col *= 1.0 + (n - 0.5) * variation;
	}
	if (detail > 0.0) {
		vec2 w = v_world.xz;
		float deep = smoothstep(0.45, 0.78, noise(w * 0.17 + 3.0));
		float dry = smoothstep(0.55, 0.85, noise(w * 0.09 + 17.0));
		col = mix(col, col * vec3(0.78, 0.90, 0.70), deep * detail);
		col = mix(col, col * vec3(1.20, 1.08, 0.74), dry * detail);
		col *= 1.0 + (noise(w * 3.7) - 0.5) * 0.22 * detail + (noise(w * 0.9) - 0.5) * 0.16 * detail;
		vec2 cell = floor(w * 2.6);
		vec2 f = fract(w * 2.6) - 0.5 - (vec2(hash(cell + 1.7), hash(cell + 2.9)) - 0.5) * 0.5;
		float fl = smoothstep(0.13, 0.08, length(f)) * step(0.9, hash(cell));
		vec3 petal = hash(cell + 5.3) > 0.5 ? vec3(1.0, 0.96, 0.72) : vec3(0.97, 0.62, 0.78);
		col = mix(col, petal, fl * detail);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// two soft steps: shade -> half -> full light
	float band = smoothstep(-0.05, 0.08, ndl) * 0.55 + smoothstep(0.35, 0.5, ndl) * 0.45;
	float lit = band * ATTENUATION;
	vec3 tint = mix(shade_color.rgb * 0.6, vec3(1.0), lit);
	DIFFUSE_LIGHT += tint * LIGHT_COLOR / PI;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength * band;
	DIFFUSE_LIGHT += rim * LIGHT_COLOR / PI;
}
