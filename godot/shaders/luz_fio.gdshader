shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
uniform vec2 fim_ = vec2(0.5, 0.2);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float k=clamp(t/.55,0.,1.);
  for(int i=0;i<14;i++){ float v=k-float(i)*.028; if(v<0.||t>.75) continue;
    vec2 q=mix(vec2(.06,.14),fim_+vec2(0.,.13),v)+vec2(0.,sin(v*3.1416)*.16);
    brilho(s,i<3?LUZ:TURQ,estrela(p-q,.05*(1.-float(i)/15.))); }
	COLOR = s * borda_quadro(UV);
}
