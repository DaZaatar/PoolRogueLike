shader_type spatial;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(.05, .3, .2);
uniform float grain = 1.;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	float n = texture(tex, wp.xz * .11).r * .6 + texture(tex, wp.zx * .43).r * .4;
	ALBEDO = color * mix(1., n * 1.35, grain);
	ROUGHNESS = .95; SPECULAR = .12;
	float f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.);
	EMISSION = color * f * .12;
}
