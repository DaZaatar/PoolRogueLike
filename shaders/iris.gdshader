shader_type canvas_item;
uniform float open = 1.;
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - .5) * vec2(aspect, 1.); float r = length(p); float R = open * 1.05;
	float a = smoothstep(R - .002, R + .002, r);
	vec3 c = mix(vec3(.769, .204, .122), vec3(.11, .098, .086), smoothstep(R + .018, R + .022, r));
	COLOR = vec4(c, open > .995 ? 0. : a);
}
