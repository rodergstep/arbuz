// The English town's ground: asphalt streets with painted lines, slab pavements and a mown lawn, from
// scanned sets. The streets and paved places are rectangles, so their edges are straight and crisp.
shader_type spatial;

const int MAX_AREAS = 16;
uniform vec4 streets[MAX_AREAS]; // middle x/z and half size x/z
uniform int street_count = 0;
uniform vec4 paved[MAX_AREAS];
uniform int paved_count = 0;
uniform float pavement = 1.3; // metres of slabs beside every street

uniform sampler2D meadow_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dice : filter_nearest, repeat_enable;

const float SLAB_TILE = 2.7; // metres of one scan: six rows of slabs, three in a row

varying vec3 v_world;

float hash(vec2 p) {
	return texelFetch(dice, ivec2(floor(p)) & ivec2(255), 0).r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Metres to the edge of a rectangle, negative inside.
float box(vec2 p, vec4 area) {
	vec2 d = abs(p - area.xy) - area.zw;
	return max(d.x, d.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = v_world.xz;
	float street = 1000.0;
	vec4 on = vec4(0.0);
	for (int i = 0; i < street_count; i++) {
		float d = box(w, streets[i]);
		if (d < street) {
			street = d;
			on = streets[i];
		}
	}
	float slabs = street - pavement;
	for (int i = 0; i < paved_count; i++) {
		slabs = min(slabs, box(w, paved[i]));
	}
	float broad = noise(w * 0.13 + 7.0);
	float patchy = noise(w * 0.55);
	float fine = noise(w * 3.1);
	float width = fwidth(w.x) + fwidth(w.y);

	// Lawn: two scales against each other hide the repeat; the mower leaves soft light and dark bands.
	vec2 uv1 = w * 0.62;
	vec2 uv2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * w * 0.27;
	float swap = smoothstep(0.35, 0.65, noise(w * 0.8 + 3.0));
	vec3 lawn = mix(texture(meadow_albedo, uv1).rgb, texture(meadow_albedo, uv2).rgb, swap) * vec3(0.47, 0.56, 0.36);
	lawn *= mix(vec3(0.84, 0.90, 0.84), vec3(1.14, 1.06, 0.96), broad);
	lawn *= 1.0 + 0.09 * smoothstep(-0.25, 0.25, sin(w.x * 3.14159 / 1.1));
	vec3 lawn_n = mix(texture(meadow_normal, uv1).rgb, texture(meadow_normal, uv2).rgb, swap);
	vec3 lawn_o = texture(meadow_orm, uv1).rgb;

	// Slabs: every stone has a tone of its own, a few are newer; dirt gathers in patches.
	vec2 uv3 = w / SLAB_TILE;
	float row = floor(uv3.y * 6.0);
	float shift = mod(row, 2.0) < 0.5 ? 0.5 : 0.0;
	float stone = hash(vec2(floor(uv3.x * 3.0 + shift), row) + 31.0);
	vec3 slab = texture(paving_albedo, uv3).rgb * mix(vec3(0.62, 0.66, 0.70), vec3(1.0, 0.98, 0.92), stone);
	slab *= mix(0.80, 1.06, smoothstep(0.1, 0.75, patchy * 0.7 + broad * 0.3));
	slab *= mix(1.0, 0.80, smoothstep(-0.30, 0.0, slabs) * (0.5 + fine * 0.5));
	vec3 slab_n = texture(paving_normal, uv3).rgb;
	vec3 slab_o = texture(paving_orm, uv3).rgb;

	// Asphalt: worn pale where wheels run, dark in the gutters, with old repairs.
	vec2 uv4 = w * 0.40;
	bool east = on.z > on.w;
	float across = east ? w.y - on.y : w.x - on.x;
	float along = east ? w.x : w.y;
	vec3 tar = texture(asphalt_albedo, uv4).rgb;
	float wheel = abs(abs(across) - 1.25) - 0.75;
	tar *= mix(0.86, 1.10, smoothstep(0.35, -0.35, abs(wheel)) * 0.6 + broad * 0.4);
	tar *= mix(0.62, 1.0, smoothstep(0.0, 0.45, -street + (fine - 0.5) * 0.25));
	vec2 plot = floor(vec2(along / 5.3, across / 2.1));
	vec2 inside = abs(fract(vec2(along / 5.3, across / 2.1)) - 0.5) * vec2(5.3, 2.1);
	float repair = step(0.82, hash(plot + 60.0)) * step(inside.x, 1.1) * step(inside.y, 0.6);
	tar *= mix(1.0, 0.70, repair);
	// Lines: broken white in the middle, double yellow along the kerbs; feet and wheels rub them thin.
	float corner = east ? on.z - 4.6 - abs(w.x - on.x) : on.w - 4.6 - abs(w.y - on.y);
	float rubbed = smoothstep(0.16, 0.42, fine * 0.55 + texture(asphalt_orm, uv4 * 2.0).g * 0.45 - 0.12 + patchy * 0.15);
	float middle = smoothstep(0.06 + width, 0.06, abs(across)) * step(fract(along / 4.0), 0.5) * step(0.0, corner);
	float edge = min(abs(-street - 0.30), abs(-street - 0.46));
	float yellow = smoothstep(0.035 + width, 0.035, edge) * step(0.0, corner);
	tar = mix(tar, vec3(0.62, 0.61, 0.57), middle * rubbed * 0.7);
	tar = mix(tar, vec3(0.62, 0.40, 0.04), yellow * rubbed * 0.85);
	float paint = max(middle, yellow) * rubbed;
	vec3 tar_n = texture(asphalt_normal, uv4).rgb;
	vec3 tar_o = texture(asphalt_orm, uv4).rgb;

	float turf = smoothstep(-0.03, 0.05, slabs + (fine - 0.5) * 0.07);
	float road = smoothstep(0.02, -0.02, street);
	// The soil a spade cuts along the paving.
	float seam = exp(-pow((slabs - 0.03) / 0.05, 2.0)) * (1.0 - road);
	vec3 orm = mix(mix(slab_o, lawn_o, turf), tar_o, road);
	ALBEDO = mix(mix(slab, lawn, turf), tar, road) * (1.0 - 0.45 * seam);
	NORMAL_MAP = mix(mix(slab_n, lawn_n, turf), tar_n, road);
	NORMAL_MAP_DEPTH = mix(mix(1.3, 0.7, turf), 1.0, road);
	AO = orm.r;
	ROUGHNESS = clamp(mix(orm.g, 0.6, paint * road), 0.5, 1.0);
	SPECULAR = 0.35;
}
