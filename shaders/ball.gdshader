shader_type spatial;
render_mode shadows_disabled;
#include "res://shaders/ball_common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind = 0;
uniform float burning = 0.;
uniform float awake = 0.;
varying vec3 dir;
void vertex() { dir = normalize(VERTEX); }
void fragment() {
	vec3 a, e; float m, r, al;
	float f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	ball_look(kind, normalize(dir), texture(tex, UV).rgb, f, TIME, burning, a, m, r, e, al);
	ALBEDO = a; METALLIC = m; ROUGHNESS = r; SPECULAR = .6;
	EMISSION = e + vec3(1., .72, .25) * awake * (f * 1.8 + .06 + .05 * sin(TIME * 4.));
	//ALPHA = al;
}
