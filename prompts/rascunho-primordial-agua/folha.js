window.folha=async(i,ts,nome,W=800,H=600,cols=3)=>{const k=document.createElement('canvas');k.width=W*cols;k.height=H*Math.ceil(ts.length/cols);const g=k.getContext('2d');pausa=true;escolher(i);
for(let j=0;j<ts.length;j++){const c=cenas[i];cv.width=W;cv.height=H;gl.viewport(0,0,W,H);gl.uniform2f(c.uR,W,H);gl.uniform1f(c.uT,ts[j]);gl.drawArrays(gl.TRIANGLES,0,3);g.drawImage(cv,(j%cols)*W,Math.floor(j/cols)*H)}
const b=await new Promise(r=>k.toBlob(r,'image/jpeg',.88));await fetch('/'+nome,{method:'POST',body:b});return b.size};
window.errs=[];{const oe=console.error;console.error=(...a)=>{errs.push(a.join(' ').slice(0,500));oe(...a)}}
window.tempos=[];window.tudo=async(l)=>{window.pronto=0;for(const [i,ts,W,H,c] of l){const a=performance.now();preparar(cenas[i]);await folha(i,ts,'c'+i,W,H,c);tempos.push(Math.round(performance.now()-a))}window.pronto=JSON.stringify({tempos,errs})};
