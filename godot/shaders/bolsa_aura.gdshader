shader_type canvas_item;
render_mode blend_add, unshaded;
// Aura das bolsas do nível 400 em diante: névoa luminosa que sobe em volta delas.
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 miolo : source_color = vec4(1.0);

float hash_n(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_n(i), hash_n(i + vec2(1.0, 0.0)), f.x), mix(hash_n(i + vec2(0.0, 1.0)), hash_n(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(1.0, 0.86));
	float n = ruido(vec2(p.x * 3.4 + 7.0, p.y * 2.6 + TIME * 1.1)) * 0.6 + ruido(vec2(p.x * 7.0 - 3.0, p.y * 5.0 + TIME * 1.9)) * 0.4;
	float borda = smoothstep(0.80, 0.15, r + (n - 0.5) * 0.36);
	float fio = smoothstep(0.42, 0.62, n) * borda;
	float a = borda * 0.20 + fio * 0.34;
	COLOR = vec4(mix(cor.rgb, miolo.rgb, smoothstep(0.55, 0.0, r) * 0.6) * a * (0.85 + 0.15 * sin(TIME * 1.7)), 1.0);
}
