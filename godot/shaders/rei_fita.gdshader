// Fio de sangue ou de sombra entre dois pontos. UV.x ao longo, UV.y atravessado. COLOR = (força, 0 sangue / 1 sombra, semente / 32, quanto já saiu / 2,5).
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
varying vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	float fa = par.r, fb = par.g, fs = par.b * 32.0, fq = par.a * 2.5;
	float x=UV.x,y=UV.y*2.0-1.0, an=smoothstep(fq,fq-0.05,x)*smoothstep(fq-1.05,fq-0.97,x); float m=0.0,l=0.0,h=0.0,pro=0.0;
	// três filetes trançados que engrossam, afinam e se partem em gotas
	for(int i=0;i<3;i++){ float k=float(i); float ce=sin(x*(9.0+k*3.0)-TIME*(3.2+k)+fs+k*2.1)*(0.34+0.12*k)*(0.35+0.65*sin(x*3.14))+(ns(vec2(x*15.0-TIME*4.0,fs+k*7.0))-0.5)*0.36; float g=fbm(vec2(x*(12.0+k*5.0)-TIME*5.5,fs+k*9.0)); float w=(k<0.5?0.25:0.13)*smoothstep(0.30,0.62,g+(k<0.5?0.14:0.02))*(0.45+0.55*smoothstep(0.0,0.16,x)); float d=abs(y-ce)/max(w,0.012); float a=smoothstep(1.0,0.62,d)*step(0.02,w); if(a>m){ m=a; pro=1.0-d; l=smoothstep(0.40,0.0,length(vec2((y-ce)/max(w,0.02)-0.35,(g-0.62)*3.0))); } h+=exp(-abs(y-ce)*7.0)*(0.25+g); }
	vec3 sg=mix(vec3(0.13,0.0,0.004),vec3(0.74,0.010,0.018),smoothstep(0.0,1.0,pro))+vec3(1.0,0.50,0.42)*l*0.7, so=mix(vec3(0.40,0.06,0.74),vec3(0.012,0.003,0.020),smoothstep(0.0,0.65,pro)); h*=0.24*(1.0-abs(y));
	COLOR=vec4(mix(sg,so,fb)*m+mix(vec3(0.80,0.02,0.02),vec3(0.34,0.05,0.66),fb)*h*(1.0-m),m*0.95)*fa*an;
}
