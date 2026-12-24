shader_type canvas_item;
// Runs over the whole screen: slightly ragged edges, missed specks of ink, paper grain.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 sheet = vec2(1920.0, 1080.0);
uniform vec3 paper : source_color = vec3(0.918, 0.851, 0.722);

void fragment() {
	vec3 n = texture(noise, SCREEN_UV * sheet / 512.0).rgb;
	vec3 c = texture(screen, SCREEN_UV + (n.rg - 0.5) * 1.5 / sheet).rgb;
	float dark = clamp(distance(c, paper) * 2.0, 0.0, 1.0);
	c = mix(c, paper, smoothstep(0.90, 0.95, n.b) * 0.4 * dark);
	COLOR = vec4(c * (1.0 - 0.05 * n.b * (1.0 - dark)), 1.0);
}
