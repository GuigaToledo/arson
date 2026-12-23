// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// o céu de vidro, em 3D: u_modo 0 = buraco aberto (cosmo), 1 = preso e trincado, 2 = caco voando, 3 = lança.
// Os dados de cada vértice vêm numa textura (3 pontos por vértice), porque a malha 2D não leva atributos extras.
uniform sampler2D dados : filter_nearest, repeat_disable;
uniform sampler2D cosmo : filter_linear, repeat_disable;
uniform float t = 0.0;
uniform float u = 330.0;
uniform float u_modo = 0.0;
uniform vec3 KA = vec3(1.0, 0.34, 0.05);
uniform vec3 KB = vec3(0.42, 0.56, 1.0);
varying vec3 vN;
varying vec2 vO;
varying vec2 vPu;
varying float vE;
varying float vTipo;
varying float vR;
varying float vF;
varying float vM;
#define T t
const float T0 = 1.3, TF = 7.3, X = 7.68, FIMC = 10.6;
const vec2 PE = vec2(0.0, -0.40), CEN = vec2(0.0, 0.47);
float hh(float a){
	return fract(sin(a*127.1+3.7)*4375.5453);
}
mat3 gira3(vec3 e, float a) { e = normalize(e); float s = sin(a), c = cos(a), o = 1.0 - c; return mat3(vec3(o*e.x*e.x+c,o*e.x*e.y-e.z*s,o*e.z*e.x+e.y*s), vec3(o*e.x*e.y+e.z*s,o*e.y*e.y+c,o*e.y*e.z-e.x*s), vec3(o*e.z*e.x-e.y*s,o*e.y*e.z+e.x*s,o*e.z*e.z+c)); }
float hz(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float nz(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hz(i), hz(i + vec2(1.0, 0.0)), f.x), mix(hz(i + vec2(0.0, 1.0)), hz(i + vec2(1.0, 1.0)), f.x), f.y); }
vec2 uvC(vec2 p) { vec2 q = (p - CEN) / vec2(3.2, 2.0); return clamp(vec2(q.x + 0.5, 0.5 - q.y), 0.002, 0.998); }
void vertex() {
	ivec2 lu = ivec2((VERTEX_ID % 256) * 3, VERTEX_ID / 256);
	vec4 aA = texelFetch(dados, lu, 0), aB = texelFetch(dados, lu + ivec2(1, 0), 0), aC = texelFetch(dados, lu + ivec2(2, 0), 0);
vec2 c=aB.xy, v=aA.xy;
float r=aB.w, tipo=aA.w, idade=T-aC.w;
vTipo=tipo;
vE=aB.z;
vR=r;
vO=v;
vM=length((c-CEN)/vec2(1.05,.46));
vN=tipo>1.5?vec3(aC.xy,0.):vec3(0.,0.,tipo>.5?-1.:1.);
vF=1.;
vec3 P=vec3(v,0.);
bool some=false;
if(u_modo<.5){
	some=idade<0.||tipo>.5;
}
else if(u_modo<1.5){
	float tr=T-aC.z;
	some=idade>=0.||tr<0.;
	vF=smoothstep(0.,.10,tr)*(1.-smoothstep(9.8,10.6,T));
	vec2 d=(vec2(hh(r),hh(r+.3))-.5)*.010*vF;
	if(tipo>.5&&aA.z<0.) P.xy=v+(CEN-v)*.050*vF;
	P.xy+=d;
	P.z=aA.z<0.?-.3:0.;
}
else if(u_modo<2.5){
	bool ex=aC.w>X-.2;
	float vida=ex?.9+.7*hh(r+.2):.80+.45*hh(r+.9);
	some=idade<0.||idade>vida;
	float tt=idade;
	vec3 eixo=vec3(hh(r+.11)-.5,hh(r+.23)-.5,(hh(r+.37)-.5)*.6);
	float w=(2.+5.5*hh(r+.5))*(ex?1.6:1.);
	float amor=1.-exp(-tt*3.);
	mat3 G=gira3(eixo,w*tt*(hh(r+.7)<.5?-1.:1.));
	vec3 l=vec3(v-c,aA.z*.55);
	l=G*l;
	vN=G*vN;
	vec2 out_=normalize(c-CEN+vec2(.001,.0));
	vec2 cc=c;
	float ap;
	if(ex){
		vec2 dd=normalize(c-vec2(0.,-.1));
		cc+=dd*(1.5+1.6*hh(r+.6))*amor*.75+vec2(0.,-.55*tt*tt);
		ap=1.+(.15+.65*hh(r+.8))*amor;
	}
	else {
		cc+=(out_+vec2(sign(out_.x)*.55,.1))*(.14+.40*hh(r+.6))*amor+vec2(0.,.10*tt-1.05*tt*tt);
		ap=1.+(.05+.35*hh(r+.8))*amor;
	}
	P=vec3(cc+l.xy*ap,l.z*ap+.2+hh(r+.44)*.4);
	vF=smoothstep(vida,vida-.30,tt);
	if(!ex) P.xy=cc+l.xy*ap*mix(.25,1.,vF);
}
else {
	float tt=(T-aC.z)/aC.w;
	some=tt<0.||tt>1.;
	vec2 a=aC.xy, b=aB.xy;
	vec2 m=vec2(mix(a.x,b.x,.30),a.y+.06);
	float uu=tt, u2=max(0.,tt-.03);
	vec2 h=mix(mix(a,m,uu),mix(m,b,uu),uu*uu), g=mix(mix(a,m,u2),mix(m,b,u2),u2*u2);
	vec2 d=normalize(h-g+vec2(0.,-1e-4));
	float an=T*9.+r*20.;
	vec3 l=aA.xyz;
	float ca=cos(an), sa=sin(an);
	l=vec3(l.x*ca-l.z*sa,l.y,l.x*sa+l.z*ca);
	vec3 n=vec3(hh(floor(aA.w))-.5,.0,.0);
	float ang=(aA.w-10.)*1.0472;
	vec3 nn=normalize(vec3(cos(ang),.22*sign(aB.z>5.?1.:-1.),sin(ang)));
	nn=vec3(nn.x*ca-nn.z*sa,nn.y,nn.x*sa+nn.z*ca);
	vec2 e=vec2(-d.y,d.x);
	float s=(.6+.6*tt)*(.8+.5*hh(r));
	P=vec3(h+(e*l.x-d*l.y)*s,l.z*s+.5);
	vN=vec3(e*nn.x-d*nn.y,nn.z);
	vE=aB.z>5.?aB.z-10.:aB.z;
	vO=vec2(r>100.?1.:0.,0.);
}
	// sem profundidade no 2D: as faces de costas somem e cada caco, que é convexo, se desenha certo
	if (u_modo > 1.5 && vN.z <= 0.0) some = true;
	if (u_modo > 0.5 && u_modo < 1.5 && vTipo > 0.5 && vTipo < 1.5) some = true;
	// presos: a lateral só aparece quando o caco vizinho já caiu, e só a virada para o rasgo
	if (u_modo > 0.5 && u_modo < 1.5 && vTipo > 1.5 && (T < aB.z || dot(vN.xy, CEN - v) <= 0.0)) some = true;
	vPu = P.xy;
	VERTEX = some ? vec2(-99999.0) : vec2(P.x, -(P.y - PE.y)) * u;
}
void fragment() {
vec2 p=vPu;
vec3 k=mix(KA,KB,smoothstep(-.35,.35,vO.x));
vec3 col;
vec3 N=normalize(vN);
if(u_modo<.5){
	col=textureLod(cosmo,uvC(p),0.0).rgb*(1.-.45*smoothstep(X,X+.5,T));
	float fe=smoothstep(FIMC-.9+(1.-vM)*.8,FIMC-.6+(1.-vM)*.8,T);
	float bo=fe*(1.-fe)*4.;
	COLOR=vec4(col*(1.-fe)+mix(k,vec3(1.),.4)*bo*.8,1.-fe);
}
else {
	vec3 L=normalize(vec3(-.35,.75,.55));
	float br=clamp(fract(sin(vR*91.7)*43.),0.,1.);
	if(u_modo<1.5){
		if(vTipo>1.5){
			float lz=.5+.5*dot(N.xy,normalize(vec2(-.4,.8)));
			vec3 cs=textureLod(cosmo,uvC(p+N.xy*.10),0.0).rgb;
			col=mix(k*.18,mix(k,vec3(1.),.6),pow(lz,2.4))*.65+cs*.70;
			col+=vec3(1.)*smoothstep(.85,1.,nz(vec2(dot(p,vec2(-N.y,N.x))*60.,vR*50.)))*.5;
			{
				float a=vF*(1.-smoothstep(9.2,10.,T));
				COLOR=vec4(col*a,a);
			}
		}
		else {
			float inc=fract(vR*7.7);
			float a=.16*vF;
			col=vec3(.02,.02,.05)*a;
			float risco=smoothstep(.30,.0,abs(fract(dot(p,normalize(vec2(1.,.55+inc)))*1.6+inc*3.+T*.05)-.5)-.10*inc);
			col+=mix(vec3(.55,.65,.9),k,.45)*(.030+.085*inc*risco)*vF;
			col+=textureLod(cosmo,uvC(p*.8+vec2(inc-.5,fract(vR*29.1)-.5)*.3),0.0).rgb*.10*vF*inc;
			float e=vE;
			float lon=1.-smoothstep(.35,1.45,vM), fio_=.35+.65*nz(p*9.+inc*7.);
			col+=mix(k,vec3(1.),.35+.4*lon)*(smoothstep(.0052,.0010,e)*(.12+.88*lon)*fio_+exp(-e*55.)*.20*lon)*vF;
			COLOR=vec4(col,a);
		}
	}
	else {
		vec3 V=vec3(0.,0.,1.), Hh=reflect(-L,N);
		float sp=pow(max(dot(Hh,V),0.),22.), fre=pow(1.-abs(N.z),2.5);
		if(u_modo<2.5){
			if(vTipo>1.5){
				float lz=.35+.65*max(dot(N,L),0.);
				vec3 cs=textureLod(cosmo,uvC(CEN+N.xy*.7+(p-CEN)*.4),0.0).rgb;
				col=cs*1.15+k*.30*lz+vec3(1.)*(sp+.35*pow(lz,6.));
			}
			else {
				vec3 cena=vec3(.05,.045,.09), cs=textureLod(cosmo,uvC(CEN+N.xy*.75+(p-CEN)*.25),0.0).rgb;
				col=cena*1.5*(.5+.6*max(dot(N,L),0.))+cs*(.28+.9*fre)+vec3(1.,.97,.95)*sp*1.5+k*.06;
				col+=mix(k,vec3(1.),.6)*(smoothstep(.008,.001,vE)*1.0+exp(-vE*60.)*.28);
			}
		}
		else {
			float fac=.25+.9*max(dot(N,L),0.);
			vec3 cs=textureLod(cosmo,uvC(CEN+N.xy*.6),0.0).rgb;
			vec3 kk=vO.x<.5?KA:KB;
			col=kk*fac*.85+cs*.45+mix(kk,vec3(1.),.7)*(sp*1.4+fre*.7)+vec3(1.)*smoothstep(.16,.02,vE)*.55;
		}
		float fx=T-X;
		float fl=step(0.,fx)*exp(-max(fx,0.)*5.5);
		col=mix(col,vec3(1.,.985,.96),clamp(fl,0.,1.));
		float a=vF*(u_modo<2.5?(vTipo>1.5?.90:clamp(.50+.5*fre+smoothstep(.012,.002,vE)+sp,0.,1.)):1.);
		COLOR=vec4(col*a,a);
	}
}
}
