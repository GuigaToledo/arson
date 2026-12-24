const cv=document.getElementById('c'), gl=cv.getContext('webgl2',{antialias:false,preserveDrawingBuffer:true,alpha:false});
const txt=i=>document.getElementById(i).textContent, sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))console.error(gl.getShaderInfoLog(o));return o};
const prog=(v,f)=>{const q=gl.createProgram();gl.attachShader(q,sh(gl.VERTEX_SHADER,v));gl.attachShader(q,sh(gl.FRAGMENT_SHADER,f));gl.bindAttribLocation(q,0,'p');gl.linkProgram(q);const u={};return{q,u:n=>n in u?u[n]:(u[n]=gl.getUniformLocation(q,n))}};
const PC=prog('attribute vec2 p;void main(){gl_Position=vec4(p,0.,1.);}',txt('base')+txt('chao')), PP=prog(txt('peca_v'),txt('base')+txt('peca'));
const PR=prog(txt('rastro_v'),txt('base')+txt('rastro')), br=gl.createBuffer();
const bq=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,1,-1,-1,1,1,1]),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);
let falta=0;const TX={};for(const n in IMG){falta++;const im=new Image();im.onload=()=>{const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);TX[n]={t,w:im.width,h:im.height};falta--};im.src=IMG[n]}
const h=(a,b=0)=>{const s=Math.sin(a*127.1+b*311.7)*43758.5453;return s-Math.floor(s)}, lim=(x,a,b)=>Math.max(0,Math.min(1,(x-a)/(b-a))), sv=x=>x*x*(3-2*x), mis=(a,b,t)=>a+(b-a)*t;
const tab=(v,x)=>{for(let i=1;i<v.length;i++)if(x<=v[i][0])return mis(v[i-1][1],v[i][1],lim(x,v[i-1][0],v[i][0]));return v[v.length-1][1]};
const KM=.00235, KC=KM*84/120*1.25, FC=REI.anims, PT=REI.pontos; let DUR=16;
let cena=0,t=0,vel=1,pausa=false,ant=null,W=0,H=0,CAM=[0,0,1];
const F={u:null};function usa(P){gl.useProgram(P.q);F.u=P.u;gl.uniform2f(P.u('res'),W,H);gl.uniform1f(P.u('T'),t+3);gl.uniform3f(P.u('uCam'),...CAM)}
// peça: retângulo (centro, meio tamanho) e parâmetros
function peca(o){const u=F.u;gl.uniform1f(u('uModo'),o.modo);gl.uniform4f(u('uRet'),o.x,o.y,o.w,o.h);gl.uniform1f(u('uGiro'),o.giro||0);gl.uniform1f(u('uA'),o.a??1);gl.uniform1f(u('uB'),o.b||0);gl.uniform1f(u('uS'),o.s||0);gl.uniform1f(u('uLuz'),o.luz||0);gl.uniform4f(u('uClip'),...(o.clip||[0,0,0,0]));
 if(o.tex){const T=TX[o.tex];gl.bindTexture(gl.TEXTURE_2D,T.t);gl.uniform2f(u('uFolha'),T.w,T.h);gl.uniform4f(u('uQuad'),...o.q);gl.uniform2f(u('uPe'),...(o.folga||[0,0]))}gl.drawArrays(gl.TRIANGLE_STRIP,0,4)}
function boneco(tex,w,h_,col,lin,px,py,x,y,k,o){const fx=o.folga?.[0]||0,fy=o.folga?.[1]||0;return{...o,tex,q:[col*w,lin*h_,w,h_],x:x+(w/2-px)*k,y:y+(py-h_/2)*k,w:(w/2+fx)*k,h:(h_/2+fy)*k}}
const bicho=(m,an,d,q,x,y,k,o)=>{const A=FOLHAS[m].anims[an];return boneco(m+'_'+an,A.quadro[0],A.quadro[1],q%A.n,d,A.pe[0],A.pe[1],x,y,k,o)};
const HIT=.50, DG=1.05, DR=1.7, DS=1.25;                                         // corte, golpe, rugido, erguer
const quadroDe=(an,f)=>{const n=FC[an].n;return an==='idle'||an==='walk'?((Math.floor(f)%n)+n)%n:Math.max(0,Math.min(n-1,Math.floor(f)))};
const clarao=(L,x,y,r,a,z,s=1)=>L.push({modo:10,z,x,y,w:r,h:r,a,s});
// o Rei: corpo, chamas ao longo da lâmina, brasas que caem dela e a luz no chão
function rei(L,luzes,somb,x,y,an,f,dir,o={}){const A=FC[an],q=quadroDe(an,f),p=PT[an][dir][q],sobe=o.sobe||0,Y=y-sobe,al=o.a??1,g=o.fogo??1, P=(i)=>[x+p[i]*KC,Y-p[i+1]*KC];
 L.push(boneco('r_'+an,A.quadro[0],A.quadro[1],q,dir,A.pe[0],A.pe[1],x,Y,KC,{modo:1,z:y,b:o.brasa||0,s:3,luz:(o.luz||0),folga:[30,60],a:al,clip:o.clip}));
 const B=P(2),E=P(0),tras=p[8]>.18,z=y+(tras?.004:-.004);
 if(g>0){const n=15;for(let i=0;i<n;i++){const u=(i+.5)/n,tr=.8+.35*h(i,Math.floor(t*11)),k=g*tr*(1-.45*u)*(.75+.4*h(i,5)),bx=mis(B[0],E[0],u),by=mis(B[1],E[1],u);L.push({modo:5,z,x:bx+.004*Math.sin(t*9+i),y:by+.034*k,w:.050*k,h:.050*k,a:.55*al,s:i*3.1})}
  for(let i=0;i<4;i++)clarao(L,mis(B[0],E[0],(i+.5)/4),mis(B[1],E[1],(i+.5)/4),.075*g,.30*al*g,z,i);
  for(let i=0;i<9;i++){const w=(t*(.55+.3*h(i,2))+h(i,9))%1,u=h(i,Math.floor(t*(.55+.3*h(i,2))+h(i,9))),sx=mis(B[0],E[0],u)+.03*Math.sin(w*5+i),sy=mis(B[1],E[1],u)+.13*w;L.push({modo:11,z:z-.002,x:sx,y:sy,w:.0055*(1-w*.6),h:.0045,a:g*al*(1-w)*.9,s:i,giro:1.4})}}
 if(!o.semluz){luzes.push([mis(B[0],E[0],.5),y-.02,.55,.42*g*al],[x,y,.5,.20*al]);somb.push([x,y,.20,.72*al*(1-lim(sobe,0,.3))])}
 return{B,E,boca:P(4),peito:P(6)}}
// faixa entre o caminho da ponta e o do punho, pelos pontos de cada quadro
function rastro(x,y,u,dir,cor=1){const P=PT.golpe[dir],n=P.length,cr=(k,f)=>{f=Math.max(0,Math.min(n-1.001,f));const i=Math.floor(f),w=f-i,g=j=>P[Math.max(0,Math.min(n-1,j))][k],[a,b,c,d]=[g(i-1),g(i),g(i+1),g(i+2)];return .5*(2*b+(c-a)*w+(2*a-5*b+4*c-d)*w*w+(3*b-a-3*c+d)*w*w*w)};
 const v=[],N=48;for(let i=0;i<=N;i++){const id=i/N,fu=Math.min(6.8,u/DG*(n-1)),f=Math.min(fu,Math.floor(fu)+.12)-id*2.7,ok=f<2.7?1:id,T=[cr(0,f),cr(1,f)],B=[cr(2,f),cr(3,f)];v.push(x+mis(B[0],T[0],.22)*KC,y-mis(B[1],T[1],.22)*KC,ok,0,x+T[0]*KC,y-T[1]*KC,ok,1)}return new Float32Array(v)}
const chama=(L,x,y,k,a,s)=>{for(let i=0;i<4;i++)L.push({modo:5,z:y-.003,x:x+(h(i,s)-.5)*.10*k,y:y+.045*k+.02*h(i,s+2),w:.066*k,h:.085*k*(.7+.5*h(i,s+4)),a,s:s*7+i*3})};
function fumo(L,x,y,n,r,s,a,luz=.5,vel_=.45){for(let j=0;j<n;j++){const w=(t*vel_+h(j,s))%1,c=Math.floor(t*vel_+h(j,s));L.push({modo:3,z:y+(h(j,s+1)-.5)*r,x:x+(h(j,c+s)-.5)*r*1.7,y:y+(h(j,s+1)-.5)*r+.03+.20*w,w:.045+.075*w,h:.036+.060*w,a:a*Math.sin(w*3.14),b:w*.6,s:j*2.3+s,luz:luz*(1-w)})}}
function brasas(L,x,y,n,r,s,a,alto=.5){for(let j=0;j<n;j++){const v=.35+.45*h(j,s),k=t*v+h(j,s+3),w=k%1,c=Math.floor(k),bx=x+(h(j,c+s)-.5)*2*r+.03*Math.sin(w*7+j),by=y+(h(j,c+s+5)-.5)*r+alto*w;L.push({modo:11,z:y-.02,x:bx,y:by,w:.0085*(1-.6*w),h:.006,a:a*(1-w),s:j,giro:1.2+.7*Math.sin(j+w*4)})}}
// pedras que voam com a chegada
function pedras(L,x,y,u,n,forca,s){if(u<0||u>1.5)return;for(let i=0;i<n;i++){const an=h(i,s)*6.28,v=(.22+.36*h(i,s+1))*forca,al=(.55+.65*h(i,s+2))*forca,X=x+Math.cos(an)*v*u,Y=y+Math.sin(an)*v*.5*u,z=al*u-1.35*u*u,tm=.009+.020*h(i,s+3);if(z<0&&u>.2){L.push({modo:4,z:Y,x:X,y:Y+tm*.4,w:tm,h:tm*.8,a:1-lim(u,.9,1.5),s:i*3.7,luz:.35*(1-lim(u,.2,1)),giro:i});continue}L.push({modo:4,z:Y,x:X,y:Y+Math.max(0,z),w:tm,h:tm,s:i*3.7,luz:1-lim(u,0,1),giro:i+u*6*(h(i,s+4)-.5)})}}
// inimigo: chega, pode fugir de medo, e queima quando a lâmina ou a onda o alcança (th)
function inimigo(L,somb,luzes,e,i){const k=KM*(e.e||1);if(t<e.t0-.01)return;const an=lim(t,e.t0,e.t1);let x=mis(e.de[0],e.p[0],an),y=mis(e.de[1],e.p[1],an),d=e.d,mv=an<1,treme=0,medo=0;
 if(e.medo&&t>e.medo){const u=t-e.medo;medo=lim(u,0,.25);treme=(1-lim(u,.45,.6))*.004;const f=lim(u,.45,3.2);x+=e.foge[0]*f*2.75;y+=e.foge[1]*f*2.75;d=(e.d+4)%8;mv=u>.45;if(u<.45)d=e.d}
 const u=t-e.th;if(u<0){L.push(bicho(e.m,mv?'walk':'idle',d,Math.floor(t*(medo?15:10)*(mv?1:.6)+i*2)%(mv?8:6),x+Math.sin(t*70+i)*treme,y,k,{modo:0,z:y,luz:.10}));somb.push([x,y,.12,.55]);
  if(medo>0)for(let j=0;j<3;j++){const w=(t*1.1+j/3+i*.2)%1;L.push({modo:14,z:y-.004,x:x+(h(j,i)-.5)*.07,y:y+.23*(e.alt||1)+.09*w,w:.026+.02*w,h:.032+.02*w,a:.8*medo*Math.sin(w*3.14),s:j*3+i})}return}
 const lx=e.vai?e.vai[0]:.0,ly=e.vai?e.vai[1]:0,v=1-Math.exp(-u*5);x+=lx*v;y+=ly*v;const cz=lim(u,.55,2.0);if(cz<1){L.push(bicho(e.m,'death',e.d,Math.min(4,Math.floor(u*8)),x,y,k,{modo:0,z:y,b:cz,luz:1.1*(1-lim(u,0,.6)),s:i*3}));somb.push([x,y,.13,.5*(1-cz)])}
 if(u<1.7){const a=lim(u,.04,.2)*(1-lim(u,1.0,1.7));chama(L,x,y,1.05,a*.8,i*5+1);luzes.push([x,y,.45,.55*a]);brasas(L,x,y+.03,7,.08,i*9+2,a,.34)}
 if(u<.22){L.push({modo:15,z:y-.03,x,y:y+.14,w:.20,h:.12,a:1-u/.22,giro:-.35+i*.5});clarao(L,x,y+.14,.13+.3*u,1.0*(1-u/.22),y-.031,i)}
 for(let j=0;j<10;j++){const v_=.25+.35*h(j,i),a=h(j,i+4)*6.28;if(u<.55)L.push({modo:11,z:y-.03,x:x+Math.cos(a)*v_*u,y:y+.14+Math.sin(a)*v_*u-.5*u*u,w:.022*(1-u/.55),h:.0055,a:1-u/.55,giro:a})}}
const SO=.62,AB=1.55;
// chegada: rachaduras, poço, coluna de luz; ele sobe de joelhos em brasa, esfria, levanta e abre as asas
function chegada(L,luzes,somb,S_,x,y,u,R0){const ab=sv(lim(u,.45,1.45))*(1-sv(lim(u,4.6,5.7))),r=R0*ab,br=lim(u,.05,.5)*(1-lim(u,4.8,6.6)),co=sv(lim(u,.9,1.8))*(1-sv(lim(u,3.4,4.3)));S_.portal=[x,y,r,br];S_.racha=sv(lim(u,0,1.2))*(1-lim(u,6.2,6.9));
 luzes.push([x,y,1.25,1.05*br*(.35+.65*ab)*(1+.10*Math.sin(t*19)+.06*Math.sin(t*31))]);
 if(co>0){L.push({modo:12,z:y+.05,x,y:y+.55,w:R0*1.02,h:.56,a:.62*co,s:2});L.push({modo:12,z:y-.12,x,y:y+.36-.05,w:R0*.95,h:.40,a:.30*co,s:7})}
 if(ab>.2){const a=ab*(1-lim(u,3.6,4.6)*.6);for(let i=0;i<18;i++){const g=i/18*6.28+.2*h(i,6),X=x+Math.cos(g)*r*.93,Y=y+Math.sin(g)*r*.465,k=.75+.7*h(i,3);L.push({modo:5,z:Y,x:X,y:Y+.075*k,w:.080*k,h:.098*k,a:(Math.sin(g)>0?.85:.55)*a,s:i*2.7})}fumo(L,x,y,9,R0*1.2,3,.50*ab,.9);brasas(L,x,y,26,R0*.9,5,ab,.75)}
 const T0=1.55,sobeu=T0+1.35;if(u<T0)return null;const s=sv(lim(u,T0,sobeu)),f=u<sobeu+.10?0:Math.min(7.99,(u-sobeu-.10)/DS*7.99),q=u<sobeu+.10+DS;
 return{an:q?'surge':null,f,sobe:.80*(1-s),brasa:1-sv(lim(u,sobeu-.25,sobeu+1.0)),clip:u<sobeu+.45?[x,y,Math.max(r,.02),lim(u,sobeu,sobeu+.4)]:null,fogo:lim(u,sobeu,sobeu+.6),luz:1.1*(1-lim(u,3.2,5.4)),pulso:u-(sobeu+.10+DS*.60),fim:sobeu+.10+DS}}
const onda=(L,x,y,u,r,luz=1,d=.95)=>{if(u<0||u>d)return;const w=u/d;L.push({modo:6,z:.85,x,y,w:r,h:r*.5,a:1.05*(1-w),b:1-(1-w)**2.2,luz})};
// golpe: rastro, talho no chão e meia-lua de fogo que segue em frente
function golpe(L,luzes,S_,x,y,g0,dir,i,alc=1.05){const u=t-g0;if(u<0||u>3.2)return;if(u<.98)S_.faixa={x,y,u,dir};const a=dir*.7854,vx=Math.cos(a),vy=-Math.sin(a)*.5;S_.talho.push([x,y,-a,u>HIT?1-lim(u,HIT+.5,HIT+2.4):0]);
 const w=u-HIT;if(w>0&&w<.85){const s=1-Math.pow(1-w/.85,1.7),R=.40+.10*s,cx=x+vx*alc*s*.92,cy=y+vy*alc*s*.92,al=lim(w,0,.05)*(1-lim(w,.50,.85));L.push({modo:13,z:cy-.12,x:cx,y:cy+.035,w:R,h:R*.5,a:al,s:-a});luzes.push([cx+vx*R*.8,cy+vy*R*.8,.75,1.0*al]);for(let j=0;j<9;j++){const b=(j/8-.5)*1.7-a,X=cx+Math.cos(b)*R*.86,Y=cy+Math.sin(b)*R*.43+.02;L.push({modo:5,z:Y-.03,x:X,y:Y+.045,w:.075,h:.062*(.7+.6*h(j,i)),a:al*.7,s:j*3+i})}}
 if(w>0&&w<.22)S_.tremor=Math.max(S_.tremor,.010*(1-w/.22))}
function rugido(L,luzes,somb,S_,R,x,y,g0){const u=t-g0,a=lim(u,.50,.64)*(1-lim(u,1.32,1.62));if(a<=0)return;const b=((u-.5)*.95)%1;L.push({modo:8,z:-.6,x:R.boca[0],y:R.boca[1],w:.66,h:.52,a:.85*a,b,s:4});for(const k of[0,.42])onda(L,x,y,u-.55-k,1.05,1,.9);clarao(L,R.boca[0],R.boca[1]-.004,.055,.85*a,-.6,2);luzes.push([x,y,1.2,.75*a]);S_.tremor=Math.max(S_.tremor,.0055*a);pedras(L,x,y+.0,u-.55,9,.55,31)}
const CENAS=[{nome:'Rei do Abismo',zoom:.80,cam:[.04,.13],dur:16.2},{nome:'De perto',zoom:.98,cam:[.0,.27],dur:10.6},{nome:'As 8 direções',zoom:.52,cam:[0,.22],dur:10}];
const PX=[-.36,.02], IN=[{m:'orc',de:[.86,-.42],p:[.235,-.205],t0:4.3,t1:6.6,d:3,th:7.0+HIT-.02,vai:[.05,-.03]},{m:'goblin',de:[1.02,-.18],p:[.36,-.15],t0:4.6,t1:6.6,d:3,th:7.0+HIT+.09,vai:[.09,-.04]},
 {m:'orc',de:[1.10,.30],p:[.36,.06],t0:6.9,t1:8.9,d:4,medo:9.32,foge:[.105,.050],th:99},{m:'goblin',de:[1.10,-.02],p:[.44,-.07],t0:7.1,t1:8.9,d:4,medo:9.36,foge:[.125,.0],th:99},{m:'troll',de:[1.0,-.50],p:[.30,-.30],t0:7.0,t1:9.0,d:3,medo:9.42,foge:[.060,-.030],th:11.75+HIT+.17,alt:1.5,vai:[.06,-.03]}];
IN[2].th=11.75+HIT+.40;IN[2].foge=[.055,-.075];IN[3].th=11.75+HIT+.32;IN[3].foge=[.060,-.055];
function monta(){const L=[],luzes=[],somb=[],S_={L,luzes,somb,tremor:0,escuro:.45,faixa:null,portal:[0,0,0,0],racha:0,talho:[]};DUR=CENAS[cena].dur;
 if(cena===2){const O=['idle','walk','golpe','ruge','surge'],c=Math.floor(t/2)%5,an=O[c],v=t%2;for(let i=0;i<8;i++){const a=i*.7854,x=Math.cos(a)*.98,y=-Math.sin(a)*.50+.02;const f=an==='idle'?v*4.5:an==='walk'?v*8.4:an==='golpe'?v/DG*9.99:an==='ruge'?v/DR*8.99:v/DS*7.99;rei(L,luzes,somb,x,y,an,f,i,{semluz:true,fogo:.8});if(i%2)luzes.push([x*.9,y,.7,.30]);somb.push([x,y,.20,.7])}return S_}
 const perto=cena===1,P0=perto?[0,0]:PX;const c=chegada(L,luzes,somb,S_,P0[0],P0[1],t,perto?.33:.34);
 const B=perto?P0:[-.06,-.13],gs=perto?[6.0]:[7.0,11.75],gr=perto?7.8:8.75;let x=P0[0],y=P0[1],an='idle',f=t*4.5,o={};const dir=1;
 if(!perto){const m=lim(t,5.35,6.85);x=mis(P0[0],B[0],m);y=mis(P0[1],B[1],m);if(m>0&&m<1){an='walk';f=(t-5.35)*8.4}const m2=lim(t,10.55,11.65);x+=.105*m2;y-=.052*m2;if(m2>0&&m2<1){an='walk';f=(t-10.55)*8.4}}
 if(c){o={sobe:c.sobe,brasa:c.brasa,clip:c.clip,fogo:c.fogo,luz:c.luz};if(c.an){an=c.an;f=c.f}const p=c.pulso;onda(L,P0[0],P0[1],p,1.15,1,1.0);onda(L,P0[0],P0[1],p-.10,1.3,.15,1.2);pedras(L,P0[0],P0[1],p,22,1,3);if(p>0&&p<.5){clarao(L,P0[0],P0[1]+.25,.30+.7*p,1.0*(1-p/.5),P0[1]+.06,3);luzes.push([P0[0],P0[1],1.5,1.2*(1-p/.5)]);S_.tremor=.012*(1-p/.5)}}
 else if(t<2)an=null;
 for(const g of gs)if(t>=g&&t<g+DG){an='golpe';f=(t-g)/DG*9.99}if(t>=gr&&t<gr+DR){an='ruge';f=(t-gr)/DR*8.99}
 gs.forEach((g,i)=>golpe(L,luzes,S_,x,y,g,dir,i,perto?.75:1.15));
 if(an){const R=rei(L,luzes,somb,x,y,an,f,dir,o);rugido(L,luzes,somb,S_,R,x,y,gr)}
 if(t<2.2)S_.tremor=Math.max(S_.tremor,.0022*lim(t,.2,.9)*(1-lim(t,1.7,2.2)));
 if(!perto){IN.forEach((e,i)=>inimigo(L,somb,luzes,e,i));const q=Math.floor(t*7)%8,km=.1733*3/384,M=[-.88,-.20];L.push(boneco('gente',384,384,q,3,192,345.6,M[0],M[1],km,{modo:0,s:1,z:M[1],luz:.12+.5*S_.portal[3]*lim(S_.portal[2],0,.3)}));somb.push([M[0],M[1],.13,.6])}
 return S_}
function desenhar(){if(falta)return;const e=Math.min(devicePixelRatio||1,1.5),w=Math.round(innerWidth*e),q=Math.round(innerHeight*e);if(!w||!q)return;if(cv.width!==w||cv.height!==q){cv.width=w;cv.height=q}W=w;H=q;
 const C=CENAS[cena],M=monta();CAM=[C.cam[0]+Math.sin(t*83)*M.tremor,C.cam[1]+Math.sin(t*71+1)*M.tremor,C.zoom*Math.min(1,w/(H*1.68))];gl.viewport(0,0,w,q);gl.disable(gl.BLEND);
 usa(PC);const c8=new Float32Array(32),s20=new Float32Array(80),t2=new Float32Array(8);M.luzes.sort((a,b)=>b[3]*b[2]-a[3]*a[2]).slice(0,8).forEach((v,i)=>c8.set(v,i*4));M.somb.slice(0,20).forEach((v,i)=>s20.set(v,i*4));M.talho.slice(0,2).forEach((v,i)=>t2.set(v,i*4));gl.uniform4fv(F.u('uCova'),c8);gl.uniform4fv(F.u('uSomb'),s20);gl.uniform4fv(F.u('uTalho'),t2);gl.uniform4f(F.u('uPortal'),...M.portal);gl.uniform1f(F.u('uRacha'),M.racha);gl.uniform1f(F.u('uEsc'),M.escuro);gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
 gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);let fx=M.faixa;const risca=()=>{const v=rastro(fx.x,fx.y,fx.u,fx.dir);usa(PR);gl.bindBuffer(gl.ARRAY_BUFFER,br);gl.bufferData(gl.ARRAY_BUFFER,v,gl.DYNAMIC_DRAW);gl.vertexAttribPointer(0,4,gl.FLOAT,false,0,0);gl.uniform1f(F.u('uA'),lim(fx.u,.30,.40)*(1-lim(fx.u,.70,.96)));gl.drawArrays(gl.TRIANGLE_STRIP,0,v.length/4);gl.bindBuffer(gl.ARRAY_BUFFER,bq);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);usa(PP);fx=null};
 usa(PP);M.L.sort((a,b)=>b.z-a.z).forEach(o=>{if(fx&&o.z<fx.y-.05)risca();peca(o)});if(fx)risca()}
const escolher=i=>{cena=i;t=0;[...document.querySelectorAll('#menu button')].forEach((b,j)=>b.classList.toggle('on',j===i))};
CENAS.forEach((n,i)=>{const b=document.createElement('button');b.textContent=n.nome;b.onclick=()=>escolher(i);document.getElementById('menu').appendChild(b)});
document.getElementById('pausa').onclick=e=>{pausa=!pausa;e.target.textContent=pausa?'Continuar':'Pausar'};
document.querySelectorAll('[data-v]').forEach(b=>b.onclick=()=>{vel=+b.dataset.v;pausa=false;document.getElementById('pausa').textContent='Pausar'});
window.ver=(i,x)=>{cena=i;pausa=true;t=x;desenhar()};
window.folha=async(i,ts,nome,c=3,w=660)=>{const Q=document.createElement('canvas'),hh=Math.round(w*cv.height/cv.width);Q.width=c*w;Q.height=Math.ceil(ts.length/c)*hh;const G=Q.getContext('2d');ts.forEach((x,k)=>{ver(i,x);G.drawImage(cv,0,0,cv.width,cv.height,(k%c)*w,Math.floor(k/c)*hh,w,hh)});const b=await new Promise(r=>Q.toBlob(r,'image/jpeg',.92));return(await fetch('/'+nome,{method:'POST',body:b})).text()};
function quadro(ms){if(ant!==null&&!pausa)t=(t+Math.min(.05,(ms-ant)/1000)*vel)%DUR;ant=ms;desenhar();requestAnimationFrame(quadro)}
(function espera(){if(falta)return setTimeout(espera,60);document.getElementById('carrega').style.display='none';escolher(0);requestAnimationFrame(quadro)})();
