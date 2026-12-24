shader_type canvas_item;
uniform float open = 1.;
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - .5) * vec2(aspect, 1.); float r = length(p); float R = open * 1.05;
	float a = smoothstep(R - .004, R + .004, r);
	vec3 c = mix(vec3(.93, .62, .22), vec3(.045, .025, .032), smoothstep(R + .006, R + .014, r));
	COLOR = vec4(c, open > .995 ? 0. : a);
}
