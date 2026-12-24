shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
#include "res://shaders/ball_common.gdshaderinc"
uniform int mode = 0; // 0 ice 1 tar 2 web 3 portal 4 well 5 halo 6 blob shadow
uniform vec3 tint : source_color = vec3(1.);
uniform float power = 1.;
uniform float seed = 0.;
void fragment() {
	vec2 p = UV * 2. - 1.; float r = length(p); float a = atan(p.y, p.x); float t = TIME;
	ROUGHNESS = .9; SPECULAR = .3; ALBEDO = tint; ALPHA = 0.;
	if (mode == 0) {
		float n = fbm(vec3(p * 2.6, seed)); float e = 1. - smoothstep(.86, .93, r + (n - .5) * .16);
		float c = smoothstep(.035, .0, abs(fbm(vec3(p * 3.1, seed + 4.)) - .5));
		ALBEDO = mix(vec3(.55, .82, .95), vec3(1.), c * .8 + n * .3); ALPHA = e * (.42 + .3 * c + .25 * smoothstep(.75, .9, r)); ROUGHNESS = .04; SPECULAR = .9;
	} else if (mode == 1) {
		float n = fbm(vec3(p * 2.2 + seed, t * .08)); float e = 1. - smoothstep(.85, .92, r + (n - .5) * .3);
		ALBEDO = vec3(.018, .012, .012) + .03 * n; ALPHA = e * .96; ROUGHNESS = .12 + .2 * n; SPECULAR = .8;
		NORMAL = normalize(NORMAL + vec3(dFdx(n), dFdy(n), 0.) * 3.);
	} else if (mode == 2) {
		float s = 10.; float aa = abs(fract(a / TAU * s + seed) - .5) / s * TAU * r; float spoke = 1. - smoothstep(.010, .028, aa);
		float sag = .16 * pow(abs(fract(a / TAU * s + seed) - .5) * 2., 2.); float rr = r * (1. + .16 - sag);
		float ring = 1. - smoothstep(.06, .16, abs(fract(rr * 6.) - .5));
		float w = max(spoke, ring * .8) * (1. - smoothstep(.93, 1., rr)) * step(.05, r);
		ALBEDO = vec3(.95, .93, .97); EMISSION = vec3(.3, .27, .34) * w; ALPHA = w * .85 + .10 * (1. - smoothstep(.8, 1., r));
	} else if (mode == 3) {
		float sw = fbm(vec3(cos(a + r * 5. - t * 2.2) * 1.8, sin(a + r * 5. - t * 2.2) * 1.8, r * 3. - t));
		float e = 1. - smoothstep(.88, 1., r); float rim = smoothstep(.62, .86, r) * e;
		ALBEDO = vec3(0.); EMISSION = tint * (rim * 1.5 + sw * sw * 1.3 * smoothstep(0., .7, r)); ALPHA = e;
	} else if (mode == 4) {
		float s = sin(a * 3. + log(max(r, .02)) * 7. + t * 2.6); float e = 1. - smoothstep(.55, 1., r);
		ALBEDO = vec3(0.); EMISSION = tint * smoothstep(.2, 1., s) * .22 * e; ALPHA = e * (.30 + .6 * (1. - smoothstep(0., .3, r)) + .15 * s);
	} else if (mode == 5) {
		float g = exp(-pow((r - .62) * 7., 2.)); float rays = .7 + .3 * sin(a * 12. + t * 2.);
		ALBEDO = vec3(0.); EMISSION = tint * g * rays * power * 1.6; ALPHA = g * .8 * power;
	} else {
		ALBEDO = vec3(0.); ALPHA = .62 * smoothstep(1., .25, r);
	}
}
