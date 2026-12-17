shader_type canvas_item;
// Ondeggia la parte alta degli oggetti (alberi, fiori, bandiere, stoffe).
uniform float forza = 1.0;
uniform float fase = 0.0;
void fragment() {
	vec2 px = vec2(textureSize(TEXTURE, 0));
	float k = 1.0 - UV.y;
	float off = floor(sin(TIME * 1.7 + fase + UV.y * 2.0) * forza * k * k + 0.5) / px.x;
	COLOR = texture(TEXTURE, UV + vec2(off, 0.0));
	if (UV.x + off < 0.0 || UV.x + off > 1.0) COLOR.a = 0.0;
}
