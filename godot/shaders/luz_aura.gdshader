shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
uniform float semente = 0.37;
void marca(inout vec4 s,vec2 p,vec2 c,float r,float f){
  if(f<=0.) return;
  vec2 q=(p-c)/r;
  float d=max(abs(q.y+abs(q.x)*.9)-.28,abs(q.x)-.8);
  over(s,vec3(0.,.25,.2),(1.-smoothstep(.1,.22,d))*f*.8);
  over(s,mix(OURO,LUZ,.35),(1.-smoothstep(-.05,.05,d))*f);
  brilho(s,TURQ,exp(-max(d,0.)*3.)*.35*f);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float tm=T; float t0=.2;
  float f=smoothstep(t0,t0+.35,tm)*(1.-smoothstep(4.0,4.5,tm));
  float z=clamp((tm-t0)/.6,0.,1.);
  vec2 c=vec2(0.);
  if(!camada_frente){
    anel(s,p,c,.05+.2*ease(z),.018,(1.-z)*step(t0,tm),TURQ);
    anel(s,p,c,.125,.006,f,OURO);
    chama(s,p,c+vec2(0.,.02),.095+.03*(1.-z),.26+.09*(1.-z),f*.8,false,tm);
    for(int i=0;i<5;i++){ float fi=float(i), v=fract(tm*.75+fi*.2+semente);
      float x=(mod(fi,2.)*2.-1.)*(.075+.025*hash(vec2(fi,semente)));
      if(i!=2) marca(s,p,c+vec2(x,v*.33),.018,sin(v*3.1416)*f); }
  } else {
    chama(s,p,c+vec2(0.,.01),.1,.22,f,true,tm);
    for(int i=0;i<3;i++){ float fi=float(i), v=fract(tm*.9+fi*.33+semente*2.);
      marca(s,p,c+vec2((fi-1.)*.045,.02+v*.3),.013,sin(v*3.1416)*f*.9); }
    cintilas(s,p,c,.2,.36,9,f,semente*31.,tm);
    marca(s,p,c+vec2(0.,.33+.006*sin(tm*4.)),.036,f);
    marca(s,p,c+vec2(0.,.357+.006*sin(tm*4.)),.028,f);
  }
	COLOR = s * borda_quadro(UV);
}
