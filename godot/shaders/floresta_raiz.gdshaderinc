// Mistura Terra + Natureza (prompts/previa-terra-mistura-isometrico.html).
// A raiz-broca (8 quadros girando) desenhada ao longo de uma curva de `pa` a `pb` puxada para `pc`.
// cab = distância já andada pela cabeça; esc_ = tamanho; [de_, ate_] = trecho da curva a desenhar.
const vec3 VERDE = vec3(0.32, 1.0, 0.26);
void raiz_arco(inout vec4 sai, sampler2D tx, vec2 p, vec2 pa, vec2 pc, vec2 pb, float cab, float esc_, float de_, float ate_, float volta_, float alfa_, float some_) {
	vec2 lo = min(min(pa, pb), pc) - esc_ * 0.6, hi = max(max(pa, pb), pc) + esc_ * 0.6;
	if (alfa_ <= 0.0 || p.x < lo.x || p.x > hi.x || p.y < lo.y || p.y > hi.y) return;
	float melhor = 1e3, sm = 0.0, dm = 0.0, anda = 0.0, um = 0.0;
	vec2 ant = pa;
	for (int i = 1; i <= 26; i++) {
		float k = float(i) / 26.0;
		vec2 q = mix(mix(pa, pc, k), mix(pc, pb, k), k), e = q - ant;
		float L = max(length(e), 1e-5);
		e /= L;
		float x = dot(p - ant, e), xx = clamp(x, 0.0, L), dd = length(p - ant - e * xx);
		if (dd < melhor && !(i == 1 && x < 0.0) && !(i == 26 && x > L)) {
			melhor = dd; sm = anda + xx; dm = dot(p - ant, vec2(-e.y, e.x)); um = (float(i) - 1.0 + xx / L) / 26.0;
		}
		anda += L; ant = q;
	}
	if (melhor > esc_ * 0.55 || um < de_ || um > ate_) return;
	float x = (sm - cab) / esc_ + 1.0;
	if (x > 0.99 || x < -6.98) return;
	float y = dm / esc_ / mix(0.25, 1.0, smoothstep(-7.0, -4.6, x)) * (pb.x < pa.x ? -1.0 : 1.0);
	if (abs(y) > 0.495) return;
	vec4 f = textureLod(tx, vec2((x + 7.0) / 8.0, (mod(floor(volta_), 8.0) + 0.5 - y) / 8.0), 0.0);
	f.rgb *= mix(vec3(0.80, 0.68, 0.56), vec3(1.12), smoothstep(-0.15, 0.1, x));
	f.rgb += vec3(0.10, 0.22, 0.06) * exp(-abs(x - 0.1) * 3.0);
	float bc = min(sm, anda - sm) + (noise(p * 70.0) - 0.5) * 0.035 * some_;      // some dentro da terra, sem corte reto
	f.a *= mix(1.0, smoothstep(0.004, 0.022, bc), some_);
	f.rgb *= mix(1.0, smoothstep(-0.02, 0.13, bc), some_);
	over(sai, vec3(0.0), 0.45 * alfa_ * (1.0 - f.a) * smoothstep(0.5, 0.25, abs(y)) * smoothstep(0.99, 0.5, x));
	over(sai, f.rgb, f.a * alfa_);
}
