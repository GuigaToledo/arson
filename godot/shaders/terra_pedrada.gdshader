shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  float some=1.-seg(4.1,4.9);
  vec2 centro_=vec2(0.);
  for(int i=0;i<10;i++){ float fi=float(i), an=2.0+fi*1.27;
    vec2 g=centro_+vec2(cos(an)*(.55+.14*hash(vec2(fi,1.))), sin(an)*(.3+.08*hash(vec2(fi,2.))));
    float t0=.7+fi*.17, k=(T-t0)/.6, ti=T-t0-.6;
    float r=.052+.016*hash(vec2(fi,3.));
    vec2 peito=centro_+vec2((hash(vec2(fi,4.))-.5)*.09,.14+.1*hash(vec2(fi,5.)));
    if(!camada_frente){ monte(sai_,p,g,.062*ease(seg(.55+fi*.17,.72+fi*.17)),some,fi*3.); continue; }
    if(k>0.&&k<1.){
      float v=k*.45+k*k*.55;
      vec2 c=mix(g,peito,v)+vec2(0.,.2*sin(3.1416*v));
      float va=max(0.,v-.2);
      sombraP(sai_,p,mix(g,centro_,v),r*1.5,.45);
      rastro(sai_,p,mix(g,peito,va)+vec2(0.,.2*sin(3.1416*va)),c,r*.75,.7);
      over(sai_,vec3(0.0),1.0-(1.-.75*smoothstep(r*1.3,r*.8,length(p-c))));
      pedra(sai_,p,c,vec2(r*1.12),T*(7.+fi)+fi,mod(fi,4.),1.);
    }
    if(T>t0-.05&&T<t0+.35){ po(sai_,p,g+vec2(0.,.02),.07,.038,1.-(T-t0)/.35,fi*7.); estouroPedra(sai_,p,g,T-t0,.4,fi*9.,6); }
    if(ti>0.&&ti<1.){
      estouroPedra(sai_,p,peito,ti,.45,fi*17.+3.,7);
      po(sai_,p,peito,.05+.07*ease(ti/.3),.04+.05*ease(ti/.3),(1.-clamp(ti/.45,0.,1.))*.85,fi*11.);
      soma(sai_,vec3(.95,.8,.5)*exp(-length(p-peito)*38.)*(1.-clamp(ti/.12,0.,1.)));
      anel(sai_,p,centro_,ti,.17);
    }
  }
	COLOR = sai_ * borda_quadro(UV);
}
