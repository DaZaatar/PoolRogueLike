// Shared look for special balls. `d` is the object-space direction; the number sits on +-Z.
float h31(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vnoise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return vnoise(p) * .55 + vnoise(p * 2.1 + 3.1) * .3 + vnoise(p * 4.3 + 7.7) * .15; }

void ball_look(int kind, vec3 d, vec3 tex, float fres, float time, float burning,
		out vec3 alb, out float metal, out float rough, out vec3 emi, out float alpha) {
	alb = tex; metal = 0.; rough = .07; emi = vec3(0.); alpha = 1.;
	float body = 1. - smoothstep(.862, .885, abs(d.z)); // 0 on the number patch
	if (kind == 1) { // gold
		alb = mix(tex, mix(tex, vec3(1., .66, .16), .82), body); metal = .92 * body; rough = .2;
	} else if (kind == 2) { // iron
		float n = fbm(d * 7.);
		alb = mix(tex, mix(tex, vec3(.42, .44, .48), .7) * (.6 + .6 * n), body); metal = .85 * body; rough = .38 + .25 * n;
	} else if (kind == 3) { // frost
		float n = smoothstep(.45, .75, fbm(d * 5.));
		alb = mix(tex, mix(tex, vec3(.75, .93, 1.), .45 + .4 * n), body); rough = .15 + .4 * n; emi = vec3(.35, .75, 1.) * (fres * .8 + .06);
	} else if (kind == 4) { // rubber
		float g = smoothstep(.0, .25, abs(fract(d.y * 4.5) - .5) - .08);
		alb = tex * mix(1., .35 + .65 * g, body); rough = .75;
	} else if (kind == 5) { // lodestone
		float p = smoothstep(.02, .0, abs(fract(length(d.xz) * 4. - time * .5) - .5) - .06);
		alb = mix(tex, d.y > 0. ? vec3(.75, .08, .1) : vec3(.72, .75, .8), body * .75); metal = .6 * body; rough = .3; emi = vec3(.9, .25, .5) * p * .35 * body;
	} else if (kind == 6) { // ember
		float n = fbm(d * 4. + vec3(0., -time * .25, 0.)); float c = smoothstep(.10, .0, abs(n - .5));
		alb = mix(tex, tex * .3, body); rough = .6; emi = vec3(1., .33, .05) * c * body * (1.7 + .5 * sin(time * 5. + d.x * 6.));
	} else if (kind == 7) { // powder
		float n = fbm(d * 8.); float b = smoothstep(.05, .03, abs(abs(d.y) - .62));
		alb = mix(tex, mix(tex * .35, vec3(.08), .5) * (.7 + n * .5), body); rough = .55; emi = vec3(1., .15, .05) * b * body * (.6 + .6 * sin(time * 6.));
	} else if (kind == 8) { // twin
		float s = smoothstep(.07, .04, abs(d.x)) * body;
		alb = mix(tex, d.x > 0. ? tex : mix(tex.gbr, vec3(1.), .15), body); emi = vec3(.3, 1., .85) * s;
	} else if (kind == 9) { // ghost
		alb = mix(mix(tex, vec3(.7, 1., .95), .55), tex, .3); alpha = mix(.9, .30 + .15 * sin(time * 2.), body) + fres * .5; emi = vec3(.4, 1., .85) * (fres * 1.1 + .08);
	} else if (kind == 10) { // glass
		alb = mix(tex, tex * 1.15 + .05, body); alpha = mix(.95, .34, body) + fres * .6; rough = .0; emi = vec3(1.) * fres * .45;
	} else if (kind == 11) { // echo
		float r = acos(clamp(abs(d.z), 0., 1.)); float w = smoothstep(.3, .5, abs(fract(r * 3.2 - time * .6) - .5));
		alb = mix(tex, tex * .55 + vec3(.1, .02, .2), body); emi = vec3(.65, .35, 1.) * w * body * .8;
	} else if (kind == 12) { // blood
		float n = d.y + .5 * vnoise(vec3(d.xz * 5., 1.)) + .12 * sin(time * .8); float b = smoothstep(.18, .26, n) * body;
		alb = mix(tex, vec3(.42, .0, .015), b); rough = mix(.1, .03, b); emi = vec3(.35, 0., .01) * b * .35;
	}
	if (burning > 0.) {
		float n = fbm(d * 3.5 + vec3(0., -time * 1.6, 0.));
		emi += vec3(1., .38, .06) * (fres * 1.6 + smoothstep(.5, .75, n) * .8) * burning;
	}
	alpha = clamp(alpha, 0., 1.);
}
