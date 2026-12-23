shader_type canvas_item;
render_mode unshaded;
// imagem do corpo que fica para trás na corrida
uniform vec3 cor_ = vec3(0.3, 0.75, 1.0);
uniform float u_f = 1.0;
void fragment() {
	float l = dot(COLOR.rgb, vec3(0.4));
	COLOR = vec4(cor_ * (0.22 + 1.3 * l) + COLOR.rgb * 0.35, COLOR.a * u_f);
}
