// Base das magias de Vento, gerada da prévia aprovada (prompts/previa-vento-isometrico.html).
// Usa o ruído da base do Fogo. Saída pré-multiplicada: over() pinta por cima, soma() acrescenta brilho.
#include "res://shaders/fogo_comum.gdshaderinc"
#define T t
mat2 rot(float a) { return gira(-a); }
vec2 plano(vec2 p, vec2 c) { return (p - c) * vec2(1.0, 2.0); }
// ===== matéria do vento: ar condensado, folhas e poeira =====
const vec3 AR=vec3(.93,1.,.97);
const vec3 MENTA=vec3(0.590,0.807,0.712);
const vec3 FUNDO=vec3(0.177,0.298,0.287);
// pincelada de anime: k = posição ao longo do traço (0 cauda, 1 ponta), d = distância de lado
void tinta(inout vec4 s,float k,float d,float w,float forca,float sem){
  if(forca<=0.||k<0.||k>1.||w<.0008) return;
  float perfil=pow(max(0.,sin(3.1416*pow(k,1.35))),.62);
  float W=w*perfil; if(abs(d)>W+w*1.6) return;
  float y=d/max(W,.0005);
  // cauda desfiada em cerdas, ponta lisa e afiada
  float cerda=noise(vec2(d/w*5.5+sem*7.,k*3.));
  float falha=smoothstep(.0,.06,cerda-.6*smoothstep(.55,.0,k));
  float borda=W*(1.+(noise(vec2(k*26.-T*9.+sem,d>0.?1.:5.))-.5)*.38);
  float m=borda-abs(d);
  float a=smoothstep(-.0022,.0022,m)*falha*forca*(.5+.22*smoothstep(-.1,.35,y));
  soma(s,vec3(0.293,0.491,0.423)*exp(-max(-m,0.)/(w*.55+.004))*.1*forca*perfil);
  vec3 c=vec3(0.145,0.248,0.236);
  c=mix(c,vec3(0.460,0.665,0.585),smoothstep(.0022,.0055,m));
  c=mix(c,vec3(.72,1.,.87),smoothstep(-.45,-.25,y));
  c=mix(c,vec3(1.),smoothstep(.0,.16,y)*smoothstep(.0022,.006,m));
  c=mix(c,vec3(.72,1.,.87),smoothstep(.09,.02,abs(y-.45+.1*sin(k*9.+sem)))*.8);
  over(s,c,a);
  // risco solto acompanhando o traço
  float solto=smoothstep(.0028,.0008,abs(d+W+w*.55))*step(.45,noise(vec2(k*9.-T*6.,sem*3.)));
  over(s,AR,solto*forca*.55*perfil);
}
// meia-lua: a ponta grossa vai na frente
void lamina(inout vec4 s,vec2 p,vec2 c,vec2 dir,float R,float esp,float abre,float forca,float sem){
  if(forca<=0.||R<.01) return;
  vec2 q=p-(c-dir*R); float d=length(q); if(d>R*1.6||d<R*.2) return;
  float a=atan(dir.x*q.y-dir.y*q.x,dot(q,dir)); float x=a/abre; if(abs(x)>1.05) return;
  float larg=esp*.62;
  float meio=R-larg*pow(max(0.,1.-x*x),.7);
  tinta(s,(x+1.)*.5,d-meio,larg*1.05,forca,sem);
  tinta(s,clamp((x+.75)*.62,0.,1.),d-(meio-esp*.85),larg*.34,forca*.9,sem+3.);
}
// jorro de ar entre dois pontos: feixes finos esticados, sem volume sólido
void corrente(inout vec4 s,vec2 p,vec2 a,vec2 b,float la,float lb,float forca,float sem){
  if(forca<=0.) return;
  vec2 ab=b-a; float L=length(ab); if(L<.01) return; vec2 d=ab/L, w=p-a;
  float x=dot(w,d)/L, y=dot(w,vec2(-d.y,d.x));
  if(x<-.02||x>1.15) return;
  float larg=mix(la,lb,clamp(x,0.,1.)), yy=y/max(larg,.004); if(abs(yy)>1.7) return;
  float torce=sin(x*9.-T*13.+sem)*.22*x;
  vec2 q=vec2(x*L*5.-T*11.+sem,(yy+torce)*3.4);
  float n=fbm(q+vec2(fbm(q*.6),fbm(q*.6+7.))*1.4);
  float fio=pow(1.-abs(2.*noise(vec2(x*L*7.-T*16.+sem,(yy+torce)*11.+n*2.))-1.),5.);
  float env=smoothstep(1.35,.25,abs(yy))*smoothstep(-.02,.2,x)*smoothstep(1.12,.72,x);
  float veu=smoothstep(.42,.8,n)*env;
  over(s,mix(FUNDO,MENTA,smoothstep(.5,.75,n)),veu*forca*.34);
  soma(s,MENTA*veu*forca*.12);
  over(s,AR,clamp(fio*env*(.35+n),0.,1.)*forca*.65);
}
// fita: pincelada em elipse; frente>0 só a metade da frente, <0 só a de trás
void fita(inout vec4 s,vec2 p,vec2 c,float rx,float ry,float tomba,float fase,float arco,float larg,float forca,float frente){
  if(forca<=0.||rx<.005||ry<.003) return;
  vec2 q=rot(tomba)*(p-c);
  if(frente>0.&&q.y>0.) return; if(frente<0.&&q.y<=0.) return;
  vec2 uu=q/vec2(rx,ry); float d=length(uu); if(abs(d-1.)>.7) return;
  float k=mod(atan(uu.y,uu.x)-fase,6.2832)/arco; if(k>1.) return;
  float g=length(uu/vec2(rx,ry))/max(d,.01);          // converte para distância na tela
  tinta(s,k,(d-1.)/max(g,.01),larg*1.35,forca,fase*.37+rx*40.);
}
// anel de choque em pé, atravessado no caminho, com a borda de fora estourando em pontas
void choque(inout vec4 s,vec2 p,vec2 c,vec2 dir,float R,float forca,float sem){
  if(forca<=0.||R<.015) return;
  vec2 q=p-c; vec2 v=vec2(dot(q,dir)/(R*.34),dot(q,vec2(-dir.y,dir.x))/R);
  float r=length(v); if(r>2.1||r<.6) return;
  float a=atan(v.y,v.x);
  float n1=noise(vec2(a*13.+sem,T*5.)), n2=noise(vec2(a*31.-sem,T*9.));
  float ponta=.1+pow(n1,3.)*.75+pow(n2,4.)*.45;
  float px=.0022/(R*.5);
  float fora=smoothstep(px,-px,r-(1.+ponta))*smoothstep(-px,px,r-.82);
  vec3 c_=mix(vec3(0.511,0.708,0.625),vec3(1.),smoothstep(.86,.99,r));
  c_=mix(c_,vec3(.8,1.,.9),smoothstep(1.12,1.45,r));
  soma(s,vec3(0.345,0.573,0.490)*exp(-abs(r-1.05)*4.)*.17*forca);
  over(s,c_,fora*forca*.55);
  over(s,vec3(0.136,0.231,0.220),smoothstep(px*1.6,0.,abs(r-.82))*forca*.55);
}
// lascas de terra voando
void lascas(inout vec4 s,vec2 p,vec2 c,float larg,float alt,float forca,float sem){
  if(forca<=0.) return;
  vec2 q=p-c; if(abs(q.x)>larg||q.y<-.03||q.y>alt) return;
  vec2 g=vec2(q.x*46.,q.y*40.-T*7.); vec2 id=floor(g), f=fract(g)-.5; float h=hash(id+sem);
  if(h<.8) return;
  f=rot(h*20.)*f;
  float m=.26-abs(f.x)*2.2-abs(f.y);
  over(s,vec3(0.077,0.085,0.077),smoothstep(-.02,.04,m)*forca*(1.-q.y/alt));
}
// esfera de fios enrolados
void novelo(inout vec4 s,vec2 p,vec2 c,float R,float forca,float frente){
  if(forca<=0.||R<.02) return;
  float d=length(p-c); if(d>R*1.5) return;
  if(frente<0.){ soma(s,vec3(0.420,0.697,0.602)*exp(-max(d-R,0.)/(R*.18))*.16*forca);
    over(s,vec3(0.373,0.532,0.479),smoothstep(R,R*.8,d)*forca*.14); }
  else {   // película e borda: o monstro fica dentro
    over(s,vec3(.72,1.,.87),smoothstep(R*.62,R,d)*smoothstep(R*1.01,R*.98,d)*forca*.3);
    over(s,vec3(1.),smoothstep(.0045,.001,abs(d-R))*forca*.65); }
  for(int i=0;i<9;i++){ float fi=float(i);
    fita(s,p,c,R*(.9+.12*hash(vec2(fi,1.))),R*(.2+.75*hash(vec2(fi,2.))),fi*.7+T*.7,T*(7.+fi*.8)+fi*2.1,3.6+hash(vec2(fi,3.))*1.6,R*.04,forca,frente); }
}
// folha real: duas curvas, nervura e cor de folha arrancada
void folha(inout vec4 s,vec2 p,vec2 c,float ang,float tam,float alfa,float sem){
  if(alfa<=0.) return;
  vec2 q=rot(ang)*(p-c)/tam; q.y/=.35+.65*abs(cos(T*7.+sem*3.));
  if(abs(q.x)>1.3||abs(q.y)>.9) return;
  float larg=.5*(1.-q.x*q.x)*(1.-.25*q.x);
  float m=(larg-abs(q.y-.1*q.x*q.x))*tam;
  float dentro=smoothstep(-.0018,.0018,m)*step(abs(q.x),1.);
  vec3 c_=mix(vec3(0.265,0.375,0.257),vec3(0.564,0.632,0.442),hash(vec2(sem,3.)));
  if(hash(vec2(sem,7.))>.72) c_=vec3(0.567,0.507,0.377);
  c_*=q.y>0.?1.15:.78;
  c_+=vec3(0.280,0.318,0.242)*smoothstep(.09,0.,abs(q.y-.1*q.x*q.x));
  c_+=vec3(0.237,0.275,0.237)*smoothstep(.04,.0,abs(fract(q.x*3.-abs(q.y)*2.)-.5)-.0)*.6;
  over(s,c_,dentro*alfa);
  over(s,c_*.8,smoothstep(.05,.0,abs(q.y))*step(1.,q.x)*step(q.x,1.28)*alfa);
}
// poeira levantada: nuvem rasgada cor de terra, com grãos
void poeira(inout vec4 s,vec2 p,vec2 c,float rx,float ry,float forca,float sem){
  if(forca<=0.||rx<.01) return;
  vec2 q=(p-c)/vec2(rx,ry); float d=length(q); if(d>1.9) return;
  vec2 w=vec2(fbm(q*2.+sem-T*1.4),fbm(q*2.+sem+5.+T*.5))-.5;
  float n=fbm(q*3.+w*3.+sem), dens=(1.-d)+(n-.5)*2.5;
  float alto=fbm(q*3.+w*3.+sem+vec2(.12,-.18));
  vec3 c_=mix(vec3(0.198,0.198,0.187),vec3(0.671,0.671,0.622),clamp(.5+(n-alto)*3.5+q.y*.3,0.,1.));
  over(s,c_,smoothstep(-.2,.8,dens)*forca*.8);
  vec2 g=p*90.+vec2(-T*9.,T*2.); vec2 id=floor(g), f=fract(g)-.5;
  over(s,vec3(0.567,0.548,0.483),smoothstep(.3,.05,length(f))*step(.86,hash(id+sem))*smoothstep(-.9,.3,dens)*forca);
}
// riscos no chão varrido, em espiral
void varrido(inout vec4 s,vec2 p,vec2 c,float r,float forca,float gira){
  if(forca<=0.||r<.01) return;
  vec2 q=plano(p,c); float d=length(q), a=atan(q.y,q.x); if(d>r*1.4) return;
  float e=a+d*gira-T*4.;
  vec2 uu=vec2(cos(e),sin(e));
  float n=fbm(uu*2.4+vec2(d*5.-T*1.5,d*3.));
  float fio=pow(1.-abs(2.*noise(uu*5.+d*9.-T*2.)-1.),4.);
  float env=smoothstep(r*1.3,r*.55,d)*smoothstep(.0,r*.3,d);
  over(s,vec3(0.354,0.480,0.430),smoothstep(.45,.75,n)*env*forca*.45);
  over(s,AR,fio*smoothstep(.4,.7,n)*env*forca*.75);
}
void folhasSoltas(inout vec4 s,vec2 p,vec2 a,vec2 b,float abre,float forca,float sem){
  if(forca<=0.) return;
  vec2 d=normalize(b-a), n=vec2(-d.y,d.x);
  for(int i=0;i<12;i++){ float fi=float(i)+sem, k=fract(T*(.9+.5*hash(vec2(fi,1.)))+hash(vec2(fi,2.)));
    vec2 o=mix(a,b,k)+n*((hash(vec2(fi,4.))-.5)*abre*(.3+k)+.035*sin(k*13.+fi));
    folha(s,p,o,T*(6.+hash(vec2(fi,5.))*6.)+fi,.016+.012*hash(vec2(fi,6.)),forca*smoothstep(0.,.1,k)*smoothstep(1.,.8,k),fi); }
}
// folhas e poeira jogadas para fora num golpe
void estouroVento(inout vec4 s,vec2 p,vec2 c,float tt,float e,float sem){
  if(tt<0.||tt>1.2) return;
  float f=1.-smoothstep(.55,1.15,tt);
  for(int i=0;i<14;i++){ float fi=float(i)+sem, an=float(i)*2.399+hash(vec2(fi,1.)), v=(.25+.45*hash(vec2(fi,2.)))*e;
    vec2 o=c+vec2(cos(an)*v,sin(an)*v*.6+(.2+.3*hash(vec2(fi,3.)))*e)*tt+vec2(0.,-.62*tt*tt*e);
    folha(s,p,o,an+tt*11.,.018+.014*hash(vec2(fi,4.)),f,fi); }
}
