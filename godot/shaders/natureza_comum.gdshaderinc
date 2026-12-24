// Base das magias de Natureza, gerada da prévia aprovada (prompts/previa-natureza-isometrico.html).
// Usa o ruído da base do Fogo. Saída pré-multiplicada: over() pinta por cima, soma() acrescenta brilho.
#include "res://shaders/fogo_comum.gdshaderinc"
#define T t
mat2 rot(float a) { return gira(-a); }
vec2 plano(vec2 p, vec2 c) { return (p - c) * vec2(1.0, 2.0); }
float ease(float x) { return ease3(x); }
float seg(float a, float b) { return clamp((t - a) / (b - a), 0.0, 1.0); }
// ===== matéria da natureza: madeira viva, cipós, espinhos, folhas =====
float pixel(){ return 0.8/u; }
// casca de árvore: n = posição na largura (-1..1), l = ao longo, verde = 0 madeira seca, 1 broto
vec3 casca(float n,float l,float verde,float s){
  float volume=sqrt(max(0.,1.-n*n));
  float luz=clamp(volume*.75+(-n)*.42+.08,0.,1.);
  float fibra=noise(vec2(l*46.+s,n*5.+noise(vec2(l*13.,s))*2.));
  float sulco=smoothstep(.1,.0,abs(noise(vec2(l*22.+s*3.,n*7.))-.5));
  vec3 c=mix(vec3(.022,.02,.022),vec3(.34,.3,.25),luz);
  c=mix(c,mix(vec3(.015,.05,.045),vec3(.17,.34,.23),luz),verde);
  c*=.45+1.05*fibra;
  c*=1.-.7*smoothstep(.13,.0,abs(noise(vec2(l*9.+s*7.,n*2.4+noise(vec2(l*30.,n*4.))*1.3))-.5));
  c=mix(c,vec3(.22,.012,.01),smoothstep(.66,.8,noise(vec2(l*14.+s*5.,n*2.)))*.8);
  c+=vec3(.42,.07,.02)*smoothstep(.35,1.,n)*volume*.6;              // brasa por baixo
  c*=.8+.45*noise(vec2(l*140.,n*13.+s));
  c=mix(c,c*.35,sulco*.8);
  c+=vec3(.42,.52,.5)*smoothstep(.25,.0,abs(n+.52))*volume*.34;              // filete de luz
  c=mix(c,vec3(.11,.23,.15),smoothstep(.6,.78,noise(vec2(l*18.+s,n*3.+7.)))*.6*(1.-verde));   // musgo
  return c;
}
// folha com nervuras e serrilha
void folha(inout vec4 sai_,vec2 p,vec2 c,float ang,float tam,float alfa,float s){
  return;   // pedido do dono: só raízes, espinhos e flores
  vec2 q=rot(ang)*(p-c)/tam;
  if(q.x<-.25||q.x>2.1||abs(q.y)>.8) return;
  float x=q.x/2.-.5;                                       // -0.5..0.5
  float larg=.52*max(0.,1.-4.*x*x)*(1.-.35*x)+.022*abs(fract(q.x*5.)-.5);
  float m=(larg-abs(q.y))*tam, px=pixel();
  float dentro=smoothstep(-px,px,m)*step(0.,q.x)*step(q.x,2.);
  vec3 c_=mix(vec3(.02,.08,.06),vec3(.19,.4,.24),clamp(.45+q.y*1.4+(hash(vec2(s,1.))-.5)*.5,0.,1.));
  c_=mix(c_,vec3(.42,.55,.38),smoothstep(.04,.0,abs(q.y))*.8);
  c_=mix(c_,vec3(.34,.48,.3),smoothstep(.05,.0,abs(fract(q.x*2.6-abs(q.y)*2.2)-.5)*.5)*.5);
  c_=mix(c_,vec3(.03,.11,.02),smoothstep(px*2.2,0.,m));
  over(sai_,c_,dentro*alfa);
}
// flores pintadas na folha uFlor: 0 hibisco, 1 peônia podre, 2 cadáver, 3 datura, 4 raflésia,
// 5 olho, 6 rosa negra, 7 cardo, 8 lírio-aranha, 9 vagem
uniform sampler2D flores : filter_linear_mipmap;
void flor(inout vec4 sai_,vec2 p,vec2 c,float r,float alfa,float s,float tipo){
  if(alfa<=0.||r<.004) return;
  vec2 q=p-c; if(dot(q,q)>r*r*2.4) return;
  float incl=.66+.3*hash(vec2(s,3.));                        // cada uma virada para um lado
  vec2 uf=rot(hash(vec2(s,5.))*6.283*step(tipo,4.5)+sin(T*1.3+s)*.06)*vec2(q.x,q.y/(tipo>4.5&&tipo<5.5?.95:incl));
  uf/=r*2.2;
  float beira=smoothstep(.5,.455,max(abs(uf.x),abs(uf.y)));   // a pétala que encosta na borda da folha some macio
  float ti=mod(floor(tipo+.5),10.);
  float lod_=max(0.,log2(float(textureSize(flores,0).x)*.25/(r*2.2*u))-.4);          // nível fixo: a derivada na beirada fazia uma moldura
  vec4 f=vec4(0.); if(beira>0.) f=beira*vec4(1.)*textureLod(flores,(vec2(mod(ti,4.),floor(ti/4.))+uf+.5)*.25,lod_);
  over(sai_,vec3(0.0),.5*smoothstep(1.32,.5,length(q-vec2(r*.12,-r*.18))/r)*alfa*(1.-f.a));   // a mesma sombra dentro e fora do quadro da flor
  vec3 luz=mix(vec3(1.25,.72,.55),vec3(.92,.98,1.08),smoothstep(-r,r,q.y));   // brasa por baixo
  { float a_=f.a*alfa; sai_.rgb=sai_.rgb*(1.-a_)+(beira>0.?f.rgb/beira:vec3(0.))*luz*a_; sai_.a=sai_.a*(1.-a_)+a_; }
}
void lirio(inout vec4 sai_,vec2 p,vec2 pe,float alt,float abre,float alfa,float s){
  flor(sai_,p,pe+vec2(sin(s*7.)*alt*.1,alt*.35*abre),alt*.46*abre,alfa,s,8.);
}
// boca carnívora: dois lábios com dentes, sobre um talo
void boca(inout vec4 sai_,vec2 p,vec2 c,float r,float ang,float abre,float alfa){
  if(alfa<=0.||r<.01) return;
  vec2 q=rot(ang)*(p-c)/r; float d=length(q); if(d>1.55) return;
  float px=pixel()/r, a=atan(q.y,q.x);
  float fenda=abre*.62*smoothstep(1.2,-.2,q.x)+.02;
  float borda=1.+.16*(noise(vec2(a*3.3,1.))-.5)+.2*(noise(vec2(a*9.,3.))-.5);
  float m=borda-d*vec2(1.,1.).x;
  if(m>-px){
    float rug=noise(q*7.+vec2(3.,1.)), fino=noise(q*24.);
    float veia=smoothstep(.06,.0,abs(noise(q*4.3+noise(q*9.)*.9)-.5));
    vec3 fora=mix(vec3(.025,.006,.008),vec3(.34,.08,.06),clamp(.3+q.y*.45+d*.2+(rug-.5)*1.3,0.,1.));
    fora=mix(fora,vec3(.16,.02,.12),smoothstep(.45,.75,noise(q*3.1+9.)));
    fora*=.55+.9*fino;
    fora=mix(fora,vec3(.04,.0,.004),veia*.75);
    fora+=vec3(.55,.36,.3)*pow(max(0.,noise(q*11.+4.)-.55)*2.4,3.);                       // brilho molhado
    float labio=abs(q.y)-fenda*smoothstep(1.05,.35,q.x)-(noise(vec2(q.x*9.,q.y*3.))-.5)*.13;
    fora=mix(fora,mix(vec3(.55,.2,.16),vec3(.16,.0,.01),smoothstep(.3,.0,labio))*(.6+.8*fino),smoothstep(.36,.22,labio)*step(q.x,.55));
    float dentro=smoothstep(px*3.,-px*3.,labio)*step(q.x,.45);
    fora=mix(fora,mix(vec3(.008,.0,.0),vec3(.22,.0,.01),smoothstep(-.3,.75,-q.x+abs(q.y)))*(.7+.6*fino),dentro);
    // dentes tortos, de tamanhos diferentes
    for(int j=0;j<2;j++){ float fj=float(j), qx=q.x+fj*.09+(q.y>0.?.04:0.)+(abs(q.y)-fenda)*(noise(vec2(q.x*5.,fj))-.5)*.6;
      float passo=j==0?4.3:8.7, cel=floor(qx*passo), uq=abs(fract(qx*passo)-.5);
      float lim=fenda*smoothstep(1.05,.35,q.x), dist=lim-abs(q.y);
      float comp=(j==0?.36:.17)*(.45+1.1*hash(vec2(cel,q.y>0.?1.+fj:3.+fj)));
      float dente=smoothstep(-px,px,.32*(1.-dist/comp)*(1.-dist/comp*.3)-uq)*step(0.,dist)*step(dist,comp)*step(q.x,.4)*step(-.9,q.x);
      vec3 dc=mix(vec3(.3,.12,.05),vec3(.86,.8,.62),smoothstep(.0,.55,dist/comp))*(.65+.7*noise(vec2(q.x*40.,dist*8.)));
      fora=mix(fora,dc*(1.-.45*uq*2.),dente); }
    fora*=1.-.6*smoothstep(.22,0.,m);
    over(sai_,fora,smoothstep(-px,px,m)*alfa); }
  // espinhos na beirada
  float uq=abs(fract(a*13./6.2832+noise(vec2(a*4.,2.))*.5)-.5); float sai=d-borda;
  if(sai>0.&&sai<.3&&q.x>-.75) over(sai_,vec3(.55,.08,.14),smoothstep(.0,px,.22*(1.-sai/.3)-uq)*alfa);
}
// o que brota rente ao chão: galhos de espinho e flores, sem caule
void canteiro(inout vec4 sai_,vec2 p,vec2 c,float r,float brota,float forca,float s){
  if(forca<=0.||brota<=0.||r<.03) return;
  vec2 q=plano(p,c); if(length(q)>r*1.25) return;
  // trama de galhos secos com espinhos
  vec2 w=q+(vec2(noise(q*9.+s),noise(q*9.+s+7.))-.5)*.14;
  float galho=min(abs(noise(w*11.+s)-.5),abs(noise(w*15.+s+9.)-.5));
  float area=smoothstep(r,r*.45,length(q)+(noise(q*14.)-.5)*.16)*brota;
  over(sai_,vec3(.015,.006,.008),smoothstep(.07,.02,galho)*area*forca*.75);
  over(sai_,vec3(.2,.13,.11),smoothstep(.028,.006,galho)*area*forca);
  over(sai_,vec3(.62,.5,.4),step(.86,noise(q*75.))*smoothstep(.09,.04,galho)*area*forca*.8);
  vec2 cel=vec2(.1,.13);
  for(int j=0;j<2;j++){
    vec2 id=floor(q/cel)+vec2(0.,float(j)-1.);
    vec2 centro=(id+.5+(vec2(hash(id+s),hash(id+s+3.))-.5)*.5)*cel;
    if(length(centro)>r||length(centro)<r*.24||hash(id+s+9.)<.22) continue;
    vec2 pe=c+centro*vec2(1.,.5);
    float k=clamp(brota*1.7-length(centro)/r*.7,0.,1.);
    float h=hash(id+s+5.);
    flor(sai_,p,pe+vec2(0.,.012),(.02+.022*hash(id+2.))*k,forca,h*17.+id.x,floor(hash(id+s+13.)*10.)); }
}
// espinho de madeira: base grossa, ponta clara e afiada
void espinho(inout vec4 sai_,vec2 p,vec2 base,vec2 dir,float comp,float larg,float alfa,float s){
  if(alfa<=0.||comp<.008) return;
  vec2 q=p-base; float x=dot(q,dir)/comp, y=dot(q,vec2(-dir.y,dir.x));
  if(x<-.05||x>1.02||abs(y)>larg*1.6) return;
  float curva=larg*.7*x*x*(hash(vec2(s,2.))-.5)*2.;
  float w=larg*pow(max(0.,1.-x),.85)*(1.+.14*(noise(vec2(x*14.,s))-.5));
  float n=(y-curva)/max(w,.0004), px=pixel();
  float m=w-abs(y-curva);
  float a=smoothstep(-px,px,m)*smoothstep(-.05,.02,x)*alfa;
  if(a<=0.) return;
  vec3 c_=casca(clamp(n,-1.,1.),x*comp,0.,s);
  c_=mix(c_,mix(vec3(.2,.17,.15),vec3(.93,.89,.76),clamp(.6-n*.6,0.,1.)),smoothstep(.55,.95,x));
  c_=mix(c_,vec3(.03,.018,.008),smoothstep(px*2.2,0.,m));
  over(sai_,c_,a);
}
// pinta o corpo de um cipó a partir da posição ao longo (l) e da distância de lado (d)
void corpo(inout vec4 sai_,float d,float w,float l,float verde,float forca,float s){
  float px=pixel(); float m=w-abs(d);
  over(sai_,vec3(0.0),1.0-(1.-.4*smoothstep(w*2.1,w*.9,abs(d))*forca*(1.-smoothstep(-px,px,m))));     // sombra em volta
  float a=smoothstep(-px,px,m)*forca; if(a<=0.) return;
  vec3 c=casca(clamp(d/max(w,.0005),-1.,1.),l,verde,s);
  c=mix(c,vec3(.02,.025,.008),smoothstep(px*2.4,0.,m));
  over(sai_,c,a);
}
// cipó de a até b, sinuoso, com espinhos e folhas; cresce de 0 a 1
void cipo(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float larg,float onda,float cresce,float forca,float verde,float s){
  if(forca<=0.||cresce<=0.) return;
  vec2 ab=b-a; float L=length(ab); if(L<.02) return; vec2 d=ab/L, q=p-a;
  float x=dot(q,d), y=dot(q,vec2(-d.y,d.x));
  float fimX=L*cresce; if(x<-larg||x>fimX+.02||abs(y)>onda+larg*5.+.03) return;
  float k=clamp(x/L,0.,1.);
  float o=sin(x*19.+s)*onda*sin(3.1416*min(1.,k*1.1))+(noise(vec2(x*11.,s))-.5)*onda*.9;
  float w=larg*(1.-.78*k)*smoothstep(fimX,fimX-.07,x)*(1.+.22*(noise(vec2(x*34.,s+3.))-.5));
  float px=pixel();
  // espinhos dos dois lados, de dois tamanhos
  for(int e=0;e<2;e++){ float fe=float(e), passo=e==0?.034:.021;
    float xx=x+fe*.011, cel=floor(xx/passo), x0=(cel+.5)*passo-fe*.011;
    float lado=hash(vec2(cel,s+fe*7.))<.5?-1.:1.;
    float h=(e==0?.022+.03*hash(vec2(cel,s+1.)):.009+.012*hash(vec2(cel,s+2.)))*(1.-.45*k), v=(y-o)*lado-w*.72;
    if(x0<fimX-.035&&v>0.&&v<h){
      float meia=w*(e==0?.4:.24)*pow(1.-v/h,1.3), uu=x-x0-v*v/h*.8*(hash(vec2(cel,s+4.))<.5?-1.:1.);
      vec3 ce=mix(vec3(.04,.012,.008),vec3(.3,.04,.03),smoothstep(.25,.7,v/h));
      ce=mix(ce,vec3(.85,.76,.6),smoothstep(.7,1.,v/h));
      over(sai_,ce,smoothstep(-px,px,meia-abs(uu))*forca); } }
  corpo(sai_,y-o,w,x,verde,forca,s);
  // folhas e flores agarradas no próprio cipó
  float cf=floor(x/.068)+.5;
  for(int j=-1;j<=1;j++){ float n=cf+float(j), xx=n*.068; if(xx<.03||xx>fimX-.03) continue;
    float kk=clamp(xx/L,0.,1.), ld=hash(vec2(n,s+4.))<.5?-1.:1.;
    float oo=sin(xx*19.+s)*onda*sin(3.1416*min(1.,kk*1.1))+(noise(vec2(xx*11.,s))-.5)*onda*.9;
    vec2 pe=a+d*xx+vec2(-d.y,d.x)*(oo+ld*larg*(1.-.78*kk)*.7);
    float abre=smoothstep(0.,.1,fimX-xx), h=hash(vec2(n,s+8.));
    if(h<.36) folha(sai_,p,pe,-(atan(d.y,d.x)+ld*(1.1+.4*sin(T*2.+xx*9.))),(.015+.012*hash(vec2(n,s)))*abre,forca,n+s);
    else if(h<.9) flor(sai_,p,pe,(.014+.022*hash(vec2(n,s+11.)))*abre*(1.-.3*kk),forca,n*3.+s,floor(hash(vec2(n,s+15.))*10.)); }
}
// casca de raiz: cordões trançados, sulcos fundos, nós e seiva escura
vec3 pauRaiz(float n,float l,float s){
  float volume=sqrt(max(0.,1.-n*n));
  float torce=asin(clamp(n,-1.,1.))*2.1+l*17.+s+noise(vec2(l*11.,s))*2.6;
  float cordao=abs(fract(torce*.62)-.5)*2.;                       // 0 = sulco entre dois cordões
  float grao=noise(vec2(l*120.+n*9.,torce*9.)), casquinha=noise(vec2(l*48.+s,n*11.));
  float luz=clamp(volume*.72-n*.44+.06,0.,1.);
  vec3 c=mix(vec3(.025,.013,.012),mix(vec3(.27,.17,.12),vec3(.55,.46,.35),noise(vec2(l*7.+s,2.))),luz);
  c*=.34+.82*smoothstep(.0,.55,cordao)+.2*cordao;
  c*=.62+.76*grao;
  c=mix(c,c*.3,smoothstep(.1,.0,abs(casquinha-.5)));                // trincas da casca
  c=mix(c,vec3(.7,.62,.48)*luz,smoothstep(.72,.88,casquinha)*cordao*.55);   // lascas claras
  c=mix(c,vec3(.24,.01,.008),smoothstep(.62,.76,noise(vec2(l*15.+s*3.,n*1.7)))*(1.-cordao)*.9);
  c+=vec3(.5,.1,.02)*smoothstep(.3,1.,n)*volume*.55;
  return c;
}
void toco(inout vec4 sai_,float d,float w,float l,float forca,float s){
  float px=pixel(), m=w-abs(d);
  over(sai_,vec3(0.0),1.0-(1.-.55*smoothstep(w*2.4,w*.9,abs(d))*forca*(1.-smoothstep(-px,px,m))));
  float a=smoothstep(-px,px,m)*forca; if(a<=0.) return;
  vec3 c=pauRaiz(clamp(d/max(w,.0005),-1.,1.),l,s);
  c=mix(c,vec3(.012,.005,.004),smoothstep(px*2.6,0.,m));
  over(sai_,c,a);
}
// raiz grossa que se divide em raízes e radículas; cresce de 0 a 1
void raiz(inout vec4 sai_,vec2 p,vec2 a,vec2 b,float larg,float cresce,float forca,float s){
  if(forca<=0.||cresce<=0.) return;
  vec2 ab=b-a; float L=length(ab); if(L<.03) return; vec2 d=ab/L, q=p-a;
  float x=dot(q,d), y=dot(q,vec2(-d.y,d.x));
  float fimX=L*cresce; if(x<-larg*1.3||x>fimX+.04||abs(y)>.16+larg*2.) return;
  float k=clamp(x/L,0.,1.);
  float o=(noise(vec2(x*9.,s))-.5)*.075*smoothstep(0.,.06,x)+(noise(vec2(x*27.,s+4.))-.5)*.02;
  float w=larg*(1.-.82*k)*smoothstep(fimX+.004,fimX-.09,x)*(1.+.5*(noise(vec2(x*31.,s+9.))-.5));
  float px=pixel();
  // raízes secundárias e radículas
  for(int j=0;j<3;j++){
    float n=floor(x/.075)-float(j); if(n<0.) continue;
    float x0=(n+.25+.5*hash(vec2(n,s)))*.075, uq=x-x0;
    float len=(.06+.11*hash(vec2(n,s+2.)))*(1.-.4*x0/L)*clamp((fimX-x0)*7.,0.,1.);
    if(x0>L*.9||uq<0.||uq>len) continue;
    float lado=hash(vec2(n,s+4.))<.5?-1.:1., incl=.5+.9*hash(vec2(n,s+6.));
    float o0=(noise(vec2(x0*9.,s))-.5)*.075*smoothstep(0.,.06,x0)+(noise(vec2(x0*27.,s+4.))-.5)*.02;
    float yb=o0+lado*incl*uq+(noise(vec2(uq*38.,n+s))-noise(vec2(0.,n+s)))*.03;
    float r=1.-uq/len;
    // cabelinhos
    float cel=floor(uq*90.), uu=fract(uq*90.+hash(vec2(cel,n)))-.5, lh=hash(vec2(cel,n+1.))<.5?-1.:1., v=(y-yb)*lh;
    if(v>0.&&v<.014*r+.004) over(sai_,vec3(.42,.32,.24),smoothstep(px*.9,0.,abs(uu/90.-v*.8))*forca*.85*(1.-v/.018));
    toco(sai_,y-yb,larg*.42*(1.-.75*x0/L)*r+.0012,x*1.3+n,forca,n+s*2.); }
  toco(sai_,y-o,w,x,forca,s);
}
// montinho de terra jogada para fora onde a raiz rompe o chão. frente=0: cova e parte de trás; 1: borda da frente
void terra(inout vec4 sai_,vec2 p,vec2 c,float r,float forca,float s,float lado_){
  if(forca<=0.||r<.012) return;
  vec2 q=(p-c)/vec2(r,r*.5); float d=length(q); if(d>2.3) return;
  float px=pixel();
  // torrões espalhados em volta
  vec2 g=(p-c)/(r*.2); g.y*=1.7; vec2 id=floor(g), f=fract(g)-.5; float h=hash(id+s);
  if(d>.9&&d<2.2&&h>.72){
    f+=(vec2(hash(id+1.),hash(id+2.))-.5)*.3; float tam=(.18+.24*hash(id+3.))*(2.2-d);
    float m=tam-length(f)-(noise(g*3.)-.5)*.16;
    over(sai_,vec3(0.0),1.0-(1.-.45*smoothstep(-.2,0.,m)*forca*step(m,0.)));
    over(sai_,mix(vec3(.03,.016,.012),vec3(.27,.17,.11),clamp(.45+f.y*1.6-f.x*.6,0.,1.))*(.6+.8*noise(g*5.)),smoothstep(-.03,.03,m)*forca); }
  float borda=1.15+(noise(vec2(atan(q.y,q.x)*4.,s))-.5)*.55+(noise(q*5.+s)-.5)*.3;
  if(d>borda) return;
  if(lado_>.5&&(q.y>-.08||d<.42)) return;
  // o monte: torrões claros em cima, escuros embaixo
  float torrao=noise(q*vec2(6.,4.5)+s), fino=noise(q*17.+s);
  float alto=sin(3.1416*clamp((d-.25)/(borda-.25),0.,1.));
  float luz=clamp(alto*.55+(torrao-noise(q*vec2(6.,4.5)+s+vec2(.25,-.4)))*2.2+q.y*.2,0.,1.);
  vec3 c_=mix(vec3(.026,.014,.011),vec3(.3,.19,.12),luz)*(.55+.9*fino);
  c_=mix(c_,vec3(.62,.54,.44),step(.9,noise(q*29.+s))*.5);          // pedrinhas
  c_=mix(c_,vec3(.008,.003,.002),smoothstep(.62,.22,d));             // a cova
  c_+=vec3(.5,.09,.01)*smoothstep(.55,.3,d)*.45;                     // brasa no fundo
  over(sai_,c_,smoothstep(borda,borda-.1,d)*forca);
}
// feixe de raízes (tipo 0) ou vinhas (tipo 1) saindo em roda: cada pixel só calcula as duas mais próximas
void feixe(inout vec4 sai_,vec2 p,vec2 c,vec2 raioA,vec2 raioB,float n,float larg,float onda,float t0,float atraso,float dur,float forca,float s,float tipo){
  if(forca<=0.||T<t0) return;
  vec2 q=(p-c)/max(raioB,raioA); if(dot(q,q)>2.6) return;
  float passo=6.2832/n, a=atan(q.y,q.x)-s;
  float k=floor(a/passo), lado=fract(a/passo)<.5?-1.:1.;
  float monte=clamp(max(raioA.x*2.,larg*2.4),.03,.14)*ease((T-t0)/.3);
  for(int j=0;j<2;j++){
    float i=mod(k+(j==0?lado:0.),n);
    float an=s+(i+.5)*passo+(hash(vec2(i,s))-.5)*passo*.5;
    vec2 e=vec2(cos(an),sin(an));
    float cresce=ease((T-t0-i*atraso)/dur);
    vec2 ini=c+e*raioA, fim=c+e*raioB*(.78+.4*hash(vec2(i,s+2.)));
    if(tipo<.5) raiz(sai_,p,ini,fim,larg,cresce,forca,i*11.+s*7.);
    else cipo(sai_,p,ini,fim,larg,onda,cresce,forca,0.,i*13.+s*9.);
  }
  if(raioA.x<raioB.x) terra(sai_,p,c,monte,forca,s,1.);
}
// cipó em hélice em volta de um alvo: frente>0 só a metade da frente
void helice(inout vec4 sai_,vec2 p,vec2 base,float R,float alt,float voltas,float larg,float cresce,float forca,float fase,float lado_){
  if(forca<=0.||cresce<=0.) return;
  float y=p.y-base.y; float topo=alt*cresce; if(y<-larg||y>topo+larg*.5) return;
  float x=p.x-base.x; if(abs(x)>R*1.5+larg*3.) return;
  float k=voltas*6.2832/alt, ang=y*k+fase;
  float raio=R*(1.05-.22*clamp(y/alt,0.,1.));
  if((cos(ang)>0.?1.:-1.)!=lado_) return;
  float xs=raio*sin(ang), incl=raio*k*cos(ang);
  float d=(x-xs)/sqrt(1.+incl*incl*.8);
  float w=larg*(1.-.55*clamp(y/alt,0.,1.))*smoothstep(topo+.001,topo-.07,y)*(lado_>0.?1.:.82);
  float v=(y+fase*.1)/.035, cel=floor(v), lado=hash(vec2(cel,fase))<.5?-1.:1.;
  float uq=fract(v)-.5, sai=d*lado-w*.7, h=.02;
  if(sai>0.&&sai<h) over(sai_,mix(vec3(.16,.08,.03),vec3(.86,.82,.7),sai/h),smoothstep(.42*(1.-sai/h),.25*(1.-sai/h),abs(uq))*forca);
  corpo(sai_,d,w,y*2.+x,.35,forca*(lado_<0.?.85:1.),fase);
}
// chão rachado com musgo: um ramo por setor
void rachas(inout vec4 sai_,vec2 p,vec2 c,float r,float forca,float s){
  if(forca<=0.||r<.02) return;
  vec2 q=plano(p,c); float dq=length(q); if(dq>r*1.4) return;
  float queimado=smoothstep(r*1.15,r*.3,dq+(fbm(q*13.+s)-.5)*r*.9);
  vec3 terra=mix(vec3(.012,.006,.008),vec3(.09,.045,.04),noise(q*46.));
  over(sai_,terra,queimado*forca*.9);
  vec2 w_=q+(vec2(noise(q*8.+s),noise(q*8.+s+5.))-.5)*.13;
  float fenda=abs(noise(w_*9.+s)-.5);
  float pulsa=.75+.25*sin(T*3.+fbm(q*6.)*9.);
  soma(sai_,vec3(.9,.16,.01)*smoothstep(.09,.0,fenda)*queimado*forca*.45*pulsa);
  over(sai_,vec3(1.,.55,.08),smoothstep(.022,.004,fenda)*queimado*forca*pulsa);
  over(sai_,vec3(.55,.45,.36),step(.93,noise(q*60.))*queimado*forca*.5);      // lascas de osso
  float setor=floor((atan(q.y,q.x)+3.14159)/.698);
  float an=(setor+.5)*.698-3.14159+(hash(vec2(setor,s))-.5)*.3;
  vec2 e=vec2(cos(an),sin(an));
  float uq=dot(q,e), v=dot(q,vec2(-e.y,e.x)); float L=r*(.8+.5*hash(vec2(setor,s+1.)));
  if(uq<0.||uq>L) return;
  v-=(noise(vec2(uq*26.,setor+s))-.5)*.05+(noise(vec2(uq*80.,setor))-.5)*.012;
  float w=.008*(1.-uq/L)+.0012;
  soma(sai_,vec3(.8,.1,.0)*smoothstep(w*6.,0.,abs(v))*forca*.35);
  over(sai_,vec3(1.,.42,.05),smoothstep(w*1.8,w*.4,abs(v))*forca);
  float g=smoothstep(.0025,.0006,abs(fract((uq-abs(v)*.8)*14.)-.5)/14.)*smoothstep(r*.2*(1.-uq/L),0.,abs(v));
  over(sai_,vec3(.75,.16,.02),g*forca*.9);
}
// lascas, terra e folhas voando de um golpe
void estouroMata(inout vec4 sai_,vec2 p,vec2 c,float tt,float e,float s){
  if(tt<0.||tt>1.1) return;
  float f=1.-smoothstep(.5,1.05,tt);
  for(int i=0;i<10;i++){ float fi=float(i)+s, an=float(i)*2.399+hash(vec2(fi,1.)), v=(.22+.42*hash(vec2(fi,2.)))*e;
    vec2 o=c+vec2(cos(an)*v,sin(an)*v*.6+(.2+.28*hash(vec2(fi,3.)))*e)*tt+vec2(0.,-.7*tt*tt*e);
    if(mod(fi,2.)<1.) folha(sai_,p,o,an+tt*10.,.018+.012*hash(vec2(fi,4.)),f,fi);
    else espinho(sai_,p,o,vec2(cos(an+tt*12.),sin(an+tt*12.)),.035+.03*hash(vec2(fi,5.)),.007,f,fi); }
}
// pólen e farpas de um pixel subindo
void polen(inout vec4 sai_,vec2 p,vec2 c,float larg,float alt,float forca){
  if(forca<=0.) return;
  vec2 q=p-c; if(abs(q.x)>larg||q.y<0.||q.y>alt) return;
  vec2 g=vec2(q.x*70.+sin(q.y*25.+T*2.)*1.3,q.y*55.-T*5.); vec2 id=floor(g), f=fract(g)-.5; float h=hash(id+19.);
  if(h<.92) return;
  over(sai_,mix(vec3(.55,.85,.2),vec3(1.,.95,.55),hash(id+2.)),smoothstep(.28,.06,length(f))*forca*(1.-q.y/alt));
}
