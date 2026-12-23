void por(inout vec3 col,vec4 f,float a){ col=col*(1.-f.a*a)+f.rgb*a; }          // cor já multiplicada pelo alfa
void clarao(inout vec3 col,vec2 p,vec2 c,vec3 k,float r,float f){ if(f>0.) col+=k*exp(-length(p-c)*r)*f; }
vec4 cel(sampler2D s,vec2 u,vec2 g,float n){ if(u.x<.004||u.x>.996||u.y<.004||u.y>.996) return vec4(0.); return texture2D(s,(vec2(mod(n,g.x),floor(n/g.x+.001))+u)/g); }
vec4 vulto(vec2 p,vec2 pe,float n,float g){ vec2 m=pe+vec2(0.,.10); vec2 q=m+rot(g)*(p-m)-pe; return cel(uGente,vec2(.5,.90)+vec2(q.x,-q.y)/(MT*3.),vec2(8.,5.),n); }
void pessoa(inout vec3 col,vec2 p,vec2 pe,float n,float g,float luz,vec3 k){
  vec4 a=vulto(p,pe,n,g); float b=clamp(a.a-vulto(p+vec2(.006,.004),pe,n,g).a,0.,1.); col=col*(1.-a.a)+a.rgb*(.66+k*luz*.8); col+=k*b*min(1.,luz*1.2); }
// raio colorido
void fioC(inout vec3 col,float d,float w,float f,vec3 k){
  float px=pixel(); w=max(min(w,.0032)+max(w-.0032,0.)*.48,px*.55); if(d>w*16.+.06) return; float ap=smoothstep(w*16.+.06,w*8.+.02,d);
  col+=k*exp(-d/(w*3.4+.007))*.42*f*ap; col=mix(col,k,smoothstep(w*1.8+px,w*1.8-px,d)*f*.9); col=mix(col,mix(k,vec3(1.),.55),smoothstep(w*1.15+px,w*1.15-px,d)*f); col=mix(col,vec3(1.),smoothstep(w*.6+px*.7,w*.6-px*.7,d)*f); }
void raioC(inout vec3 col,vec2 p,vec2 a,vec2 b,float w,float amp,float f,float s,vec3 k){
  if(f<=0.) return; vec2 ab=b-a; float L=length(ab); if(L<.02) return; vec2 d=ab/L, q=p-a; float x=dot(q,d), y=dot(q,vec2(-d.y,d.x)), alc=amp+.13; if(x<-.04||x>L+.03||abs(y)>alc) return;
  float pis=floor(T*15.)*7.31+s, u=clamp(x/L,0.,1.); f*=smoothstep(-.04,0.,x)*smoothstep(L+.03,L,x)*smoothstep(alc,alc*.6,abs(y));
  float dt=max(abs(y-quebra(x,pis)*amp*smoothstep(0.,.12,u)*smoothstep(1.,.88,u))*.8,max(-x,x-L)), ga=1e3;
  for(int j=0;j<2;j++){ float n=floor(x/.07)-float(j); if(n<0.) continue; float x0=(n+hash(vec2(n,pis)))*.07, v=x-x0, len=.05+.11*hash(vec2(n,pis+2.)); if(x0>L*.92||v<0.||v>len) continue;
    float lado=hash(vec2(n,pis+4.))<.5?-1.:1., k0=x0/L, yb=quebra(x0,pis)*amp*smoothstep(0.,.12,k0)*smoothstep(1.,.88,k0)+lado*(.4+hash(vec2(n,pis+6.)))*v+(quina(v,n*9.+pis)-quina(0.,n*9.+pis))*.03; ga=min(ga,abs(y-yb)*.68+v/len*w*.45); }
  fioC(col,ga,w*.25,f*.85,k); fioC(col,dt,w*(1.-.3*u),f,k); }
// explosão de energia: núcleo claro, rolo colorido e fumaça roxa, com rasgos
void estouroC(inout vec3 col,vec2 p,vec2 c,float t,float R,vec3 k,float s){
  if(t<0.||t>1.1) return; vec2 q=(p-c)/R; q.y*=1.12; float d=length(q); if(d>2.3) return; float cr=.30+.80*ease(t/.26), n=fbm(q*2.6+s-T*.6+fbm(q*3.+s)*1.3), l=fbm(q*2.6+s-T*.6+vec2(.16,-.22)+fbm(q*3.+s)*1.3), h=1.-d/cr+(n-.5)*1.9;
  float vivo=1.-smoothstep(.35,1.1,t+(n-.5)*.5), q_=1.-clamp(t/.55,0.,1.); vec3 f=mix(vec3(.028,.012,.05),vec3(.30,.18,.42),clamp(.5+(n-l)*3.6,0.,1.)); f=mix(f,k*.95,smoothstep(.10,.75,h)*q_); f=mix(f,mix(k,vec3(1.),.75),smoothstep(.45,1.05,h)*q_*q_*1.3);
  col+=k*exp(-d*1.7)*q_*q_*.85; col=mix(col,f,smoothstep(.0,.20,h)*vivo*.94);
  float a=atan(q.y,q.x), sec=floor(a*1.75), me=(sec+.5+(hash(vec2(sec,s))-.5)*.5)/1.75, rr=length(p-c), RR=R*(.9+.8*hash(vec2(sec,s+2.)))*ease(t/.14); if(t<.42&&rr<RR) fioC(col,abs((a-me)*rr-quebra(rr,sec*5.+s+floor(T*18.))*.06*smoothstep(.0,.05,rr))+smoothstep(RR*.6,RR,rr)*.004,.0042*(1.-rr/RR),1.-t/.42,mix(k,vec3(.8,.7,1.),.2)); }
