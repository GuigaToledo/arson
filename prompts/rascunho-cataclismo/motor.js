const cv=document.getElementById('c'), gl=cv.getContext('webgl2',{antialias:false,preserveDrawingBuffer:true,alpha:false});
const T0=1.3,TF=7.3,X=7.68,DUR=12.4,CEN=[0,.47],PE=[0,-.40];
const CORES=[[[1,.34,.05],[.42,.56,1]],[[.28,.78,1],[.50,.95,.20]],[[1,.07,.06],[.58,.24,1]]];
const txt=i=>document.getElementById(i).textContent;
const VS='attribute vec2 p;void main(){gl_Position=vec4(p,0.,1.);}';
const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);return o};
const P={}; const cab=()=>txt('base')+txt('raiolib')+txt('comum');
function prog(n,vs,fs){const pr=gl.createProgram(),a=sh(gl.VERTEX_SHADER,vs),b=sh(gl.FRAGMENT_SHADER,fs);gl.attachShader(pr,a);gl.attachShader(pr,b);if(vs===VS)gl.bindAttribLocation(pr,0,'p');else['aA','aB','aC'].forEach((x,i)=>gl.bindAttribLocation(pr,i+1,x));gl.linkProgram(pr);P[n]={pr,a,b,u:{},n}}
const par=gl.getExtension('KHR_parallel_shader_compile');
prog('cosmo',VS,cab()+txt('cosmo'));prog('chao',VS,cab()+txt('chao'));prog('cacos',txt('cacos_v'),cab()+txt('cacos'));prog('cena',VS,cab()+txt('cena'));prog('copia',VS,'precision mediump float;uniform sampler2D uChao;uniform vec2 res;void main(){gl_FragColor=texture2D(uChao,gl_FragCoord.xy/res);}');
// ---- texturas
const UN={uMago:0,uIni:1,uCirc:2,uRui:3,uCosmo:4,uChao:5,uFundo:6,uExp:7,uRach:9,uGente:10,uCris:11,uRaiz:12};
function tex(un,rep,mip){const t=gl.createTexture();gl.activeTexture(gl.TEXTURE0+un);gl.bindTexture(gl.TEXTURE_2D,t);const w=rep?gl.REPEAT:gl.CLAMP_TO_EDGE;gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,w);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,w);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,mip?gl.LINEAR_MIPMAP_LINEAR:gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);return t}
let falta=0;
function img(un,url,pre,mip){falta++;const im=new Image();im.onload=()=>{const t=tex(un,false,mip);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,pre);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);if(mip)gl.generateMipmap(gl.TEXTURE_2D);falta--};im.src=url}
img(1,IMG.ini,false,false);img(10,IMG.gente,true,true);img(11,IMG.cris,true,true);img(12,IMG.raiz,true,true);img(7,IMG.exp,true,false);
let sem=1234567;const rnd=()=>{sem=(sem*1664525+1013904223)>>>0;return sem/4294967296};
{const r=new Float32Array(65536);for(let i=0;i<65536;i++)r[i]=rnd()*255;const d=new Uint8Array(65536*4);for(let y=0;y<256;y++)for(let x=0;x<256;x++){const i=y*256+x;d[i*4]=r[i];d[i*4+1]=r[((y+17)&255)*256+((x+37)&255)];d[i*4+2]=r[(i*7+91)&65535];d[i*4+3]=255}tex(3,true,false);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,256,256,0,gl.RGBA,gl.UNSIGNED_BYTE,d)}
// rachaduras do chão: R = fendas grandes, G = fendas finas (valor sobe até o meio da fenda)
{const N=2048,c=document.createElement('canvas');c.width=c.height=N;const g=c.getContext('2d');g.fillStyle='#000';g.fillRect(0,0,N,N);const lin=[[],[]],m=N/2;
 const anda=(x,y,a,L,n,w,k)=>{const pts=[[x,y,w]];let ca=a;for(let i=0;i<n;i++){ca=a+(rnd()-.5)*1.5;const p=L/n*(.35+1.3*rnd());x+=Math.cos(ca)*p;y+=Math.sin(ca)*p;pts.push([x,y,w*(1-(i+1)/n*.85)]);if(k<2&&rnd()<(k?.22:.42))anda(x,y,ca+(rnd()<.5?-1:1)*(.45+.7*rnd()),L*(1-i/n)*(.35+.3*rnd()),Math.max(3,Math.round(n*.5)),w*(1-i/n)*.6,k+1)}lin[k?1:0].push(pts)};
 for(let i=0;i<9;i++)anda(m,m,i/9*6.283+(rnd()-.5)*.45,m*(.72+.3*rnd()),20,1,0);
 g.globalCompositeOperation='lighten';g.lineCap='round';g.lineJoin='round';const F=22;for(let q=0;q<F;q++){const v=Math.round(255*(q+1)/F),e=1-q/F;lin.forEach((ls,ch)=>{g.strokeStyle=ch?`rgb(0,${v},0)`:`rgb(${v},0,0)`;ls.forEach(ps=>{for(let i=1;i<ps.length;i++){const lw=(ch?26:46)*e*(.25+.75*ps[i][2])+.6;g.lineWidth=lw;g.beginPath();g.moveTo(ps[i-1][0],ps[i-1][1]);g.lineTo(ps[i][0],ps[i][1]);g.stroke()}})})}
 tex(9,false,true);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,c);gl.generateMipmap(gl.TEXTURE_2D)}
// ---- cacos do céu: linhas que saem do centro, cortadas de novo até virar vidro
const med=p=>Math.hypot((p[0]-CEN[0])/1.05,(p[1]-CEN[1])/.46), centro=q=>{let a=0,x=0,y=0;for(let i=0;i<q.length;i++){const u=q[i],v=q[(i+1)%q.length],k=u[0]*v[1]-v[0]*u[1];a+=k;x+=(u[0]+v[0])*k;y+=(u[1]+v[1])*k}return[x/(3*a),y/(3*a)]};
function corta(q,o,n){const A=[],B=[];for(let i=0;i<q.length;i++){const u=q[i],v=q[(i+1)%q.length],a=(u[0]-o[0])*n[0]+(u[1]-o[1])*n[1],b=(v[0]-o[0])*n[0]+(v[1]-o[1])*n[1];(a>=0?A:B).push(u);if((a>=0)!==(b>=0)){const t=a/(a-b),w=[u[0]+(v[0]-u[0])*t,u[1]+(v[1]-u[1])*t];A.push(w);B.push(w)}}return[A,B]}
const cels=[];function parte(q,k){const c=centro(q),m=med(c);let dir=[1,0],mx=0,mi=9;for(let a=0;a<12;a++){const d=[Math.cos(a*.2618),Math.sin(a*.2618)],pr=q.map(p=>p[0]*d[0]+p[1]*d[1]),e=Math.max(...pr)-Math.min(...pr);if(e>mx){mx=e;dir=d}mi=Math.min(mi,e)}
 const alvo=(.085+.155*Math.min(m,1.3))*(.65+.9*rnd());if(k>7||mx<alvo||(mx<alvo*1.7&&mi<.03)){cels.push({q,c,m,r:rnd()});return}const an=Math.atan2(dir[1],dir[0])+(rnd()-.5)*1.25,j=(rnd()-.5)*mx*.32;corta(q,[c[0]+dir[0]*j,c[1]+dir[1]*j],[Math.cos(an),Math.sin(an)]).forEach(z=>{if(z.length>2)parte(z,k+1)})}
{const N=15,as=[];for(let i=0;i<N;i++)as.push((i+(rnd()-.5)*.65)/N*6.2832);const o=[CEN[0]+.012,CEN[1]-.008],bo=a=>[CEN[0]+Math.cos(a)*1.62,CEN[1]+Math.sin(a)*.74];for(let i=0;i<N;i++){const a=as[i],b=i+1<N?as[i+1]:as[0]+6.2832,q=[o];for(let s=0;s<=4;s++)q.push(bo(a+(b-a)*s/4));parte(q,0)}}
const LIM=[.30,.52,.75,.97];cels.forEach(c=>{let k=LIM.findIndex(l=>c.m<l*(.86+.28*c.r)),j=LIM.findIndex(l=>c.m<l+.40);const s=rnd();c.ab=k<0?(c.m<1.2+.15*c.r?X+.02+.10*s:99):T0+1.5*k+.03+.30*Math.max(0,c.m-(k?LIM[k-1]:0))+(s>.80?rnd()*1.1:s*.13);c.tr=j<0?(c.m<1.5?TF-.9+c.m*.3:99):T0+1.5*j+c.m*.10});
const V=[];const vt=(x,y,z,t,c,e,r,nx,ny,a,b)=>V.push(x,y,z,t,c[0],c[1],e,r,nx,ny,a,b);
cels.forEach(({q,c,r,tr,ab})=>{const esp=.011+.012*r;for(let i=0;i<q.length;i++){const u=q[i],v=q[(i+1)%q.length],dx=v[0]-u[0],dy=v[1]-u[1],L=Math.hypot(dx,dy)||1,nx=dy/L,ny=-dx/L,h=Math.abs((c[0]-u[0])*nx+(c[1]-u[1])*ny);
 [[esp,0],[-esp,1]].forEach(([z,t])=>{vt(c[0],c[1],z,t,c,h,r,0,0,tr,ab);vt(u[0],u[1],z,t,c,0,r,0,0,tr,ab);vt(v[0],v[1],z,t,c,0,r,0,0,tr,ab)});
 [[u,esp],[v,esp],[v,-esp],[u,esp],[v,-esp],[u,-esp]].forEach(([w,z])=>vt(w[0],w[1],z,2,c,.5,r,nx,ny,tr,ab))}});
const nCel=V.length/12;
// ---- lanças: uma a cada 0,15 s, das bordas do rasgo até o chão
const h=(a,b)=>{const s=Math.sin(a*127.1+b*311.7)*43758.5453;return s-Math.floor(s)}, ALVO=[[-.60,-.22],[.62,-.26],[-.88,-.58],[.90,-.62]], lan=[];
for(let m=0;m<36;m++){const ini=T0+.12+m*.15,imp=ini+.46,k=Math.min(3,Math.floor((ini-T0)/1.5)),e=m%2,a=m*2.39996+.7,r=.50+.95*Math.sqrt(h(m,4));let b=[PE[0]+Math.cos(a)*r,PE[1]+Math.sin(a)*r*(Math.sin(a)>0?.24:.36)];if(Math.abs(b[0])<.30)b[0]=(b[0]<0?-1:1)*(.32+.2*h(m,9));if(m%4===3)b=ALVO[(m>>2)%4].slice();const x=(e?1:-1)*(.12+.75*h(m,2))*LIM[k];lan.push({ini,imp,e,b,o:[x,CEN[1]+(h(m,6)-.5)*.5*LIM[k]],s:.05+.9*h(m,7)});
 const s=lan[m].s+(e?200:0),f=(x,y,z,t,ed)=>V.push(x,y,z,t,b[0],b[1],ed,s,lan[m].o[0],lan[m].o[1],ini,.46);for(let i=0;i<6;i++){const p=j=>{const g=j*1.0472;return[Math.cos(g)*.021,0,Math.sin(g)*.021]},u=p(i-.5),v=p(i+.5),t=10+i;f(0,-.085,0,t,1);f(...u,t,0);f(...v,t,0);f(0,.060,0,t,11);f(...u,t,10);f(...v,t,10)}}
const nLan=V.length/12-nCel;
const bq=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);
const bm=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,bm);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(V),gl.STATIC_DRAW);
// ---- alvos de desenho
const A={};function alvo(n,w,h,z,ms){const o=A[n]||(A[n]={});if(o.w===w&&o.h===h)return o;if(!o.t){o.t=tex(UN[n],false,false);o.f=gl.createFramebuffer()}o.w=w;o.h=h;gl.activeTexture(gl.TEXTURE0+UN[n]);gl.bindTexture(gl.TEXTURE_2D,o.t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA8,w,h,0,gl.RGBA,gl.UNSIGNED_BYTE,null);gl.bindFramebuffer(gl.FRAMEBUFFER,o.f);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,o.t,0);return o}
function alvoMS(w,h){let o=A.ms||(A.ms={});if(o.w===w&&o.h===h)return o;if(!o.f){o.f=gl.createFramebuffer();o.c=gl.createRenderbuffer();o.d=gl.createRenderbuffer()}o.w=w;o.h=h;gl.bindFramebuffer(gl.FRAMEBUFFER,o.f);gl.bindRenderbuffer(gl.RENDERBUFFER,o.c);gl.renderbufferStorageMultisample(gl.RENDERBUFFER,4,gl.RGBA8,w,h);gl.framebufferRenderbuffer(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.RENDERBUFFER,o.c);gl.bindRenderbuffer(gl.RENDERBUFFER,o.d);gl.renderbufferStorageMultisample(gl.RENDERBUFFER,4,gl.DEPTH_COMPONENT24,w,h);gl.framebufferRenderbuffer(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.RENDERBUFFER,o.d);return o}
const resolve=(de,para,w,h)=>{gl.bindFramebuffer(gl.READ_FRAMEBUFFER,de);gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,para);gl.blitFramebuffer(0,0,w,h,0,0,w,h,gl.COLOR_BUFFER_BIT,gl.NEAREST)};
let classe=0,t=0,vel=1,pausa=false,ant=null,pronto=false,cur=null,W=0,H=0,desl=[0,.03];
function usa(n,w,h){const q=P[n];cur=q;gl.useProgram(q.pr);const u=x=>x in q.u?q.u[x]:(q.u[x]=gl.getUniformLocation(q.pr,x));q.g=u;for(const k in UN)if(u(k))gl.uniform1i(u(k),UN[k]);gl.uniform2f(u('res'),w,h);gl.uniform1f(u('T'),t);gl.uniform1f(u('CL'),classe);gl.uniform2f(u('uDesl'),desl[0],desl[1]);gl.uniform3fv(u('KA'),CORES[classe][0]);gl.uniform3fv(u('KB'),CORES[classe][1]);gl.viewport(0,0,w,h);return q}
const f1=(n,v)=>gl.uniform1f(cur.g(n),v);
function cheia(){gl.bindBuffer(gl.ARRAY_BUFFER,bq);[1,2,3].forEach(i=>gl.disableVertexAttribArray(i));gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);gl.disable(gl.DEPTH_TEST);gl.disable(gl.BLEND);gl.drawArrays(gl.TRIANGLES,0,3)}
function malha(modo,a,n){gl.bindBuffer(gl.ARRAY_BUFFER,bm);gl.disableVertexAttribArray(0);[1,2,3].forEach(i=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,4,gl.FLOAT,false,48,(i-1)*16)});f1('uModo',modo);gl.enable(gl.DEPTH_TEST);if(modo>1.5){gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA)}else gl.disable(gl.BLEND);gl.drawArrays(gl.TRIANGLES,a,n)}
const lim=(x,a,b)=>Math.max(0,Math.min(1,(x-a)/(b-a)));
function desenhar(){
 if(!pronto)return;const k=Math.min(devicePixelRatio||1,1.5),w=Math.round(innerWidth*k),h_=Math.round(innerHeight*k);if(!w||!h_)return;if(cv.width!==w||cv.height!==h_){cv.width=w;cv.height=h_}W=w;H=h_;
 const fx=t-X,du=t<T0||t>TF?9:(t-T0>=4.5?t-T0-4.5:(t-T0)%1.5),tr=.030*Math.exp(-du*5)+(fx>0?.075*Math.exp(-fx*1.9):0)+(t>TF-1.2&&t<TF?.010*lim(t,TF-1.2,TF):0),rz=(a,b)=>Math.sin(t*a)*Math.sin(t*b+1);desl=[rz(83,47)*tr,.03+rz(71,59)*tr];
 const c=alvo('uCosmo',w,h_),g=alvo('uChao',w,h_),f=alvo('uFundo',w,h_),ms=alvoMS(w,h_);
 usa('cosmo',w,h_);gl.bindFramebuffer(gl.FRAMEBUFFER,c.f);cheia();usa('chao',w,h_);gl.bindFramebuffer(gl.FRAMEBUFFER,g.f);cheia();
 usa('copia',w,h_);gl.bindFramebuffer(gl.FRAMEBUFFER,ms.f);gl.clearDepth(1);gl.clear(gl.DEPTH_BUFFER_BIT);cheia();usa('cacos',w,h_);if(t>T0-.1&&t<11.5){malha(0,0,nCel);gl.clear(gl.DEPTH_BUFFER_BIT);malha(1,0,nCel)}resolve(ms.f,f.f,w,h_);
 usa('cena',w,h_);const M=new Float32Array(56),O=new Float32Array(56);let n=0;lan.filter(l=>t>l.ini&&t<l.imp+1.36&&(t<TF||l.imp<TF)&&t<X+.3).slice(-14).forEach(l=>{M.set([l.b[0],l.b[1],t-l.imp,l.s],n*4);O.set([l.o[0],l.o[1],l.e,0],n*4);n++});gl.uniform4fv(cur.g('uM'),M);gl.uniform4fv(cur.g('uO'),O);
 gl.bindFramebuffer(gl.FRAMEBUFFER,ms.f);cheia();gl.clear(gl.DEPTH_BUFFER_BIT);usa('cacos',w,h_);if(!(t>TF&&t<X)){malha(2,0,nCel);if(t<TF)malha(3,nCel,nLan)}resolve(ms.f,f.f,w,h_);gl.bindFramebuffer(gl.FRAMEBUFFER,null);usa('copia',w,h_);gl.uniform1i(cur.g('uChao'),6);cheia()}
const nomes=['Arcanista · Fogo contra Tempestade','Druida · Gelo contra Natureza','Necromancer · Sangue contra Escuridão'];
const escolher=i=>{classe=i;t=0;[...document.querySelectorAll('#menu button')].forEach((b,j)=>b.classList.toggle('on',j===i));desenhar()};
nomes.forEach((n,i)=>{const b=document.createElement('button');b.textContent=n;b.onclick=()=>escolher(i);document.getElementById('menu').appendChild(b)});
document.getElementById('pausa').onclick=e=>{pausa=!pausa;e.target.textContent=pausa?'Continuar':'Pausar'};
document.querySelectorAll('[data-v]').forEach(b=>b.onclick=()=>{vel=+b.dataset.v;pausa=false;document.getElementById('pausa').textContent='Pausar'});
window.folha=async(i,ts,nome,c=3,w=660)=>{const F=document.createElement('canvas'),hh=Math.round(w*.6);F.width=c*w;F.height=Math.ceil(ts.length/c)*hh;const G=F.getContext('2d');ts.forEach((x,k)=>{ver(i,x);G.drawImage(cv,0,0,cv.width,cv.height,(k%c)*w,Math.floor(k/c)*hh,w,hh)});const b=await new Promise(r=>F.toBlob(r,'image/jpeg',.9));return (await fetch('/'+nome,{method:'POST',body:b})).text()};
window.ver=(i,x)=>{classe=i;pausa=true;t=x;desenhar()};
function quadro(ms){if(ant!==null&&!pausa)t=(t+Math.min(.05,(ms-ant)/1000)*vel)%DUR;ant=ms;desenhar();requestAnimationFrame(quadro)}
(function espera(){if(falta||(par&&Object.values(P).some(q=>!gl.getProgramParameter(q.pr,par.COMPLETION_STATUS_KHR))))return setTimeout(espera,80);Object.values(P).forEach(q=>{if(!gl.getProgramParameter(q.pr,gl.LINK_STATUS))console.error(q.n,gl.getShaderInfoLog(q.a),gl.getShaderInfoLog(q.b),gl.getProgramInfoLog(q.pr))});pronto=true;document.getElementById('carrega').style.display='none';escolher(0);requestAnimationFrame(quadro)})();
