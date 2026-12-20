shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
uniform float veneno = 1.0;
float fumaca(vec2 p,vec2 c,float larg,float alt,float tm){
  vec2 q=(p-c)/vec2(larg,alt);
  float env=(1.-smoothstep(.2,1.,abs(q.x)))*smoothstep(-.1,.2,q.y)*(1.-smoothstep(.35,1.,q.y));
  if(env<=0.) return 0.;
  return smoothstep(.46,.78,fluxo(vec2(q.x*2.2,q.y*2.1-tm*1.3),vec2(tm*.2,-tm*.5)))*env;
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float tm=T; vec2 M=vec2(0.);
  float fecha=smoothstep(1.4,3.0,tm)*(1.-smoothstep(4.4,4.95,tm));
  float alfa=smoothstep(.7,1.,tm)*(1.-seg(tm,5.4,6.3));
  float dentro=smoothstep(2.6,3.2,tm)*(1.-smoothstep(4.3,4.5,tm));
  float estouro=exp(-pow((tm-4.6)*5.,2.));
  if(!camada_frente){
    float dc=length(plano(p,M));
    brilho(s,TURQ,exp(-dc*dc*22.)*.5*alfa);
    brilho(s,OURO,exp(-dc*dc*70.)*.6*alfa);
  } else {
    float sai=smoothstep(2.6,3.6,tm);
    float fm=fumaca(p,M+vec2(sin(tm*2.)*.008,.02+.3*sai),.14*(1.-.3*sai),.32+.12*sai,tm)*(1.-smoothstep(3.7,4.6,tm))*smoothstep(.7,1.,tm)*veneno;
    over(s,mix(vec3(.04,.09,.02),vec3(.22,.05,.28),noise(p*30.+tm)),fm*.85);
    brilho(s,OURO,fm*smoothstep(3.3,4.3,tm)*.9);
    cintilas(s,p,M,.2,.42,16,dentro*1.6,11.,tm);
    brilho(s,LUZ,exp(-dot(p-M-vec2(0.,.15),p-M-vec2(0.,.15))*45.)*(.14*dentro*(.7+.3*sin(tm*9.))));
    brilho(s,LUZ,exp(-length(p-M-vec2(0.,.13))*9.)*estouro*.5*(1.-.4*fecha));
    cintilas(s,p,M,.6,.45,14,smoothstep(4.5,4.9,tm)*(1.-seg(tm,6.2,6.9)),31.,tm);
  }
	COLOR = s * borda_quadro(UV);
}
