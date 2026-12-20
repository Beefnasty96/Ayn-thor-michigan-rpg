// Lakes, the bay, rivers and streams. Opaque for speed on mobile GPUs.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D wave_normals : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep_color : source_color = vec3(0.05, 0.20, 0.28);

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// 25 m and 12.5 m periods divide the 1 km tile, so no seams between tiles.
	vec3 n1 = texture(wave_normals, local_pos.xz / 25.0 + TIME * vec2(0.010, 0.018)).rgb;
	vec3 n2 = texture(wave_normals, local_pos.xz / 12.5 - TIME * vec2(0.016, 0.006)).rgb;
	NORMAL_MAP = normalize(mix(n1, n2, 0.5));
	NORMAL_MAP_DEPTH = 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep_color, pow(vec3(0.30, 0.45, 0.55), vec3(2.2)), fres * 0.35);
	ROUGHNESS = 0.06;
	SPECULAR = 0.45;
}
