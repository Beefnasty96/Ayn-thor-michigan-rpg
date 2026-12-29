// The small lights along runways and taxiways (AirfieldExterior). COLOR.rgb = color (sRGB); COLOR.a = 1 for a lamp: it shines by
// itself, its NORMAL is the way from its middle to the corner, and it grows with the distance so that it never gets smaller than a
// point on the screen. UV.x = size of that way in meters. Below 1: the post it stands on.
shader_type spatial;
render_mode cull_back;

void vertex() {
	if (COLOR.a > 0.9) {
		vec3 mid = VERTEX - NORMAL * UV.x;
		float d = length((MODELVIEW_MATRIX * vec4(mid, 1.0)).xyz);
		VERTEX = mid + NORMAL * UV.x * clamp(d / 90.0, 1.0, 5.0);
	}
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float lamp = step(0.9, COLOR.a);
	ALBEDO = c * (1.0 - 0.7 * lamp);
	EMISSION = c * lamp * 0.9;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
