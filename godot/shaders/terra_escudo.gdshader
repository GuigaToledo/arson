shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
uniform float toque_t = -10.0;   // instante do último golpe
uniform vec2 toque_dir = vec2(1.0, 0.0);
// esfera de faixas de areia girando. frente = metade que fica na frente do mago
void esfera(inout vec4 sai_,vec2 p,vec2 c,float R,float frente,float forma,float toque,vec2 onde){
  if(forma<=0.) return;
  vec2 q=(p-c)/R; float d=length(q);
  // no golpe, a areia incha e engrossa do lado atingido
  float perto=toque*exp(-dot(q-onde,q-onde)*2.6);
  float borda=1.+perto*.2+(fbm(vec2(atan(q.y,q.x)*5.-T*2.,d*3.+T))-.5)*.16;
  if(d>borda+.12) return;
  float z=sqrt(max(0.,1.-min(d/borda,1.)*min(d/borda,1.)));
  vec3 n=vec3(q/borda, frente>.5?z:-z);
  float ca=cos(T*1.6), sa=sin(T*1.6);
  vec3 m=vec3(n.x*ca+n.z*sa, n.y, n.z*ca-n.x*sa);                     // a esfera gira
  float ruido=fbm(vec2(atan(m.x,m.z)*2.4+m.y*2.,m.y*5.-T*1.5));
  float faixa=0.;
  faixa=max(faixa,smoothstep(.17,.06,abs(dot(m,vec3(.34,.94,0.)))+(ruido-.5)*.2));
  faixa=max(faixa,smoothstep(.13,.04,abs(dot(m,vec3(-.72,.55,.42)))+(ruido-.5)*.2));
  faixa=max(faixa,smoothstep(.13,.04,abs(dot(m,vec3(.62,.25,-.74)))+(ruido-.5)*.22));
  float aro=smoothstep(.16,.04,abs(d-borda*.97)+(ruido-.5)*.09);            // o contorno redondo
  float a=max(faixa,aro*(frente>.5?1.:.6));
  a=max(a,smoothstep(.42,.62,ruido+perto*.6)*.42);
  // sobe do chão: aparece de baixo para cima
  a*=smoothstep(.06,-.04,(q.y+1.)*.5-forma*1.15+(ruido-.5)*.3);
  a*=smoothstep(borda+.05,borda-.01,d);
  if(a<=0.) return;
  float l=.42+.3*dot(normalize(vec3(n.xy,abs(n.z)+.2)),normalize(vec3(-.5,.6,.6)))+(ruido-.5)*.8+faixa*.1;
  vec3 cor_=tomAreia(l); if(frente<.5) cor_*=.6;
  over(sai_,cor_,a*(frente>.5?.9:.95));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  vec2 c=vec2(0.,.005), meio=c+vec2(0.,.16);
  float forma=ease(seg(.5,1.6));
  float t1=agora()-toque_t;
  float toque=step(0.,t1)*(1.-clamp(t1/.7,0.,1.));
  if(!camada_frente){
    redemoinho(sai_,p,c,.2*ease(seg(.45,1.2)),forma*.85);
    esfera(sai_,p,meio,.24,0.,forma,toque,toque_dir);
    graos(sai_,p,c+vec2(0.,.04),.25,.3,forma,0.);
    anel(sai_,p,c,T-.55,.34);
  } else {
    esfera(sai_,p,meio,.24,1.,forma,toque,toque_dir);
    graos(sai_,p,c+vec2(0.,.04),.25,.3,forma,1.);
    faiscas(sai_,p,c,.24,.16,seg(.5,.8)*(1.-seg(1.6,2.2)),5.);
    if(t1>0.&&t1<1.){
      vec2 alvo=meio+toque_dir*.24;
      estouroPedra(sai_,p,alvo,t1,.4,19.,8);
      po(sai_,p,alvo,.06+.09*ease(t1/.35),.05+.07*ease(t1/.35),(1.-clamp(t1/.5,0.,1.))*.9,9.);
    }
  }
	COLOR = sai_ * borda_quadro(UV);
}
