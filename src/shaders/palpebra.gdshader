shader_type canvas_item;
// Transizione: lo schermo si apre e si chiude come un occhio.
uniform float aperto : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tinta : source_color = vec4(0.02, 0.015, 0.04, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float h = aperto * 2.3 * (1.0 - p.x * p.x * 0.42 * (1.2 - aperto * 0.6));
	float d = abs(p.y) - h;
	float a = smoothstep(-0.02, 0.0, d);
	float orlo = smoothstep(-0.14, -0.01, d) * (1.0 - a) * 0.6;
	COLOR = vec4(tinta.rgb, max(a, orlo) * step(aperto, 0.999));
}
