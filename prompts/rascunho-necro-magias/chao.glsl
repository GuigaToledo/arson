// chão das magias do Necromancer: luzes, sombras, sangue derramado, fenda dos espinhos e poça de escuridão
uniform vec4 uCova[8];   // luzes: x, y, espalhamento (negativo = roxo), força
uniform vec4 uSomb[20]; uniform vec4 uPoca[16]; uniform vec4 uFenda; uniform vec2 uFen; uniform vec4 uNegro; uniform vec3 uCam; uniform float uEsc;
void main(){
  vec2 p=(gl_FragCoord.xy-.5*res)/res.y/uCam.z+uCam.xy; vec3 v=vec3(0.);
  vec3 col=chaoIso(p,0.,vec2(0.))*(2.35-.75*uEsc)+vec3(.018,.012,.022);
  for(int i=0;i<8;i++){ vec4 c=uCova[i]; if(c.w<=0.) continue; float d=length(plano(p,c.xy))/max(.2,abs(c.z)); v+=(c.z<0.?mix(vec3(.42,.07,.80),vec3(.80,.34,1.),exp(-d*5.)):mix(vec3(1.,.06,.03),vec3(1.,.30,.14),exp(-d*5.)))*c.w*(exp(-d*3.8)*.95+exp(-d*1.35)*.17); }
  // sangue no chão: mancha com respingos, mais escura na borda e com brilho molhado
  float sm=0.,sh_=0.; vec2 gr=vec2(0.); for(int i=0;i<16;i++){ vec4 s=uPoca[i]; if(s.w<=0.||s.z<=0.) continue; vec2 e=plano(p,s.xy); float r=length(e); if(r>s.z*2.) continue; float fi=float(i)*3.7; vec2 w=e/s.z; float R=.60+(fbm(w*1.9+fi)-.5)*1.05+(noise(w*7.+fi)-.5)*.14; float m=smoothstep(R,R-.07,r/s.z); float go=0.; for(int j=0;j<7;j++){ float n=float(j); vec2 z=vec2(hash(vec2(n,fi)),hash(vec2(n+9.,fi))); float aa=n*.8976+z.x*.8, rg=.045+.075*z.y; vec2 k=vec2(cos(aa),sin(aa)), v=w-k*(.92+.48*z.x); float ra=dot(v,k), ta=dot(v,vec2(-k.y,k.x)); go=max(go,smoothstep(rg,rg*.75,length(vec2(ra*.55,ta)))); } m=max(m,go)*s.w; if(m>sm){ sm=m; sh_=max(R-r/s.z,go*.12); } }
  if(sm>0.){ float n=fbm(p*34.), n2=fbm(p*34.+vec2(.12,.20)); vec3 sg=mix(vec3(.050,.001,.004),vec3(.30,.006,.012),smoothstep(0.,.35,sh_)); sg+=vec3(1.,.62,.58)*smoothstep(.10,.20,n2-n)*.35*step(.05,sh_); col=mix(col,sg,sm*.94); }
  col+=(col*3.6+.010)*v;
  for(int i=0;i<20;i++){ vec4 s=uSomb[i]; if(s.w>0.) col*=1.-s.w*smoothstep(s.z,s.z*.35,length(plano(p,s.xy))); }
  // fenda que corre do jogador até o alvo
  if(uFen.y>0.){ vec2 A=uFenda.xy, e=plano(p,A), B=plano(uFenda.zw,A); float co=length(B); vec2 d=B/co; float x=dot(e,d), y=dot(e,vec2(-d.y,d.x)); y+=(noise(vec2(x*16.,2.))-.5)*.13+(noise(vec2(x*55.,7.))-.5)*.035; float w=.042*smoothstep(0.,.18,x)*(1.-smoothstep(uFen.x*co-.14,uFen.x*co,x))*(.6+.8*noise(vec2(x*9.,4.))); float m=smoothstep(w,w*.45,abs(y))*step(.002,w); float t2=fbm(e*26.); vec3 te=mix(vec3(.030,.022,.026),vec3(.21,.15,.14),smoothstep(.3,.7,t2)); float mo=smoothstep(w*3.4+.004,w*1.2,abs(y)+(t2-.5)*.05)*step(.004,w); col=mix(col,te,mo*.85*uFen.y); col=mix(col,vec3(.006,.003,.010)+vec3(.42,.09,.85)*smoothstep(w,0.,abs(y))*.40*uFen.y,m*uFen.y); }
  if(uNegro.z>.004){ vec2 e=plano(p,uNegro.xy); float g=length(e), an=atan(e.y,e.x); vec2 u=vec2(cos(an),sin(an)); float bo=(fbm(u*2.3+3.)-.5)*.62+(noise(u*7.+T*.35)-.5)*.30+(fbm(e*11.-u*T*.5)-.5)*.22, d=g/uNegro.z+bo; float m=smoothstep(1.,.80,d);
    float n=fbm(e*6.+fbm(e*9.+T*.3)*2.2-u*T*.4), n2=fbm(e*12.-n*2.6+T*.2); float ve=pow(max(0.,1.-abs(n2-.5)*5.5),5.); vec3 c=mix(vec3(.006,.003,.010),vec3(.095,.018,.16),smoothstep(.45,.78,n))+vec3(.40,.07,.75)*ve*uNegro.w*.45; col=mix(col,c,m*.90*min(1.,uNegro.w)); }
  vec2 vv=gl_FragCoord.xy/res-.5; col*=1.-dot(vv,vv)*.75; gl_FragColor=vec4(pow(max(col,0.),vec3(.94)),1.);
}
