// rastro da lâmina: faixa entre o caminho do fio e o do cabo; vP.x = idade (0 agora, 1 velho), vP.y = 0 por dentro, 1 no fio
varying vec2 vU; uniform float uA;
void main(){ float x=vU.x,y=vU.y; float n=fbm(vec2(x*2.2-T*1.5,y*13.)), n2=fbm(vec2(x*5.-T*3.,y*30.+4.)); float ve=pow(1.-x,1.3);
  float corpo=smoothstep(.10+.45*x,.98,y+(n-.5)*.55)*ve, fio=smoothstep(.90-.05*x,.985,y)*smoothstep(1.,.985,y)*pow(1.-x,.8), ris=smoothstep(.55,.80,n2)*smoothstep(.2,.9,y)*ve;
  vec3 k=vec3(.20,.045,.55)*corpo*1.15+vec3(.62,.30,1.)*ris*.8+vec3(1.,.93,1.)*fio*1.25+vec3(.75,.02,.10)*smoothstep(.72,.86,y)*(1.-smoothstep(.88,.95,y))*ve*n*.9; float pt=smoothstep(0.,.11,x-.05*(1.-y)); gl_FragColor=vec4(k,(corpo*.55+fio*.6))*uA*pt; }
