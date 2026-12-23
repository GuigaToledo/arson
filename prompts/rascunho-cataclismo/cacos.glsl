// vidro do céu. modo 0 = buraco já aberto (cosmo), 1 = preso e trincado, 2 = caco voando, 3 = lança de vidro
varying vec3 vN; varying vec2 vO; varying float vE, vTipo, vR, vF, vM; varying vec3 vP; uniform float uModo;
void main(){
  vec2 uv=gl_FragCoord.xy/res; vec2 p=mundoP(gl_FragCoord.xy); vec3 k=mix(KA,KB,smoothstep(-.35,.35,vO.x)); vec3 col; vec3 N=normalize(vN); if(!gl_FrontFacing&&uModo>1.5) N=-N;
  if(uModo<.5){ col=texture2D(uCosmo,uv).rgb*(1.-.45*smoothstep(X,X+.5,T)); float fe=smoothstep(FIMC-.9+(1.-vM)*.8,FIMC-.6+(1.-vM)*.8,T); float bo=fe*(1.-fe)*4.; col=mix(col,texture2D(uChao,uv).rgb,fe)+mix(k,vec3(1.),.4)*bo*.8; gl_FragColor=vec4(col,1.); return; }
  vec3 L=normalize(vec3(-.35,.75,.55)); float br=clamp(fract(sin(vR*91.7)*43.),0.,1.);
  if(uModo<1.5){
    if(vTipo>1.5){ float lz=.5+.5*dot(N.xy,normalize(vec2(-.4,.8))); vec3 cs=texture2D(uCosmo,uvDe(p+N.xy*.10)).rgb; col=mix(k*.18,mix(k,vec3(1.),.6),pow(lz,2.4))*.65+cs*.70; col+=vec3(1.)*smoothstep(.85,1.,ns(vec2(dot(p,vec2(-N.y,N.x))*60.,vR*50.)))*.5; col=mix(texture2D(uChao,uv).rgb,col,vF*(1.-smoothstep(9.2,10.,T))); gl_FragColor=vec4(col,1.); return; }
    vec2 of=(vec2(fract(vR*17.3),fract(vR*29.1))-.5)*.055*vF; col=texture2D(uChao,uvDe(p+of+(p-vO)*.10*vF)).rgb; float inc=fract(vR*7.7); float per=1.-smoothstep(.0,.8,vM-.55*0.);
    float risco=smoothstep(.30,.0,abs(fract(dot(p,normalize(vec2(1.,.55+inc)))*1.6+inc*3.+T*.05)-.5)-.10*inc); col+=mix(vec3(.55,.65,.9),k,.45)*(.030+.085*inc*risco)*vF; col+=texture2D(uCosmo,uvDe(p*.8+of*6.)).rgb*.10*vF*inc;
    float e=vE; float fr=exp(-max(T-vF*0.-T0,0.)*0.); float lon=1.-smoothstep(.35,1.45,vM), fio=.35+.65*ns(p*9.+inc*7.); col+=mix(k,vec3(1.),.35+.4*lon)*(smoothstep(.0052,.0010,e)*(.12+.88*lon)*fio+exp(-e*55.)*.20*lon)*vF; col*=1.-.35*smoothstep(.022,.008,e)*smoothstep(.004,.010,e)*vF; gl_FragColor=vec4(col,1.); return; }
  vec3 V=vec3(0.,0.,1.), Hh=reflect(-L,N); float sp=pow(max(dot(Hh,V),0.),22.), fre=pow(1.-abs(N.z),2.5);
  if(uModo<2.5){
    if(vTipo>1.5){ float lz=.35+.65*max(dot(N,L),0.); vec3 cs=texture2D(uCosmo,uvDe(CEN+N.xy*.7+(p-CEN)*.4)).rgb; col=cs*1.15+k*.30*lz+vec3(1.)*(sp+.35*pow(lz,6.)); }
    else { vec3 cena=texture2D(uChao,uvDe(vO+N.xy*.05)).rgb, cs=texture2D(uCosmo,uvDe(CEN+N.xy*.75+(p-CEN)*.25)).rgb; col=cena*1.5*(.5+.6*max(dot(N,L),0.))+cs*(.28+.9*fre)+vec3(1.,.97,.95)*sp*1.5+k*.06; col+=mix(k,vec3(1.),.6)*(smoothstep(.008,.001,vE)*1.0+exp(-vE*60.)*.28); }
  } else { float fac=.25+.9*max(dot(N,L),0.); vec3 cs=texture2D(uCosmo,uvDe(CEN+N.xy*.6)).rgb; vec3 kk=vO.x<.5?KA:KB; col=kk*fac*.85+cs*.45+mix(kk,vec3(1.),.7)*(sp*1.4+fre*.7)+vec3(1.)*smoothstep(.16,.02,vE)*.55; }
  float fx=T-X; float fl=step(0.,fx)*exp(-max(fx,0.)*5.5); col=mix(col,vec3(1.,.985,.96),clamp(fl,0.,1.)); float a=vF*(uModo<2.5?(vTipo>1.5?.90:clamp(.50+.5*fre+smoothstep(.012,.002,vE)+sp,0.,1.)):1.); gl_FragColor=vec4(col*a,a);
}
