shader_type canvas_item;
// La discesa nel sogno: veli di luce che scorrono verso il fondo, fosfeni, un'iride che respira.
uniform vec4 ca : source_color = vec4(0.03, 0.02, 0.08, 1.0);
uniform vec4 cb : source_color = vec4(0.4, 0.3, 0.8, 1.0);
uniform vec4 cc : source_color = vec4(1.0, 0.8, 0.6, 1.0);
uniform float p = 0.0;       // avanzamento 0..1
uniform float verso = 1.0;   // 1 scende, -1 risale
uniform float alfa = 0.0;
uniform float apri = 0.0;    // apertura finale a forma d'occhio
float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 q) { return noise(q) * 0.55 + noise(q * 2.1 + 3.0) * 0.3 + noise(q * 4.3 + 7.0) * 0.15; }
void fragment() {
	vec2 px = floor(UV * vec2(240.0, 135.0));
	vec2 u = (px - vec2(120.0, 67.0)) / 67.0;
	float t = TIME * verso;
	// il centro ondeggia piano
	u += vec2(sin(TIME * 0.31) * 0.12, cos(TIME * 0.23) * 0.09);
	float r = length(u), a = atan(u.y, u.x);
	float giro = a + r * 0.8 * sin(TIME * 0.17) + TIME * 0.05;
	// tunnel: coordinate in profondità
	float z = 0.55 / (r + 0.12) + t * 0.35 + p * 2.0;
	float n = fbm(vec2(giro * 1.6, z * 1.3));
	float n2 = fbm(vec2(giro * 3.1 + 4.0, z * 2.4 - t * 0.2));
	// cortine (aurore) che cadono
	float vx = u.x * 2.2 + fbm(vec2(u.x * 1.4, TIME * 0.12)) * 2.4;
	float cort = pow(max(0.0, sin(vx * 2.6 + TIME * 0.25) * 0.5 + 0.5), 3.0) * smoothstep(1.2, -0.4, u.y * verso + fbm(vec2(u.x * 2.0 + 9.0, TIME * 0.2)) * 0.8);
	float anelli = pow(sin(z * 5.0 + n * 5.0) * 0.5 + 0.5, 4.0);
	float v = n * 0.55 + n2 * 0.25 + anelli * 0.22;
	float lum = smoothstep(0.35, 1.0, v) * smoothstep(0.02, 0.5, r) + cort * 0.35;
	// iride al centro, che respira
	float ir = 0.16 + 0.05 * sin(TIME * 1.1) + p * 0.1;
	float iride = smoothstep(ir + 0.12, ir, r) * smoothstep(ir * 0.45, ir * 0.6, r);
	float raggi = 0.6 + 0.4 * sin(a * 22.0 + n * 6.0);
	float pupilla = smoothstep(ir * 0.55, ir * 0.35, r);
	float d = fract(dot(px, vec2(0.5, 0.25)));
	lum = floor(lum * 6.0 + d * 0.9) / 6.0;
	vec3 c = mix(ca.rgb, cb.rgb, clamp(lum, 0.0, 1.0));
	c = mix(c, cc.rgb, clamp(pow(lum, 3.0) * 0.7 + cort * 0.25, 0.0, 1.0));
	c = mix(c, mix(cb.rgb, cc.rgb, raggi * 0.6) * 1.15, iride * 0.8 * smoothstep(0.1, 0.5, p));
	c = mix(c, vec3(0.01, 0.005, 0.02), pupilla * smoothstep(0.1, 0.5, p));
	// polvere di stelle
	float st = step(0.994, hash(px + floor(TIME * 3.0) * 0.0)) * (0.5 + 0.5 * sin(TIME * 4.0 + hash(px) * 40.0));
	c += cc.rgb * st * 0.7;
	c *= 1.0 - 0.55 * smoothstep(0.7, 1.9, r);
	// apertura a palpebra
	vec2 q = UV * 2.0 - 1.0;
	float h = apri * 2.4 * (1.0 - q.x * q.x * 0.5 * (1.1 - apri * 0.5)) - abs(q.y);
	float bordo = smoothstep(0.0, 0.22, h);
	c = mix(c, cc.rgb * 1.3, (smoothstep(-0.12, 0.0, h) - smoothstep(0.0, 0.22, h)) * step(0.001, apri) * 0.8);
	COLOR = vec4(c, alfa * (1.0 - bordo * step(0.001, apri)));
}
