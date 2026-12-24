// Névoa e poeira da cova: vários retângulos num desenho só. COLOR = (idade, semente/32, poeira, força).
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/necro_comum.gdshaderinc"
varying flat vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float s = par.g * 32.0, n = fbm(q * 1.7 + s + vec2(0.0, -TIME * 0.35)), n2 = fbm(q * 3.6 + s * 2.0 + n * 1.4);
	float a = smoothstep(0.0, 0.75, 1.0 - length(q * (1.0 + 0.25 * (n - 0.5))) + (n2 - 0.5) * 0.95 - par.r * 0.55) * smoothstep(0.0, 0.25, 1.0 - length(q));
	float lz = fbm(q * 1.7 + s + vec2(0.10, 0.14 - TIME * 0.35)) - n;
	vec3 k = mix(vec3(0.040, 0.020, 0.075), vec3(0.30, 0.165, 0.50), smoothstep(0.32, 0.72, n2)) * (1.0 + lz * 4.0);
	k = mix(k, vec3(0.30, 0.235, 0.20) * (0.7 + n2 * 0.7), par.b);
	COLOR = vec4(max(k, vec3(0.0)), a * par.a);
}
