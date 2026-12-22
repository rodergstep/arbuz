// A scanned surface (albedo, normal, ORM) that can fade where it hides the hero: tree trunks.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec2 uv_scale = vec2(1.0);
instance uniform float occlude = 0.0;
global uniform vec3 view_cam;
global uniform vec3 view_focus;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (occlude > 0.5) {
		vec3 ab = view_focus - view_cam;
		float t = clamp(dot(v_world - view_cam, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
		float d = length(v_world - (view_cam + ab * t));
		float clear = smoothstep(1.6, 0.6, d) * step(t, 0.96) * step(0.12, t) * 0.9;
		float close = distance(v_world, view_cam);
		clear = max(clear, smoothstep(4.6, 2.4, close)); // the camera itself stands among them
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (dither < clear) {
			discard;
		}
	}
	vec2 uv = UV * uv_scale;
	vec3 orm = texture(orm_tex, uv).rgb;
	ALBEDO = texture(albedo_tex, uv).rgb * tint;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = 1.4;
	AO = orm.r;
	ROUGHNESS = orm.g;
	SPECULAR = 0.3;
}
