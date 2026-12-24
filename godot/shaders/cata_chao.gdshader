// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/cata_comum.gdshaderinc"
uniform sampler2D rachas : filter_linear, repeat_disable;
// chão escuro, luz que desce do rasgo e fendas que mostram o mesmo cosmo
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u + PE;
	vec4 col = vec4(0.0);
vec2 g=plano(p,PE);
float d=length(g), fx=T-X, on=ondaN(), du=desdeOnda();
vec2 dir=g/max(d,.001);
float anda=0.;
{
	float Rw=2.9*ease3(du/1.0);
	float b=exp(-pow((d-Rw)*7.,2.))*(1.-smoothstep(.6,1.,du));
	anda+=b;
}
if(fx>0.){
	float Rw=3.3*ease3(fx/.9);
	anda+=2.2*exp(-pow(abs(d-Rw)*4.,2.))*(1.-smoothstep(.7,1.1,fx));
}
float ab=smoothstep(.3,T0,T)*(1.-smoothstep(FIMC,FIMC+1.2,T));
float aberto=on<0.?0.:clamp((on+min(du*2.,1.))/4.,0.,1.)*(1.-smoothstep(X,X+.5,T));
float longe=smoothstep(4.6,2.6,d)*smoothstep(1.0, 0.45, length(UV * 2.0 - 1.0));   // some em círculo: visto do canto, a borda do quadro aparecia
over(col,vec3(.012,.008,.035),.52*ab*longe);
{
	vec3 cs=textureLod(cosmo,uvC(vec2(clamp(p.x,-.7,.7)*.7,CEN.y+(p.y+.4)*.25)),0.0).rgb;
	vec3 k=mix(KA,KB,smoothstep(-.55,.55,p.x));
	float at=exp(-length((p-vec2(0.,-.05))*vec2(.85,1.5))*1.25);
	col.rgb+=(k*.26+cs*.10)*at*aberto*(.85+.25*ns(vec2(T*6.,1.)))*longe;
	col.rgb+=mix(vec3(.9),k,.5)*.38*exp(-d*2.2)*exp(-du*5.);
}
vec2 uu=g/3.4+.5;
if(uu.x>0.&&uu.x<1.&&uu.y>0.&&uu.y<1.&&on>=0.){
	vec4 m=textureLod(rachas,uu,0.0);
	float fim_=fx>.05?1.:0., alc=on<.5?.42*ease3(du/.35):on<1.5?.42+.40*ease3(du/.35):on<2.5?.82+.42*ease3(du/.35):1.24+.46*ease3(du/.35);
	if(T>TF) alc=1.70;
	alc+=fim_*2.;
	float lar=(.16+.13*(on+min(du*3.,1.))/4.+fim_*.22)*(1.-smoothstep(FIMC-.6,FIMC+.9,T)*1.02), va=smoothstep(alc,alc-.30,d);
	float v1=lar*va*(.55+.45*smoothstep(1.7,.0,d));
	float s=max(m.r,m.g*(.50+.35*fim_)*step(1.5,on+fim_*3.));
	float px=.03;
	float ini=1.-v1*1.55*(.62+.76*ns(g*9.))-(ns(g*30.)-.5)*.10*step(.02,v1);
	float den=smoothstep(ini-px,ini+px,s)*step(.02,v1);
	vec4 m2=textureLod(rachas,uu+vec2(-.0016,.0040),0.0);
	float s2=max(m2.r,m2.g*(.50+.35*fim_)*step(1.5,on+fim_*3.));
	float par=den*(1.-smoothstep(ini-px,ini+px,s2));
	vec3 k=mix(KA,KB,smoothstep(-.30,.30,p.x+(ns(g*5.)-.5)*.3));
	vec3 cs=textureLod(cosmo,uvC(vec2(p.x*.62,CEN.y+p.y*.55+.12)),0.0).rgb;
	vec3 fundo=cs*(.55+.75*ns(g*7.+T*.4))+k*.22;
	float quente=exp(-du*1.8)+fim_*exp(-max(fx-.3,0.)*.75)*1.4;
	fundo=mix(fundo,mix(k,vec3(1.),.72),clamp(quente*.60*smoothstep(ini+.05,1.05,s),0.,1.));
	float hal=smoothstep(ini-.55,ini,s)*va*step(.02,v1);
	over(col,vec3(0.),.55*hal*(1.-den));
	col.rgb+=k*pow(hal,2.5)*(.16+.40*quente)*(1.-den);
	over(col,fundo,den);
	over(col,fundo*.18+k*.10,par*.85);
	float bor=smoothstep(.06,.0,abs(s-ini))*va*step(.02,v1);
	col.rgb+=mix(k,vec3(1.),.35)*bor*.28*(.4+quente);
}
{
	vec3 k=mix(KA,KB,smoothstep(-.35,.35,p.x));
	float n=.55+.8*ns(dir*6.+T*3.);
	col.rgb+=mix(k,vec3(1.),.45)*pow(anda,3.)*.55*n+k*anda*.10;
}
	COLOR = col;
	COLOR *= borda_fina(UV);
}
