// Power lines: ribbons that turn to the eye. Where a wire is thinner than a pixel it is drawn one pixel wide and lets
// more shine through instead, so that it neither flickers nor breaks up. NORMAL = along the wire, UV = (side: -1 or 1, radius).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform, shadows_disabled;

varying flat float solid;

void vertex() {
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 along = mat3(MODELVIEW_MATRIX) * NORMAL;
	float pixel = 2.0 * length(at) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float wide = max(2.0 * UV.y, 1.25 * pixel);
	solid = clamp(2.0 * UV.y / wide, 0.0, 1.0);
	vec3 side = cross(along, at);
	VERTEX = at + side / max(length(side), 0.0001) * UV.x * wide * 0.5;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.012, 0.012, 0.014);
	ALPHA = max(solid, 0.10) * 0.95;
}
