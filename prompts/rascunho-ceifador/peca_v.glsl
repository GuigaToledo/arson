attribute vec2 p; uniform vec4 uRet; uniform vec3 uCam; uniform vec2 res; uniform float uGiro; varying vec2 vU, vP;
void main(){ vU=p*.5+.5; vec2 c=uRet.xy, h=p*uRet.zw; float s=sin(uGiro),k=cos(uGiro); vP=c+vec2(h.x*k-h.y*s,h.x*s+h.y*k); vec2 q=(vP-uCam.xy)*uCam.z*2.; gl_Position=vec4(q.x*res.y/res.x,q.y,0.,1.); }
