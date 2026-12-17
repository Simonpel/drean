shader_type canvas_item;
// Luce ambientale, buio con torcia, occhi chiusi, vignetta, righe di scansione.
uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float buio = 0.0;
uniform float chiusi = 0.0;
uniform float crt = 1.0;
uniform float glitch = 0.0;
uniform float luce = 0.5;
uniform vec2 luci[10];
uniform float raggi[10];
uniform int n_luci = 0;
uniform vec2 res = vec2(480.0, 270.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = UV * res;
	if (glitch > 0.0) {
		float r = hash(vec2(floor(UV.y * 30.0), floor(TIME * 18.0)));
		uv.x += (r - 0.5) * glitch * 0.12 * step(0.6, r);
	}
	if (chiusi > 0.0) uv.x += sin(UV.y * 34.0 + TIME * 3.0) * 0.0022 * chiusi;
	vec3 c = texture(schermo, uv).rgb;
	if (glitch > 0.0) c.r = texture(schermo, uv + vec2(0.006 * glitch, 0.0)).r;
	c *= tinta.rgb;
	float l = 0.0;
	for (int i = 0; i < n_luci; i++) l = max(l, 1.0 - smoothstep(raggi[i] * 0.35, raggi[i], distance(px, luci[i])));
	// Luminosità (opzione): 0,5 lascia tutto com'è; più in alto schiarisce le ombre e alleggerisce il buio delle mappe scure
	float lk = luce * 2.0 - 1.0;
	c *= max(0.0, 1.0 - buio * (1.0 - l) * (1.0 - 0.45 * lk));
	c = pow(max(c, vec3(0.0)), vec3(1.0 - 0.3 * lk));
	if (chiusi > 0.0) {
		float g = dot(c, vec3(0.3, 0.55, 0.15));
		vec3 k = vec3(g * 0.36, g * 0.3, g * 0.7 + 0.03);
		k = mix(k, c * 1.45 + vec3(0.06, 0.05, 0.12), smoothstep(0.28, 0.34, c.b - c.g) * step(c.r, 0.8));
		float ph = hash(floor(px / 2.0) + floor(TIME * 7.0)) ;
		k += vec3(0.25, 0.2, 0.5) * step(0.994, ph);
		vec2 q = UV * 2.0 - 1.0;
		k *= 1.0 - smoothstep(0.35, 1.25, length(q * vec2(0.75, 1.0)));
		c = mix(c, k, chiusi);
	}
	vec2 v = UV * 2.0 - 1.0;
	c *= 1.0 - dot(v, v) * 0.14;
	if (crt > 0.5) c *= 0.965 + 0.035 * step(0.5, fract(px.y * 0.5));
	COLOR = vec4(c, 1.0);
}
