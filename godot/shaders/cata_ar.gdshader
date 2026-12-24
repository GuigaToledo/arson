// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/cata_comum.gdshaderinc"
// raio que o mago lança, brilho do rasgo e, no fim, os elementos virando uma esfera só
void orbe(inout vec4 col,vec2 p,vec2 O,float R,float br){
	vec2 q=(p-O)/R;
	float r=length(q);
	if(r>2.2) return;
	vec3 k=ladoK(q.x*.3);
	col.rgb+=k*exp(-max(r-.9,0.)*3.2)*.75*br;
	float an=atan(q.y,q.x), co=fb3(vec2(an*1.6+r*3.-T*3.,r*2.-T*2.));
	float bd=1.+(co-.5)*.34;
	if(r<bd){
		float z=sqrt(max(1.-r*r/(bd*bd),0.));
		float g=T*3.4+2.6*(1.-r);
		vec2 w=rot(g)*q/(.45+.75*z);
		float n=fb(w*2.1+vec2(T*.5,0.)), n2=1.-abs(2.*fb(w*3.4+n*2.+4.)-1.);
		float la=smoothstep(-.10,.10,(rot(g*.8)*q).x+(n-.5)*.9);
		float v=.16+n*.42+n2*n2*.38+(1.-z)*.42*br-.10;
		vec3 c=mix(tinta(CL*2.,v),tinta(CL*2.+1.,v),la);
		c+=vec3(1.)*exp(-abs((rot(g*.8)*q).x+(n-.5)*.9)*16.)*.6;
		over(col,c,smoothstep(bd,bd-.10,r));
		over(col,vec3(1.,.99,.96),clamp(br-1.,0.,1.)*smoothstep(1.,.3,r));
	}
}
void torrente(inout vec4 col,vec2 p,float lado,float f,vec3 k,vec2 O){
	if(f<=0.) return;
	for(int i=0;i<3;i++){
		float fi=float(i);
		vec2 a=CEN+vec2(lado*(.95-.12*fi),.26-.26*fi), q=p-O;
		float r=length(q), an=atan(q.y,q.x*lado);
		float az=atan(a.y-O.y,(a.x-O.x)*lado)+1.5*exp(-r*3.2)*(fi<1.5?1.:-1.);
		float dl=(an-az)*r;
		float w=(.020+.075*r)*f;
		float n=fb3(vec2(r*7.+T*7.,an*4.+fi*9.)), h=(w-abs(dl+(n-.5)*.10))/w;
		float m=smoothstep(1.15,.75,r)*smoothstep(.0,.06,r);
		col.rgb+=k*exp(-abs(dl)/w)*.38*m*f;
		vec3 z=mix(k*.75,k,smoothstep(0.,.3,h));
		z=mix(z,mix(k,vec3(1.),.8),smoothstep(.35,.85,h+(ns(vec2(r*30.+T*24.,dl*70.))-.5)*.5));
		over(col,z,smoothstep(0.,.18,h)*m*.92*min(1.,f*1.5));
	}
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u + PE;
	vec4 col = vec4(0.0);
	float du = desdeOnda(), fim = smoothstep(TF - 1.25, TF - 0.35, T);
float nasce=smoothstep(.45,T0,T)*(1.-smoothstep(T0,T0+.25,T));
if(nasce>0.){
	vec2 q=p-CEN;
	float r=length(q);
	col.rgb+=mix(ladoK(q.x),vec3(1.),.6)*(exp(-r*(26.-12.*nasce))*1.3+exp(-abs(q.y)*90.-abs(q.x)*5.)*.7+exp(-abs(q.x)*90.-abs(q.y)*7.)*.5)*nasce;
	vec2 m=PE+vec2(.045,.275);
	vec2 d=normalize(CEN-m), z=p-m;
	float x=dot(z,d), y=dot(z,vec2(-d.y,d.x)), al=length(CEN-m)*seg(.55,.95);
	if(x>0.&&x<al){
		float w=.006+.004*ns(vec2(x*20.-T*30.,1.));
		col.rgb+=ladoK(sin(x*22.-T*20.)*.3)*exp(-abs(y)/w*.8)*.9*nasce;
		col.rgb+=vec3(1.)*smoothstep(w,.0,abs(y))*nasce;
	}
}
col.rgb+=mix(ladoK(p.x),vec3(1.),.55)*exp(-length((p-CEN)*vec2(.8,1.4))*2.4)*exp(-du*7.)*.75;
if(fim>0.&&T<TF){
	float cai=seg(TF-.17,TF);
	cai*=cai;
	vec2 O=mix(CEN+vec2(0.,-.10),PE+vec2(0.,.02),cai);
	float f=fim*(1.-seg(TF-.42,TF-.20));
	torrente(col,p,-1.,f,KA,O);
	torrente(col,p,1.,f,KB,O);
	vec2 q=p-O;
	float r=length(q);
	over(col,vec3(0.),.45*fim*smoothstep(.1,.5,r)*smoothstep(1.7,.6,r)*smoothstep(1.0, 0.45, length(UV * 2.0 - 1.0)));
	col.rgb+=mix(ladoK(q.x),vec3(1.),.35)*exp(-r*(6.+10.*seg(TF-.42,TF-.2)))*fim*.6;
	orbe(col,p,O,(.03+.22*fim)*(1.-.86*seg(TF-.42,TF-.20)),1.+.9*seg(TF-.42,TF-.2));
	col.rgb+=vec3(1.)*exp(-r*70.)*fim*1.2;
	if(cai>0.) col.rgb+=vec3(1.)*smoothstep(.012,.0,abs(q.x))*smoothstep(0.,.02,q.y)*step(q.y,CEN.y-O.y);
}
	COLOR = col * borda_quadro(UV);
}
