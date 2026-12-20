shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  float corre=ease(seg(.4,1.0)), sobe=ease(seg(1.25,2.3)), aperta=ease(seg(2.7,3.2));
  float estoura=step(3.55,T), tk=T-3.55, some=1.-seg(5.0,5.8);
  float viva=(1.-estoura)*seg(.8,1.0);
  vec2 centro_=vec2(0.);
  vec2 g1=centro_+vec2(-.27,.04), g2=centro_+vec2(.27,.02), g3=centro_+vec2(.02,.15);
  if(!camada_frente){
    redemoinho(sai_,p,centro_,.31*ease(seg(.9,1.5)),some*seg(.9,1.1)*(1.-seg(4.2,4.8)));
    rio(sai_,p,g3,g3+vec2(.1,.36),centro_+vec2(-.04,.24),.045,seg(2.3,2.9),ease(seg(1.0,1.6)),viva);
    aura(sai_,p,centro_,.3,corre*some*(.6+.4*aperta));
  } else {
    casulo(sai_,p,centro_,sobe,aperta,1.-estoura);
    faiscas(sai_,p,centro_,.3,.55,corre*some,7.);
    anel(sai_,p,centro_,T-.95,.34); anel(sai_,p,centro_,tk,.55);
    rio(sai_,p,g1,g1+vec2(-.03,.34),centro_+vec2(.02,.17),.052,seg(2.25,2.85),ease(seg(.95,1.55)),viva);
    rio(sai_,p,g2,g2+vec2(.04,.3),centro_+vec2(-.02,.1),.05,seg(2.35,2.95),ease(seg(1.1,1.7)),viva);
    po(sai_,p,g1,.09,.05,viva*.8,3.); po(sai_,p,g2,.09,.05,viva*.8,8.);
    if(estoura>.5){
      float k=ease(tk/.4), f=1.-clamp(tk/.9,0.,1.);
      for(int i=0;i<9;i++){ float fi=float(i), an=fi*.698+.3;
        vec2 o=centro_+vec2(0.,.17), v=vec2(cos(an),sin(an)*.8);
        rio(sai_,p,o+v*.04,o+v*(.14+.16*k),o+v*(.2+.24*k)+vec2(0.,-.35*tk*tk),.04*(1.-clamp(tk/1.1,0.,1.)),.35*k,k,f); }
      po(sai_,p,centro_+vec2(0.,.15),.18+.22*k,.14+.14*k,(1.-clamp(tk/1.3,0.,1.))*.95,13.);
      estouroPedra(sai_,p,centro_+vec2(0.,.17),tk,1.,9.,12);
      soma(sai_,vec3(1.,.86,.55)*exp(-length(p-centro_-vec2(0.,.17))*9.)*(1.-clamp(tk/.18,0.,1.))*1.2);
    }
  }
	COLOR = sai_ * borda_quadro(UV);
}
