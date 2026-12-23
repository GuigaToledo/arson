// o outro lado: duas forças em guerra, com a frente de choque no meio
vec3 estrelas(vec2 p,float e,float s){ vec2 g=p*e, id=floor(g), f=fract(g)-.5; float h=hash(id+s); if(h<.86) return vec3(0.); f-=(vec2(hash(id+s+3.),hash(id+s+8.))-.5)*.7; float d=length(f), b=pow((h-.86)/.14,3.); return mix(vec3(.7,.8,1.),vec3(1.,.86,.7),hash(id+s+5.))*(smoothstep(.10,.0,d)*(.35+b)+b*.10/(1.+d*d*260.))*(.75+.25*sin(T*3.+h*90.)); }
// densidade da nuvem de cada lado; lad = -1 (A, vem da esquerda) ou 1 (B)
float massaE(vec2 p,float lad,float tp){ vec2 q=p*vec2(1.,1.25); q.x-=lad*-1.*T*.10; vec2 w=vec2(fb3(q*1.6+tp*3.+T*.06),fb3(q*1.6+9.-T*.05))-.5;
  float n=fb(q*3.0+w*(tp<.5?2.2:1.7)+vec2(lad*T*.12,tp<.5?-T*.10:0.)); float cr=1.-abs(2.*fb(q*5.2+w*3.1+2.)-1.); return n*.74+cr*cr*.27+(ns(q*46.+w*20.)-.5)*.035; }
vec3 corE(float tp,float d,float l,vec2 p){
  if(tp<.5){ vec3 c=mix(vec3(.05,.004,.012),vec3(.42,.035,.015),smoothstep(.25,.45,d)); c=mix(c,vec3(1.,.27,.02),smoothstep(.42,.60,d)); c=mix(c,vec3(1.,.72,.18),smoothstep(.56,.70,d+l*.5)); return mix(c,vec3(1.,.97,.80),smoothstep(.68,.82,d+l*.7)); }      // fogo
  if(tp<1.5){ vec3 c=mix(vec3(.012,.010,.055),vec3(.07,.07,.30),smoothstep(.25,.45,d)); c=mix(c,vec3(.20,.26,.78),smoothstep(.42,.60,d+l*.6)); c=mix(c,vec3(.44,.62,1.),smoothstep(.60,.78,d+l*.7)); return mix(c,vec3(.95,.98,1.),smoothstep(.80,1.02,d+l*.8)); }       // tempestade
  if(tp<2.5){ vec3 c=mix(vec3(.004,.02,.06),vec3(.02,.13,.32),smoothstep(.25,.45,d)); c=mix(c,vec3(.10,.50,.85),smoothstep(.42,.60,d+l*.6)); c=mix(c,vec3(.50,.88,1.),smoothstep(.60,.77,d+l*.7)); return mix(c,vec3(1.),smoothstep(.79,1.0,d+l*.8)); }                    // gelo
  if(tp<3.5){ vec3 c=mix(vec3(.004,.022,.012),vec3(.02,.15,.05),smoothstep(.25,.45,d)); c=mix(c,vec3(.12,.52,.08),smoothstep(.42,.60,d+l*.6)); c=mix(c,vec3(.45,.86,.14),smoothstep(.61,.79,d+l*.7)); return mix(c,vec3(.95,1.,.60),smoothstep(.83,1.06,d+l*.8)); }          // natureza
  if(tp<4.5){ vec3 c=mix(vec3(.022,.0,.004),vec3(.22,.004,.012),smoothstep(.25,.45,d)); c=mix(c,vec3(.70,.015,.025),smoothstep(.42,.60,d+l*.5)); c=mix(c,vec3(1.,.16,.10),smoothstep(.58,.74,d+l*.8)); return mix(c,vec3(1.,.62,.48),smoothstep(.76,.94,d+l*.8)); }              // sangue
  vec3 c=mix(vec3(.003,.0,.010),vec3(.035,.010,.085),smoothstep(.28,.48,d)); c=mix(c,vec3(.22,.06,.48),smoothstep(.46,.62,d+l*.8)); c=mix(c,vec3(.48,.17,.95),smoothstep(.63,.82,d+l*.8)); return mix(c,vec3(.88,.72,1.),smoothstep(.85,1.08,d+l*.8)); }                                // escuridão
void main(){
  vec2 p=mundoP(gl_FragCoord.xy)-CEN; float suga=smoothstep(TF-1.25,TF-.30,T); { float r=length(p); p=rot(suga*2.6*exp(-r*1.6))*p*(1.+suga*1.3*exp(-r*1.2)); }
  float ta=CL*2., tb=ta+1.; vec2 pf=p*.86; float fr=(fb3(vec2(pf.y*2.2-T*.35,T*.22))-.5)*.62+.10*sin(T*1.1)+.10*sin(pf.y*4.+T*1.7); float x=pf.x-fr;
  vec3 col=vec3(.006,.005,.016)+estrelas(pf+vec2(T*.008,0.),26.,1.)*.7;
  // camada de trás, mais lenta e escura
  { vec2 z=pf*.62+4.; float d=massaE(z,x<0.?-1.:1.,x<0.?0.:1.); vec3 c=corE(x<0.?ta:tb,d*.86,0.,z); col+=c*.42*smoothstep(.02,.35,abs(x)); }
  col+=estrelas(pf*1.1+vec2(T*.016,2.),15.,4.);
  float lad=x<0.?-1.:1., tp=x<0.?ta:tb; vec2 lu=vec2(-lad*.045,.022); float pres=exp(-abs(x)*4.); float dA=massaE(pf,lad,mod(tp,2.)), dL=massaE(pf+lu,lad,mod(tp,2.)); float l=(dA-dL)*2.2;
  float d=dA+pres*.16+.05; float a=smoothstep(.30,.56,d+.05*sin(pf.y*3.)); vec3 c=corE(tp,d,l,pf); col=mix(col,c,a);
  // jatos que correm para a frente de choque
  { float y=pf.y*7.+(fb3(pf*3.+T*.2)-.5)*2.4; float j=ns(vec2(y,3.+lad)), v=ns(vec2(x*lad*2.6+T*2.6,y*2.)); float s=smoothstep(.62,.86,j)*smoothstep(.40,.80,v)*smoothstep(1.1,.10,abs(x)); col+=corE(tp,.70,.1,pf)*s*.85; }
  // relâmpagos dentro da nuvem B da Arcanista; pulso nas outras
  if(CL<.5&&x>0.) for(int i=0;i<3;i++){ float fi=float(i), k=floor(T*2.6+fi*.37), h=h1(k,fi); if(h<.35) continue; float f=1.-fract(T*2.6+fi*.37); vec2 o=vec2(.95-.3*fi*h,(h1(k,fi+5.)-.5)*1.1); raio(col,pf,o,vec2(fr+.03,(h1(k,fi+9.)-.5)*.7),.010,.13,f*f,k*3.+fi); }
  // a frente: linha branca, explosões e faíscas
  { float e=abs(x+(fb3(pf*9.+T*1.4)-.5)*.13); float mo=.85+.55*ns(vec2(pf.y*5.-T*2.,T*2.)); col+=mix(KA,KB,smoothstep(-.10,.10,x))*exp(-e*11.)*.70*mo; col+=vec3(1.,.96,.92)*(exp(-e*46.)*1.25+exp(-e*16.)*.28)*mo;
    for(int i=0;i<4;i++){ float fi=float(i), k=floor(T*1.7+fi*.25), u=fract(T*1.7+fi*.25); vec2 o=vec2(0.,(h1(k,fi)-.5)*1.1); o.x=(fb3(vec2(o.y*2.2-T*.35,T*.22))-.5)*.62+.10*sin(T*1.1)+.10*sin(o.y*4.+T*1.7); vec2 q=pf-o; float r=length(q), n=ns(normalize(q)*5.+k*3.)*.6+ns(normalize(q)*13.+k)*.4; col+=mix(mix(KA,KB,h1(k,fi+3.)),vec3(1.),.45)*exp(-r*(9.+26.*u))*(1.-u)*1.2; col+=vec3(1.,.95,.9)*smoothstep(.62,.80,n)*exp(-abs(r-.30*ease(u))*20.)*(1.-u)*.8; } }
  col*=.93+.2*suga; gl_FragColor=vec4(col,1.);
}
