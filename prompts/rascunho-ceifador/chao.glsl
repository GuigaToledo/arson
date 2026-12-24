// chão com as covas: buraco escuro com parede de terra, névoa violeta dentro e borda rachada
uniform vec4 uCova[8];   // x, y, raio aberto, força da luz
uniform vec4 uSomb[20];   // x, y, raio, força
uniform vec3 uCam; uniform float uEsc;
float borda(vec2 q,float s){ float a=atan(q.y,q.x); return length(q)+(noise(vec2(cos(a),sin(a))*2.6+s)-.5)*.42+(noise(vec2(cos(a),sin(a))*8.+s*3.)-.5)*.16; }
void main(){
  vec2 p=(gl_FragCoord.xy-.5*res)/res.y/uCam.z+uCam.xy;
  float luz=0.; vec3 v=vec3(0.);
  vec3 col=chaoIso(p,0.,vec2(0.))*(2.35-.75*uEsc)+vec3(.016,.013,.026);
  for(int i=0;i<8;i++){ vec4 c=uCova[i]; float d=length(plano(p,c.xy)); v+=vec3(.42,.13,1.)*c.w*(exp(-d*4.2)*.85+exp(-d*1.5)*.13); }
  col+=(col*3.4+.012)*v;
  for(int i=0;i<20;i++){ vec4 s=uSomb[i]; if(s.w>0.) col*=1.-s.w*smoothstep(s.z,s.z*.35,length(plano(p,s.xy))); }
  for(int i=0;i<4;i++){ vec4 c=uCova[i]; if(c.z<=.004) continue; float s=float(i)*7.3+2.;
    vec2 q=plano(p,c.xy); float r=c.z, d=borda(q/r,s), g=length(q);
    // terra levantada e rachada em volta
    float a=atan(q.y,q.x), an=smoothstep(1.62,1.0,d);
    vec2 tq=q+vec2(noise(q*31.),noise(q*31.+7.))*.03; float torr=fbm(tq*38.+s); vec3 terra=mix(vec3(.030,.020,.020),vec3(.27,.19,.15),smoothstep(.25,.75,torr));
    float solta=smoothstep(.40,.52,an*(.45+1.05*fbm(q*17.+s)));
    float lad=torr-fbm((tq+vec2(-.007,.013))*38.+s); terra*=clamp(1.+lad*5.,.25,2.4);
    terra+=vec3(.42,.13,1.)*c.w*.20*smoothstep(1.35,1.,d);
    col=mix(col,terra,solta*step(1.,d));
    float ra=abs(noise(vec2(a*3.2+s,g*5.))-.5)*2.; float fen=smoothstep(.10,.02,ra/(1.6-min(d,1.5)+.2))*smoothstep(2.1,1.05,d)*step(1.,d);
    col=mix(col,vec3(.012,.006,.018)+vec3(.50,.14,1.)*c.w*.55*smoothstep(1.9,1.,d),fen*.9);
    // dentro
    if(d<1.02){
      float cima=borda(plano(p+vec2(0.,r*.30),c.xy)/r,s);            // o que está sob a borda de trás é parede
      float par=smoothstep(.98,1.03,cima); float fundo=clamp((1.-d)*1.6,0.,1.);
      vec2 w=q*9.; float n=fbm(w+vec2(fbm(w*.8+T*.35)*2.6,-T*.55)+s); float n2=fbm(w*1.9-vec2(T*.3,T*.8)+n*2.);
      vec3 nev=mix(vec3(.006,.002,.014),vec3(.16,.035,.42),smoothstep(.38,.80,n)); nev+=vec3(.62,.22,1.)*pow(smoothstep(.50,.86,n2),2.)*.85; nev*=.35+c.w*1.1;
      vec2 e=vec2(p.x*60.,p.y*150.); float est=noise(e+s)*.6+noise(e*vec2(.4,1.7))*.4; vec3 pared=mix(vec3(.022,.013,.016),vec3(.115,.074,.060),est); float prof=clamp((cima-1.)/.34,0.,1.);
      pared=pared*(.35+.65*prof)+vec3(.40,.11,.95)*c.w*(1.-prof)*.34;
      vec3 dn=mix(nev,pared,par); dn*=.45+.55*smoothstep(1.,.86,d)+par*.4; col=mix(col,dn,smoothstep(1.02,.985,d));
      col+=vec3(.55,.20,1.)*c.w*.40*smoothstep(.055,.0,abs(d-.985))*(.4+.6*noise(vec2(a*5.,T*2.)));
    } }
  vec2 vv=gl_FragCoord.xy/res-.5; col*=1.-dot(vv,vv)*.75;
  gl_FragColor=vec4(pow(max(col,0.),vec3(.94)),1.);
}
