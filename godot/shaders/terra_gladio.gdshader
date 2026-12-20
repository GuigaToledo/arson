shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
uniform vec2 fim_ = vec2(1.6, 0.6);
uniform vec2 u_piv = vec2(0.3, 0.63);
uniform float u_tam = 3.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  vec2 dir=normalize(fim_), n=vec2(-dir.y,dir.x), ini=dir*.14, fimF=fim_;
  float sai=seg(.55,1.45), cai=seg(2.05,2.3), bate=step(2.3,T), tk=T-2.3, some=1.-seg(4.7,5.5);
  float carga=ease(seg(.35,1.4))*some;
  float abre=ease(tk/.18)*bate;
  if(!camada_frente){
    rachas(sai_,p,ini,.34*ease(seg(.4,.8)),some,41.);
    monte(sai_,p,ini,.14*ease(seg(.45,.8)),some,7.);
    for(int i=0;i<4;i++){ float fi=float(i), f=(fi+1.)/4.6;
      rachas(sai_,p,mix(ini,fimF,f),.24*abre,some,50.+fi*7.); }
    fenda(sai_,p,ini+dir*.08,fimF,.092,abre,some,4.);
    aura(sai_,p,ini,.2,carga*(1.-bate*.6)); aura(sai_,p,mix(ini,fimF,.55),.55,bate*some*(1.-seg(2.6,3.8))*.8);
    anel(sai_,p,ini,T-.6,.3); anel(sai_,p,mix(ini,fimF,.65),tk,.6); anel(sai_,p,ini,tk-.08,.4);
  } else {
    for(int i=0;i<12;i++){ float fi=float(i), f=(floor(fi/2.)+1.)/7.2, lado=mod(fi,2.)<1.?1.:-1.;
      if(lado<0.) continue;
      espigao(sai_,p,mix(ini,fimF,f)+n*.1,.08+.17*f*(.7+.6*hash(vec2(fi,2.))),.03+.022*f,-.5,ease((tk-f*.1)/.12)*bate,some,mod(fi,2.)); }
    float q=min(3.,floor(sai*3.99));
    if(T>1.85) q=4.;
    if(T>2.05) q=5.+min(4.,floor(cai*cai*4.99));
    if(T>2.3) q=10.; if(T>2.38) q=11.;
    float vivo=step(.55,T)*(1.-seg(4.35,4.55));
    if(T>2.05&&T<2.3){
      for(int i=1;i<4;i++){ float qa=max(4.,q-float(i)); peca(sai_,p,ini,u_piv,u_tam,qa,1.,.22); } }
    peca(sai_,p,ini,u_piv,u_tam,q,1.,vivo);
    for(int i=0;i<4;i++){ float fi=float(i); vec2 o=mix(ini,fimF,.12+.2*fi); estouroPedra(sai_,p,o+vec2(0.,.03),T-4.35-fi*.03,.7,fi*29.,9); }
    corte(sai_,p,ini,fimF,ease(tk/.16)*bate,.24,(1.-seg(2.65,3.6))*bate);
    if(T<2.3){ po(sai_,p,ini+vec2(0.,.02),.14+.1*sai,.06+.04*sai,seg(.55,.7)*(1.-seg(1.4,1.9))*.8,5.);
      estouroPedra(sai_,p,ini,T-.6,.9,11.,16); estouroPedra(sai_,p,ini,T-1.0,.7,31.,10);
      faiscas(sai_,p,ini,.16,.75,sai,9.); }
    for(int i=0;i<12;i++){ float fi=float(i), f=(floor(fi/2.)+1.)/7.2, lado=mod(fi,2.)<1.?1.:-1.;
      if(lado>0.) continue;
      espigao(sai_,p,mix(ini,fimF,f)-n*.1,.06+.11*f*(.7+.6*hash(vec2(fi,2.))),.026+.018*f,.5,ease((tk-f*.1)/.12)*bate,some,mod(fi+1.,2.)); }
    for(int i=0;i<6;i++){ float fi=float(i), f=(fi+.7)/6.4;
      po(sai_,p,mix(ini,fimF,f)+n*(mod(fi,2.)<1.?.12:-.12)+vec2(0.,.02+.06*ease(tk/.6)),.08+.07*f*ease(tk/.4),.05+.04*f*ease(tk/.4),bate*(1.-clamp((tk-f*.1)/.9,0.,1.))*.55,fi*7.);
      estouroPedra(sai_,p,mix(ini,fimF,f),tk-f*.09,1.,fi*13.,10); }
    faiscas(sai_,p,mix(ini,fimF,.3),.3,.5,bate*some,13.); faiscas(sai_,p,mix(ini,fimF,.75),.34,.55,bate*some,23.);
    soma(sai_,vec3(1.,.9,.6)*.45*bate*(1.-clamp(tk/.14,0.,1.))*exp(-length(p-mix(ini,fimF,.5))*2.2));
  }
	COLOR = sai_ * borda_quadro(UV);
}
