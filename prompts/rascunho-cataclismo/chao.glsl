// chão rachado: as fendas mostram o mesmo cosmo que está do outro lado do céu
void main(){
  vec2 p=mundoP(gl_FragCoord.xy); vec2 g=plano(p,PE); float d=length(g), fx=T-X, on=ondaN(), du=desdeOnda(); vec2 dir=g/max(d,.001);
  float anda=0.; { float Rw=2.9*ease(du/1.0); float b=exp(-pow((d-Rw)*7.,2.))*(1.-smoothstep(.6,1.,du)); anda+=b; } if(fx>0.){ float Rw=3.3*ease(fx/.9); anda+=2.2*exp(-pow((d-Rw)*4.,2.))*(1.-smoothstep(.7,1.1,fx)); }
  vec2 pd=p-vec2(dir.x,dir.y*.5)*anda*.060; vec3 col=chaoIso(pd,0.,PE); col*=1.+anda*1.3;
  float ab=smoothstep(.3,T0,T)*(1.-smoothstep(FIMC,FIMC+1.2,T)); float aberto=on<0.?0.:clamp((on+min(du*2.,1.))/4.,0.,1.)*(1.-smoothstep(X,X+.5,T));
  col*=mix(vec3(1.),vec3(.50,.47,.66),ab);
  // luz que desce do rasgo
  { vec3 cs=texture2D(uCosmo,uvDe(vec2(clamp(p.x,-.7,.7)*.7,CEN.y+(p.y+.4)*.25))).rgb; vec3 k=mix(KA,KB,smoothstep(-.55,.55,p.x)); float at=exp(-length((p-vec2(0.,-.05))*vec2(.85,1.5))*1.25); col+=col*(k*8.5+cs*3.)*at*aberto*(.85+.25*ns(vec2(T*6.,1.))); col+=col*mix(vec3(.9),k,.5)*9.*exp(-d*2.2)*exp(-du*5.); }
  // rachaduras: cada onda leva mais longe e abre mais
  vec2 u=g/3.4+.5; if(u.x>0.&&u.x<1.&&u.y>0.&&u.y<1.&&on>=0.){
    vec4 m=texture2D(uRach,u); float fim=fx>.05?1.:0., alc=on<.5?.42*ease(du/.35):on<1.5?.42+.40*ease(du/.35):on<2.5?.82+.42*ease(du/.35):1.24+.46*ease(du/.35); if(T>TF) alc=1.70; alc+=fim*2.;
    float lar=(.16+.13*(on+min(du*3.,1.))/4.*1.0+fim*.22)*(1.-smoothstep(FIMC-.6,FIMC+.9,T)*1.02), va=smoothstep(alc,alc-.30,d); float v1=lar*va*(.55+.45*smoothstep(1.7,.0,d)); float s=max(m.r,m.g*(.50+.35*fim)*step(1.5,on+fim*3.)); float px=.03;
    float ini=1.-v1*1.55*(.62+.76*ns(g*9.))-(ns(g*30.)-.5)*.10*step(.02,v1); float den=smoothstep(ini-px,ini+px,s)*step(.02,v1); vec2 fu=u+vec2(-.0016,.0040); vec4 m2=texture2D(uRach,fu); float s2=max(m2.r,m2.g*(.50+.35*fim)*step(1.5,on+fim*3.)); float par=den*(1.-smoothstep(ini-px,ini+px,s2));
    vec3 k=mix(KA,KB,smoothstep(-.30,.30,p.x+(ns(g*5.)-.5)*.3)); vec3 cs=texture2D(uCosmo,uvDe(vec2(p.x*.62,CEN.y+p.y*.55+.12))).rgb; vec3 fundo=cs*(.55+.75*ns(g*7.+T*.4))+k*.22; float quente=exp(-du*1.8)+fim*exp(-max(fx-.3,0.)*.75)*1.4; fundo=mix(fundo,mix(k,vec3(1.),.72),clamp(quente*.60*smoothstep(ini+.05,1.05,s),0.,1.));
    float hal=smoothstep(ini-.55,ini,s)*va*step(.02,v1); col*=1.-.55*hal*(1.-den); col+=k*pow(hal,2.5)*(.22+.55*quente)*(1.-den); col=mix(col,fundo,den); col=mix(col,col*.18+k*.10,par*.85); float bor=smoothstep(.06,.0,abs(s-ini))*va*step(.02,v1); col+=mix(k,vec3(1.),.35)*bor*.28*(.4+quente); }
  // crista da onda
  { vec3 k=mix(KA,KB,smoothstep(-.35,.35,p.x)); float n=.55+.8*ns(dir*6.+T*3.); col+=mix(k,vec3(1.),.45)*pow(anda,3.)*.55*n; }
  gl_FragColor=vec4(col,1.);
}
