shader_type canvas_item;
// Sfondo di battaglia: i fosfeni che si vedono a occhi chiusi.
uniform vec4 ca : source_color = vec4(0.04, 0.03, 0.08, 1.0);
uniform vec4 cb : source_color = vec4(0.2, 0.15, 0.4, 1.0);
uniform float forza = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 px = floor(UV * vec2(240.0, 135.0));
	vec2 p = (px / 135.0 - vec2(0.89, 0.4));
	float r = length(p), a = atan(p.y, p.x);
	float n = noise(vec2(a * 2.5 + TIME * 0.13, r * 5.0 - TIME * 0.4)) * 0.6 + noise(p * 7.0 + TIME * 0.2) * 0.4;
	float rings = sin(r * 26.0 - TIME * 1.4 + n * 6.0) * 0.5 + 0.5;
	float v = smoothstep(0.35, 0.95, n * 0.75 + rings * 0.35) * forza * (1.0 - smoothstep(0.2, 1.15, r));
	float d = fract(dot(px, vec2(0.5, 0.25)));
	v = floor(v * 5.0 + d * 0.9) / 5.0;
	COLOR = vec4(mix(ca.rgb, cb.rgb, clamp(v, 0.0, 1.0)), 1.0);
}
