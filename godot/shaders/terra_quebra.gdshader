shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  vec2 c=vec2(0.,.005), meio=c+vec2(0.,.16);
  float tk=agora();
  for(int i=0;i<14;i++){ float fi=float(i), an=fi*.449+.1;
    vec2 v=vec2(cos(an),sin(an)); vec2 o=meio+v*.23;
    vec2 chao_=c+vec2(v.x*.36,v.y*.14);
    float k=clamp(tk/(.45+.2*hash(vec2(fi,1.))),0.,1.);
    vec2 q=mix(o,chao_,k*k)+vec2(v.x*.08*k,.14*sin(3.1416*k));
    if((v.y<0.)!=camada_frente) continue;
    rio(sai_,p,mix(o,q,.3),mix(o,q,.65)+vec2(0.,.03),q,.03*(1.-.5*k),0.,1.,1.-clamp((tk-.7)/.9,0.,1.));
    monte(sai_,p,chao_,.055*ease((k-.8)*5.),1.-clamp((tk-1.4)/.8,0.,1.),fi); }
  if(camada_frente){
    po(sai_,p,c+vec2(0.,.08),.2+.25*ease(tk/.6),.13+.12*ease(tk/.6),(1.-clamp(tk/1.4,0.,1.))*.95,41.);
    anel(sai_,p,c,tk,.5);
  }
	COLOR = sai_ * borda_quadro(UV);
}
