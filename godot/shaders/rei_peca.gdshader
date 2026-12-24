// Peças do Rei do Abismo (prompts/previa-rei-abismo-isometrico.html): vários retângulos num desenho só, um material por modo.
// COLOR = (força, avanço, semente / 32, luz / 4 + 0,5; luz negativa = violeta). modo: 3 fumaça, 4 pedra, 5 labareda, 6 onda no chão,
// 8 rugido, 10 clarão, 11 faísca, 12 coluna, 13 meia-lua de fogo, 14 sombra de medo, 15 corte, 16 labareda negra, 18 sangue, 20 luz no chão.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 5.0;
varying flat vec4 par;
void vertex() { par = COLOR; }
vec3 fogo(float x) { return mix(mix(vec3(0.38, 0.004, 0.010), vec3(1.0, 0.13, 0.015), smoothstep(0.0, 0.55, x)), vec3(1.0, 0.80, 0.42), smoothstep(0.55, 1.05, x)); }
void fragment() {
	vec2 vu = vec2(UV.x, 1.0 - UV.y);
	float pa = par.r, pb = par.g, ps = par.b * 32.0, pl = (par.a - 0.5) * 4.0;
	vec4 o = vec4(0.0);
	if (modo > 19.0) {
		float d = length(vu * 2.0 - 1.0), m = (exp(-d * 4.9) * 0.95 + exp(-d * 1.75) * 0.17) * smoothstep(1.0, 0.72, d);
		o = vec4((pl < 0.0 ? mix(vec3(0.42, 0.07, 0.80), vec3(0.80, 0.34, 1.0), exp(-d * 6.5)) : mix(vec3(1.0, 0.06, 0.02), vec3(1.0, 0.36, 0.10), exp(-d * 6.5))) * m * pa * 0.42, 0.0);
	} else if(modo<3.5){ vec2 q=vu*2.0-1.0; float n=fbm(q*1.7+ps+vec2(0.0,-TIME*0.35)), n2=fbm(q*3.6+ps*2.0+n*1.4); float d=1.0-length(q*(1.0+0.25*(n-0.5))); float a=smoothstep(0.0,0.75,d+(n2-0.5)*0.95-pb*0.55)*smoothstep(0.0,0.25,1.0-length(q)); float lz=fbm(q*1.7+ps+vec2(0.10,0.14-TIME*0.35))-n; vec3 k=mix(vec3(0.022,0.012,0.016),vec3(0.21,0.125,0.12),smoothstep(0.32,0.72,n2)); k*=1.0+lz*4.0; k+=vec3(0.95,0.11,0.02)*pl*smoothstep(0.35,-0.9,q.y+(n-0.5))*(0.25+n2); a*=pa; o=vec4(max(k,0.0)*a,a);
	}
	else if(modo<4.5){ vec2 q=vu*2.0-1.0; float a=atan(q.y,q.x),r=length(q); float R=0.60+0.36*ns(vec2(floor(a*1.7+ps)*3.0,ps))*0.9; float m=smoothstep(R,R-0.10,r); vec2 n=q/R; float fa=floor((a+ps)*1.6); float l=0.35+0.65*fract(sin(fa*12.9+ps)*43.7); l*=0.6+0.5*dot(normalize(vec3(n*1.1,0.8)),normalize(vec3(-0.5,0.7,0.6))); vec3 k=mix(vec3(0.020,0.012,0.014),vec3(0.24,0.165,0.145),l*(0.55+0.6*ns(q*4.0+ps))); k+=vec3(1.0,0.15,0.02)*pl*smoothstep(0.15,-0.8,q.y+0.4*(ns(q*5.0+ps)-0.5)); o=vec4(k*m,m)*pa;
	}
	else if(modo<5.5){ // labareda larga: várias línguas que se rasgam e somem no alto
	vec2 q=vec2(vu.x*2.0-1.0,vu.y); float s1=ps*1.7; q.x+=(ns(vec2(q.y*2.2-TIME*3.6,s1))-0.5)*0.75*q.y; float n=fbm(vec2(q.x*2.1+s1,q.y*1.5-TIME*2.7)), n2=fbm(vec2(q.x*4.6+s1*2.0,q.y*2.6-TIME*4.4)); float env=1.0-q.x*q.x, alt=(0.30+1.05*n)*sqrt(max(env,0.0)); float d=(alt-q.y)/max(alt,0.05); float f=smoothstep(0.0,0.42,d+(n2-0.5)*1.15*q.y)*smoothstep(0.0,0.34,q.y-0.30*q.x*q.x+(n2-0.5)*0.22)*smoothstep(0.0,0.55,env); float k=clamp(d*0.62+(n2-0.5)*1.9+0.12,0.0,1.0); f*=0.35+0.65*smoothstep(0.10,0.55,k); o=vec4(fogo(k*1.05)*f*pa,f*0.42*pa);
	}
	else if(modo<6.5){ vec2 q=vu*2.0-1.0; float r=length(q),a=atan(q.y,q.x); float n=fbm(vec2(cos(a),sin(a))*3.4+r*4.0-TIME); float x=(r-pb*0.88)*6.5; float m=exp(-x*x)*(0.25+1.1*n)+exp(-max(0.0,-x)*1.1)*step(x,0.0)*0.16*n; m*=pa*smoothstep(1.0,0.90,r); if(pl<0.0) o=vec4(mix(vec3(0.16,0.02,0.32),vec3(0.72,0.30,1.0),smoothstep(0.35,0.85,n)*exp(-x*x*3.0))*m,m*0.35); else o=vec4(mix(vec3(0.16,0.09,0.085),mix(vec3(0.62,0.012,0.016),vec3(1.0,0.36,0.07),smoothstep(0.35,0.85,n)*exp(-x*x*3.0)),pl)*m,m*(1.0-pl*0.90));
	}
	else if(modo<8.5){ // rugido: ondas de ar quente saindo da boca, em gomos quebrados
	vec2 q=vu*2.0-1.0; float r=length(q),a=atan(q.y,q.x); float s=0.0; for(int i=0;i<4;i++){ float k=float(i), R=fract(pb+k*0.25), n=ns(vec2(cos(a),sin(a))*4.0+vec2(k*7.0,TIME*2.0)), g=smoothstep(0.30,0.62,ns(vec2(cos(a),sin(a))*2.4+k*11.0+ps)); s+=exp(-pow((r-R*0.95+(n-0.5)*0.05)*(30.0-15.0*R),2.0))*g*(1.0-R)*smoothstep(0.0,0.12,R); } float ra=pow(ns(vec2(cos(a),sin(a))*13.0+vec2(0.0,ps)),4.0)*(0.6+0.4*sin(TIME*21.0+a*4.0))*(1.0-r)*smoothstep(0.05,0.25,r); s=(s+ra*1.2)*smoothstep(1.0,0.85,r); o=vec4(mix(vec3(0.85,0.035,0.025),vec3(1.0,0.70,0.46),s*0.75)*s*pa,s*0.18*pa);
	}
	else if(modo<10.5){ vec2 q=vu*2.0-1.0; float r=length(q),a=atan(q.y,q.x); float ra=fbm(vec2(cos(a),sin(a))*3.0+ps-TIME); float m=exp(-r*r*7.0)*1.2+exp(-r*3.4)*0.6*(0.5+ra)*smoothstep(1.0,0.6,r); o=vec4((pl<0.0?mix(vec3(0.40,0.06,0.85),vec3(0.95,0.80,1.0),exp(-r*r*14.0)):mix(vec3(1.0,0.07,0.02),vec3(1.0,0.90,0.70),exp(-r*r*14.0)))*m*pa,0.0);
	}
	else if(modo<11.5){ vec2 q=vu*2.0-1.0; float m=pow(max(0.0,1.0-abs(q.x)),1.4)*exp(-q.y*q.y*9.0)*smoothstep(1.0,0.7,abs(q.y)); o=vec4(mix(vec3(1.0,0.12,0.02),vec3(1.0,0.86,0.55),m*m)*m*pa*1.4,0.0);
	}
	else if(modo<12.5){ vec2 q=vec2(vu.x*2.0-1.0,vu.y); float n=fbm(vec2(q.x*4.0+ps,q.y*1.4-TIME*2.6)), n2=fbm(vec2(q.x*11.0,q.y*2.2-TIME*4.2)); float w=0.80-0.22*q.y; float d=abs(q.x)/w; float m=smoothstep(1.0,0.35,d+(n-0.5)*0.7)*smoothstep(1.0,0.12,q.y+(n-0.5)*0.5)*smoothstep(0.0,0.05,q.y); float fi=smoothstep(0.52,0.78,n2)*m; float be=smoothstep(0.34,0.0,abs(d-0.78+(n-0.5)*0.3))*m; o=vec4((vec3(0.62,0.014,0.016)*m*(0.25+n)+fogo(n2*1.2)*fi*0.75+vec3(1.0,0.22,0.05)*be*0.55)*pa,m*0.30*pa);
	}
	else if(modo<13.5){ // meia-lua no plano do chão: avança para +x do quadro
	vec2 q=vu*2.0-1.0; float s=sin(ps),k=cos(ps); vec2 e=vec2(q.x*k+q.y*s,-q.x*s+q.y*k); float r=length(e), a=abs(atan(e.y,e.x)); float n=fbm(vec2(a*5.0,r*5.0-TIME*4.0)), n2=fbm(e*7.0-vec2(TIME*5.0,0.0)); float ab=smoothstep(1.22,0.55,a+(n-0.5)*0.25); float fr=smoothstep(0.93,0.88,r), tr=smoothstep(0.36+0.35*a,0.90,r+(n2-0.5)*0.34); float m=fr*tr*ab; float fio=exp(-pow((r-0.885)*42.0,2.0))*ab; o=vec4(fogo(m*(0.35+n)*1.05)*m*1.1+vec3(1.0,0.90,0.62)*fio*1.3,m*0.55+fio*0.4)*pa;
	}
	else if(modo<14.5){ vec2 q=vu*2.0-1.0; float n=fbm(vec2(q.x*3.0,q.y*2.0-TIME*1.8)+ps); float m=smoothstep(1.0,0.2,length(q*vec2(1.0,0.9))+(n-0.5)*1.2); o=vec4(mix(vec3(0.02,0.004,0.010),vec3(0.42,0.02,0.03),smoothstep(0.45,0.8,n))*m,m*0.75)*pa;
	}
	else if(modo<15.5){ vec2 q=vu*2.0-1.0; float w=0.11*(1.0-q.x*q.x); float y=q.y+q.x*q.x*0.22-0.08; float m=smoothstep(w,w*0.2,abs(y)), h=exp(-abs(y)*9.0)*(1.0-q.x*q.x); o=vec4(vec3(1.0,0.93,0.76)*m*1.4+vec3(1.0,0.12,0.02)*h*0.8,m*0.4)*pa; }
	else if(modo<16.5){ // labareda negra: mesmas línguas do fogo, com miolo escuro e fiapos roxos acesos
	vec2 q=vec2(vu.x*2.0-1.0,vu.y); float s1=ps*1.7; q.x+=(ns(vec2(q.y*2.2-TIME*2.6,s1))-0.5)*1.0*q.y; float n=fbm(vec2(q.x*1.7+s1,q.y*1.2-TIME*1.9)), n2=fbm(vec2(q.x*3.8+s1*2.0,q.y*2.1-TIME*3.2)); float env=1.0-q.x*q.x, alt=(0.42+0.85*n)*sqrt(max(env,0.0)); float d=(alt-q.y)/max(alt,0.05), f=smoothstep(0.0,0.50,d+(n2-0.5)*1.35*q.y)*smoothstep(0.0,0.34,q.y-0.30*q.x*q.x+(n2-0.5)*0.22)*smoothstep(0.0,0.55,env);
	float fi=pow(max(0.0,1.0-abs(n2-0.52)*7.0),2.0), bo=smoothstep(0.05,0.35,f)*smoothstep(0.95,0.35,f); vec3 k=mix(vec3(0.050,0.010,0.085),vec3(0.010,0.003,0.018),f)+vec3(0.44,0.07,0.90)*bo*1.05+mix(vec3(0.42,0.06,0.90),vec3(0.88,0.62,1.0),fi)*fi*0.85*(1.0-q.y*0.6); f*=0.92; o=vec4(k*f,f*0.86)*pa;
	} else { // sangue líquido: gota ou esfera
	vec2 q=vu*2.0-1.0; float a=atan(q.y,q.x), r=length(q), n=ns(vec2(cos(a),sin(a))*1.7+vec2(ps,TIME*2.6)), n2=fbm(q*2.2+vec2(ps-TIME*0.9,TIME*0.5)); float R=0.56+0.30*(n-0.35), d=r/R, m=smoothstep(1.0,0.90,d); vec3 no=vec3(q/R+(n2-0.5)*0.9,sqrt(max(0.0,1.0-d*d))); float l=max(0.0,dot(normalize(no),normalize(vec3(-0.45,0.65,0.62)))); vec3 k=mix(vec3(0.13,0.001,0.005),vec3(0.80,0.020,0.030),l*(0.55+n2*0.8))+vec3(1.0,0.74,0.66)*pow(l,22.0)*0.95+vec3(1.0,0.10,0.06)*smoothstep(0.72,1.0,d)*0.55; o=vec4(k*m+vec3(0.85,0.03,0.03)*exp(-max(0.0,d-0.9)*3.6)*(1.0-m)*smoothstep(1.0,0.7,r)*0.55,m)*pa; }
	COLOR = o;
}
