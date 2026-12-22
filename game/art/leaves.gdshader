// Twig cards of scanned leaves. Vertex colour: R wind, G random, B shade inside the crown. The normals
// follow the crown, so it is lit as a volume. Fades (dithered) where it hides the hero from the camera.
shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float bend = 0.10;
instance uniform float occlude = 0.0;
global uniform vec3 view_cam;
global uniform vec3 view_focus;

varying vec3 v_world;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 0.9 + world.x * 0.35 + world.z * 0.27) * 0.6 + sin(TIME * 2.6 + COLOR.g * 30.0) * 0.25;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(vec3(0.8, 0.12, 0.4) * sway * bend * COLOR.r, 0.0)).xyz;
	v_world = world;
}

void fragment() {
	if (occlude > 0.5) {
		vec3 ab = view_focus - view_cam;
		float t = clamp(dot(v_world - view_cam, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float d = length(v_world - (view_cam + ab * t));
		float wide = step(1.5, occlude); // 2: trees on slopes stand higher, so they need more room
		float clear = smoothstep(2.6 + wide * 1.0, 0.9 + wide * 0.8, d) * step(t, 0.96) * step(0.12, t) * 0.94;
		float close = distance(v_world, view_cam);
		clear = max(clear, smoothstep(4.6 + wide * 1.8, 2.4 + wide * 1.4, close)); // the camera itself stands among them
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (dither < clear) {
			discard;
		}
	}
	vec4 leaf = texture(albedo_tex, UV);
	// Mipmaps thin out cut-out leaves far away: give the coverage back.
	vec2 size = vec2(textureSize(albedo_tex, 0));
	vec2 dx = dFdx(UV * size);
	vec2 dy = dFdy(UV * size);
	float mip = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	ALPHA = clamp(leaf.a * (1.0 + mip * 0.28), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * size;
	vec3 col = leaf.rgb * tint * mix(vec3(0.84, 0.92, 0.80), vec3(1.16, 1.08, 0.95), COLOR.g);
	ALBEDO = col;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
	AO = COLOR.b;
	AO_LIGHT_AFFECT = 0.55;
	BACKLIGHT = col * vec3(0.75, 0.80, 0.30);
}
