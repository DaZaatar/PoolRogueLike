shader_type spatial;
render_mode shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(.3, .13, .06);
uniform vec2 split = vec2(1000.);
uniform float gloss = .25;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	bool side = abs(wp.x) - split.x > abs(wp.z) - split.y;
	vec2 uv = side ? wp.zx : wp.xz; uv.y += wp.y;
	float n = texture(tex, uv * vec2(.07, .22) + (side ? .37 : 0.)).r;
	ALBEDO = color * (.35 + 1.1 * n * n * 1.6);
	ROUGHNESS = gloss + (1. - n) * .25; SPECULAR = .5;
}
