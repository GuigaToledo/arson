// Base das magias de Raio, gerada da prévia aprovada (prompts/previa-raio-isometrico.html).
// Usa o ruído da base do Fogo. Saída pré-multiplicada: over() pinta por cima, soma() acrescenta brilho.
#ifndef COM_VENTO      // primvento_comum junta as duas bases: estas quatro linhas já vieram do Vento
#include "res://shaders/fogo_comum.gdshaderinc"
#define T t
mat2 rot(float a) { return gira(-a); }
vec2 plano(vec2 p, vec2 c) { return (p - c) * vec2(1.0, 2.0); }
#endif
// ===== matéria do raio: descargas ramificadas, figuras de Lichtenberg, plasma =====
const vec3 CLARAO=vec3(.95,.96,1.);
const vec3 VIOLETA=vec3(.48,.36,1.);
const vec3 AZUL=vec3(.25,.55,1.);
float linha1(float x){ float i=floor(x); return mix(hash(vec2(i,3.1)),hash(vec2(i+1.,3.1)),x-i)-.5; }
// desvio em zigue-zague: três escalas de quinas
float quebra(float x,float s){ return linha1(x*13.+s)+linha1(x*31.+s*3.)*.45+linha1(x*77.+s*7.)*.2+linha1(x*210.+s*11.)*.095; }
// pinta uma descarga a partir da distância até o fio, com borda de um pixel
float pixel(){ return 0.8/u; }
void fio(inout vec4 sai_,float d,float w,float forca){
  float px=pixel(); w=max(min(w,.0032)+max(w-.0032,0.)*.48,px*.55);   // os grossos afinam mais
  if(d>w*16.+.06) return;
  float apaga=smoothstep(w*16.+.06,w*8.+.02,d);
  soma(sai_,vec3(.20,.08,.85)*exp(-d/(w*3.2+.006))*.30*forca*apaga);     // halo azul-violeta
  soma(sai_,vec3(.55,.18,1.)*exp(-d/(w*.8+px))*.55*forca);                // coroa violeta
  over(sai_,vec3(.62,.30,1.),smoothstep(w*1.7+px,w*1.7-px,d)*forca*.85);
  over(sai_,vec3(.60,.82,1.),smoothstep(w*1.1+px,w*1.1-px,d)*forca);
  over(sai_,vec3(1.),smoothstep(w*.6+px*.7,w*.6-px*.7,d)*forca);
}
// descarga entre dois pontos, presa nas pontas
void descarga(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float w,float amp,float forca,float s){
  if(forca<=0.) return;
  vec2 ab=b-a; float L=length(ab); if(L<.01) return; vec2 d=ab/L, q=p-a;
  float x=dot(q,d), y=dot(q,vec2(-d.y,d.x));
  float k=clamp(x/L,0.,1.);
  if(abs(y)>amp*1.3+w*30.||x<-w*20.||x>L+w*20.) return;
  float pino=smoothstep(0.,.12,k)*smoothstep(1.,.88,k);
  float o=quebra(x,s)*amp*pino;
  float incl=(quebra(x+.004,s)-quebra(x,s))*amp*pino/.004;
  float dist=abs(y-o)/sqrt(1.+incl*incl*.6);
  dist=max(dist,max(-x,x-L));
  float ry=y-o, cel=floor(x*75.), uu=fract(x*75.+hash(vec2(cel,s)));
  if(hash(vec2(cel,s+1.))>.45&&abs(ry)<.03&&x>0.&&x<L){
    float lado=hash(vec2(cel,s+2.))<.5?-1.:1., comp=.008+.024*hash(vec2(cel,s+3.));
    float v=ry*lado;
    if(v>0.&&v<comp) dist=min(dist,abs(uu/75.-v*.9-linha1(v*260.+cel)*.006)*.75+w*(.55+.5*v/comp)); }
  fio(sai_,dist,w*(1.-.35*k*(1.-pino)),forca);
}
float quina(float x,float s){ return linha1(x*42.+s)+linha1(x*125.+s*3.)*.45; }
void raio(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float w,float amp,float forca,float s){
  if(forca<=0.) return;
  vec2 ab=b-a; float L=length(ab); if(L<.02) return; vec2 d=ab/L, q=p-a;
  float x=dot(q,d), y=dot(q,vec2(-d.y,d.x));
  float alc=amp+.16; if(x<-.04||x>L+.03||abs(y)>alc) return;
  float pisca=floor(T*16.)*7.31+s, k=clamp(x/L,0.,1.);
  forca*=smoothstep(-.04,0.,x)*smoothstep(L+.03,L,x)*smoothstep(alc,alc*.6,abs(y));
  float dt=max(abs(y-quebra(x,pisca)*amp*smoothstep(0.,.12,k)*smoothstep(1.,.88,k))*.8,max(-x,x-L));
  float galho=1e3;
  for(int j=0;j<3;j++){
    float n=floor(x/.07)-float(j); if(n<0.) continue;
    float x0=(n+hash(vec2(n,pisca)))*.07, uu=x-x0, len=.05+.12*hash(vec2(n,pisca+2.));
    if(x0>L*.92||uu<0.||uu>len) continue;
    float lado=hash(vec2(n,pisca+4.))<.5?-1.:1., k0=x0/L;
    float yb=quebra(x0,pisca)*amp*smoothstep(0.,.12,k0)*smoothstep(1.,.88,k0)
      +lado*(.4+hash(vec2(n,pisca+6.)))*uu+(quina(uu,n*9.+pisca)-quina(0.,n*9.+pisca))*.03;
    galho=min(galho,abs(y-yb)*.68+uu/len*w*.45); }
  fio(sai_,galho,w*.2,forca*.85);
  fio(sai_,dt,w*(1.-.3*k),forca);
}
// feixe de raios saindo de um centro, todos numa passada
void estrelaRaios(inout vec4 sai_,vec2 p,vec2 c,float r0,float r1,float quantos,float w,float forca,float s){
  if(forca<=0.) return;
  vec2 q=p-c; float r=length(q); if(r<r0*.8||r>r1*1.25) return;
  float passo=6.2832/quantos, a=atan(q.y,q.x)+s*.37, sec=floor(a/passo);
  float fim=r1*(.55+.55*hash(vec2(sec,s))); if(r>fim) return;
  float meio=(sec+.5+(hash(vec2(sec,s+1.))-.5)*.5)*passo;
  float d=abs((a-meio)*r-quebra(r,sec*5.+s)*.07*smoothstep(r0,r0+.06,r));
  fio(sai_,d+smoothstep(fim*.7,fim,r)*w,w*(1.-.5*smoothstep(r0,fim,r)),forca*smoothstep(r0*.8,r0,r)*smoothstep(fim,fim*.8,r));
}
float serra(float x,float s){ return linha1(x*16.+s)+linha1(x*41.+s*3.)*.42+linha1(x*103.+s*7.)*.19+linha1(x*240.+s*13.)*.095+linha1(x*560.+s*19.)*.045; }
void raioReal(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float w,float amp,float forca,float s){
  if(forca<=0.) return;
  vec2 ab=b-a; float L=length(ab); if(L<.02) return; vec2 d=ab/L, q=p-a;
  float x=dot(q,d), y=dot(q,vec2(-d.y,d.x));
  if(x<-.04||x>L+.03||abs(y)>.4) return;
  float k=clamp(x/L,0.,1.);
  float tronco=serra(x,s)*amp*smoothstep(0.,.1,k)*smoothstep(1.,.9,k);
  float r=y-tronco;
  float dt=max(abs(r)*.82,max(-x,x-L));
  float grosso=1e3, fino=1e3;
  float c=.062;
  for(int j=0;j<3;j++){
    float n=floor(x/c)-float(j); if(n<0.) continue;
    float x0=(n+hash(vec2(n,s)))*c; if(x0>L*.93) continue;
    float uu=x-x0, len=(.07+.17*hash(vec2(n,s+2.)))*(1.-.45*x0/L);
    if(uu<0.||uu>len) continue;
    float lado=hash(vec2(n,s+4.))<.5?-1.:1., incl=.45+.95*hash(vec2(n,s+6.));
    // o galho nasce no tronco: desconta o desvio do próprio tronco na raiz
    float raiz=serra(x0,s)*amp*smoothstep(0.,.1,x0/L)*smoothstep(1.,.9,x0/L);
    float yb=raiz+lado*incl*uu+(quina(uu,s+n*9.)-quina(0.,s+n*9.))*.036;
    float resto=1.-uu/len;
    grosso=min(grosso,abs(y-yb)*.66+(1.-resto)*w*.55);
    // raminhos saindo do galho
    float c2=.028, ry=y-yb;
    for(int i=0;i<2;i++){ float m=floor(uu/c2)-float(i); if(m<0.) continue;
      float u0=(m+hash(vec2(m,n+s)))*c2, v=uu-u0, len2=(.02+.05*hash(vec2(m,n+7.)))*resto+.008;
      if(v<0.||v>len2) continue;
      float l2=hash(vec2(m,n+3.))<.5?-1.:1.;
      float yr=l2*(.6+.9*hash(vec2(m,n+5.)))*v+(quina(v*1.7,m*4.+n)-quina(0.,m*4.+n))*.016;
      fino=min(fino,abs(ry-yr)*.66+v/len2*w*.3); }
  }
  forca*=smoothstep(-.04,0.,x)*smoothstep(L+.03,L,x)*smoothstep(.4,.22,abs(y));
  soma(sai_,vec3(.25,.1,.9)*exp(-dt/(w*5.+.008))*.2*forca*smoothstep(.2,.08,dt));
  { float cel=floor(x*90.), uu=fract(x*90.+hash(vec2(cel,s+8.)));
    float lado=hash(vec2(cel,s+9.))<.5?-1.:1., v=r*lado, comp=.008+.026*hash(vec2(cel,s+10.));
    if(v>0.&&v<comp&&x>0.&&x<L&&hash(vec2(cel,s+11.))>.35) fino=min(fino,abs(uu/90.-v*.85-linha1(v*280.+cel)*.006)*.75+v/comp*w*.25); }
  fio(sai_,fino,w*.09,forca*.8);
  fio(sai_,grosso,w*.24,forca*.95);
  fio(sai_,dt,w*(.95-.4*k),forca);
}
// clarão rente ao chão onde o raio bate
void estalo(inout vec4 sai_,vec2 p,vec2 c,float forca){
  if(forca<=0.) return;
  vec2 q=p-c;
  soma(sai_,vec3(.85,.6,1.)*exp(-abs(q.y)*70.)*exp(-abs(q.x)*9.)*forca*.9);
  soma(sai_,vec3(.55,.35,1.)*exp(-length(q*vec2(1.,3.2))*11.)*forca*.8);
  over(sai_,CLARAO,smoothstep(.04,.0,length(q*vec2(1.,3.)))*forca);
}
// cores do calor: 1 = branco quente, 0 = brasa quase apagada
vec3 brasa(float h){
  vec3 c=vec3(.22,.015,.01);
  c=mix(c,vec3(.75,.05,.01),smoothstep(.08,.28,h));
  c=mix(c,vec3(1.,.28,.0),smoothstep(.32,.52,h));
  c=mix(c,vec3(1.,.62,.05),smoothstep(.55,.72,h));
  c=mix(c,vec3(1.,.93,.55),smoothstep(.76,.95,h));
  return c;
}
// labaredas com línguas recortadas
void chama(inout vec4 sai_,vec2 p,vec2 c,float larg,float alt,float forca,float s){
  if(forca<=0.||larg<.005) return;
  vec2 q=(p-c)/vec2(larg,alt); if(abs(q.x)>2.||q.y<-.35||q.y>1.9) return;
  float n=noise(vec2(q.x*3.+s,q.y*2.4-T*4.6))*.65+noise(vec2(q.x*7.-s,q.y*5.-T*8.))*.35;
  float l=noise(vec2(q.x*9.+sin(q.y*5.-T*9.)*.7+s,q.y*4.5-T*9.));
  float h=1.-length(vec2(q.x*(1.+max(q.y,0.)*1.1),q.y<0.?q.y*3.:q.y*.8))+(n-.5)*1.5+(l-.5)*.55*smoothstep(-.1,.7,q.y)-(1.-forca);
  float a=smoothstep(.0,.07,h);
  soma(sai_,vec3(1.,.3,.02)*exp(-max(-h,0.)*5.)*.14*forca*smoothstep(2.,1.,abs(q.x)));
  over(sai_,brasa(clamp(h*1.15+.12,0.,1.)),a*.92);
}
// fagulhas de um pixel subindo
void fagulhas(inout vec4 sai_,vec2 p,vec2 c,float larg,float alt,float forca){
  if(forca<=0.) return;
  vec2 q=p-c; if(abs(q.x)>larg||q.y<0.||q.y>alt) return;
  vec2 g=vec2(q.x*95.+sin(q.y*30.+T*4.)*1.2,q.y*75.-T*13.); vec2 id=floor(g), f=fract(g)-.5; float h=hash(id+19.);
  if(h<.9) return;
  over(sai_,brasa(.55+.45*hash(id+2.)),smoothstep(.3,.08,length(f*vec2(1.,.7)))*forca*(1.-q.y/alt));
}
// figura de Lichtenberg: a cicatriz do raio, em brasa e esfriando (idade = segundos desde o golpe)
void lichtenberg(inout vec4 sai_,vec2 p,vec2 c,float r,float forca,float s,float idade){
  if(forca<=0.||r<.02||idade<0.) return;
  vec2 q=plano(p,c); float dq=length(q); if(dq>r*1.35) return;
  float claro=0., queima=0., fina=0.;
  float setor=floor((atan(q.y,q.x)+3.14159)/.698);
  for(int i=0;i<1;i++){ float fi=setor;
    float an=(fi+.5)*.698-3.14159+(hash(vec2(fi,s))-.5)*.3;
    vec2 e=vec2(cos(an),sin(an));
    float uu=dot(q,e), v=dot(q,vec2(-e.y,e.x));
    float L=r*(.6+.6*hash(vec2(fi,s+1.)));
    if(uu<0.||uu>L) continue;
    v-=(quebra(uu*.8,s+fi*5.)*.09+linha1(uu*90.+fi)*.009)*smoothstep(0.,.1,uu);
    float k=uu/L, av=abs(v), w=.0055*(1.-k)+.001;
    claro=max(claro,smoothstep(w*1.8,w*.5,av));
    queima=max(queima,smoothstep(w*8.,0.,av)*(1.-k*.8));
    // galhos e raminhos
    float t1=uu-av*.8+linha1(av*55.+fi+s)*.012;
    float cel=abs(fract(t1*13.+hash(vec2(fi,7.))+(v>0.?.5:0.))-.5)/13.;
    float lim=r*.24*(1.-k);
    if(av<lim){ float g=smoothstep(.0032,.0006,cel)*(1.-av/lim);
      claro=max(claro,g*.9); queima=max(queima,g*.55);
      float t2=av+t1*.7+linha1(uu*140.+s)*.006;
      fina=max(fina,smoothstep(.0021,.0005,abs(fract(t2*42.)-.5)/42.)*smoothstep(.016,.002,cel)*(1.-av/lim)); } }
  float calor=clamp(1.05-idade*.42,0.,1.);                 // esfria em uns 2,5 s
  float gr=noise(q*170.), rach=noise(q*55.+s);
  float queimado=smoothstep(r*.55,r*.05,dq+(rach-.5)*.09);
  over(sai_,vec3(.028,.012,.012),clamp(queima*.8+queimado*.75,0.,1.)*forca);
  // chão aquecido em volta
  soma(sai_,brasa(calor*.55)*(queima*.55+queimado*.35)*calor*forca*(.65+.7*gr));
  float h=clamp(calor*1.15-.12+(rach-.5)*.35+.06*sin(T*9.+dq*70.+gr*6.),0.,1.);
  over(sai_,brasa(h),max(claro,fina*.85)*forca*smoothstep(.02,.25,calor));
  over(sai_,vec3(1.),claro*smoothstep(.25,0.,idade)*forca);
  // pontos de brasa presos nas rachaduras
  soma(sai_,brasa(.7)*step(.86,noise(q*120.+floor(T*5.)*.17))*queimado*calor*forca*.8);
}
// rastro contínuo queimado no chão, de a até b; idade conta a partir de quando a frente passou
void rastroQueimado(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float fim_,float idade,float forca){
  if(forca<=0.||fim_<=0.) return;
  vec2 A=a*vec2(1.,2.), B=b*vec2(1.,2.), q=p*vec2(1.,2.);
  vec2 ab=B-A; float L=length(ab); vec2 d=ab/L, w=q-A;
  float x=dot(w,d), y=dot(w,vec2(-d.y,d.x));
  float fimX=L*fim_; if(x<-.08||x>fimX+.08||abs(y)>.24) return;
  float ponta=smoothstep(-.06,.05,x)*smoothstep(fimX+.06,fimX-.05,x);
  float o=quebra(x*.75,4.)*.09, v=y-o, av=abs(v);
  float gr=noise(q*170.), rach=noise(q*55.);
  float larg=(.05+.045*fbm(vec2(x*11.,2.))+(rach-.5)*.04)*ponta;
  float queimado=smoothstep(larg,larg*.35,av)*ponta;
  // rachaduras principais e raminhos para os lados
  float fio_=smoothstep(.009,.0018,av);
  float t1=x-av*.85+linha1(av*55.)*.014;
  float cel=abs(fract(t1*11.+(v>0.?.5:0.))-.5)/11.;
  float lim=(.07+.11*hash(vec2(floor(t1*11.+(v>0.?.5:0.)),v>0.?1.:2.)))*ponta;
  float galho=av<lim?smoothstep(.0042,.0008,cel)*(1.-av/lim):0.;
  float fina=0.;
  if(av<lim) fina=smoothstep(.0021,.0005,abs(fract((av+t1*.7)*40.)-.5)/40.)*smoothstep(.018,.002,cel)*(1.-av/lim);
  float calor=clamp(1.05-idade*.36,0.,1.);
  over(sai_,vec3(.026,.011,.01),clamp(queimado*.88+galho*.7,0.,1.)*forca);
  soma(sai_,brasa(calor*.55)*(queimado*.45+galho*.4)*calor*forca*(.55+.8*gr));
  float h=clamp(calor*1.15-.1+(rach-.5)*.35+.06*sin(T*9.+x*60.+gr*6.),0.,1.);
  over(sai_,brasa(h),max(fio_*ponta,max(galho*.9,fina*.75))*forca*smoothstep(.02,.25,calor));
  soma(sai_,brasa(.7)*step(.84,noise(q*120.+floor(T*5.)*.17))*queimado*calor*forca*.85);
}
// arcos elétricos em elipse; frente>0 metade da frente, <0 a de trás
void arco(inout vec4 sai_,vec2 p,vec2 c,float rx,float ry,float tomba,float fase,float vao,float w,float forca,float lado_){
  if(forca<=0.||rx<.01) return;
  vec2 q=rot(tomba)*(p-c);
  if(lado_>0.&&q.y>0.) return; if(lado_<0.&&q.y<=0.) return;
  vec2 uu=q/vec2(rx,ry); float d=length(uu); if(abs(d-1.)>.6) return;
  float a=atan(uu.y,uu.x); float k=mod(a-fase,6.2832)/vao; if(k>1.) return;
  float g=length(uu/vec2(rx,ry))/max(d,.01);
  float o=quebra(a*rx*1.3,floor(T*16.)*3.7+fase)*.16*sin(3.1416*k)*.9;
  fio(sai_,abs(d-1.-o)/max(g,.01),w*sin(3.1416*k),forca);
}
// gaiola de eletricidade em volta do alvo
void gaiola(inout vec4 sai_,vec2 p,vec2 c,float R,float forca,float lado_){
  if(forca<=0.||R<.02) return;
  float d=length(p-c); if(d>R*1.5) return;
  if(lado_<0.){ soma(sai_,VIOLETA*exp(-max(d-R,0.)/(R*.2))*.2*forca); over(sai_,vec3(.14,.1,.34),smoothstep(R,R*.75,d)*forca*.28); }
  else soma(sai_,vec3(.6,.62,1.)*smoothstep(R*.72,R,d)*smoothstep(R*1.02,R*.98,d)*forca*.2);
  for(int i=0;i<8;i++){ float fi=float(i);
    arco(sai_,p,c,R*(.92+.1*hash(vec2(fi,1.))),R*(.2+.75*hash(vec2(fi,2.))),fi*.79+T*.5,T*(8.+fi)+fi*2.,4.2,.0042,forca,lado_); }
}
// núcleo de plasma
void plasma(inout vec4 sai_,vec2 p,vec2 c,float r,float forca,float s){
  if(forca<=0.||r<.004) return;
  float d=length(p-c); if(d>r*6.) return;
  soma(sai_,VIOLETA*exp(-d/(r*1.6))*.55*forca);
  over(sai_,CLARAO,smoothstep(r,r*.25,d)*forca);
  estrelaRaios(sai_,p,c,r*.6,r*4.5,9.,.0022,forca*.85,s+floor(T*16.));
}
// faíscas riscando para fora
void faiscas(inout vec4 sai_,vec2 p,vec2 c,float tt,float e,float s){
  if(tt<0.||tt>.9) return;
  float f=1.-smoothstep(.35,.85,tt);
  for(int i=0;i<18;i++){ float fi=float(i)+s, an=float(i)*2.399, v=(.35+.6*hash(vec2(fi,2.)))*e;
    vec2 vel=vec2(cos(an)*v,sin(an)*v*.6+.25*e);
    vec2 o=c+vel*tt+vec2(0.,-.9*tt*tt*e);
    vec2 dir=normalize(vel+vec2(0.,-1.8*tt*e));
    vec2 q=p-o; float h=clamp(dot(q,-dir),0.,.045*(1.-tt)); float d=length(q+dir*h);
    soma(sai_,VIOLETA*exp(-d*260.)*.6*f);
    over(sai_,CLARAO,smoothstep(.0035,.001,d)*f); }
}
// nuvem de tempestade com relâmpagos por dentro
void nuvem(inout vec4 sai_,vec2 p,vec2 c,float rx,float ry,float forca){
  if(forca<=0.) return;
  vec2 q=(p-c)/vec2(rx,ry); float d=length(q); if(d>1.6) return;
  float n=fluxo(q*vec2(2.2,1.6)+vec2(T*.25,0.),vec2(T*.15,-T*.08));
  float h=(1.-d)+(n-.5)*2.1;
  float a=smoothstep(-.15,.55,h)*forca;
  vec3 c_=mix(vec3(.025,.02,.06),vec3(.2,.16,.36),smoothstep(.42,.75,n));
  float relampago=pow(max(0.,noise(vec2(T*9.,floor(q.x*3.)))-.55)*2.2,2.);
  c_+=vec3(.5,.45,.9)*relampago*smoothstep(.5,.9,n);
  over(sai_,c_,a*.92);
}
