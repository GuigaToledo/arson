// peças da cena: modo 0 personagem, 1 corpo de sombra, 2 mão de osso, 3 fumaça, 4 torrão, 5 chama do olho, 6 anel de poeira
varying vec2 vU, vP; uniform sampler2D uTex; uniform vec4 uQuad; uniform vec2 uFolha; uniform float uModo, uA, uB, uS, uLuz; uniform vec4 uClip; uniform vec2 uPe, uOlho;
float borda(vec2 q,float s){ float a=atan(q.y,q.x); return length(q)+(noise(vec2(cos(a),sin(a))*2.6+s)-.5)*.42+(noise(vec2(cos(a),sin(a))*8.+s*3.)-.5)*.16; }
vec4 am(vec2 f){ if(f.x<.5||f.y<.5||f.x>uQuad.z-.5||f.y>uQuad.w-.5) return vec4(0.); vec4 c=texture2D(uTex,(uQuad.xy+f)/uFolha); return c; }
// distância até a borda entre pedaços: rachadura de pedra, não curva de nível
float rachas(vec2 g){ vec2 i=floor(g),f=fract(g); float a=9.,b=9.; for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){ vec2 c=vec2(float(x),float(y)); vec2 o=vec2(hash(i+c),hash(i+c+41.7)); float d=length(c+o*.9-f); if(d<a){b=a;a=d;}else if(d<b)b=d; } return b-a; }
void main(){
  vec4 o=vec4(0.);
  float fora=1.; if(uClip.z>0.){ vec2 q=plano(vP,uClip.xy); float d=borda(q/uClip.z,uClip.w); fora=(vP.y<uClip.y||abs(q.x)>uClip.z*1.02)?smoothstep(1.01,.985,d):1.; }
  if(uModo<2.5){
    vec2 f=(vU*(uQuad.zw+2.*uPe)-uPe); f.y=uQuad.w-f.y;           // folga em volta para a fumaça
    vec4 c=am(f); vec3 rgb=c.rgb; float a=c.a;
    float bd=clamp(a-am(f+vec2(-2.,-2.)).a,0.,1.)+clamp(a-am(f+vec2(2.,-2.)).a,0.,1.), bb=clamp(a-am(f+vec2(0.,3.)).a,0.,1.);
    if(uModo<.5){ if(uS>.5){ float l=dot(rgb,vec3(.3,.5,.2)); float vd=smoothstep(.01,.07,rgb.g-rgb.r)*(1.-smoothstep(.45,.65,l)); rgb=mix(rgb,mix(vec3(.030,.020,.045),vec3(.40,.24,.52),smoothstep(.06,.55,l)),vd); }
      rgb*=.86; rgb*=1.-.80*uB; rgb+=vec3(.45,.16,1.)*uLuz*(bb*.55+c.a*.10*smoothstep(0.,uQuad.w,f.y)); o=vec4(rgb*a,a)*uA; }
    else if(uModo<1.5){
      float l=sqrt(max(0.,dot(rgb,vec3(.35,.45,.2))));
      float l2=sqrt(max(0.,dot(am(f+vec2(-1.5,-2.)).rgb,vec3(.35,.45,.2)))); vec3 k=mix(vec3(.012,.007,.024),vec3(.115,.078,.200),smoothstep(.10,.46,l)); k=mix(k,vec3(.35,.26,.54),smoothstep(.42,.95,l)); k*=clamp(1.+(l-l2)*2.6,.45,1.9);
      // veias que queimam por dentro
      vec2 g=f*.066+uS*3.; g+=vec2(noise(f*.16+3.),noise(f*.16+9.))*.75; float fr=rachas(g); float onde=smoothstep(.46,.72,noise(f*.040+uS*2.3)+uB*.5)*smoothstep(9.,24.,length((f-uOlho)*vec2(1.,1.15))); float pul=.55+.45*sin(T*3.2-f.y*.05+uS);
      float ve=smoothstep(.070,.012,fr)*onde, ha=smoothstep(.42,.0,fr)*onde;
      k*=1.-.7*smoothstep(.16,.04,fr)*onde; k+=vec3(.62,.20,1.)*ve*(.65+.85*pul)*(1.+uB); k+=vec3(.20,.035,.46)*ha*ha*pul*.75;
      k+=vec3(.42,.26,.85)*bd*.22+vec3(.55,.16,1.)*bb*(.12+uLuz); k+=vec3(.62,.30,1.)*uB*(.15+l*1.0);
      // fumaça que sai da silhueta e sobe
      float fu=0.; vec2 sv=vec2(0.); for(int i=1;i<=9;i++){ float n=float(i); vec2 dv=vec2((noise(vec2(f.y*.045+T*1.5,n*.35+uS))-.5)*n*4.6+n*.7,n*4.3); fu+=am(f+dv).a*(1.-n/10.); } fu/=4.5;
      float nf=fbm(f*.060+vec2(uS,T*2.0)); fu*=smoothstep(.34,.62,nf+fu*.10); fu=min(fu*1.7,.97);
      vec3 cf=mix(vec3(.030,.014,.062),vec3(.42,.20,.80),smoothstep(.42,.78,nf));
      float pe=smoothstep(uQuad.w,uQuad.w-26.,f.y); float ca=a*(1.-.55*(1.-pe)*smoothstep(.35,.65,fbm(f*.09+vec2(0.,T*1.4))));   // pés desfeitos em névoa
      float af=fu*(1.-ca); o=vec4(k*ca+cf*af,ca+af)*uA; }
    else { rgb*=1.08; rgb+=vec3(.45,.14,1.)*uLuz*.16*smoothstep(uQuad.w*.35,uQuad.w*.78,f.y)*a; o=vec4(rgb*a,a)*uA; }
    o*=fora;
  } else if(uModo<3.5){ vec2 q=vU*2.-1.; float n=fbm(q*1.7+uS+vec2(0.,-T*.35)), n2=fbm(q*3.6+uS*2.+n*1.4); float d=1.-length(q*(1.+.25*(n-.5))); float a=smoothstep(.0,.75,d+(n2-.5)*.95-uB*.55)*smoothstep(0.,.25,1.-length(q));
    float lz=fbm(q*1.7+uS+vec2(.10,.14-T*.35))-n; vec3 k=mix(vec3(.040,.020,.075),vec3(.30,.165,.50),smoothstep(.32,.72,n2)); k*=1.+lz*4.; k=mix(k,vec3(.26,.205,.18)*(.7+n2*.7),uLuz); a*=uA; o=vec4(max(k,0.)*a,a); }
  else if(uModo<4.5){ vec2 q=vU*2.-1.; float a=atan(q.y,q.x),r=length(q); float R=.62+.34*noise(vec2(cos(a),sin(a))*1.4+uS); float m=smoothstep(R,R-.12,r); vec2 n=q/R; float l=.45+.55*dot(normalize(vec3(n*1.1,sqrt(max(.05,1.-dot(n,n))))),normalize(vec3(-.5,.7,.6))); vec3 k=mix(vec3(.035,.022,.022),vec3(.24,.17,.135),l*(.55+.7*noise(q*4.+uS))); k+=vec3(.4,.12,.9)*uLuz*smoothstep(0.,-.9,q.y)*.35; o=vec4(k*m,m)*uA*fora; }
  else if(uModo<5.5){ vec2 q=vec2(vU.x*2.-1.,vU.y); q.x+=(noise(vec2(q.y*3.-T*4.,uS))-.5)*.9*q.y; float w=.44*(1.-q.y*.88)*smoothstep(-.02,.16,q.y); float n=noise(vec2(q.x*3.,q.y*3.-T*6.)+uS); float d=abs(q.x)/max(w,.01)+(n-.5)*.9*q.y; float f=smoothstep(1.1,.2,d)*smoothstep(1.,.35,q.y+n*.25); vec2 e=(q-vec2(0.,.15))*vec2(1.,2.1); float nu=exp(-dot(e,e)*34.); float ha=exp(-dot(e,e)*3.6)*smoothstep(1.,.5,abs(vU.x*2.-1.))*smoothstep(0.,.08,vU.y);
    vec3 k=vec3(.50,.10,1.)*f*1.0+vec3(.90,.62,1.)*nu*1.5+vec3(.30,.06,.75)*ha*.35; o=vec4(k*uA,0.); }
  else { vec2 q=vU*2.-1.; float r=length(q),a=atan(q.y,q.x); float n=fbm(vec2(cos(a),sin(a))*3.+r*4.-T); float m=exp(-pow((r-uB*.86)*(7.),2.))*(.25+1.1*n)*uA*smoothstep(1.,.88,r); o=vec4(mix(vec3(.13,.10,.10),vec3(.35,.13,.80),uLuz)*m,m*(1.-uLuz*.75)); }
  gl_FragColor=o;
}
