// ===== Cataclismo Primordial: Céu Partido ===== comum a todas as camadas
uniform float CL, uX0; uniform vec2 uDesl; uniform sampler2D uRui, uCosmo, uChao, uFundo, uExp, uRach, uGente, uCris, uRaiz;
const float ESC=1.7, T0=1.3, TF=7.3, X=7.68, FIMC=10.6; const vec2 PE=vec2(0.,-.40), CEN=vec2(0.,.47);
uniform vec3 KA, KB;
float R2(vec2 p){ return texture2D(uRui,(p+.5)/256.).r; }
float ns(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*f*(f*(f*6.-15.)+10.); return R2(i+f); }
float fb(vec2 p){ float v=0., a=.5; for(int i=0;i<6;i++){ v+=a*ns(p); p=mat2(1.62,1.18,-1.18,1.62)*p+7.3; a*=.5; } return v; }
float fb3(vec2 p){ float v=0., a=.56; for(int i=0;i<3;i++){ v+=a*ns(p); p=mat2(1.62,1.18,-1.18,1.62)*p+7.3; a*=.5; } return v; }
float n3(vec3 x){ vec3 i=floor(x), f=fract(x); f=f*f*(3.-2.*f); vec2 u=i.xy+vec2(37.,17.)*i.z+f.xy; vec2 r=texture2D(uRui,(u+.5)/256.).rg; return mix(r.x,r.y,f.z); }
vec2 mundoP(vec2 frag){ return quadroTela(frag)*ESC+uDesl; }
vec2 uvDe(vec2 p){ vec2 q=(p-uDesl)/ESC*min(1.,res.x/res.y/1.35); return vec2(q.x*res.y/res.x,q.y)+.5; }
float h1(float a,float b){ return hash(vec2(a*1.37+.7,b*2.11+3.1)); }
vec3 ladoK(float x){ return mix(KA,KB,smoothstep(-.12,.12,x)); }
float ondaN(){ return T<T0?-1.:min(floor((T-T0)/1.5),3.); }
float desdeOnda(){ return T<T0||T>TF?9.:(T-T0>=4.5?T-T0-4.5:mod(T-T0,1.5)); }
