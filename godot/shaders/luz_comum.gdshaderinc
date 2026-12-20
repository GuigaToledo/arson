// Base das magias de Luz (verde-noite -> turquesa -> branco, puxando o dourado). Usa o ruído do Fogo.
// Coordenadas em unidades, y para cima, origem nos pés. T = tempo da cena aprovada na prévia.
#include "res://shaders/fogo_comum.gdshaderinc"
uniform float vel = 1.0;
uniform float ini_t = 0.0;
uniform float u_escala = 1.0;
uniform bool camada_frente = true;
#define T (ini_t + t * vel)
const float TAU_ = 6.2831853;
const vec3 OURO = vec3(1., .86, .48);
const vec3 TURQ = vec3(.10, .92, .84);
const vec3 LUZ = vec3(.94, 1., .96);
float ease(float x){ x=clamp(x,0.,1.); return 1.-pow(1.-x,3.); }
float seg(float tm,float a,float b){ return clamp((tm-a)/(b-a),0.,1.); }
float janela(float tm,float a,float b,float s){ return smoothstep(a,a+s,tm)*(1.-smoothstep(b-s,b,tm)); }
vec2 plano(vec2 p,vec2 c){ return (p-c)*vec2(1.,2.); }
vec3 rampa(float h){
  vec3 c=vec3(.02,.36,.24);
  c=mix(c,vec3(.02,.62,.46),smoothstep(.16,.24,h));
  c=mix(c,TURQ,smoothstep(.38,.46,h));
  c=mix(c,vec3(.62,1.,.93),smoothstep(.60,.68,h));
  c=mix(c,vec3(1.,1.,.97),smoothstep(.80,.88,h));
  return c;
}
void brilho(inout vec4 s,vec3 c,float a){ soma(s, c*max(a,0.)*(1.-clamp(s.rgb,0.,1.)*.55)); }
float estrela(vec2 d,float r){ d/=r; float l=length(d);
  return smoothstep(0.,1.,1.-(abs(d.x)*7.+abs(d.y)))+smoothstep(0.,1.,1.-(abs(d.y)*7.+abs(d.x)))+exp(-l*l*14.)*.8; }
void cintilas(inout vec4 s,vec2 p,vec2 c,float larg,float alt,int n,float f,float semente,float tm){
  if(f<=0.) return;
  for(int i=0;i<n;i++){ float fi=float(i);
    float h=hash(vec2(fi,semente)), v=fract(tm*(.35+h*.4)+hash(vec2(fi,semente+3.)));
    vec2 q=c+vec2((hash(vec2(fi,semente+7.))-.5)*larg+sin(tm*2.+fi)*.01, v*alt);
    float e=estrela(p-q,.012+.016*h)*sin(v*3.1416)*f;
    brilho(s,mix(OURO,TURQ,step(.5,h)),e);
    soma(s,vec3(e*e*.35)); }
}
void anel(inout vec4 s,vec2 p,vec2 c,float Ra,float larg,float f,vec3 cr){
  if(f<=0.) return;
  float d=abs(length(plano(p,c))-Ra);
  over(s,LUZ,smoothstep(0.,1.,1.-d/(larg*.35))*f);
  brilho(s,cr,smoothstep(0.,1.,1.-d/(larg*2.5))*f);
}
void cruz(inout vec4 s,vec2 p,vec2 c,float r,float f){
  if(f<=0.) return;
  vec2 q=abs(p-c)/r;
  float d=min(max(q.x-.3,q.y-1.),max(q.x-1.,q.y-.3));
  over(s,vec3(0.,.3,.22),(1.-smoothstep(.15,.3,d))*f*.85);
  over(s,vec3(.78,1.,.9),(1.-smoothstep(-.05,.05,d))*f);
  brilho(s,TURQ,exp(-max(d,0.)*3.)*.3*f);
}
// chama em pé sobre os pés: faixas chapadas com contorno (frente = só as línguas finas)
void chama(inout vec4 s,vec2 p,vec2 c,float larg,float alt,float f,bool frente,float tm){
  if(f<=0.||larg<=0.001) return;
  vec2 q=p-c; q.x/=larg; q.y/=alt;
  if(abs(q.x)>2.6||q.y<-.8||q.y>2.4) return;
  float margem=(1.-smoothstep(1.6,2.6,abs(q.x)))*smoothstep(-.8,-.3,q.y)*(1.-smoothstep(1.6,2.4,q.y));
  float n=fluxo(vec2(q.x*2.0,q.y*1.5-tm*2.1),vec2(0.,-tm*.9));
  float l=fluxo(vec2(q.x*4.6+sin(q.y*4.-tm*6.)*.4,q.y*2.-tm*4.),vec2(tm*.3,-tm));
  float b=1.-length(vec2(q.x*(1.+max(q.y,0.)*.9),q.y<.3?(q.y-.3)*1.7:(q.y-.3)*.8));
  float h=b*1.15+(n-.5)*1.3+(l-.5)*1.1*smoothstep(-.2,.8,q.y);
  if(frente){
    float linha=(1.-smoothstep(0.,.07,abs(h-.13)))*smoothstep(.38,.62,noise(vec2(q.x*6.,q.y*3.-tm*5.)));
    over(s,rampa(.62),smoothstep(.02,.08,h)*(1.-smoothstep(.0,.45,q.y))*.55*f);
    over(s,rampa(.75),linha*f*.9); return; }
  float dentro=smoothstep(0.,.035,h)*margem;
  float miolo=1.-smoothstep(.0,.75,length(vec2(q.x*1.5,(q.y-.3)*1.15)));
  over(s,rampa(clamp(h*1.05+miolo*.34,0.,1.)),dentro*f*.94);
  over(s,vec3(.0,.16,.12),(1.-smoothstep(0.,.035,abs(h-.012)))*margem*f*.8);
  brilho(s,TURQ,exp(-max(-h,0.)*3.4)*(1.-dentro)*margem*margem*.55*f);
}
void raios(inout vec4 s,vec2 p,float x,float f,float tm){
  if(f<=0.) return;
  float uu=p.x-x-(p.y-.5)*.22;
  float r=smoothstep(.45,.75,noise(vec2(uu*17.+tm*.25,0.)))*.6+smoothstep(.55,.8,noise(vec2(uu*41.-tm*.4,3.)))*.4;
  brilho(s,OURO,r*exp(-uu*uu*6.)*smoothstep(-.1,.45,p.y)*(1.-smoothstep(.55,.95,p.y))*.34*f);
}
// anel de runas deitado: resta = fração do tempo que sobra (apaga no sentido horário)
void runas(inout vec4 s,sampler2D tex,vec2 p,vec2 c,float Ra,float gg,float resta,float f,vec3 cr){
  if(f<=0.||Ra<=0.001) return;
  vec2 q=plano(p,c)/Ra; float d=length(q); if(d>1.5) return;
  vec2 uv=gira(gg)*q*.5/1.06+.5;
  float l=0.,h=0.;
  if(uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.){ l=texture(tex,uv).r; h=textureLod(tex,uv,3.5).r; }
  float a=fract(atan(q.x,q.y)/TAU_);
  float vivo=resta>=1.?1.:1.-smoothstep(resta-.006,resta+.006,a);
  float apag=mix(.16,1.,vivo);
  brilho(s,cr,(h*1.3+exp(-abs(d-.9)*9.)*.22)*apag*f);
  over(s,mix(cr,LUZ,.55+.45*vivo),l*apag*f);
  if(resta<1.&&resta>0.){ vec2 pt=vec2(sin(resta*TAU_),cos(resta*TAU_))*.9; brilho(s,LUZ,estrela((q-pt)*Ra,.06)*f); }
}
