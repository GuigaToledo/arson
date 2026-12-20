shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
uniform vec2 u_piv = vec2(0.4191, 0.6376);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  vec2 A=vec2(0.), L=A+vec2(-.44,.17), R=A+vec2(.44,.19);
  float sai=seg(.9,1.6), cai=seg(2.75,3.05), bate=step(3.05,T), tk=T-3.05, some=1.-seg(5.4,6.3);
  float carga=ease(seg(.3,1.4))*some;
  if(!camada_frente){
    circulo(sai_,p,A,DEITADO,.6*ease(seg(.2,.9)),seg(.2,.5)*(1.-seg(2.9,3.2)));
    rachas(sai_,p,L,.36*ease(seg(.5,.95)),some,11.); rachas(sai_,p,R,.36*ease(seg(.5,.95)),some,21.);
    monte(sai_,p,L,.18*ease(seg(.6,1.0)),some,4.); monte(sai_,p,R,.18*ease(seg(.6,1.0)),some,8.);
    rachas(sai_,p,A,.95*ease(tk/.25)*bate,some,31.);
    fenda(sai_,p,A+vec2(-.6,.09),A+vec2(.6,-.11),.085,ease(tk/.25)*bate,some,9.);
    fenda(sai_,p,A+vec2(-.13,.34),A+vec2(.11,-.32),.06,ease((tk-.06)/.25)*bate,some,19.);
    fenda(sai_,p,A+vec2(-.45,-.22),A+vec2(.5,.24),.05,ease((tk-.1)/.25)*bate,some,29.);
    aura(sai_,p,L,.22,carga*(1.-bate*.7)); aura(sai_,p,R,.22,carga*(1.-bate*.7));
    aura(sai_,p,A,.6,bate*some*(1.-seg(3.4,4.8)));
    anel(sai_,p,L,T-.95,.35); anel(sai_,p,R,T-.95,.35); anel(sai_,p,A,tk,.95); anel(sai_,p,A,tk-.12,.7); anel(sai_,p,A,tk-.26,.45);
  } else {
    for(int i=0;i<9;i++){ float fi=float(i), an=2.9-fi*.37;
      espigao(sai_,p,A+vec2(cos(an)*.56,sin(an)*.27),.14+.2*hash(vec2(fi,7.)),.048,cos(an)*.55,ease((tk-.04-fi*.015)/.13)*bate,some,mod(fi,2.)); }
    float q=min(3.,floor(sai*3.99));
    if(T>2.75) q=4.+min(3.,floor(cai*cai*3.99));
    float recua=sin(3.1416*seg(2.4,2.75))*.07;
    vec2 tr=vec2(.005*sin(T*70.)*(1.-sai),recua);
    if(T>2.75&&T<3.05) for(int i=1;i<3;i++){ float qa=max(3.,q-float(i));
      peca(sai_,p,R+tr,u_piv,1.34,qa,-1.,.25); peca(sai_,p,L+tr,u_piv,1.34,qa,1.,.25); }
    float vivo=step(.9,T)*some;
    peca(sai_,p,R+tr,u_piv,1.34,q,-1.,vivo);
    peca(sai_,p,L+tr,u_piv,1.34,q,1.,vivo);
    po(sai_,p,L+vec2(0.,.02),.2,.075,seg(.9,1.0)*(1.-seg(1.6,2.2))*.7,5.); po(sai_,p,R+vec2(0.,.02),.2,.075,seg(.9,1.0)*(1.-seg(1.6,2.2))*.7,15.);
    estouroPedra(sai_,p,L,T-.95,1.1,11.,16); estouroPedra(sai_,p,R,T-.95,1.1,23.,16);
    faiscas(sai_,p,L,.2,.7,sai*(1.-bate),3.); faiscas(sai_,p,R,.2,.7,sai*(1.-bate),13.);
    aura(sai_,p,A,.3,bate*(1.-clamp(tk/.45,0.,1.))*1.4);
    estouroPedra(sai_,p,A+vec2(-.13,.06),tk,1.8,41.,16); estouroPedra(sai_,p,A+vec2(.15,.03),tk-.05,1.5,57.,16); estouroPedra(sai_,p,A,tk-.12,1.2,77.,16);
    for(int i=0;i<8;i++){ float fi=float(i), an=fi*.785, k=ease(tk/.8);
      po(sai_,p,A+vec2(cos(an)*(.2+.55*k),sin(an)*(.1+.27*k)),.08+.1*k,.045+.05*k,bate*(1.-clamp(tk/1.0,0.,1.))*.5,fi*11.); }
    faiscas(sai_,p,A,.6,.7,bate*some,33.);
    soma(sai_,vec3(1.,.82,.4)*.28*bate*(1.-clamp(tk/.12,0.,1.))*exp(-length(p-A)*2.4));
  }
	COLOR = sai_ * borda_quadro(UV);
}
