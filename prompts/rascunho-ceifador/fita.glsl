// cauda da alma: fita que segue o voo; vU.x = 0 na cabeça e 1 na ponta, vU.y = -1..1 de lado a lado
varying vec2 vU; uniform float uA, uS;
void main(){ float x=vU.x,y=vU.y; float n=fbm(vec2(x*4.5-T*2.6+uS,y*1.5+uS)), n2=fbm(vec2(x*9.-T*4.5,y*3.2+uS*2.));
  float fio=abs(y+(n-.5)*1.5*x); float m=smoothstep(1.,.25,abs(y)+(n2-.5)*.9*(.3+x))*smoothstep(.02,.55,n+.62*(1.-x)-.32*x)*pow(1.-x,.8);
  float mecha=smoothstep(.30,.0,fio)*(1.-x)+smoothstep(.16,.0,abs(y-.45+(n2-.5)*1.4))*.55*(1.-x)+smoothstep(.16,.0,abs(y+.5+(n-.5)*1.6))*.45*(1.-x);
  vec3 k=mix(vec3(.10,.025,.30),vec3(.46,.17,.98),n2*1.25)*m*1.05+vec3(.66,.42,1.)*mecha*m*.85; gl_FragColor=vec4(k,m*.50)*uA; }
