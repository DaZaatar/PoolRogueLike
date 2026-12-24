shader_type canvas_item;
// Smoky room behind menus: dark vignette with drifting haze.
uniform vec3 tint : source_color = vec3(.5, .1, .08);
uniform float strength = .86;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * vec2(1.78, 1.);
	float s = n(p * 2.2 + TIME * vec2(.05, -.03)) * .55 + n(p * 4.7 - TIME * vec2(.04, .05)) * .3 + n(p * 9. + TIME * .06) * .15;
	float v = smoothstep(.2, 1.05, length(UV - vec2(.5, .42)) * 1.35);
	vec3 c = mix(vec3(.045, .025, .032), tint * .32, s * (1. - v * .75));
	c += (h(UV * 913. + fract(TIME)) - .5) * .012;
	COLOR = vec4(c, mix(strength, 1., v * .8));
}
