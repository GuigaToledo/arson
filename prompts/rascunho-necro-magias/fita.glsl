// fio que liga dois pontos: vU.x ao longo (0 origem, 1 destino), vU.y atravessado (0..1). uB 0 = sangue, 1 = sombra; uS semente; uQt = quanto já saiu
varying vec2 vU; uniform float uA,uB,uS,uQt;
void main(){ float x=vU.x,y=vU.y*2.-1., an=smoothstep(uQt,uQt-.05,x)*smoothstep(uQt-1.05,uQt-.97,x); float m=0.,l=0.,h=0.,pro=0.;
  // três filetes trançados que engrossam, afinam e se partem em gotas
  for(int i=0;i<3;i++){ float k=float(i); float ce=sin(x*(9.+k*3.)-T*(3.2+k)+uS+k*2.1)*(.34+.12*k)*(.35+.65*sin(x*3.14))+(noise(vec2(x*15.-T*4.,uS+k*7.))-.5)*.36; float g=fbm(vec2(x*(12.+k*5.)-T*5.5,uS+k*9.)); float w=(k<.5?.25:.13)*smoothstep(.30,.62,g+(k<.5?.14:.02))*(.45+.55*smoothstep(0.,.16,x)); float d=abs(y-ce)/max(w,.012); float a=smoothstep(1.,.62,d)*step(.02,w); if(a>m){ m=a; pro=1.-d; l=smoothstep(.40,.0,length(vec2((y-ce)/max(w,.02)-.35,(g-.62)*3.))); } h+=exp(-abs(y-ce)*7.)*(.25+g); }
  vec3 sg=mix(vec3(.13,.0,.004),vec3(.74,.010,.018),smoothstep(0.,1.,pro))+vec3(1.,.50,.42)*l*.7, so=mix(vec3(.40,.06,.74),vec3(.012,.003,.020),smoothstep(0.,.65,pro)); h*=.24*(1.-abs(y));
  gl_FragColor=vec4(mix(sg,so,uB)*m+mix(vec3(.80,.02,.02),vec3(.34,.05,.66),uB)*h*(1.-m),m*.95)*uA*an; }
