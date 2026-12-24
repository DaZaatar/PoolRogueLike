shader_type canvas_item;
#include "res://shaders/ball_common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
uniform float turn = 0.;
uniform float dim = 1.;
void fragment() {
	vec2 p = (UV * 2. - 1.) * 1.06; p.y = -p.y;
	float r2 = dot(p, p);
	vec3 n = vec3(p, sqrt(max(0., 1. - r2)));
	float w = turn + .12 * sin(TIME * .9 + float(kind)); float tl = -.10;
	vec3 d = vec3(n.x, n.y * cos(tl) - n.z * sin(tl), n.y * sin(tl) + n.z * cos(tl));
	d = vec3(d.x * cos(w) - d.z * sin(w), d.y, d.x * sin(w) + d.z * cos(w));
	vec3 t = textureLod(tex, vec2(atan(d.x, d.z) / TAU, acos(clamp(d.y, -1., 1.)) / PI), 1.5).rgb;
	vec3 a, e; float m, r, al; float f = pow(1. - n.z, 3.);
	ball_look(kind, d, t, f, TIME, 0., a, m, r, e, al);
	vec3 l = normalize(vec3(-.45, .7, .6)); float df = clamp(dot(n, l), 0., 1.);
	vec3 h = normalize(l + vec3(0., 0., 1.));
	vec3 c = a * (.16 + .95 * df) * mix(1., .75, m) + e;
	float sp = pow(clamp(dot(n, h), 0., 1.), mix(180., 18., clamp(r * 1.6, 0., 1.))) * mix(.95, .25, r);
	c += mix(vec3(1.), a, m) * sp + mix(vec3(.12), a * .7, m) * smoothstep(.55, .95, n.y) * (1. - r);
	c += vec3(.5, .13, .06) * f * .9;
	float edge = 1. - smoothstep(1. - fwidth(r2) * 1.5, 1., r2);
	COLOR = vec4(c * dim, edge * mix(1., al, .55) * COLOR.a);
}
