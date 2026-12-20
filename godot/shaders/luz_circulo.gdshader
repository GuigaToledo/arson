shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
uniform sampler2D tex_vitral : filter_linear_mipmap, repeat_disable;
const float RA = .4;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float tm=T; float f=janela(tm,.4,5.0,.4), desce=ease(seg(tm,1.2,2.));
  vec2 C=vec2(0.);
  if(!camada_frente){
    vec2 q=plano(p,C)/RA; float d=length(q);
    if(d<1.15){
      vec2 uv=gira(tm*.12)*q*.5/1.04+.5; vec4 v=texture(tex_vitral,uv);
      float a=fract(atan(q.x,q.y)/TAU_);
      float varre=smoothstep(a-.02,a+.02,seg(tm,.4,1.3)*1.04);
      float pulsa=.85+.15*sin(tm*3.-d*9.);
      over(s,v.rgb*(.75+.45*desce)*pulsa,v.a*varre*f*.92);
      brilho(s,v.rgb,v.a*varre*f*desce*.18);
    }
    anel(s,p,C,RA*1.03,.009,f*seg(tm,.4,1.3),OURO);
  } else {
    raios(s,p,0.,desce*f,tm);
    vec3 ar=vec3(0.); float topo=1.-desce;
    for(int i=0;i<11;i++){ float fi=float(i);
      float ang=fi*2.4+tm*.12, r=(.22+.7*hash(vec2(fi,31.)))*RA;
      vec2 pe=C+vec2(cos(ang),sin(ang)*.5)*r;
      float h=p.y-pe.y; if(h<-.03) continue;
      float larg=.016+.022*hash(vec2(fi,7.));
      float x=p.x-pe.x-h*.16;
      float corpo=1.-smoothstep(larg*.15,larg*(1.+h),abs(x));
      float alto=smoothstep(-.02,.025,h)*(1.-smoothstep(.2,.62,h))*smoothstep(topo*.7-.05,topo*.7+.05,h);
      vec3 cv_=i==0||i==4||i==8?vec3(1.,.84,.38):i==1||i==5||i==9?vec3(.1,.9,.82):i==2||i==6||i==10?vec3(.2,1.,.58):vec3(.85,1.,.96);
      float viva=.75+.25*sin(tm*2.6+fi*1.7);
      ar+=cv_*(corpo*.55+(1.-smoothstep(0.,larg*.22,abs(x)))*.45)*alto*viva;
      ar+=cv_*exp(-dot(plano(p,pe),plano(p,pe))*900.)*.8*desce; }
    soma(s,ar*.6*f*desce);
    cintilas(s,p,C,RA*1.6,.5,18,f*desce,11.,tm);
    anel(s,p,C,.1+.5*ease(seg(tm,1.9,2.7)),.022,(1.-seg(tm,1.9,2.7))*step(1.9,tm),OURO);
    brilho(s,LUZ,exp(-dot(plano(p,C),plano(p,C))*9.)*max(0.,1.-abs(tm-1.95)*4.)*.35);
  }
	COLOR = s * borda_quadro(UV);
}
