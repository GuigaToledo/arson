const cv=document.getElementById('c'), gl=cv.getContext('webgl2',{antialias:false,preserveDrawingBuffer:true,alpha:false});
const txt=i=>document.getElementById(i).textContent, sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))console.error(gl.getShaderInfoLog(o));return o};
const prog=(v,f)=>{const q=gl.createProgram();gl.attachShader(q,sh(gl.VERTEX_SHADER,v));gl.attachShader(q,sh(gl.FRAGMENT_SHADER,f));gl.bindAttribLocation(q,0,'p');gl.linkProgram(q);const u={};return{q,u:n=>n in u?u[n]:(u[n]=gl.getUniformLocation(q,n))}};
const PC=prog('attribute vec2 p;void main(){gl_Position=vec4(p,0.,1.);}',txt('base')+txt('chao')), PP=prog(txt('peca_v'),txt('base')+txt('peca'));
const bq=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,1,-1,-1,1,1,1]),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);
let falta=0;const TX={};for(const n in IMG){falta++;const im=new Image();im.onload=()=>{const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);TX[n]={t,w:im.width,h:im.height};falta--};im.src=IMG[n]}
const h=(a,b=0)=>{const s=Math.sin(a*127.1+b*311.7)*43758.5453;return s-Math.floor(s)}, lim=(x,a,b)=>Math.max(0,Math.min(1,(x-a)/(b-a))), sv=x=>x*x*(3-2*x), mis=(a,b,t)=>a+(b-a)*t;
const tab=(v,x)=>{for(let i=1;i<v.length;i++)if(x<=v[i][0])return mis(v[i-1][1],v[i][1],lim(x,v[i-1][0],v[i][0]));return v[v.length-1][1]};
const MAGO=[-.52,-.20], KM=.00235, DUR=12.2;
// tempos contados do começo de cada corpo: cova abre, mãos agarram, puxam, silêncio, sobe, anda
const CENAS=[
 {nome:'Monstros comuns',zoom:1.0,cam:[0,.06],corpos:[
  {m:'orc',c:[.02,-.10],d:1.0,dir:1,R:.215,n:9,fim:[-.20,-.27],e:1},
  {m:'esqueleto_guerreiro',c:[.48,.17],d:1.45,dir:3,R:.215,n:9,fim:[-.10,-.02],e:1},
  {m:'troll',c:[.54,-.22],d:1.9,dir:2,R:.225,n:10,fim:[.16,-.17],e:1}]},
 {nome:'Chefe derrotado',zoom:1.0,cam:[0,.06],corpos:[{m:'minotauro',c:[.24,-.16],d:1.0,dir:1,R:.40,n:14,fim:[-.08,-.25],e:1.62,chefe:1}]},
 {nome:'De perto',zoom:2.1,cam:[.0,.02],corpos:[{m:'orc',c:[.0,-.07],d:1.0,dir:1,R:.215,n:9,fim:[-.05,-.13],e:1}]}];
let cena=0,t=0,vel=1,pausa=false,ant=null,W=0,H=0,CAM=[0,0,1];
const F={u:null};function usa(P){gl.useProgram(P.q);F.u=P.u;gl.uniform2f(P.u('res'),W,H);gl.uniform1f(P.u('T'),t+3);gl.uniform3f(P.u('uCam'),...CAM)}
// peça: retângulo (centro, meio tamanho) e parâmetros
function peca(o){const u=F.u;gl.uniform1f(u('uModo'),o.modo);gl.uniform4f(u('uRet'),o.x,o.y,o.w,o.h);gl.uniform1f(u('uGiro'),o.giro||0);gl.uniform1f(u('uA'),o.a??1);gl.uniform1f(u('uB'),o.b||0);gl.uniform1f(u('uS'),o.s||0);gl.uniform1f(u('uLuz'),o.luz||0);gl.uniform4f(u('uClip'),...(o.clip||[0,0,0,0]));
 if(o.tex){const T=TX[o.tex];gl.bindTexture(gl.TEXTURE_2D,T.t);gl.uniform2f(u('uFolha'),T.w,T.h);gl.uniform4f(u('uQuad'),...o.q);gl.uniform2f(u('uPe'),...(o.folga||[0,0]));gl.uniform2f(u('uOlho'),...(o.olho||[-99,-99]))}gl.drawArrays(gl.TRIANGLE_STRIP,0,4)}
// quadro de folha com o pé em (x,y)
function boneco(tex,w,h_,col,lin,px,py,x,y,k,o){const fx=o.folga?.[0]||0,fy=o.folga?.[1]||0;return{...o,tex,q:[col*w,lin*h_,w,h_],x:x+(w/2-px)*k,y:y+(py-h_/2)*k,w:(w/2+fx)*k,h:(h_/2+fy)*k}}
const bicho=(m,an,d,q,x,y,k,o)=>{const A=FOLHAS[m].anims[an];return boneco(m+'_'+an,A.quadro[0],A.quadro[1],q%A.n,d,A.pe[0],A.pe[1],x,y,k,o)};
const OLHOS_ACESOS=false; // o dono pediu sem brilho nos olhos por enquanto (2026-12-23)
function olhos(L,m,an,d,q,x,y,k,f,z){if(!OLHOS_ACESOS)return;const e=OLHOS[m][an]?.[d]?.[q];if(!e||f<=0||e[4]<-.30)return;const perfil=Math.abs(e[0]-e[2])<3&&(d===0||d===4);for(const i of perfil?[(d===0)===(e[0]>e[2])?0:2]:[0,2]){const s=(m==='minotauro'?10:8.6)*k*(.8+.25*Math.sin(t*13+i*2));L.push({z:z-.001,modo:5,soma:1,x:x+e[i]*k,y:y-e[i+1]*k+s*1.45,w:s*1.0,h:s*1.75,a:f,s:i*3+1})}}
function monta(){
 const C=CENAS[cena],L=[],covas=[],somb=[[MAGO[0],MAGO[1],.13,.6]];let tremor=0,escuro=lim(t,.4,1.4)*(1-lim(t,8.6,10));
 const orbe=lim(t,.45,.9)*(1-lim(t,C.corpos.length>1?6.6:5.8,7.4));
 C.corpos.forEach((c,ci)=>{const u=t-c.d,k=KM*c.e,[x,y]=c.c,R=c.R,g=c.chefe?1.18:1,s=ci*7.3+2;
  const T1=1.15*g,T2=1.95*g,T3=2.75*g,T4=3.5*g,T5=4.75*g,T6=5.6*g;
  const ab=R*tab([[-.05,0],[.25,.35],[.7,1],[T3,1],[T3+.25,.62],[T4-.1,.62],[T4+.2,1.02],[T5+.15,.95],[T6,0]],u), pul=.8+.2*Math.sin(t*9+ci);
  const lz=tab([[0,0],[.5,.75],[T2,.6],[T3,.35],[T4-.1,.35],[T4+.15,1.5],[T5,1.15],[T5+.12,1.7],[T6,0]],u)*pul;
  covas.push([x,y,ab<.03?0:ab,lz]);const clip=[x,y,Math.max(ab,.001),s];
  // o corpo: caído, tremido e puxado
  if(u<T3){const ag=lim(u,T1,T1+.15),des=sv(lim(u,T2-.25,T3)),tr=ag*(1-des*.5)*.004,A=FOLHAS[c.m].anims.death,X=x+Math.sin(u*47)*tr,Y=y-des*.30*c.e-(ag*.010+.004*Math.sin(u*23)*ag);
   const o=bicho(c.m,'death',c.dir,4,X,Y,k,{modo:0,z:y+.002,b:des*.9,luz:lz*.7,giro:Math.sin(u*9)*.05*ag+des*.34*(ci%2?-1:1),clip:u>.35&&des>.02?clip:null});{const z=CENTRO[c.m][c.dir];o.x-=z[0]*k;o.y+=z[1]*k}if(des<.99)L.push(o);if(des<.4)somb.push([x,y,.20*c.e,.5*(1-des*2.5)*(1-lim(u,.2,.7))])}
  // mãos: agarram o corpo; depois voltam para empurrá-lo para fora
  const mao=(i,n,ini,vol)=>{const a=(i+.5*(vol?1:.35)+(h(i,ci)-.5)*.5)/n*6.2832,v=u-ini-h(i,ci+4)*.28;let f=vol?tab([[0,0],[.35,4],[.75,6],[1.05,6.5],[1.3,10],[1.55,13]],v):tab([[0,0],[.28,4],[.55,6],[T1-.25,7],[T1,9],[T2-.35,9.4],[T3-.45,13]],v);if(v<0||f>12.9)return;
   const r=ab*(vol?.80:.74)*(.92+.16*h(i,7)),X=x+Math.cos(a)*r,Y=y+Math.sin(a)*r*.5,ld=((Math.round(a/6.2832*8)%8)+8)%8,km=.00108*(c.chefe?1.5:1)*(.86+.28*h(i,2));f+=.35*Math.sin(t*6+i*2);const q=Math.max(0,Math.min(13,Math.round(f)));
   L.push(boneco('maos',256,256,q,ld,128,196,X,Y,km,{modo:2,z:Y-.004,luz:lz}));
   for(let j=0;j<5;j++){const w=v-.02*j,b=h(i*9+j,ci+(vol?3:0));if(w>0&&w<.75){const an=b*6.28,sp=.10+.16*h(j,i),yy=Y+Math.sin(an)*sp*w*.4+w*(.62+.4*b)-w*w*1.55;if(yy>Y-.05)L.push({modo:4,z:Y-.01,x:X+Math.cos(an)*sp*w*1.5,y:yy,w:.004+.007*h(j,i+2),h:.004+.006*h(j,i+5),giro:w*9*(b-.5),s:j+i*3,a:1-lim(w,.6,.75),luz:lz})}}
   if(v<.9)L.push({modo:3,z:Y-.006,x:X,y:Y+.02+v*.05,w:.035+.075*v,h:.028+.05*v,a:.55*(1-v/.9),b:v*.8,s:i+ci*5,luz:.8})};
  if(u>.4&&u<T3+.4)for(let i=0;i<c.n;i++)mao(i,c.n,.42*g,false); if(u>T4-.35&&u<T5+1)for(let i=0;i<Math.ceil(c.n*.6);i++)mao(i,Math.ceil(c.n*.6),T4-.30,true);
  // sobe como sombra
  if(u>T4){const sobe=tab([[T4,0],[T4+.25*g,.34],[T4+.55*g,.42],[T4+.85*g,.80],[T5,1]],u),alt=(FOLHAS[c.m].anims.idle.quadro[1])*k,ac=lim(u,T5,T5+.16),pis=ac*(1-lim(u,T5+.16,T5+.75));
   const ini=T6+.15,D=Math.hypot(c.fim[0]-x,(c.fim[1]-y)*2),dt=D/.30/(c.chefe?.85:1),an=lim(u,ini,ini+dt),px=mis(x,c.fim[0],an),py=mis(y,c.fim[1],an);let anim='idle',dir=c.dir,q=Math.floor(u*6)%6,gi=0;
   if(sobe<1){anim='walk';q=Math.floor(u*5)%8;gi=Math.sin(u*7)*.05*(1-sobe)}else if(u>ini&&an<1){anim='walk';q=Math.floor(u*10)%8;dir=((Math.round(Math.atan2(-(c.fim[1]-y),c.fim[0]-x)/.7854)%8)+8)%8}else if(an>=1){dir=1;const w=u-ini-dt-.35;if(w>0&&w<.95){anim='punch';q=Math.min(6,Math.floor(w*7.4))}}
   const Y=py-alt*.98*(1-sobe),som=1-lim(t,DUR-.6,DUR-.05);
   L.push(bicho(c.m,anim,dir,q,px,Y,k,{modo:1,z:py-(sobe<1?-.001:0),a:som,b:pis,s:ci*3.7+1,luz:lz*.5*(1-an),folga:[26,44],giro:gi,clip:sobe<1?clip:null,olho:(e=>e?[FOLHAS[c.m].anims[anim].pe[0]+(e[0]+e[2])/2,FOLHAS[c.m].anims[anim].pe[1]+(e[1]+e[3])/2]:null)(OLHOS[c.m][anim]?.[dir]?.[q])}));
   olhos(L,c.m,anim,dir,q,px,Y,k,Math.max(ac,.45*lim(sobe,.5,.8))*som,py);
   if(sobe>=1)somb.push([px,py,.13*c.e,.65*som]);
   if(u>T5&&u<T5+.8){const w=lim(u,T5,T5+.8);L.push({modo:6,z:y+.2,x,y,w:R*2.1,h:R*1.05,a:.9*(1-w),b:sv(1-(1-w)*(1-w)),luz:0},{modo:6,soma:1,z:y+.2,x,y,w:R*1.8,h:R*.9,a:.8*(1-w),b:1-(1-w)*(1-w),luz:1});tremor=Math.max(tremor,(c.chefe?.010:.004)*(1-w))}
   for(let i=0;i<6;i++){const v=(u*.75+i/6+ci*.1)%1;if(som>.9&&u>T5)L.push({modo:3,z:py+(i%2?-.012:.012),x:px+(h(i,ci)-.5)*.13*c.e+.02*v,y:py+.012+.10*v*c.e,w:(.030+.045*v)*c.e,h:(.022+.040*v)*c.e,a:.42*Math.sin(v*3.14),b:v*.6,s:i*2+ci})}}
  // névoa que transborda da cova
  if(ab>.03)for(let i=0;i<14;i++){const v=(u*.55+i/14)%1,a=h(i,ci+9)*6.28,r=ab*(.35+.75*h(i,3)+.35*v);L.push({modo:3,z:y+Math.sin(a)*r*.5-(Math.sin(a)<0?.02:0),x:x+Math.cos(a)*r+.03*v,y:y+Math.sin(a)*r*.5+.01+.10*v,w:.045+.075*v,h:.030+.055*v,a:.42*Math.sin(v*3.14)*lim(ab,.03,.12),b:v*.5,s:i+ci*11})}
  if(u>T3&&u<T4)tremor=Math.max(tremor,.0022*lim(u,T3,T4)*(c.chefe?2:1));if(c.chefe&&u>0&&u<.6)tremor=.005});
 // mago com o cajado erguido
 const qm=Math.floor(t*7)%8,km=.1733*3/384;L.push(boneco('gente',384,384,qm,3,192,345.6,MAGO[0],MAGO[1],km,{modo:0,s:1,z:MAGO[1],luz:orbe*.35}));
 const O=[MAGO[0]+[49,51,51,51,51,51,52,50][qm]*km,MAGO[1]+[258,256,253,253,253,257,259,259][qm]*km];if(orbe>0){for(let i=0;i<3;i++)L.push({modo:5,soma:1,z:-9,x:O[0]+.013+(i-1)*.003,y:O[1]+.001,w:.030-.006*i,h:.046-.006*i,a:orbe*.75,s:i*5+2})}
 return{L,covas,somb,tremor,escuro}}
function desenhar(){if(falta)return;const e=Math.min(devicePixelRatio||1,1.5),w=Math.round(innerWidth*e),q=Math.round(innerHeight*e);if(!w||!q)return;if(cv.width!==w||cv.height!==q){cv.width=w;cv.height=q}W=w;H=q;
 const C=CENAS[cena],M=monta();CAM=[C.cam[0]+Math.sin(t*83)*M.tremor,C.cam[1]+Math.sin(t*71+1)*M.tremor,C.zoom*Math.min(1,w/h_ref())];gl.viewport(0,0,w,q);gl.disable(gl.BLEND);
 usa(PC);const c4=new Float32Array(16),s8=new Float32Array(32);M.covas.forEach((v,i)=>c4.set(v,i*4));M.somb.slice(0,8).forEach((v,i)=>s8.set(v,i*4));gl.uniform4fv(F.u('uCova'),c4);gl.uniform4fv(F.u('uSomb'),s8);gl.uniform1f(F.u('uEsc'),M.escuro);gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
 usa(PP);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);M.L.sort((a,b)=>b.z-a.z).forEach(peca)}
const h_ref=()=>H*1.68;
const escolher=i=>{cena=i;t=0;[...document.querySelectorAll('#menu button')].forEach((b,j)=>b.classList.toggle('on',j===i))};
CENAS.forEach((n,i)=>{const b=document.createElement('button');b.textContent=n.nome;b.onclick=()=>escolher(i);document.getElementById('menu').appendChild(b)});
document.getElementById('pausa').onclick=e=>{pausa=!pausa;e.target.textContent=pausa?'Continuar':'Pausar'};
document.querySelectorAll('[data-v]').forEach(b=>b.onclick=()=>{vel=+b.dataset.v;pausa=false;document.getElementById('pausa').textContent='Pausar'});
window.ver=(i,x)=>{cena=i;pausa=true;t=x;desenhar()};
window.folha=async(i,ts,nome,c=3,w=660)=>{const Q=document.createElement('canvas'),hh=Math.round(w*cv.height/cv.width);Q.width=c*w;Q.height=Math.ceil(ts.length/c)*hh;const G=Q.getContext('2d');ts.forEach((x,k)=>{ver(i,x);G.drawImage(cv,0,0,cv.width,cv.height,(k%c)*w,Math.floor(k/c)*hh,w,hh)});const b=await new Promise(r=>Q.toBlob(r,'image/jpeg',.92));return(await fetch('/'+nome,{method:'POST',body:b})).text()};
function quadro(ms){if(ant!==null&&!pausa)t=(t+Math.min(.05,(ms-ant)/1000)*vel)%DUR;ant=ms;desenhar();requestAnimationFrame(quadro)}
(function espera(){if(falta)return setTimeout(espera,60);document.getElementById('carrega').style.display='none';escolher(0);requestAnimationFrame(quadro)})();
