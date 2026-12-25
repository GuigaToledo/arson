shader_type canvas_item;
render_mode blend_add, unshaded;
// Bolsas altas: o que é da cor de brilho do conjunto (runas, costuras, gemas, fogo) pulsa, e um reflexo passa de vez em quando.
uniform vec4 cor : source_color = vec4(1.0);
uniform float forca = 1.0;
varying vec2 lugar;

void vertex() { lugar = VERTEX; }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float mx = max(t.r, max(t.g, t.b));
	float sat = mx - min(t.r, min(t.g, t.b));
	float igual = smoothstep(0.86, 0.98, dot(normalize(t.rgb + 0.001), normalize(cor.rgb + 0.001)));
	float e = smoothstep(0.30, 0.75, mx) * igual * smoothstep(0.10, 0.32, sat);
	float pulso = 0.55 + 0.45 * sin(TIME * 2.6);
	float faixa = fract(TIME * 0.22) * 3.2 - 1.1;
	float reflexo = smoothstep(0.16, 0.0, abs((lugar.x + lugar.y * 0.6) / 46.0 + 0.9 - faixa)) * mx * 0.55;
	COLOR = vec4((t.rgb * e * pulso * 1.1 + cor.rgb * reflexo) * forca, t.a);
}
