shader_type canvas_item;
// Pelo quase branco (tigre): a luz perto dele clareia menos, senão as asas de luz apagam o desenho inteiro.
uniform float base = 0.80;
uniform float luz = 0.22;

void fragment() {
	vec4 c = COLOR;
	c.rgb = pow(c.rgb, vec3(1.18)) * base;
	COLOR = c;
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * min(LIGHT_ENERGY, 1.5) * luz, LIGHT_COLOR.a);
}
