// chão com o portal: poço de sangue em brasa, borda de pedra quebrada e rachaduras que correm no chão
uniform vec4 uCova[8];   // luzes: x, y, tamanho do espalhamento, força
uniform vec4 uSomb[20]; uniform vec4 uPortal; uniform vec4 uTalho[2];   // portal: x, y, raio aberto, brasa; talho: x, y, ângulo, força
uniform vec3 uCam; uniform float uEsc, uRacha; uniform vec4 uNegro;   // magia negra: x, y, raio, força
float borda(vec2 q,float s){ float a=atan(q.y,q.x); return length(q)+(noise(vec2(cos(a),sin(a))*2.6+s)-.5)*.34+(noise(vec2(cos(a),sin(a))*8.+s*3.)-.5)*.17; }
void main(){
  vec2 p=(gl_FragCoord.xy-.5*res)/res.y/uCam.z+uCam.xy; vec3 v=vec3(0.);
  vec3 col=chaoIso(p,0.,vec2(0.))*(2.35-.75*uEsc)+vec3(.018,.012,.022);
  for(int i=0;i<8;i++){ vec4 c=uCova[i]; if(c.w<=0.) continue; float d=length(plano(p,c.xy))/max(.2,abs(c.z)); v+=(c.z<0.?mix(vec3(.42,.07,.80),vec3(.80,.34,1.),exp(-d*5.)):mix(vec3(1.,.06,.02),vec3(1.,.36,.10),exp(-d*5.)))*c.w*(exp(-d*3.8)*.95+exp(-d*1.35)*.17); }
  col+=(col*3.6+.010)*v;
  for(int i=0;i<20;i++){ vec4 s=uSomb[i]; if(s.w>0.) col*=1.-s.w*smoothstep(s.z,s.z*.35,length(plano(p,s.xy))); }
  vec2 q=plano(p,uPortal.xy); float g=length(q), a=atan(q.y,q.x);
  // rachaduras: raios quebrados que saem do centro e queimam
  if(uRacha>0.){ float al=0., br=0.; for(int i=0;i<11;i++){ float f=float(i), an=f*.5712+hash(vec2(f,3.))*.35, co=uRacha*(.30+.36*hash(vec2(f,7.))); vec2 d=vec2(cos(an),sin(an)); float x=dot(q,d), y=dot(q,vec2(-d.y,d.x)); y+=(noise(vec2(x*13.,f*9.))-.5)*.090*smoothstep(0.,.2,x)+(noise(vec2(x*48.,f*5.))-.5)*.022; float w=.0165*(1.-x/max(co,.01)); float m=step(0.,x)*step(x,co); al=max(al,m*smoothstep(w,w*.45,abs(y))); br=max(br,m*exp(-abs(y)*34.)*(1.-x/max(co,.01))); }
    float pu=.65+.35*noise(vec2(g*14.-T*3.,a*3.)); col=mix(col,vec3(.014,.004,.006)+mix(vec3(.75,.02,.01),vec3(1.,.46,.10),al*pu*uPortal.w)*uPortal.w*pu*1.25,al); col+=vec3(.75,.06,.015)*br*uPortal.w*.42*pu; }
  float r=uPortal.z;
  if(r>.004){ float d=borda(q/r,4.);
    float an=smoothstep(1.55,1.0,d); vec2 tq=q+vec2(noise(q*31.),noise(q*31.+7.))*.03; float torr=fbm(tq*30.); vec3 terra=mix(vec3(.022,.016,.018),vec3(.20,.13,.115),smoothstep(.25,.75,torr)); float lad=torr-fbm((tq+vec2(-.008,.014))*30.); terra*=clamp(1.+lad*6.,.2,2.6);
    terra+=vec3(1.,.13,.025)*uPortal.w*(.50*smoothstep(1.22,1.,d)+.10*smoothstep(1.5,1.,d)); col=mix(col,terra,smoothstep(.36,.50,an*(.50+1.0*fbm(q*15.)))*step(1.,d));
    if(d<1.03){ float cima=borda(plano(p+vec2(0.,r*.34),uPortal.xy)/r,4.), par=smoothstep(.97,1.03,cima);
      // redemoinho: sangue espesso com veios de brasa girando para o fundo escuro
      vec2 e=q/r; float re=length(e), gi=2.4/(re+.35)-T*.95, cg=cos(gi), sg=sin(gi); vec2 w=mat2(cg,-sg,sg,cg)*e*3.1; float n=fbm(w+fbm(w*1.6+T*.25)*1.9), n2=fbm(w*2.4-n*2.2); float ve=pow(smoothstep(.42,.80,n2+.10*n),1.8);
      vec3 sa=mix(vec3(.020,.001,.004),vec3(.46,.010,.014),smoothstep(.30,.72,n)); sa=mix(sa,vec3(1.,.16,.02),ve*.95)+vec3(1.,.62,.22)*pow(ve,4.)*1.0; sa*=mix(.10,1.15,smoothstep(.06,.75,re)); sa*=.25+uPortal.w;
      float es=noise(vec2(p.x*60.,p.y*150.))*.6+noise(vec2(p.x*24.,p.y*250.))*.4, pr=clamp((cima-1.)/.38,0.,1.); vec3 pa=mix(vec3(.018,.010,.012),vec3(.13,.080,.070),es)*(.3+.7*pr)+vec3(1.,.11,.02)*uPortal.w*(1.-pr)*.62;
      vec3 dn=mix(sa,pa,par); col=mix(col,dn,smoothstep(1.03,.985,d)); col+=vec3(1.,.24,.05)*uPortal.w*.75*smoothstep(.05,0.,abs(d-.985))*(.35+.65*noise(vec2(a*5.,T*2.))); } }
  // poça de magia negra: líquido escuro que se espalha em línguas, com veios roxos correndo por dentro
  if(uNegro.z>.004){ vec2 e=plano(p,uNegro.xy); float g=length(e), an=atan(e.y,e.x); vec2 u=vec2(cos(an),sin(an)); float bo=(fbm(u*2.3+3.)-.5)*.62+(noise(u*7.+T*.35)-.5)*.30+(fbm(e*11.-u*T*.5)-.5)*.22, d=g/uNegro.z+bo; float m=smoothstep(1.,.90,d);
    float gi=1.6/(g/uNegro.z+.5)-T*.35, cg=cos(gi), sg=sin(gi); vec2 w=mat2(cg,-sg,sg,cg)*e*6.5; float n=fbm(w+fbm(w*1.4+T*.3)*2.2), n2=fbm(w*1.9-n*2.6+T*.2); float ve=pow(max(0.,1.-abs(n2-.5)*5.5),5.);
    vec3 c=mix(vec3(.006,.003,.010),vec3(.115,.018,.19),smoothstep(.45,.78,n))+mix(vec3(.38,.05,.72),vec3(.92,.62,1.),ve)*ve*uNegro.w*.95; float f=exp(-abs(d-.96)*17.)*(.35+.9*noise(u*5.-T*.9)); c+=vec3(.55,.13,1.)*f*uNegro.w*.85; col=mix(col,c,m*.95*min(1.,uNegro.w*2.)); col+=vec3(.40,.07,.72)*exp(-max(0.,d-.94)*6.)*(1.-m)*uNegro.w*.40; }
  // talho em brasa que a espada deixa no chão
  for(int i=0;i<2;i++){ vec4 t=uTalho[i]; if(t.w<=0.) continue; vec2 z=plano(p,t.xy); float rr=length(z), aa=atan(z.y,z.x)-t.z; aa=abs(mod(aa+3.1416,6.2832)-3.1416); float w=.016*(1.-aa/1.05)*(.5+noise(vec2(aa*14.,t.z*3.+2.))), dd=abs(rr-.42+(noise(vec2(aa*9.,3.))-.5)*.028); float m=smoothstep(w,w*.35,dd)*step(aa,1.05); col=mix(col,vec3(.012,.005,.005)+mix(vec3(.6,.02,.01),vec3(1.,.55,.16),t.w*t.w)*t.w*1.3,m); col+=vec3(1.,.10,.02)*exp(-dd*30.)*smoothstep(1.05,.4,aa)*t.w*.34; }
  vec2 vv=gl_FragCoord.xy/res-.5; col*=1.-dot(vv,vv)*.75; gl_FragColor=vec4(pow(max(col,0.),vec3(.94)),1.);
}
