shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// Tornado: funil, traços em espiral, folhas e nuvem no alto. origem = base; frente = a metade que cobre os alvos
uniform bool frente = false;
uniform float dur = 3.4;
uniform float raio_base = 1.0;
// funil: casca de ar girando. lado = -1 parede de trás, 1 parede da frente
void funil(inout vec4 s,vec2 p,vec2 base,float alt,float forca,float lado){
  if(forca<=0.||alt<.03) return;
  float h=p.y-base.y; if(h<-.08||h>alt*1.12) return;
  float k=clamp(h/.56,0.,1.2);
  float cx=base.x+sin(h*6.5-T*2.4)*.05*k+sin(h*13.+T*3.7)*.016*k;
  float R=(.065+.3*pow(k,1.5))*(1.+(fbm(vec2(h*11.-T*5.,lado*3.))-.5)*.55);
  float x=(p.x-cx)/R; if(abs(x)>1.35) return;
  float xc=clamp(x,-1.,1.);
  float an=lado>0.?asin(xc):3.1416-asin(xc);
  float e=an+h*9.-T*9.;                                             // hélice subindo
  vec2 uq=vec2(cos(e),sin(e));
  float n=fbm(uq*1.7+vec2(h*9.-T*2.2,h*5.));
  float fio=pow(1.-abs(2.*noise(uq*3.+vec2(h*46.-T*7.,n*3.))-1.),4.);
  float borda=smoothstep(1.3,.82,abs(x)+(.5-n)*.55);
  float lim=borda*smoothstep(-.06,.03,h+x*x*.02)*smoothstep(alt*1.1,alt*.8,h+(n-.5)*.14);
  float quina=smoothstep(.35,1.,abs(xc));
  float dens=clamp((n-.18)*2.4+quina*.6,0.,1.);
  vec3 c_=mix(vec3(0.050,0.077,0.075),vec3(0.459,0.550,0.520),smoothstep(.3,.68,n));
  c_=mix(c_,vec3(0.882,0.939,0.920),smoothstep(.62,.86,n)*(.5+.5*quina));
  c_*=.72+.4*smoothstep(1.,-.6,xc)*(lado>0.?1.:.6);                 // volume: luz pela esquerda
  float opaco=(lado>0.?.26:.5)+.22*quina;
  over(s,c_,clamp(dens*opaco*1.25,0.,1.)*lim*forca);
  over(s,AR,fio*smoothstep(.35,.75,n)*lim*forca*(lado>0.?.75:.4));
  soma(s,vec3(0.241,0.409,0.355)*exp(-abs(abs(x)-1.)*5.)*.2*forca*smoothstep(alt,alt*.6,h)*step(0.,h));
}
void tracos(inout vec4 s,vec2 p,vec2 base,float alt,float forca,float lado){
  if(forca<=0.||alt<.05) return;
  for(int i=0;i<10;i++){ float fi=float(i), k=fract(fi/10.+T*.13);
    float h=k*alt, R=.085+.33*pow(k,1.4);
    vec2 c=base+vec2(sin(h*6.5-T*2.4)*.05*(h/.56),h+.01);
    fita(s,p,c,R*1.06,R*.27,.16*sin(fi*2.7),-T*(8.-k*3.)+fi*2.4,3.4+1.4*hash(vec2(fi,8.)),.012+.024*k,forca*smoothstep(0.,.08,k)*smoothstep(1.,.86,k),lado); }
}
void girando(inout vec4 s,vec2 p,vec2 base,float forca,float lado){
  if(forca<=0.) return;
  for(int i=0;i<18;i++){ float fi=float(i);
    float h=fract(fi*.137+T*(.14+.09*hash(vec2(fi,1.))))*.56;
    float an=fi*2.4+T*(5.5-h*3.)+hash(vec2(fi,2.));
    if(sin(an)*lado>0.) continue;
    float R=.09+.3*pow(h/.56,1.5)+.06*hash(vec2(fi,3.));
    vec2 o=base+vec2(cos(an)*R+sin(h*6.5-T*2.4)*.05*h,h+sin(an)*R*.3);
    folha(s,p,o,an*3.+fi,.015+.016*hash(vec2(fi,4.)),forca*smoothstep(.56,.46,h),fi*2.); }
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * raio_base);
	float sobe = ease3(t / 0.6), forte = sobe * (1.0 - smoothstep(dur - 0.5, dur, t)), lado = frente ? 1.0 : -1.0;
	vec4 s = vec4(0.0);
	funil(s, p, vec2(0.0), 0.6 * sobe, forte, lado);
	tracos(s, p, vec2(0.0), 0.62 * sobe, forte, lado);
	girando(s, p, vec2(0.0), forte, lado);
	for (int i = 0; i < 4; i++) {
		float fi = float(i), an = fi * 1.7 + t * 4.0;
		if ((sin(an) < 0.0) == frente)
			poeira(s, p, vec2(cos(an) * 0.13, sin(an) * 0.05 + 0.015), 0.11, 0.05, forte * (frente ? 0.85 : 0.55), fi * 7.0);
	}
	if (frente) {
		vec2 q = (p - vec2(0.0, 0.55 * sobe)) / vec2(0.52, 0.13);
		float d = length(q);
		if (d < 1.4) {
			float a = atan(q.y, q.x) + d * 3.0 - t * 4.0;
			vec2 uu = vec2(cos(a), sin(a));
			float nn = fbm(uu * 2.2 + vec2(d * 3.0 - t, d * 2.0)), h = (1.0 - d) + (nn - 0.5) * 2.2;
			over(s, mix(vec3(0.07, 0.09, 0.085), vec3(0.62, 0.72, 0.68), smoothstep(0.4, 0.75, nn)), smoothstep(0.0, 0.6, h) * forte * 0.55);
		}
	}
	COLOR = s * borda_quadro(UV);
}
