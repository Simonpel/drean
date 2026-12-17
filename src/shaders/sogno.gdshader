shader_type canvas_item;
// Respiro e ondeggiamento dei nemici; lampo bianco; dissolvenza.
uniform float onda = 1.0;
uniform float lampo = 0.0;
uniform float via = 0.0;   // 0 presente, 1 svanito
uniform float freddo = 0.0; // 1 = grigio (staccato)
uniform vec2 dim = vec2(96.0, 96.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float y = floor(uv.y * dim.y);
	uv.x += floor(sin(y * 0.14 + TIME * 2.2) * onda * (1.0 - UV.y * 0.6) + 0.5) / dim.x;
	vec4 c = texture(TEXTURE, uv);
	c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.3, 0.6, 0.1)) * 0.6), freddo);
	c.rgb = mix(c.rgb, vec3(1.0), lampo);
	c.a *= step(via, hash(floor(uv * dim / 2.0)) + 0.001);
	COLOR = c;
}
