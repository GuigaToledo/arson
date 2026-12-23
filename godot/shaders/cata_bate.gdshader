// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/cata_comum.gdshaderinc"
uniform sampler2D raiz : filter_linear, repeat_disable;
uniform float u_ini = 0.0;
uniform float u_e = 0.0;
uniform float u_s = 1.0;
// a lança bate: clarão, estouro do elemento, anel no chão e o que nasce ali
void broto(inout vec4 col,vec2 p,vec2 b,float tt,float e,float s,vec3 k){
	float sobe=ease3(tt/.16)*(1.-smoothstep(1.0,1.35,tt));
	if(sobe<=0.) return;
	vec2 q=p-b;
	if(e>2.5&&e<3.5){
		for(int i=0;i<3;i++){
			float fi=float(i)-1., h=h1(s,fi+4.), H=(.30+.12*h-.05*abs(fi))*sobe, y=(q.y+.02-.01*fi*fi)/max(H,.001);
			if(y<0.||y>1.) continue;
			float cx=fi*.045+fi*.16*y*y*H/.3+.022*sin(y*5.+s+fi*2.+T*1.5)*y, la=.034-.012*abs(fi);
			float v=(q.x-cx)/la;
			if(abs(v)>1.) continue;
			vec4 a=textureLod(raiz,vec2(1.-(1.-y)*H/la*.0625*.5*2.,(1.+(v*.5+.5))/8.*1.),0.0);
			a.rgb*=a.a;
			a.rgb=mix(a.rgb,a.rgb*vec3(.8,1.25,.6),.5);
			por(col,vec4(a.rgb*(.85+.5*exp(-tt*5.)),a.a),smoothstep(0.,.10,y));
		}
	}
	else if(e>4.5){
		for(int i=0;i<5;i++){
			float fi=float(i)-2., h=h1(s,fi+4.), H=(.17+.15*h)*(1.-.1*abs(fi))*sobe, y=(q.y+.02-.010*abs(fi))/max(H,.001);
			if(y<0.||y>1.) continue;
			float cx=fi*.036+(fi*.05+(h-.5)*.08)*y*y, la=(.016+.007*h)*pow(1.-y,.7);
			float v=(q.x-cx)/la;
			if(abs(v)>1.1) continue;
			float lz=clamp(.55-.55*v+.3*(ns(vec2(v*3.+fi*9.,y*H*70.))-.5),0.,1.);
			vec3 c=mix(vec3(.020,.006,.045),vec3(.17,.09,.30),lz)+k*(smoothstep(.45,1.,v)*.75+smoothstep(.75,1.,y)*.8+exp(-y*9.)*.5);
			over(col,c,smoothstep(1.08,.88,abs(v))*smoothstep(0.,.08,y));
		}
	}
}
void mini(inout vec4 col,vec2 p,vec2 b,float tt,float e,float s){
	if(tt>.95) return;
	vec2 q=(p-b)/(.074+.016*h1(s,2.));
	q.x*=h1(s,8.)<.5?-1.:1.;
	float k=tt/.95;
	q.x*=.85+.3*h1(s,5.);
	q/=1.25+.45*k;
	vec4 a=fogoE(q,1.+11.*pow(k,.75),e,e,1.15*(1.-.75*k));
	por(col,a,1.-smoothstep(.30,.95,k*1.15+(fb3(p*13.+s)-.5)*.9*smoothstep(.1,.5,k)));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 col = vec4(0.0);
float e=u_e, tt=T-u_ini, s=u_s;
vec3 k=mod(e,2.)<.5?KA:KB;
float d=length(plano(p,vec2(0.))), R=.40*ease3(tt/.35);
over(col,vec3(.01,.008,.02),.45*smoothstep(.34,.1,d)*(1.-smoothstep(.7,1.3,tt)));
col.rgb+=mix(k,vec3(1.),.5)*exp(-length(p*vec2(1.,1.7))*8.)*exp(-tt*10.)*1.4;
mini(col,p,vec2(0.),tt,e,s);
broto(col,p,vec2(0.),tt,e,s,k);
if(e>.5&&e<1.5&&tt<.34){
	raio(col,p,vec2((h1(s,3.)-.5)*.35,.95),vec2(0.),.013,.12,1.-tt/.34,s*3.);
}
col.rgb+=mix(k,vec3(1.),.4)*exp(-abs(d-R)*50.)*max(0.,1.-tt/.38)*.7;
	COLOR = col * borda_quadro(UV);
}
