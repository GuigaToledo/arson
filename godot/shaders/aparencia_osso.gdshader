shader_type canvas_item;
// O morto-vivo: ossos por cima de um corpo ressecado e escuro. A máscara (R) marca esse fundo; sem roupa por cima ele some e
// só ficam os ossos. "tinta" é a cor do osso.
uniform sampler2D mascara : filter_linear_mipmap;
uniform vec3 tinta = vec3(1.0);
uniform float elmo = 0.0;       // 1 = de elmo ou capuz: o fundo da cabeça (G) também fica
uniform float fundo = 0.0;      // 1 = vestido: o corpo escuro tapa os vãos da roupa

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 mm = texture(mascara, UV).rg;
	float m = mm.r;
	float fd = fundo * mix(1.0, elmo, clamp(mm.g / max(m, 0.02), 0.0, 1.0));
	float osso = 1.0 - m;
	vec3 c = max((t.rgb - vec3(0.05, 0.036, 0.034) * m) / max(osso, 0.12), vec3(0.0)) * tinta;
	COLOR = vec4(mix(c, mix(t.rgb, t.rgb * tinta, osso), fd), t.a * mix(osso * smoothstep(0.12, 0.45, osso), 1.0, fd));
}
