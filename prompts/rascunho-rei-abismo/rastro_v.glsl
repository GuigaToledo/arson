attribute vec4 p; uniform vec3 uCam; uniform vec2 res; varying vec2 vU;
void main(){ vU=p.zw; vec2 q=(p.xy-uCam.xy)*uCam.z*2.; gl_Position=vec4(q.x*res.y/res.x,q.y,0.,1.); }
