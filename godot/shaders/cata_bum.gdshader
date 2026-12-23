// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/cata_comum.gdshaderinc"
// a mega explosão: duas camadas da simulação de fluido, coluna de luz, onda, raios e brasas
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u + PE;
	vec4 col = vec4(0.0);
	float fx = T - X;
if(fx>=0.){
	vec2 q=p-PE;
	float esE=.40+.05*ease3(fx/3.);
	vec4 v=fogoE(q/esE,1.+38.*pow(clamp(fx/3.1,0.,1.),.72),CL*2.,CL*2.+1.,1.25+.5*fx);
	v*=1.-smoothstep(1.7,3.2,fx+(fb(p*3.5+T*.15)-.5)*1.5);
	float r=length(q), qt=exp(-fx*1.25);
	vec3 k=ladoK(q.x*.6+(ns(q*3.+T)-.5)*.3);
	vec2 e=q/max(r,.01);
	float rz=smoothstep(.45,.85,ns(e*5.+2.)*.6+ns(e*15.+T*.3)*.4);
	col.rgb+=mix(k,vec3(1.),.25)*rz*exp(-r*.7)*exp(-fx*2.6)*1.0;
	{
		float ab2=abs(q.x+(ns(vec2(q.y*4.-T*9.,2.))-.5)*.10*q.y), lg=.30*exp(-fx*2.6)+.02, su=smoothstep(-.02,.05,q.y);
		col.rgb+=(mix(k,vec3(1.),.35)*exp(-ab2/lg)*.9+vec3(1.)*smoothstep(lg*.55,.0,ab2))*su*exp(-fx*1.9);
	}
	{
		vec2 q2=vec2(-q.x*.72,q.y*1.12+.02)/esE;
		vec4 z=fogoE(q2,1.+38.*pow(clamp((fx+.10)/2.9,0.,1.),.66),CL*2.+1.,CL*2.,1.0+.35*fx);
		z.rgb*=.80;
		z*=1.-smoothstep(1.4,2.9,fx+(fb(p*3.+4.+T*.15)-.5)*1.5);
		por(col,z,1.);
	}
	por(col,v,1.);
	col.rgb+=v.rgb*v.a*qt*.10;
	col.rgb+=k*exp(-r*1.5)*qt*qt*.45;
	{
		float d=length(plano(p,PE)), R=3.4*ease3(fx/.85);
		float w=.030+.05*fx;
		col.rgb+=mix(k,vec3(1.),.5)*exp(-abs(d-R)/w)*max(0.,1.-fx/.9)*1.1*(.6+.7*ns(e*8.));
	}
	if(CL<.5&&fx<1.1) for(int i=0;i<4;i++){
		float fi=float(i), c=floor(T*9.+fi*.4), h=h1(c,fi);
		if(h<.3) continue;
		float an=-.35+1.6*h1(c,fi+2.), R=(.75+.5*h)*ease3(fx/.4);
		raio(col,p,PE+vec2(cos(an),sin(an))*R*.45,PE+vec2(cos(an)*1.05,sin(an))*R*1.25,.013,.16,(1.-fx/1.1)*(1.-fract(T*9.+fi*.4)*.6),c*3.+fi);
	}
	for(int i=0;i<3;i++){
		float fi=float(i);
		vec2 g=(p-PE)/(1.+fx*.25)*(13.+fi*8.);
		g+=vec2(sin(T*.9+p.y*4.+fi)*.4,-T*.5+fx*fx*.35);
		vec2 id=floor(g), z=fract(g)-.5;
		float h=hash(id+fi*11.);
		if(h>.88){
			z-=(vec2(hash(id+2.),hash(id+6.))-.5)*.6;
			vec3 kk=hash(id+4.)<.5-.35*sign(p.x)?KB:KA;
			float d=length(z);
			col.rgb+=mix(kk,vec3(1.),.3)*(smoothstep(.08,.03,d)+smoothstep(.32,.0,d)*.22)*seg(X+.25,X+.8)*(1.-seg(X+2.4,X+3.6))*(.5+.5*sin(T*7.+h*80.));
		}
	}
}
	COLOR = col * borda_quadro(UV);
}
