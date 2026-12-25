shader_type canvas_item;
// A ball printed in flat inks, but rolling properly underneath.
uniform sampler2D digits : filter_linear_mipmap;
uniform int num = 0;
uniform int kind = 0;
uniform mat3 rot = mat3(1.0);      // world -> ball
uniform float awake = 0.0;
uniform float burning = 0.0;
uniform vec3 paper : source_color = vec3(0.918, 0.851, 0.722);
uniform vec3 ink : source_color = vec3(0.11, 0.098, 0.086);
uniform vec3 red : source_color = vec3(0.769, 0.204, 0.122);
uniform vec3 green : source_color = vec3(0.18, 0.42, 0.322);
const float PAD = 1.3;

float edge(float d, float w) { return smoothstep(-w, w, d); }

vec3 finish(vec3 l, vec3 base, out float a) {
	// Each special finish cuts its own pattern into the coloured part of the ball.
	a = 1.0;
	float t = atan(l.z, l.x), h = abs(l.y), rr = length(l.xz);
	if (kind == 1) return fract(t / 6.28318 * 12.0) < 0.5 ? paper : base;                         // gold: sun rays
	if (kind == 2) return fract(t / 6.28318 * 8.0) < 0.28 && rr > 0.72 && rr < 0.9 ? paper : ink;  // iron: rivets
	if (kind == 3) return abs(fract(t / 6.28318 * 6.0) - 0.5) < 0.12 ? base : paper;               // frost: six arms
	if (kind == 4) return fract(rr * 6.5) < 0.5 ? ink : base;                                       // rubber: rings
	if (kind == 5) return l.x > 0.0 ? base : paper;                                                 // lodestone: poles
	if (kind == 6) return rr > 0.74 + 0.13 * abs(fract(t / 6.28318 * 9.0) * 2.0 - 1.0) ? ink : base; // ember: flames
	if (kind == 7) return fract((l.x + l.z) * 3.2) < 0.5 ? ink : base;                              // powder: hazard bands
	if (kind == 8) return l.z > 0.0 ? base : ink;                                                   // twin: halves
	if (kind == 9) { a = fract((l.x - l.z) * 5.0) < 0.45 ? 1.0 : 0.0; return paper; }               // ghost: hatching
	if (kind == 10) { a = abs(fract(t / 6.28318 * 5.0 + rr * 0.5) - 0.5) < 0.09 ? 1.0 : 0.22; return paper; } // glass: cracks
	if (kind == 11) return fract(rr * 4.5 + 0.2) < 0.45 ? paper : base;                             // echo: ripples
	if (kind == 12) return rr < 0.70 + 0.2 * abs(sin(t * 4.0)) ? ink : base;                        // blood: drips
	return base;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * PAD;
	float r = length(p), w = fwidth(r);
	vec2 q = p / 0.9;
	vec3 n = vec3(q.x, sqrt(max(0.0, 1.0 - dot(q, q))), q.y);
	vec3 l = rot * n;
	vec3 c = paper;
	float a = 1.0;
	bool stripe = num > 8;
	bool coloured = num != 0 && (!stripe || abs(l.z) < 0.5);
	if (coloured) c = num == 8 ? ink : finish(l, red, a);
	float s = length(l.xz);
	if (num == 0) {
		if (kind == 13) c = mix(green, paper, edge(abs(s - 0.42) - 0.16, 0.05));        // the Twins' second cue ball: a green ring
		else if (kind == 14) c = fract((l.x - l.z) * 3.0) < 0.5 ? ink : paper;           // somebody else's cue ball
		else c = mix(red, paper, edge(s - 0.2, 0.05));
	} else {
		float m = 1.0 - edge(s - 0.6, 0.035);
		vec2 uv = vec2(l.y > 0.0 ? l.x : -l.x, l.z) / 1.12 + 0.5;
		float g = 0.0;
		if (uv.x > 0.02 && uv.y > 0.02 && uv.x < 0.98 && uv.y < 0.98)
			g = textureLod(digits, (vec2(float(num % 4), float(num / 4)) + uv) * 0.25, max(0.0, log2(fwidth(p.x) * 57.0))).a;
		c = mix(c, mix(paper, ink, g), m);
		a = mix(a, 1.0, m);
	}
	// outline, then a paper halo that marks a special finish, then the 8's red ring
	c = mix(c, burning > 0.5 ? red : ink, edge(r - 0.87, w));
	a = mix(a, 1.0, edge(r - 0.87, w));
	float rim = 1.02;
	if (kind > 0) { c = mix(c, paper, edge(r - 1.0, w)); rim = 1.12; }
	if (awake > 0.0) { c = mix(c, mod(TIME * 2.0, 1.0) < 0.5 ? red : paper, edge(r - 1.0, w)); rim = 1.2; }
	a *= 1.0 - edge(r - rim, w);
	COLOR = vec4(c, a * COLOR.a);
}
