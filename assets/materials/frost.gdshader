shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D diffuse_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D packed_map : filter_linear_mipmap;
uniform sampler2D detail_map : hint_normal, filter_linear_mipmap;
uniform sampler2D snow_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float deposition : hint_range(0.0,1.0) = 0.9;
uniform float metal_factor = 0.0;
uniform float snow_line = 0.15;
varying vec3 world_pos;
varying float upward;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec3 base = texture(diffuse_map, UV).rgb;
	vec3 arm = texture(packed_map, UV).rgb;
	vec3 snow = texture(snow_map, world_pos.xz * 0.68).rgb;
	float ridge = 0.07 * sin(7.5 * world_pos.z + 4.0 * world_pos.x);
	float cover = smoothstep(0.52, 0.98, upward + ridge + (snow.r-0.7)*0.46);
	cover *= deposition * smoothstep(snow_line, snow_line+0.12, world_pos.y);
	ALBEDO = mix(base, snow * vec3(0.86, 0.92, 1.0), cover);
	ROUGHNESS = mix(arm.g, 0.92, cover);
	METALLIC = arm.b * metal_factor * (1.0-cover);
	AO = mix(arm.r, 1.0, cover);
	NORMAL_MAP = texture(detail_map, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.84, 0.2, cover);
}
