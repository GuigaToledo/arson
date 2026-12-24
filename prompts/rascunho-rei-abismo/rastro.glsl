// rastro da espada: vU.x = idade (0 agora, 1 velho), vU.y = 0 por dentro, 1 na ponta
varying vec2 vU; uniform float uA;
void main(){ float x=vU.x,y=vU.y; float n=fbm(vec2(x*2.4-T*2.4,y*9.)), n2=fbm(vec2(x*7.-T*4.,y*22.+4.)); float ve=pow(max(0.,1.-x),1.25);
  float corpo=smoothstep(.12+.55*x,1.02,y+(n-.5)*.75)*ve, lin=smoothstep(.52,.80,n2)*smoothstep(.15,.9,y)*ve, fio=smoothstep(.84-.12*x,.99,y+(n-.5)*.10)*smoothstep(1.,.975,y)*pow(max(0.,1.-x),1.3);
  vec3 k=mix(vec3(.42,.008,.012),vec3(1.,.20,.02),smoothstep(.25,.8,n*ve+corpo*.35))*corpo*1.25+vec3(1.,.34,.05)*lin*.9+mix(vec3(1.,.90,.66),vec3(1.,.10,.015),smoothstep(.0,.45,x))*fio*1.5; float pt=smoothstep(0.,.10,x-.05*(1.-y)); gl_FragColor=vec4(k,(corpo*.45+fio*.5*(1.-x)*(1.-x)))*uA*pt; }
