shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
uniform sampler2D tex_runas : filter_linear_mipmap, repeat_disable;
uniform float resta = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float tm=t; float f=smoothstep(0.,.4,tm);
  vec3 cr=mix(OURO,TURQ,smoothstep(.16,.28,resta));
  float pisca=resta<.15?.7+.3*sin(tm*18.):1.;
  float c=fract(tm/1.25);
  if(!camada_frente){
    runas(s,tex_runas,p,vec2(0.),.2*ease(tm/.55),tm*.35,max(resta,.0001),f*pisca,cr);
    anel(s,p,vec2(0.,c*.24),.115*(1.-c*.35),.006,sin(c*3.1416)*.6,TURQ);
  } else {
    if(p.y<c*.24) anel(s,p,vec2(0.,c*.24),.115*(1.-c*.35),.005,sin(c*3.1416)*.6,TURQ);
    cintilas(s,p,vec2(0.),.2,.3,7,f*.8,5.,tm);
  }
	COLOR = s * borda_quadro(UV);
}
