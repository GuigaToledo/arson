const cv=document.getElementById('c'), gl=cv.getContext('webgl2',{antialias:false,preserveDrawingBuffer:true,alpha:false});
const txt=i=>document.getElementById(i).textContent, sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))console.error(gl.getShaderInfoLog(o));return o};
const prog=(v,f)=>{const q=gl.createProgram();gl.attachShader(q,sh(gl.VERTEX_SHADER,v));gl.attachShader(q,sh(gl.FRAGMENT_SHADER,f));gl.bindAttribLocation(q,0,'p');gl.linkProgram(q);const u={};return{q,u:n=>n in u?u[n]:(u[n]=gl.getUniformLocation(q,n))}};
const PC=prog('attribute vec2 p;void main(){gl_Position=vec4(p,0.,1.);}',txt('base')+txt('chao')), PP=prog(txt('peca_v'),txt('base')+txt('peca'));
const PR=prog(txt('rastro_v'),txt('base')+txt('rastro')), PF=prog(txt('rastro_v'),txt('base')+txt('fita')), br=gl.createBuffer();
const bq=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,1,-1,-1,1,1,1]),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);
let falta=0;const TX={};for(const n in IMG){falta++;const im=new Image();im.onload=()=>{const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);TX[n]={t,w:im.width,h:im.height};falta--};im.src=IMG[n]}
const h=(a,b=0)=>{const s=Math.sin(a*127.1+b*311.7)*43758.5453;return s-Math.floor(s)}, lim=(x,a,b)=>Math.max(0,Math.min(1,(x-a)/(b-a))), sv=x=>x*x*(3-2*x), mis=(a,b,t)=>a+(b-a)*t;
const tab=(v,x)=>{for(let i=1;i<v.length;i++)if(x<=v[i][0])return mis(v[i-1][1],v[i][1],lim(x,v[i-1][0],v[i][0]));return v[v.length-1][1]};
const KM=.00235, KC=.00235*84/126*1.2, FC=CEIF.anims, PT=CEIF.pontos; let DUR=15.5;
const TIPOS=['orc','goblin','esqueleto_guerreiro','troll'];
let cena=0,t=0,vel=1,pausa=false,ant=null,W=0,H=0,CAM=[0,0,1];
const F={u:null};function usa(P){gl.useProgram(P.q);F.u=P.u;gl.uniform2f(P.u('res'),W,H);gl.uniform1f(P.u('T'),t+3);gl.uniform3f(P.u('uCam'),...CAM)}
// peça: retângulo (centro, meio tamanho) e parâmetros
function peca(o){const u=F.u;gl.uniform1f(u('uModo'),o.modo);gl.uniform4f(u('uRet'),o.x,o.y,o.w,o.h);gl.uniform1f(u('uGiro'),o.giro||0);gl.uniform1f(u('uA'),o.a??1);gl.uniform1f(u('uB'),o.b||0);gl.uniform1f(u('uS'),o.s||0);gl.uniform1f(u('uLuz'),o.luz||0);gl.uniform4f(u('uClip'),...(o.clip||[0,0,0,0]));
 if(o.tex){const T=TX[o.tex];gl.bindTexture(gl.TEXTURE_2D,T.t);gl.uniform2f(u('uFolha'),T.w,T.h);gl.uniform4f(u('uQuad'),...o.q);gl.uniform2f(u('uPe'),...(o.folga||[0,0]));gl.uniform2f(u('uOlho'),...(o.olho||[-99,-99]))}gl.drawArrays(gl.TRIANGLE_STRIP,0,4)}
// quadro de folha com o pé em (x,y)
function boneco(tex,w,h_,col,lin,px,py,x,y,k,o){const fx=o.folga?.[0]||0,fy=o.folga?.[1]||0;return{...o,tex,q:[col*w,lin*h_,w,h_],x:x+(w/2-px)*k,y:y+(py-h_/2)*k,w:(w/2+fx)*k,h:(h_/2+fy)*k}}
const bicho=(m,an,d,q,x,y,k,o)=>{const A=FOLHAS[m].anims[an];return boneco(m+'_'+an,A.quadro[0],A.quadro[1],q%A.n,d,A.pe[0],A.pe[1],x,y,k,o)};
const lado=(dx,dy)=>((Math.round(Math.atan2(-dy*2,dx)/.7854)%8)+8)%8;          // direção do jogo a partir de um passo na tela
const bez=(p,x)=>{const y=1-x;return[0,1].map(i=>y*y*y*p[0][i]+3*y*y*x*p[1][i]+3*y*x*x*p[2][i]+x*x*x*p[3][i])};
const HIT=.52, DC=1.05;                                                          // a lâmina passa pela frente em .52 s
// estado do Ceifador: animação, quadro (fracionário) e posição
function ceifa(L,x,y,an,f,dir,cheio,al=1){const A=FC[an],n=A.n,q=an==='idle'||an==='walk'?Math.floor(f)%n:Math.min(n-1,Math.floor(f)),p=PT[an][dir][q],O=[x+p[0]*KC,y-p[1]*KC];
 L.push(boneco('c_'+an,A.quadro[0],A.quadro[1],q,dir,A.pe[0],A.pe[1],x,y,KC,{modo:7,z:y,b:A.pe[1]+18,s:3,luz:.35+cheio*1.5,folga:[30,40],a:al,olho:[A.pe[0]+p[0],A.pe[1]+p[1]]}));
 const g=.5+.75*cheio, tr=1+.12*Math.sin(t*17)+.08*Math.sin(t*29), fr=p[6]<.12?-.004:.004;
 for(let i=0;i<3;i++)L.push({modo:5,soma:1,z:y+fr,x:O[0]+(i-1)*.0035*g,y:O[1]+.004+.012*g,w:(.021-.003*i)*g*tr,h:(.036-.004*i)*g*tr,a:(.55+.4*cheio)*al,s:i*5+2});
 L.push({modo:10,z:y+fr,x:O[0],y:O[1],w:.05+.10*cheio,h:.05+.10*cheio,a:(.22+.45*cheio)*al*tr,s:1});return O}
function rastro(x,y,u,dir){const P=PT.ceifa[dir],n=P.length,cr=(k,f)=>{f=Math.max(0,Math.min(n-1.001,f));const i=Math.floor(f),w=f-i,g=j=>P[Math.max(0,Math.min(n-1,j))][k],[a,b,c,d]=[g(i-1),g(i),g(i+1),g(i+2)];return .5*(2*b+(c-a)*w+(2*a-5*b+4*c-d)*w*w+(3*b-a-3*c+d)*w*w*w)};
 const v=[],N=40;for(let i=0;i<=N;i++){const id=i/N,fu=Math.min(6.6,u/DC*(n-1)),f=Math.min(fu,Math.floor(fu)+.15)-id*2.6;const T=[cr(2,f),cr(3,f)],B=[cr(4,f),cr(5,f)],fora=[mis(B[0],T[0],.92),mis(B[1],T[1],.92)],den=[mis(T[0],0,.50),mis(T[1],-120,.50)],ok=f<2.4?1:id;v.push(x+den[0]*KC,y-den[1]*KC,ok,0,x+fora[0]*KC,y-fora[1]*KC,ok,1)}return new Float32Array(v)}
const vivo=(L,m,an,d,q,x,y,k,o)=>L.push(bicho(m,an,d,q,x,y,k,{modo:0,z:y,...o}));
const cometa=(L,P,x,s,tam,a,z)=>{const p=bez(P,x),q=bez(P,Math.max(0,x-.02)),r=bez(P,Math.max(0,x-.16)),g=Math.atan2(p[1]-r[1],p[0]-r[0]),c=tam*(1.2+Math.min(3.2,Math.hypot(p[0]-r[0],p[1]-r[1])/tam*.8));const N=26,v=[],pt=[];for(let i=0;i<=N;i++)pt.push(bez(P,Math.max(0,x-.34*i/N)));for(let i=0;i<=N;i++){const m=pt[Math.max(0,i-1)],o=pt[Math.min(N,i+1)],D=Math.hypot(m[0]-o[0],m[1]-o[1])||1e-5,nx=-(m[1]-o[1])/D,ny=(m[0]-o[0])/D,q=i/N,c0=pt[i],vi=Math.abs((c0[0]-m[0])*(o[1]-c0[1])-(c0[1]-m[1])*(o[0]-c0[0])),raio=vi>1e-9?D*D*D/(8*vi)*2:9,l=Math.min(raio*.8,tam*(.62+.35*Math.sin(Math.min(1,q*4)*1.57))*(1-q*.55)),on=Math.sin(q*7-t*9+s)*tam*.75*q,X=pt[i][0]+nx*on,Y=pt[i][1]+ny*on;v.push(X+nx*l,Y+ny*l,q,1,X-nx*l,Y-ny*l,q,-1)}L.push({fita:new Float32Array(v),z,a,s});L.push({modo:10,z,x:p[0],y:p[1],w:tam*1.7,h:tam*1.7,a:a*.5,s});return[p,[p[0]-q[0],p[1]-q[1]]]};
// inimigo que morre em th e perde a alma para a lanterna
function vitima(L,somb,e,O,i){const u=t-e.th,k=KM*(e.e||1),an=lim(t,e.t0,e.t1),x=mis(e.de[0],e.p[0],an),y=mis(e.de[1],e.p[1],an);
 if(u<0){const anda=an<1&&an>0;if(t<e.t0-.01&&e.t0>0)return;vivo(L,e.m,anda?'walk':'idle',e.d,Math.floor(t*(anda?10:6)+i*2)%(anda?8:6),x,y,k);somb.push([x,y,.12,.55]);return}
 const some=lim(u,1.5,2.6);if(some<1){vivo(L,e.m,'death',e.d,Math.min(4,Math.floor(u*8)),x,y,k,{b:.25+.6*some,a:1-some,luz:.5*(1-lim(u,0,.5))});somb.push([x,y,.13,.5*(1-some)])}
 if(u>.12&&u<1.15){const w=lim(u,.12,1.15);L.push(bicho(e.m,'idle',e.d,Math.floor(u*8)%6,x+.012*Math.sin(u*9),y+.03+.13*sv(w),k*(1-.15*w),{modo:8,z:y-.01,b:sv(w),a:lim(u,.12,.3)*(1-lim(u,.85,1.15)),s:i*3+1,folga:[30,30]}))}
 if(u>.7&&u<1.62){const w=lim(u,.7,1.62),A=[x,y+.24];const P=[A,[A[0]+.05,A[1]+.20],[O[0]+.14,O[1]+.20],O];cometa(L,P,sv(w)*.9+.1*w,i*4+2,.040*(1-.35*w),lim(u,.7,.85)*(1-lim(w,.93,1)),Math.min(y,-.3))}
 if(u>=0&&u<.35){const w=u/.35;L.push({modo:10,z:y-.02,x,y:y+.15,w:.09+.10*w,h:.09+.10*w,a:.75*(1-w),s:i})}}
const LUG=[[.31,-.20,'orc',1],[-.30,-.20,'goblin',1],[.02,-.27,'troll',1],[.40,.02,'esqueleto_guerreiro',1],[-.44,.00,'orc',1],[-.20,.17,'troll',1],[.16,.17,'goblin',1],[-.60,-.14,'esqueleto_guerreiro',1],[.60,-.12,'goblin',1],[.46,.19,'orc',1]];
// almas soltas: saem da lanterna, sobem, caem em volta e viram sombras
function solta(L,somb,luzes,O,x,y,tr,n,anda,k0=1){for(let i=0;i<n;i++){const l=LUG[i],px=x+l[0]*k0,py=y+l[1]*k0,ti=tr+i*.085,u=t-ti,dv=1.25+.25*h(i,3);if(u<0)continue;const g=h(i,8)*6.28;
  if(u<dv){const w=lim(u,0,dv),e=mis(w,w*w*(3-2*w),.6),P=[O,[O[0]+Math.cos(i*2.4)*.34*k0,O[1]+(.26+.14*h(i,2))*k0],[px+Math.cos(i*2.4+1.9)*.22*k0,py+(.62+.12*h(i,4))*k0],[px,py+.02]];const[p,v]=cometa(L,P,e,i*5+1,.050*k0,lim(u,0,.12),-.45);
   const ld=lado(v[0],v[1]*.5),c=.034*k0;L.push({modo:12,z:-.46,tex:'alma',q:[ld*128,0,128,128],x:p[0],y:p[1],w:c,h:c,a:lim(u,.02,.15)*(1-lim(w,.95,1)),s:i*3,giro:Math.sin(t*8+i)*.2})}
  const v=u-dv+.12;if(v<=0)continue;const po=lim(v,0,.25)*(1-lim(v,1.7,2.4)),R=.125*k0,sobe=tab([[0,0],[.25,.12],[.55,.45],[.80,.62],[1.15,1]],v),X=px+anda[0],Y=py+anda[1],m=l[2],kk=KM,mv=anda[2]&&sobe>=1;
  if(po>0){L.push({modo:11,z:.9,x:px,y:py,w:R*1.5*po,h:R*.75*po,a:po,s:i*2.3,luz:1.2*(1-lim(v,.3,1.5))});luzes.push([px,py,0,.55*po*(1-lim(v,.2,1.6))])}
  if(v<.4)L.push({modo:10,z:py-.01,x:px,y:py+.03,w:.16*k0,h:.12*k0,a:.95*(1-v/.4),s:i});
  const an=mv?'walk':'idle',d=mv?1:sobe<1?2:[1,1,2,1,1,2,1,1,1,1][i],q=mv?Math.floor(t*10+i*3)%8:Math.floor(t*6+i*2)%6,A=FOLHAS[m].anims[an],alt=A.quadro[1]*kk;
  L.push(bicho(m,an,d,q,X,Y-alt*(1-sobe),kk,{modo:1,z:Y,b:.55*lim(v,.95,1.1)*(1-lim(v,1.1,1.7)),s:i*3.7+1,luz:.6*(1-lim(v,1,2)),a:1-lim(t,DUR-.6,DUR-.05),folga:[26,44],clip:sobe<1?[px,py,R*1.05,i*2.3]:null,olho:[A.quadro[0]*.5,A.quadro[1]*.15]}));
  if(sobe>=1)somb.push([X,Y,.12,.6]);
  for(let j=0;j<3;j++){const w=(t*.7+j/3+i*.13)%1;if(sobe>.4)L.push({modo:3,z:Y+(j%2?-.01:.01),x:X+(h(j,i)-.5)*.13,y:Y+.012+.09*w,w:.030+.04*w,h:.022+.035*w,a:.36*Math.sin(w*3.14),b:w*.6,s:j*2+i})}}}
const INIM=[{m:'orc',de:[.50,-.26],p:[.115,-.175],t0:.0,t1:1.5,d:5,th:1.75+HIT},{m:'goblin',de:[.62,-.02],p:[.225,-.075],t0:.0,t1:1.5,d:4,th:1.75+HIT+.07},{m:'troll',de:[.95,-.30],p:[.170,-.165],t0:1.9,t1:3.9,d:5,th:4.05+HIT}];
const CENAS=[{nome:'Coletor de Almas',zoom:.86,cam:[.02,.10],dur:15.5},{nome:'De perto',zoom:1.42,cam:[.02,.20],dur:9.5},{nome:'As 8 direções',zoom:.80,cam:[0,.13],dur:8}];
function monta(){const L=[],luzes=[],somb=[];let tremor=0,escuro=.25,faixa=null;DUR=CENAS[cena].dur;
 if(cena===2){for(let i=0;i<8;i++){const a=i*.7854,x=Math.cos(a)*.62,y=-Math.sin(a)*.32+.01,c=Math.floor(t/2)%4,an=['idle','walk','ceifa','solta'][c],v=t%2,f=an==='idle'?v*5:an==='walk'?v*9:an==='ceifa'?(v%2)/DC*9.99:v/1.15*7.99;const O=ceifa(L,x,y,an,f,i,.5);luzes.push([O[0],y,0,.28]);somb.push([x,y,.13,.65])}return{L,luzes,somb,tremor,escuro,faixa}}
 const perto=cena===1, A=perto?[0,-.02]:[-.42,.05], B=perto?[0,-.02]:[-.10,-.03];
 const g1=perto?1.0:1.75, g2=perto?null:4.05, sl=perto?3.4:7.2, tr=sl+.58, ir=perto?99:11.3, mv=lim(t,.2,1.55), and=perto?0:sv(lim(t,ir,ir+.3))*Math.max(0,t-ir)*.115, x=mis(A[0],B[0],sv(mv))+and, y=mis(A[1],B[1],sv(mv))-and*.5;
 let an='idle',f=t*5;if(!perto&&(mv>0&&mv<1||t>ir)){an='walk';f=t*9}for(const g of[g1,g2])if(g!==null&&t>=g&&t<g+DC){an='ceifa';f=(t-g)/DC*9.99;faixa=t-g<.95?{x,y,u:t-g}:null}
 const vol=sl+(perto?3.2:3.4);if(t>=sl&&t<vol){an='solta';f=Math.min(7.9,(t-sl)/1.15*7.99);if(t>sl+1.15)f=6+Math.floor(t*4)%2}else if(t>=vol&&t<vol+.35){an='solta';f=(1-(t-vol)/.35)*4}
 const almas=perto?10:7+INIM.filter(e=>t>e.th+1.55).length, dep=1-lim(t,tr,tr+1.0), cheio=(almas/10)*dep+(almas>=10?.18*Math.sin(t*15)*dep*lim(t,perto?1.9:6.1,sl):0);
 const O=ceifa(L,x,y,an,f,1,Math.max(0,cheio));somb.push([x,y,.14,.7]);luzes.push([O[0],y,0,.16+.42*Math.max(0,cheio)]);
 if(!perto){INIM.forEach((e,i)=>{vitima(L,somb,e,O,i);const w=t-e.th-1.55;if(w>0&&w<.4)L.push({modo:10,z:-.4,x:O[0],y:O[1],w:.07+.12*w,h:.07+.12*w,a:.9*(1-w/.4),s:i})});for(const e of INIM){const w=t-e.th;if(w>0&&w<.18)tremor=.004*(1-w/.18)}}
 if(t>tr-.05){const w=t-tr;if(w>0&&w<.9){L.push({modo:10,z:-.5,x:O[0],y:O[1],w:.16+.36*w,h:.16+.36*w,a:1.2*(1-w/.9),s:4},{modo:6,soma:1,z:.8,x,y,w:.55,h:.275,a:.9*(1-w/.9),b:1-(1-w/.9)**2,luz:1});tremor=Math.max(tremor,.007*(1-w/.9));luzes.push([x,y,0,1.3*(1-w/.9)])}
  const O2=PT.solta[1][7];solta(L,somb,luzes,[B[0]+O2[0]*KC,B[1]-O2[1]*KC],B[0],B[1],tr,perto?4:10,[and,-and*.5,t>ir],perto?.8:1)}
 if(!perto){const qm=Math.floor(t*7)%8,km=.1733*3/384,M=[-.74,-.24];if(t<14.9){L.push(boneco('gente',384,384,qm,3,192,345.6,M[0],M[1],km,{modo:0,s:1,z:M[1],luz:.12}));somb.push([M[0],M[1],.13,.6])}}
 return{L,luzes,somb,tremor,escuro,faixa}}
function desenhar(){if(falta)return;const e=Math.min(devicePixelRatio||1,1.5),w=Math.round(innerWidth*e),q=Math.round(innerHeight*e);if(!w||!q)return;if(cv.width!==w||cv.height!==q){cv.width=w;cv.height=q}W=w;H=q;
 const C=CENAS[cena],M=monta();CAM=[C.cam[0]+Math.sin(t*83)*M.tremor,C.cam[1]+Math.sin(t*71+1)*M.tremor,C.zoom*Math.min(1,w/h_ref())];gl.viewport(0,0,w,q);gl.disable(gl.BLEND);
 usa(PC);const c8=new Float32Array(32),s20=new Float32Array(80);M.luzes.sort((a,b)=>b[3]-a[3]).slice(0,8).forEach((v,i)=>c8.set(v,i*4));M.somb.slice(0,20).forEach((v,i)=>s20.set(v,i*4));gl.uniform4fv(F.u('uCova'),c8);gl.uniform4fv(F.u('uSomb'),s20);gl.uniform1f(F.u('uEsc'),M.escuro);gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
 gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);let fx=M.faixa;const risca=()=>{const v=rastro(fx.x,fx.y,fx.u,1);usa(PR);gl.bindBuffer(gl.ARRAY_BUFFER,br);gl.bufferData(gl.ARRAY_BUFFER,v,gl.DYNAMIC_DRAW);gl.vertexAttribPointer(0,4,gl.FLOAT,false,0,0);gl.uniform1f(F.u('uA'),lim(fx.u,.28,.38)*(1-lim(fx.u,.70,.95)));gl.drawArrays(gl.TRIANGLE_STRIP,0,v.length/4);gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);usa(PP);fx=null};
 usa(PP);const fita=o=>{usa(PF);gl.bindBuffer(gl.ARRAY_BUFFER,br);gl.bufferData(gl.ARRAY_BUFFER,o.fita,gl.DYNAMIC_DRAW);gl.vertexAttribPointer(0,4,gl.FLOAT,false,0,0);gl.uniform1f(F.u('uA'),o.a);gl.uniform1f(F.u('uS'),o.s);gl.drawArrays(gl.TRIANGLE_STRIP,0,o.fita.length/4);gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);usa(PP)};
 M.L.sort((a,b)=>b.z-a.z).forEach(o=>{if(o.fita)return fita(o);if(fx&&o.z<fx.y-.03)risca();peca(o)});if(fx)risca()}
const h_ref=()=>H*1.68;
const escolher=i=>{cena=i;t=0;[...document.querySelectorAll('#menu button')].forEach((b,j)=>b.classList.toggle('on',j===i))};
CENAS.forEach((n,i)=>{const b=document.createElement('button');b.textContent=n.nome;b.onclick=()=>escolher(i);document.getElementById('menu').appendChild(b)});
document.getElementById('pausa').onclick=e=>{pausa=!pausa;e.target.textContent=pausa?'Continuar':'Pausar'};
document.querySelectorAll('[data-v]').forEach(b=>b.onclick=()=>{vel=+b.dataset.v;pausa=false;document.getElementById('pausa').textContent='Pausar'});
window.ver=(i,x)=>{cena=i;pausa=true;t=x;desenhar()};
window.folha=async(i,ts,nome,c=3,w=660)=>{const Q=document.createElement('canvas'),hh=Math.round(w*cv.height/cv.width);Q.width=c*w;Q.height=Math.ceil(ts.length/c)*hh;const G=Q.getContext('2d');ts.forEach((x,k)=>{ver(i,x);G.drawImage(cv,0,0,cv.width,cv.height,(k%c)*w,Math.floor(k/c)*hh,w,hh)});const b=await new Promise(r=>Q.toBlob(r,'image/jpeg',.92));return(await fetch('/'+nome,{method:'POST',body:b})).text()};
function quadro(ms){if(ant!==null&&!pausa)t=(t+Math.min(.05,(ms-ant)/1000)*vel)%DUR;ant=ms;desenhar();requestAnimationFrame(quadro)}
(function espera(){if(falta)return setTimeout(espera,60);document.getElementById('carrega').style.display='none';escolher(0);requestAnimationFrame(quadro)})();
