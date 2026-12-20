shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/luz_comum.gdshaderinc"
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 s = vec4(0.0);
  float tm=T; float f=janela(tm,.8,4.2,.35), cresce=ease(seg(tm,.8,1.4));
  vec2 A=vec2(0.);
  if(!camada_frente){
    brilho(s,OURO,exp(-dot(plano(p,A),plano(p,A))*30.)*.35*f);
    anel(s,p,A,.05+.3*ease(seg(tm,.95,1.7)),.02,(1.-seg(tm,.95,1.7))*step(.95,tm),TURQ);
    anel(s,p,A,.135,.007,f,TURQ);
    chama(s,p,A+vec2(0.,.035),.115*cresce,.27*cresce,f,false,tm);
  } else {
    chama(s,p,A+vec2(0.,.02),.12*cresce,.25*cresce,f,true,tm);
    cintilas(s,p,A,.26,.42,16,f,2.,tm);
    for(int i=0;i<4;i++){ float fi=float(i), k=tm-1.3-fi*.45; if(k<0.||k>1.) continue;
      cruz(s,p,A+vec2(-.09+fi*.06,.14+k*.17),.02*(1.+.3*hash(vec2(fi,1.))),sin(k*3.1416)); }
    brilho(s,LUZ,exp(-length(p-A-vec2(0.,.13))*9.)*max(0.,1.-abs(tm-1.05)*5.));
  }
	COLOR = s * borda_quadro(UV);
}
