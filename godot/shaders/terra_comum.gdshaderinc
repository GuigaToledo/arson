// Base das magias de Terra, gerada da prévia aprovada (prompts/previa-terra-isometrico.html).
// Usa o ruído da base do Fogo. Saída pré-multiplicada: over() pinta por cima, soma() acrescenta brilho.
#include "res://shaders/fogo_comum.gdshaderinc"
uniform sampler2D rochas : filter_linear, repeat_disable;     // 4x4: matacões, espigões, laje, punhado
uniform sampler2D pecas : filter_linear, repeat_disable;      // espada ou mãos
uniform vec2 grade = vec2(4.0, 3.0);
// tempo da prévia a partir do tempo do jogo: corre a "vel" até "virada" segundos, depois a 1x
uniform float vel = 1.0;
uniform float ini_t = 0.0;
uniform float virada = 0.0;
#define T (t < virada ? ini_t + t * vel : ini_t + virada * vel + (t - virada))
float pixel() { return 0.8 / u; }
float agora() { return t; }
float ease(float x){x=clamp(x,0.,1.);return 1.-pow(1.-x,3.);}
float seg(float a,float b){return clamp((T-a)/(b-a),0.,1.);}
mat2 rot(float a){return mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));}
vec2 plano(vec2 p,vec2 c){ return (p-c)*vec2(1.,2.); }
// ----- areia em cel shading: três tons, filetes no sentido do fluxo e grãos -----
vec3 tomAreia(float l){
  vec2 gp=floor((vp+vec2(T*31.,-T*47.))/2.);          // grão que anda junto com a areia
  float g=hash(gp), g2=hash(gp*.37+11.);
  l+=(g-.5)*.2;
  vec3 c=mix(vec3(.17,.095,.045),vec3(.40,.25,.11),smoothstep(.27,.37,l));
  c=mix(c,vec3(.67,.49,.22),smoothstep(.52,.62,l));
  c=mix(c,vec3(.86,.70,.38),smoothstep(.79,.88,l));
  c*=.84+.32*g;
  c=mix(c,vec3(.10,.05,.02),step(.92,g2)*.7);                       // torrões
  c=mix(c,vec3(.97,.84,.52),step(g2,.06)*.8);                       // grãos claros
  return c;
}

// rochas pintadas na folha uPedra: 0-3 matacões, 4-5 espigões, 6 laje, 7 pedregulhos
void pedra(inout vec4 sai_,vec2 p,vec2 c,vec2 tam,float ang,float tipo,float alfa){
  if(alfa<=0.||tam.x<.003) return;
  vec2 q=p-c; if(dot(q,q)>dot(tam,tam)*2.6) return;
  vec2 uu=rot(ang)*q/tam/2.3;
  if(abs(uu.x)>.5||abs(uu.y)>.5) return;
  float tk=mod(floor(tipo+.5),8.);
  vec4 f=texture(rochas,(vec2(mod(tk,4.),floor(tk/4.))+uu+.5)*.25);
  { float a_=f.a*alfa; sai_.rgb=sai_.rgb*(1.-a_)+f.rgb*vec3(.98,.74,.48)*a_; sai_.a=sai_.a*(1.-a_)+a_; }
}
// sombra chata no chão debaixo de algo no ar
void sombraP(inout vec4 sai_,vec2 p,vec2 c,float r,float f){ over(sai_,vec3(0.0),1.0-(1.-f*smoothstep(1.,.3,length((p-c)/vec2(r,r*.45))))); }
// espigão de pedra que brota do chão: k = quanto já saiu
void espigao(inout vec4 sai_,vec2 p,vec2 pe,float alt,float larg,float inclina,float k,float alfa,float tipo){
  if(k<=0.||alfa<=0.) return;
  alt*=1.35; larg*=1.75;
  float a=alt*k;
  vec2 q=p-pe; if(abs(q.x)>larg*2.+alt*.5||q.y<-.03||q.y>alt*1.15) return;
  q.x-=inclina*q.y;
  if(q.y<-.012*noise(vec2(q.x*90.,1.))) return;
  vec2 uu=vec2(q.x/larg/2.3,(q.y-a*.5)/(alt*.5)/2.3);
  uu.y+=(alt-a)*.0;
  if(abs(uu.x)>.5||abs(q.y/alt-.5*k)>.62) return;
  uu.y=((q.y-a+alt*.5)/(alt*.5))/2.3;
  if(abs(uu.y)>.5) return;
  float tk=mod(floor(tipo+.5),2.)+4.;
  vec4 f=texture(rochas,(vec2(mod(tk,4.),1.)+uu+.5)*.25);
  { float a_=f.a*alfa; sai_.rgb=sai_.rgb*(1.-a_)+f.rgb*vec3(.98,.74,.48)*a_; sai_.a=sai_.a*(1.-a_)+a_; }
  pedra(sai_,p,pe+vec2(-larg*.8,.004),vec2(larg*.75,larg*.55)*k,1.,0.,alfa);
  pedra(sai_,p,pe+vec2(larg*.85,-.006),vec2(larg*.65,larg*.48)*k,4.,3.,alfa);
}
// monte de terra revirada
void monte(inout vec4 sai_,vec2 p,vec2 c,float r,float forca,float s){
  if(forca<=0.||r<.012) return;
  vec2 q=(p-c)/vec2(r,r*.5); float d=length(q); if(d>2.2) return;
  vec2 g=(p-c)/(r*.19); g.y*=1.7; vec2 id=floor(g), f=fract(g)-.5; float h=hash(id+s);
  if(d>.9&&d<2.1&&h>.68){ f+=(vec2(hash(id+1.),hash(id+2.))-.5)*.3; float tam=(.17+.25*hash(id+3.))*(2.1-d);
    float m=tam-length(f)-(noise(g*3.)-.5)*.18;
    over(sai_,mix(vec3(.045,.028,.018),vec3(.34,.23,.14),clamp(.45+f.y*1.6-f.x*.6,0.,1.))*(.6+.8*noise(g*5.)),smoothstep(-.03,.03,m)*forca); }
  float borda=1.15+(noise(vec2(atan(q.y,q.x)*4.,s))-.5)*.55+(noise(q*5.+s)-.5)*.3;
  if(d>borda) return;
  float torrao=noise(q*vec2(6.,4.5)+s), alto=sin(3.1416*clamp((d-.25)/(borda-.25),0.,1.));
  float luz=clamp(alto*.55+(torrao-noise(q*vec2(6.,4.5)+s+vec2(.25,-.4)))*2.2+q.y*.2,0.,1.);
  vec3 c_=mix(vec3(.035,.022,.015),vec3(.36,.25,.15),luz)*(.55+.9*noise(q*17.+s));
  c_=mix(c_,vec3(.008,.004,.002),smoothstep(.62,.22,d));
  over(sai_,c_,smoothstep(borda,borda-.1,d)*forca);
}
// fenda que abre o chão de a até b: paredes com estratos, escuro no fundo, lascas na beirada
void fenda(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float larg,float ate,float forca,float s){
  if(forca<=0.||ate<=0.) return;
  vec2 A=a*vec2(1.,2.), B=b*vec2(1.,2.), q=p*vec2(1.,2.);
  vec2 ab=B-A; float L=length(ab); if(L<.02) return; vec2 d=ab/L, w=q-A;
  float x=dot(w,d), y=dot(w,vec2(-d.y,d.x));
  float fimX=L*ate; if(x<-.03||x>fimX+.05||abs(y)>larg*5.+.1) return;
  float serra=(noise(vec2(x*9.,s))-.5)*larg*2.6+(noise(vec2(x*27.,s+3.))-.5)*larg*.9+(noise(vec2(x*80.,s+7.))-.5)*larg*.35;
  float v=y-serra, av=abs(v);
  float meia=larg*smoothstep(-.02,.1,x)*smoothstep(fimX+.02,fimX-.16,x)*(.6+.8*noise(vec2(x*6.,s+11.)));
  float px=pixel()*1.6;
  // beirada levantada e rachaduras para os lados
  float t1=x-av*.8+(noise(vec2(av*40.,s))-.5)*.03;
  float cel=abs(fract(t1*9.+(v>0.?.5:0.))-.5)/9.;
  float lim=meia*3.2+.02;
  if(av<lim) over(sai_,vec3(.02,.012,.007),smoothstep(.005,.001,cel)*(1.-av/lim)*forca);
  float borda=smoothstep(meia+.03,meia,av);
  over(sai_,vec3(.36,.27,.17)*(.55+.9*noise(q*46.)),borda*(1.-step(av,meia))*forca*.75);
  if(av>meia+px||meia<=0.) return;
  float fundo=clamp((v/max(meia,.001)+1.)*.5,0.,1.);              // parede de lá (em cima) aparece
  float est=noise(vec2(x*5.,fundo*13.+noise(vec2(x*22.,s))*1.6));
  vec3 parede=mix(vec3(.11,.065,.035),vec3(.42,.3,.17),est)*(.6+.8*noise(q*70.));
  vec3 c=mix(vec3(.012,.006,.003),parede*1.25,smoothstep(.4,1.,fundo+(noise(vec2(x*31.,s))-.5)*.3));
  c+=vec3(.55,.42,.24)*smoothstep(.93,1.,fundo)*.6;
  c=mix(c,vec3(.02,.01,.004),smoothstep(.12,0.,fundo));
  over(sai_,c,smoothstep(meia+px,meia-px,av)*forca);
}

// rachaduras saindo de um centro, um ramo por setor
void rachas(inout vec4 sai_,vec2 p,vec2 c,float r,float forca,float s){
  if(forca<=0.||r<.02) return;
  vec2 q=plano(p,c); float dq=length(q); if(dq>r*1.4) return;
  float solo=smoothstep(r,r*.3,dq+(fbm(q*13.+s)-.5)*r*.9);
  over(sai_,mix(vec3(.08,.055,.035),vec3(.22,.16,.095),noise(q*46.)),solo*forca*.6);
  float setor=floor((atan(q.y,q.x)+3.14159)/.698);
  float an=(setor+.5)*.698-3.14159+(hash(vec2(setor,s))-.5)*.3;
  vec2 e=vec2(cos(an),sin(an));
  float uu=dot(q,e), v=dot(q,vec2(-e.y,e.x)); float L=r*(.8+.55*hash(vec2(setor,s+1.)));
  if(uu<0.||uu>L) return;
  v-=(noise(vec2(uu*24.,setor+s))-.5)*.06+(noise(vec2(uu*80.,setor))-.5)*.015;
  float w=.013*(1.-uu/L)+.0012;
  over(sai_,vec3(.52,.37,.18),smoothstep(w*2.4,w*1.2,abs(v+w))*forca*.85);
  over(sai_,vec3(.028,.014,.006),smoothstep(w*1.7,w*.5,abs(v))*forca);
  float g=smoothstep(.003,.0007,abs(fract((uu-abs(v)*.8)*13.)-.5)/13.)*smoothstep(r*.22*(1.-uu/L),0.,abs(v));
  over(sai_,vec3(.05,.026,.01),g*forca*.9);
}
// poeira grossa com grãos
void po(inout vec4 sai_,vec2 p,vec2 c,float rx,float ry,float forca,float s){
  if(forca<=0.||rx<.01) return;
  vec2 q=(p-c)/vec2(rx,ry); float d=length(q); if(d>1.9) return;
  vec2 w=vec2(fbm(q*2.+s-T*.7),fbm(q*2.+s+5.+T*.4))-.5;
  float n=fbm(q*3.+w*3.+s), dens=(1.-d)+(n-.5)*2.5;
  float alto=fbm(q*3.+w*3.+s+vec2(.12,-.18));
  vec3 c_=mix(vec3(.2,.15,.1),vec3(.74,.62,.45),clamp(.5+(n-alto)*3.5+q.y*.3,0.,1.));
  over(sai_,c_,smoothstep(-.2,.8,dens)*forca*.82);
  vec2 g=p*95.+vec2(-T*3.,T*5.); vec2 id=floor(g), f=fract(g)-.5;
  over(sai_,vec3(.5,.38,.24),smoothstep(.3,.05,length(f))*step(.85,hash(id+s))*smoothstep(-.9,.3,dens)*forca);
}
// pedras arremessadas de um golpe
void estouroPedra(inout vec4 sai_,vec2 p,vec2 c,float tk,float e,float s,int n){
  if(tk<0.||tk>1.3) return;
  float f=1.-smoothstep(.8,1.25,tk);
  for(int i=0;i<16;i++){ if(i>=n) break;
    float fi=float(i)+s, an=float(i)*2.399+hash(vec2(fi,1.)), v=(.18+.45*hash(vec2(fi,2.)))*e;
    vec2 o=c+vec2(cos(an)*v,sin(an)*v*.55+(.35+.5*hash(vec2(fi,3.)))*e)*tk+vec2(0.,-1.5*tk*tk*e);
    o.y=max(o.y,c.y+sin(an)*v*.55*tk-.1*e+.012*abs(sin(tk*14.+fi))*f);
    float r=(.012+.03*hash(vec2(fi,4.))*hash(vec2(fi,5.)))*e;
    pedra(sai_,p,o,vec2(r),an+tk*(6.+hash(vec2(fi,6.))*8.),mod(fi,4.),f); }
}
// corpo de um jorro: d = distância ao eixo, v = lado (-1..1), ao = comprimento percorrido
void jorro(inout vec4 sai_,vec2 p,float d,float v,float ao,float w,float alfa){
  if(alfa<=0.||w<.002||d>w*2.4) return;
  float n=fbm(vec2(ao*15.-T*4.5,v*2.2));
  float dn=d+(fbm(vec2(ao*22.-T*6.,v*5.+3.))-.5)*w*1.5;
  float m=smoothstep(w+.006,w-.002,dn);
  float fios=noise(vec2(ao*9.-T*5.,v*6.+n*3.));
  float l=.5+v*.33+(n-.5)*1.1+(fios-.5)*.5;
  vec3 c=tomAreia(l);
  c=mix(c,vec3(.16,.08,.03),smoothstep(w*.55,w,dn)*step(v,0.)*.85);
  over(sai_,c,m*alfa);
  vec2 g=p*120.+vec2(-T*9.,T*4.); vec2 id=floor(g), f=fract(g)-.5;
  f+=(vec2(hash(id+3.),hash(id+7.))-.5)*.75;
  float gr=smoothstep(.1+.22*hash(id+9.),.04,length(f))*step(.9,hash(id));
  over(sai_,vec3(1.,.82,.48),gr*smoothstep(w*2.3,w*.9,d)*alfa*(1.-m*.6));
}
// jorro numa curva a-b-c, da fração "de" até "ate", afinando na ponta
void rio(inout vec4 sai_,vec2 p,vec2 a,vec2 b,vec2 c,float w,float de,float ate,float alfa){
  if(alfa<=0.||ate<=de) return;
  vec2 lo=min(a,min(b,c))-w*3., hi=max(a,max(b,c))+w*3.; if(p.x<lo.x||p.y<lo.y||p.x>hi.x||p.y>hi.y) return;
  float md=9., mv=0., ms=0.; vec2 ant=a;
  for(int i=1;i<=14;i++){ float f=float(i)/14.; vec2 q=mix(mix(a,b,f),mix(b,c,f),f);
    vec2 e=q-ant, w_=p-ant; float h=clamp(dot(w_,e)/max(dot(e,e),1e-5),0.,1.); float d=length(w_-e*h);
    float s_=f-(1.-h)/14.;
    if(d<md&&s_>=de&&s_<=ate){ md=d; ms=s_; mv=sign(e.x*w_.y-e.y*w_.x)*d; } ant=q; }
  if(md>8.) return;
  float larg=w*smoothstep(de-.01,de+.12,ms)*(.5+.5*smoothstep(ate,ate-.3,ms))*(.75+.5*noise(vec2(ms*7.-T*3.,1.)));
  jorro(sai_,p,md,clamp(mv/max(larg,.001),-1.,1.),ms,larg,alfa);
}
// casulo de areia que sobe pelo corpo e esmaga
void casulo(inout vec4 sai_,vec2 p,vec2 pe,float sobe,float aperta,float alfa){
  if(alfa<=0.||sobe<=0.) return;
  vec2 c=pe+vec2(0.,.175);
  vec2 q=(p-c)/vec2(.135*(1.-.28*aperta),.235*(1.-.07*aperta)); float r=length(q); if(r>1.6) return;
  float an=asin(clamp(q.x,-1.,1.));
  float faixa=q.y*3.6+an*1.6-T*3.+fbm(q*2.5+vec2(0.,-T))*2.;
  float borda=1.+(fbm(q*3.2+vec2(T*1.3,-T*2.))-.5)*.5+.07*sin(faixa*3.);
  float topo=-1.15+2.45*sobe+(fbm(vec2(q.x*3.5+T,T*2.))-.5)*.75;
  float m=smoothstep(borda+.03,borda-.03,r)*smoothstep(topo+.06,topo-.04,q.y);
  if(m<=0.) return;
  float z=sqrt(max(0.,1.-r*r*.85));
  float l=clamp(dot(normalize(vec3(q.x,q.y*.6,z)),normalize(vec3(-.5,.55,.65))),0.,1.)*.75+(fract(faixa/3.1416)-.5)*.42+(fbm(q*7.+vec2(-T*2.,0.))-.5)*.5+.08;
  vec3 cor_=tomAreia(l);
  cor_=mix(cor_,vec3(.14,.07,.03),smoothstep(.14,0.,abs(fract(faixa/3.1416)-.5)-.0)*.0+smoothstep(.09,0.,fract(faixa/3.1416))*.75);
  cor_+=vec3(1.,.8,.4)*smoothstep(.1,0.,abs(q.y-topo+.08))*step(sobe,.98)*.6;
  over(sai_,cor_,m*alfa);
}
// sumidouro: areia girando para dentro, visto em isométrico
void redemoinho(inout vec4 sai_,vec2 p,vec2 c,float r,float forca){
  if(forca<=0.||r<.03) return;
  vec2 q=plano(p,c); float d=length(q)/r; if(d>1.35) return;
  float an=atan(q.y,q.x), lg=log(d+.06);
  float faixa=an*3.+lg*7.+T*5.+fbm(q*7.)*2.2;
  float borda=1.+(noise(vec2(an*7.,T*1.5))-.5)*.14+(noise(vec2(an*19.,1.))-.5)*.08;
  float m=smoothstep(borda+.02,borda-.02,d); if(m<=0.) return;
  float sulco=sin(faixa);
  float l=.42+sulco*.24+(fbm(vec2(an*5.+lg*9.+T*4.,d*11.))-.5)*.7;
  vec3 cor_=tomAreia(l)*(.3+.72*smoothstep(.02,.75,d));
  cor_=mix(cor_,vec3(.03,.014,.006),smoothstep(.34,.02,d));
  cor_=mix(cor_,vec3(1.,.86,.55),smoothstep(.07,0.,abs(d-borda+.07))*.7);
  over(sai_,cor_,m*forca);
}



// quadro "idx" de uma folha de grade.x por grade.y; chao e espelha como na prévia
void peca(inout vec4 sai_,vec2 p,vec2 c,vec2 piv,float tam,float idx,float espelha,float alfa){
  if(alfa<=0.) return;
  vec2 q=(p-c)/tam; q.x*=espelha; vec2 w=vec2(piv.x+q.x,piv.y-q.y);
  if(w.x<0.||w.x>1.||w.y<0.||w.y>1.) return;
  float i=floor(idx+.5);
  vec4 f=texture(pecas,(vec2(mod(i,grade.x),floor(i/grade.x))+w)/grade);
  over(sai_,f.rgb*vec3(.98,.76,.50),f.a*alfa);
}


// grãos soltos em órbita
void graos(inout vec4 sai_,vec2 p,vec2 c,float R,float alt,float forca,float frente){
  if(forca<=0.) return;
  for(int i=0;i<18;i++){ float fi=float(i);
    float a=fi*2.399+T*(2.2+hash(vec2(fi,1.)));
    if((sin(a)<0.)!=(frente>.5)) continue;
    vec2 g=c+vec2(cos(a)*R*(1.05+.3*hash(vec2(fi,2.))), sin(a)*R*.5+alt*hash(vec2(fi,3.))+.02*sin(T*5.+fi));
    over(sai_,vec3(1.,.82,.48),smoothstep(.0055,.0015,length(p-g))*forca); }
}

void aura(inout vec4 sai_,vec2 p,vec2 c,float r,float f){
  if(f<=0.) return;
  float d=length(plano(p,c))/r;
  soma(sai_,(vec3(.24,.16,.055)*exp(-d*1.7)*.45+vec3(.4,.29,.12)*exp(-d*4.5)*.22)*f);
}
// grãos de areia saltando do chão
void faiscas(inout vec4 sai_,vec2 p,vec2 c,float rx,float alt,float f,float s){
  if(f<=0.||abs(p.x-c.x)>rx*1.2||p.y<c.y-rx||p.y>c.y+alt+rx) return;
  for(int i=0;i<34;i++){ float fi=float(i)+s;
    float fase=fract(T*(.5+.6*hash(vec2(fi,2.)))+hash(vec2(fi,3.)));
    float an=hash(vec2(fi,4.))*6.2832, ra=sqrt(hash(vec2(fi,5.)))*rx;
    float sobe=alt*4.*fase*(1.-fase)*(.4+.6*hash(vec2(fi,6.)));
    vec2 q=c+vec2(cos(an)*ra*(1.+fase*.4),sin(an)*ra*.45+sobe);
    float d=length((p-q)*vec2(1.,.85)), r=.0022+.0042*hash(vec2(fi,7.));
    vec3 cor_=mix(vec3(.22,.13,.05),vec3(.84,.66,.34),hash(vec2(fi,8.)));
    over(sai_,cor_,smoothstep(r,r*.5,d)*min(1.,f)); }
}
// anel de poeira correndo pelo chão
void anel(inout vec4 sai_,vec2 p,vec2 c,float tk,float alc){
  if(tk<0.||tk>.6) return;
  float k=tk/.6, r=alc*(1.-pow(1.-k,3.));
  vec2 q=plano(p,c); float d=length(q)-r;
  if(abs(d)>.12) return;
  float n=fbm(vec2(atan(q.y,q.x)*9.,d*40.-tk*9.));
  float m=smoothstep(.07*(1.-k*.4),0.,abs(d)+(n-.5)*.09)*(1.-k);
  over(sai_,tomAreia(.45+(n-.5)*.9),m*.9);
}
// rastro de poeira atrás de uma pedra
void rastro(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float w,float f){
  if(f<=0.) return;
  vec2 e=b-a, q=p-a; float h=clamp(dot(q,e)/max(dot(e,e),1e-5),0.,1.); float d=length(q-e*h);
  if(d>w*4.) return;
  float fios=fbm(vec2(h*11.-T*12.,(q.x*e.y-q.y*e.x)*120.));
  float m=smoothstep(w*(.4+1.4*h)*(.4+1.3*fios),0.,d)*h*f;
  over(sai_,tomAreia(.4+(fios-.5)*1.2),clamp(m,0.,.85));
}
// a terra que salta dos dois lados do corte
void corte(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float k,float alt,float f){
  if(f<=0.||k<=0.) return;
  float x=(p.x-a.x)/(b.x-a.x); if(x<-.04||x>k+.03) return;
  float y=p.y-(a.y+(b.y-a.y)*x); if(y<-.04||y>alt*2.2) return;
  float ponta=smoothstep(-.04,.1,x)*smoothstep(k+.03,k-.12,x);
  float raias=fbm(vec2(x*30.,y*9.-T*8.));
  float m=smoothstep(.05,.45,exp(-max(y,0.)/(alt*(.25+1.5*raias)))*(.3+raias)-.18)*smoothstep(-.03,.0,y);
  over(sai_,tomAreia(.35+raias*.55-y*.8),m*ponta*min(1.,f)*.92);
  soma(sai_,vec3(.55,.42,.2)*exp(-abs(y)*90.)*ponta*f*.7);
}
void brilho(inout vec4 sai_,vec2 p,vec2 c,float f){ soma(sai_,vec3(.12,.075,.02)*exp(-length((p-c)*vec2(.8,1.1))*3.)*f); }
uniform sampler2D selo_tex : filter_linear_mipmap, repeat_disable;   // canais: R = anel externo, G = estrelas do meio, B = mandala central
float aro_canal(vec2 q,float giro,int canal,float borrao){
  vec2 uv=rot(giro)*q*.5/1.04+.5;
  if(uv.x<0.||uv.x>1.||uv.y<0.||uv.y>1.) return 0.;
  vec4 a=texture(selo_tex,uv,borrao);
  return canal==0?a.r:canal==1?a.g:a.b;
}
// devolve x = traço nítido, y = halo
vec2 selo(vec2 q){
  float l=aro_canal(q,T*.35,0,0.)+aro_canal(q,-T*.6,1,0.)+aro_canal(q,T*1.15,2,0.);
  float h=aro_canal(q,T*.35,0,3.5)+aro_canal(q,-T*.6,1,3.5)+aro_canal(q,T*1.15,2,3.5);
  return vec2(min(l,1.),h);
}
void circulo(inout vec4 sai_,vec2 p,vec2 c,mat2 plan,float R,float forca){
  if(forca<=0.||R<=0.) return;
  R*=1.28;
  vec2 q=plan*(p-c)/R; float d=length(q);
  bool noChao=plan[0][1]==0.&&plan[1][0]==0.&&plan[1][1]==2.;
  if(d<1.9){
    float a=atan(q.y,q.x);
    vec2 l=selo(q);
    float varre=pow(.5+.5*sin(a*2.-T*5.+d*4.),8.);                 // luz correndo pelo desenho
    float pisca=.88+.12*sin(T*17.+d*30.);
    float disco=smoothstep(1.02,.85,d);
    // véu transparente com energia girando dentro
    float nev=fluxo(rot(d*2.5-T*.9)*q*2.6,vec2(T*.4,0.));
    soma(sai_,vec3(0.396,0.112,0.039)*disco*(.10+.35*smoothstep(.45,.8,nev))*forca);
    soma(sai_,vec3(0.720,0.260,0.070)*l.y*1.15*forca);
    over(sai_,mix(vec3(0.728,0.403,0.094),vec3(0.808,0.614,0.334),clamp(l.x*.75+varre,0.,1.)),clamp(l.x*(1.+varre*.4)*pisca,0.,1.)*forca*.95);
    soma(sai_,vec3(0.725,0.341,0.085)*(exp(-abs(d-1.02)*14.)*.35+exp(-d*d*9.)*.25)*forca);
    // labaredas finas só na beirada
    float lab=1.-abs(d-1.05)/.05+(fluxo(vec2(a*6.+T*2.,d*9.-T*3.),vec2(T,-T*2.))-.5)*3.2-.55;
    over(sai_,tomAreia(lab*.7+.2),smoothstep(0.,.1,lab)*forca*.75);
  }
  // colunas de luz subindo do círculo deitado
  if(noChao){
    float luzC=0.;
    for(int k=1;k<=18;k++){ float alt=float(k)*.011*(R/.26);
      vec2 qa=plan*(p-vec2(0.,alt)-c)/R; float da=length(qa);
      if(da<1.15){ float aa=atan(qa.y,qa.x);
        float facho=smoothstep(.45,.8,noise(vec2(aa*9.+T*.7,float(floor(T*2.))*.0)));
        luzC+=smoothstep(.09,0.,abs(da-.93))*facho*(1.-float(k)/19.); } }
    soma(sai_,vec3(0.730,0.372,0.100)*min(luzC*.13,.8)*forca);
  }
}
const mat2 DEITADO=mat2(vec2(1.,0.),vec2(0.,2.));
// recebe a direção do olhar na tela e devolve o plano do aro, sempre de frente para ela
// recebe a direção do olhar na tela e devolve o plano do aro, sempre de frente para ela
mat2 emPe(vec2 dirTela){
  vec2 g=normalize(vec2(dirTela.x,dirTela.y*2.));            // direção no chão
  vec2 uu=vec2(-g.y,g.x*.5), v=vec2(0.,.866);                 // lado do aro (no chão) e altura
  float det=uu.x*v.y; det=det<0.?min(det,-.12):max(det,.12);
  return mat2(vec2(v.y,-uu.y),vec2(0.,uu.x))/det;
}
