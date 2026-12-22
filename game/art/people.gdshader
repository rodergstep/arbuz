shader_type spatial;
// Skin, hair and clothes of the people. The light that bounces off sunlit grass would paint yellow
// patches with a hard edge on their faces, so they take a soft neutral light from above and below
// instead (`around`, set by PeopleFace from the world they stand in), and sun meets shade gently.
render_mode cull_disabled, ambient_light_disabled, diffuse_lambert_wrap;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : filter_linear_mipmap;
instance uniform vec3 around = vec3(0.30, 0.33, 0.38);

void fragment() {
	vec3 colour = texture(albedo_map, UV).rgb;
	vec3 orm = texture(orm_map, UV).rgb;
	ALBEDO = colour;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	// From above the full light, from below a warm half of it.
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 soft = mix(around * vec3(0.66, 0.58, 0.50), around, smoothstep(-1.0, 0.8, up.y));
	EMISSION = colour * soft * mix(1.0, orm.r, 0.8);
}
