shader_type canvas_item;
// Enquanto a armadura do Guardião sobe dos pés à cabeça, a roupa de baixo some junto
uniform float u_y = 99999.0;     // altura do corte no mundo
varying vec2 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() { COLOR.a *= smoothstep(u_y + 1.0, u_y - 1.0, mundo.y); }
