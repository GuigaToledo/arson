shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
void prende(inout vec4 sai_,vec2 p,vec2 pe,float t0,float some,float s,float frente){
  float k=ease(seg(t0,t0+.9)); if(k<=0.) return;
  float aperta=ease(seg(t0+.9,t0+1.5));
  float R=.13-.028*aperta;
  if(frente<.5){
    helice(sai_,p,pe,R,.32,1.9,.024,k,some,s,-1.);
    raiz(sai_,p,pe+vec2(-.16,.05),pe+vec2(-.03,.3),.032,k,some,s+1.);
  } else {
    helice(sai_,p,pe,R,.32,1.9,.024,k,some,s,1.);
    helice(sai_,p,pe,R*.92,.22,1.2,.017,ease(seg(t0+.25,t0+1.2)),some,s+2.7,1.);
    raiz(sai_,p,pe+vec2(.15,-.035),pe+vec2(-.04,.17),.03,ease(seg(t0+.15,t0+1.0)),some,s+2.);
    raiz(sai_,p,pe+vec2(-.14,-.06),pe+vec2(.05,.11),.026,ease(seg(t0+.3,t0+1.1)),some,s+3.);
    float h=ease(seg(t0+.7,t0+1.0));
    for(int i=0;i<5;i++){ float fi=float(i), an=fi*1.9+s;
      vec2 o=pe+vec2(sin(an)*R,.05+.055*fi);
      espinho(sai_,p,o,normalize(vec2(sin(an),.25+.2*cos(an))),.085*h,.017,some,fi+s); }
    flor(sai_,p,pe+vec2(.02,.28),.044*ease(seg(t0+1.8,t0+2.5)),some,s,0.);
    flor(sai_,p,pe+vec2(-.06,.17),.03*ease(seg(t0+2.1,t0+2.8)),some,s+2.,6.);
    flor(sai_,p,pe+vec2(.06,.09),.028*ease(seg(t0+2.4,t0+3.1)),some,s+4.,1.);
  }
}
uniform float escala = 1.0;
uniform float semente = 11.0;
uniform float dur = 3.0;
uniform bool frente = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	float some = 1.0 - smoothstep(dur - 0.8, dur, t);
	prende(s, p, vec2(0.0), 0.05, some, semente, frente ? 1.0 : 0.0);
	COLOR = s * borda_quadro(UV);
}
