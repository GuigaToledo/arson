shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
uniform sampler2D tex_runas : filter_linear_mipmap, repeat_disable;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float tm=T; vec2 M=vec2(0.);
  float f=janela(tm,.3,3.4,.4);
  if(!camada_frente){
    brilho(s,OURO,exp(-dot(plano(p,M),plano(p,M))*14.)*.4*f);
    runas(s,tex_runas,p,M,.27*ease(seg(tm,.3,1.)),tm*.4,1.,f*(1.-seg(tm,2.6,3.4)),OURO);
    anel(s,p,M,.05+.8*ease(seg(tm,1.65,2.6)),.03,(1.-seg(tm,1.65,2.6))*step(1.65,tm),OURO);
  } else {
    raios(s,p,0.,f*(.25+.9*janela(tm,1.4,3.2,.5)),tm);
    cintilas(s,p,M,.7,.55,14,f*seg(tm,1.5,2.),17.,tm);
    brilho(s,LUZ,exp(-length(p-M-vec2(0.,.19))*7.)*max(0.,1.-abs(tm-1.85)*3.2));
  }
	COLOR = s * borda_quadro(UV);
}
