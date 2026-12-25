shader_type canvas_item;
// Corpo e penas da coruja. O lume que acompanha o jogador fica colado nela e estourava o branco: aqui as luzes pesam menos e
// param antes de apagar o desenho das penas.
void light() {
	float n = dot(LIGHT_COLOR.rgb, vec3(0.33)) * LIGHT_ENERGY;
	LIGHT = vec4(COLOR.rgb * LIGHT_COLOR.rgb * LIGHT_ENERGY * 0.85 / (1.0 + 0.7 * n), LIGHT_COLOR.a);
}
