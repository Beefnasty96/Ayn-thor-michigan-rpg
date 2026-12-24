// The outside of McFatface, All-Mart, Weijer, Speedball, Clown Bitch and the mechanics (McFatExterior and what extends it): the
// furniture's textures in the sun, and signs that glow. COLOR.rgb = tint (sRGB), COLOR.a = texture (skins.gdshaderinc).
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/skins.gdshaderinc"

uniform sampler2DArray skin_color : filter_linear_mipmap_anisotropic, repeat_enable;

varying flat int v_layer;
varying flat vec3 v_skin;
varying flat float v_glow;

void vertex() {
	v_layer = layer_of(COLOR);
	v_skin = SKIN[v_layer];
	// The logo, the name, the menus and the letter boards have lamps inside.
	v_glow = (v_layer >= 102 && v_layer <= 112) || v_layer == 189 || (v_layer >= 256 && v_layer <= 265) || (v_layer >= VV_NAME_A && v_layer <= FS_OUT) ? 0.42 : ((v_layer >= 127 && v_layer <= 131) || (v_layer >= 190 && v_layer <= 194) || (v_layer >= 216 && v_layer <= 220) ? 0.12 : 0.0);
}

void fragment() {
	vec2 k = vec2(1.0, -1.0) / v_skin.xy;
	vec4 tex = textureGrad(skin_color, vec3(UV * k, float(v_layer)), dFdx(UV) * k, dFdy(UV) * k);
	vec3 c = v_glow > 0.0 || v_layer >= 113 ? tex.rgb : clamp(COLOR.rgb * tex.rgb * 2.0, 0.0, 1.0);
	c = pow(c, vec3(2.2));
	ALBEDO = c;
	EMISSION = c * v_glow;
	ROUGHNESS = clamp(v_skin.z + 0.15, 0.3, 1.0);
	SPECULAR = 0.3;
}
