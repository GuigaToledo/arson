attribute vec4 aA; attribute vec4 aB; attribute vec4 aC; // A: posição xy, z, tipo | B: centro xy, borda, sorte | C: normal lateral xy, tTrinca, tAbre
uniform float T, uModo; uniform vec2 res, uDesl; varying vec3 vN, vP; varying vec2 vO; varying float vE, vTipo, vR, vF, vM;
const float ESC=1.7, X=7.68, TF=7.3; const vec2 CEN=vec2(0.,.47), PE=vec2(0.,-.40);
float hh(float a){ return fract(sin(a*127.1+3.7)*4375.5453); }
mat3 gira(vec3 e,float a){ e=normalize(e); float s=sin(a), c=cos(a), o=1.-c; return mat3(o*e.x*e.x+c,o*e.x*e.y-e.z*s,o*e.z*e.x+e.y*s, o*e.x*e.y+e.z*s,o*e.y*e.y+c,o*e.y*e.z-e.x*s, o*e.z*e.x-e.y*s,o*e.y*e.z+e.x*s,o*e.z*e.z+c); }
void main(){
  vec2 c=aB.xy, v=aA.xy; float r=aB.w, tipo=aA.w, idade=T-aC.w; vTipo=tipo; vE=aB.z; vR=r; vO=v; vM=length((c-CEN)/vec2(1.05,.46)); vN=tipo>1.5?vec3(aC.xy,0.):vec3(0.,0.,tipo>.5?-1.:1.); vF=1.; vec3 P=vec3(v,0.); bool some=false;
  if(uModo<.5){ some=idade<0.||tipo>.5; }
  else if(uModo<1.5){ float tr=T-aC.z; some=idade>=0.||tr<0.; vF=smoothstep(0.,.10,tr)*(1.-smoothstep(9.8,10.6,T)); vec2 d=(vec2(hh(r),hh(r+.3))-.5)*.010*vF; if(tipo>.5&&aA.z<0.) P.xy=v+(CEN-v)*.050*vF; P.xy+=d; P.z=aA.z<0.?-.3:0.; }
  else if(uModo<2.5){ bool ex=aC.w>X-.2; float vida=ex?.9+.7*hh(r+.2):.80+.45*hh(r+.9); some=idade<0.||idade>vida; float t=idade; vec3 eixo=vec3(hh(r+.11)-.5,hh(r+.23)-.5,(hh(r+.37)-.5)*.6); float w=(2.+5.5*hh(r+.5))*(ex?1.6:1.); float amor=1.-exp(-t*3.);
    mat3 G=gira(eixo,w*t*(hh(r+.7)<.5?-1.:1.)); vec3 l=vec3(v-c,aA.z*.55); l=G*l; vN=G*vN; vec2 out_=normalize(c-CEN+vec2(.001,.0)); vec2 cc=c; float ap;
    if(ex){ vec2 dd=normalize(c-vec2(0.,-.1)); cc+=dd*(1.5+1.6*hh(r+.6))*amor*.75+vec2(0.,-.55*t*t); ap=1.+(.15+.65*hh(r+.8))*amor; } else { cc+=(out_+vec2(sign(out_.x)*.55,.1))*(.14+.40*hh(r+.6))*amor+vec2(0.,.10*t-1.05*t*t); ap=1.+(.05+.35*hh(r+.8))*amor; }
    P=vec3(cc+l.xy*ap,l.z*ap+.2+hh(r+.44)*.4); vF=smoothstep(vida,vida-.30,t); if(!ex) P.xy=cc+l.xy*ap*mix(.25,1.,vF); }
  else { // lança: B = destino xy, sorte ; C = origem xy, tSai, dura
    float t=(T-aC.z)/aC.w; some=t<0.||t>1.; vec2 a=aC.xy, b=aB.xy; vec2 m=vec2(mix(a.x,b.x,.30),a.y+.06); float u=t, u2=max(0.,t-.03); vec2 h=mix(mix(a,m,u),mix(m,b,u),u*u), g=mix(mix(a,m,u2),mix(m,b,u2),u2*u2); vec2 d=normalize(h-g+vec2(0.,-1e-4)); float an=T*9.+r*20.; vec3 l=aA.xyz; float ca=cos(an), sa=sin(an); l=vec3(l.x*ca-l.z*sa,l.y,l.x*sa+l.z*ca); vec3 n=vec3(hh(floor(aA.w))-.5,.0,.0);
    float ang=(aA.w-10.)*1.0472; vec3 nn=normalize(vec3(cos(ang),.22*sign(aB.z>5.?1.:-1.),sin(ang))); nn=vec3(nn.x*ca-nn.z*sa,nn.y,nn.x*sa+nn.z*ca); vec2 e=vec2(-d.y,d.x); float s=(.6+.6*t)*(.8+.5*hh(r)); P=vec3(h+(e*l.x-d*l.y)*s,l.z*s+.5); vN=vec3(e*nn.x-d*nn.y,nn.z); vE=aB.z>5.?aB.z-10.:aB.z; vO=vec2(r>100.?1.:0.,0.); }
  vP=P; vec2 q=(P.xy-uDesl)/ESC*min(1.,res.x/res.y/1.35); gl_Position=some?vec4(3.,3.,3.,1.):vec4(q.x*res.y/res.x*2.,q.y*2.,-P.z*.35,1.);
}
