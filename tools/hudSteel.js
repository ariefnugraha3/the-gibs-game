// Pembuat gambar logam HUD dan panel minigame (assets/images/hud/*.webp). Bukan bagian game.
// Tempel seluruh berkas ini di konsol browser (butuh WebGL2); semua berkas terunduh.
// Model cahayanya: bidang tinggi (serat sikat, goresan, bevel, baut hex, karat)
// disinari studio lunak dengan pantulan kasar yang disampel per piksel.
const HUD={};HUD.plate=async(o)=>{
const FS=`#version 300 es
precision highp float;out vec4 O;uniform vec2 uOrg,uRes,uD;uniform float uS;uniform int uM;uniform vec4 uB[16];uniform int uN;uniform float uSeed,uAmt;
#define TAU 6.2831853
float h1(vec2 p){vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973)+uSeed*.137);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec2 h2(vec2 p){return vec2(h1(p),h1(p+71.7));}
float vn(vec2 p,vec2 f){f=max(vec2(1.),floor(f+.5));vec2 q=p/uD*f,i=floor(q),k=fract(q);k=k*k*k*(k*(k*6.-15.)+10.);
 float a=h1(mod(i,f)),b=h1(mod(i+vec2(1,0),f)),c=h1(mod(i+vec2(0,1),f)),d=h1(mod(i+1.,f));return mix(mix(a,b,k.x),mix(c,d,k.x),k.y);}
float fb(vec2 p,float cell,int n){float s=0.,a=.5,t=0.;for(int i=0;i<n;i++){s+=a*vn(p+float(i)*uD*.37,uD/cell);t+=a;a*=.55;cell*=.5;}return s/t;}
float cv(vec2 p,vec2 a,vec2 b){vec2 d=normalize(b-a);return dot(p-a,vec2(d.y,-d.x));}
float sA(vec2 p){float x=abs(p.x-520.);float d=max(34.-p.y,dot(vec2(x-520.,p.y-34.),normalize(vec2(74.,-34.))));return d;}
float sB(vec2 p){float x=abs(p.x-520.);return max(max(4.-p.y,x-166.),dot(vec2(x-146.,p.y-4.),normalize(vec2(22.,-20.))));}
float hexd(vec2 p,float a){float c=cos(a),s=sin(a);p=mat2(c,-s,s,c)*p;p=abs(p);return max(p.x*.866025+p.y*.5,p.y);}
float ctr(){return uM==3?92.:uM==7?60.:140.;}
bool rnd(){return uM==3||uM==7||uM==8;}
float sC(vec2 p){vec2 h=uD*.5-20.,q=abs(p-uD*.5);return max(max(q.x-h.x,q.y-h.y),dot(q-h+vec2(uD.y<400.?22.:30.,0.),vec2(.70711)));}
float sT(vec2 p){vec2 q=abs(mod(p,96.)-48.)-vec2(40.5);return length(max(q,0.))+min(max(q.x,q.y),0.)-6.;}
float seam(vec2 p){float row=floor(p.y/240.);float x=mod(p.x+row*160.+160.,320.)-160.,y=mod(p.y+120.,240.)-120.;return min(abs(x),abs(y));}
vec3 rivet(vec2 p){float row=floor(p.y/240.);vec2 q=vec2(mod(p.x+row*160.,320.),mod(p.y,240.));float dx=min(q.x,320.-q.x),dy=min(q.y,240.-q.y);
 vec2 a=vec2(mod(q.x,40.)-20.,dy-15.),b=vec2(dx-15.,mod(q.y,40.)-20.);vec2 d=length(a)<length(b)?vec2(a.x,q.y<120.?q.y-15.:q.y-225.):vec2(q.x<160.?q.x-15.:q.x-305.,b.y);return vec3(d,length(d));}
float wheelH(vec2 d){float r=length(d),a=atan(d.x,-d.y);float h=sqrt(max(0.,56.-pow(r-43.,2.)));
 float k=mod(a+TAU/10.,TAU/5.)-TAU/10.,w=abs(sin(k))*r;float tw=mix(6.2,4.4,smoothstep(8.,40.,r));if(r<43.&&cos(k)>0.)h=max(h,.86*sqrt(max(0.,tw*tw-w*w)));
 h=max(h,r<13.5?6.+2.4*sqrt(max(0.,1.-r*r/182.)):0.);if(r<13.5){float hx=hexd(d,.3);h+=4.2*smoothstep(7.6,6.9,hx)-1.6*smoothstep(3.6,3.1,r);}return h;}
float flyH(vec2 d){float r=length(d),a=atan(d.y,d.x);float tooth=smoothstep(-.35,.35,sin(a*76.));float R=126.+6.*tooth;if(r>R)return 0.;
 float h=7.*smoothstep(R,R-1.4,r);h+=7.5*smoothstep(121.,118.5,r)*smoothstep(99.,101.5,r);float g=abs(r-110.)-4.5;h-=.8*exp(-g*g/.5);
 h+=9.*smoothstep(43.,40.,r);h+=3.*smoothstep(15.,14.,r)-4.*smoothstep(8.6,8.,r);
 float k=mod(a+TAU/12.,TAU/6.)-TAU/12.;vec2 c=vec2(cos(k),sin(k))*r-vec2(71.,0.);float hr=length(c);h=mix(h,0.,smoothstep(21.6,20.6,hr));h+=1.6*smoothstep(25.,23.6,hr)*smoothstep(21.,22.,hr);return h;}
vec2 brush(vec2 p){float c=ctr();return rnd()?normalize(vec2(-(p.y-c),p.x-c)+1e-4):vec2(1,0);}
float edge(vec2 p){if(uM==0){float b=-sB(p);return b>0.?b:-sA(p);}if(uM==3){float r=length(p-92.);return min(91.-r,r-75.);}if(uM==5)return -sC(p);if(uM==6)return -sT(p);return 99.;}
float rustM(vec2 p){float e=edge(p),n=fb(p,46.,6),g=fb(p+91.,9.,4);float k=0.;
 if(uM==0||uM==3||uM==5||uM==6)k+=(uM==3?.10:uM==6?.07:.17)*exp(-max(e,0.)/2.4)+(uM==3?.02:.07)*exp(-max(e,0.)/12.);
 if(uM==1)k-=.088;if(uM==0||uM==5)k-=(uM==5?.075:.05)*smoothstep(3.,16.,e);if(uM==5)k+=.05*smoothstep(uD.y-100.,uD.y-10.,p.y)*exp(-max(e,0.)/14.);if(uM==6)k-=.045;if(uM==8)k-=.03;if(uM==7)k-=.02;
 if(uM==9){vec3 v=rivet(p);k+=.17*exp(-seam(p)/3.)+.12*exp(-max(v.z-5.,0.)/3.)+(v.y>0.?.12*exp(-v.x*v.x/14.)*exp(-v.y/26.):0.);}
 for(int i=0;i<uN;i++){vec4 b=uB[i];vec2 d=p-b.xy;float r=length(d),R=b.z*1.42;k+=r<R*1.3?-.05:.17*exp(-(r-R*1.3)/2.2);
  float w=vn(vec2(d.x*1.+float(i)*37.,float(i)*11.+d.y*.06),uD/3.);float y=d.y-R*.6;if(y>0.)k+=.19*w*exp(-d.x*d.x/(b.z*b.z*.7))*exp(-y/(12.+10.*w));}
 return n*.74+g*.26+k*uAmt;}
float scr(vec2 p){float s=0.;for(int i=0;i<70;i++){vec2 c=h2(vec2(float(i),3.))*uD;vec4 q=vec4(h2(vec2(float(i),9.)),h2(vec2(float(i),17.)));
 float a=(i%4==0?(q.x-.5)*2.6:(q.x-.5)*.34),L=mix(8.,uD.x*.16,q.y*q.y);vec2 d=p-c;d-=uD*floor(d/uD+.5);vec2 u=vec2(cos(a),sin(a));float t=dot(d,u),v=dot(d,vec2(-u.y,u.x))+2.*sin(t*.02+q.z*6.);
 s+=smoothstep(L,L*.6,abs(t))*exp(-v*v/(.06+.22*q.w*q.w))*(.35+.65*q.z);}return s;}
float H(vec2 p,float rust){float h=0.;vec2 b=brush(p);float ce=ctr();vec2 q=rnd()?vec2(atan(p.y-ce,p.x-ce)/TAU*uD.x,length(p-ce)*2.):p;
 h+=.055*vn(q,vec2(uD.x/38.,uD.y*1.6))+.035*vn(q+13.,vec2(uD.x/13.,uD.y*2.2));
 h+=1.5*fb(p+31.,84.,2)+.42*fb(p+57.,22.,2);h-=.34*scr(p);
 float e=edge(p);if(e<90.){float r=uM==3?3.:2.6;float t=clamp(1.-e/r,0.,1.);h-=r*(1.-sqrt(max(0.,1.-t*t)))*1.05;
  h-=.5*fb(p+9.,5.,2)*exp(-max(e,0.)/2.)*2.;
  if(uM==0||uM==5){float g=e-8.;h-=1.0*exp(-g*g/.7);}if(uM==3){float r2=length(p-92.);float g=abs(r2-83.)-5.4;h-=.7*exp(-g*g/.35);}}
 if(uM==7)h+=wheelH(p-60.)*1.25;if(uM==8)h+=flyH(p-140.)*1.1;if(uM==9){float s=seam(p);h-=2.6*exp(-s*s/2.2);h+=.5*smoothstep(9.,3.,s);vec3 v=rivet(p);h+=2.9*sqrt(max(0.,1.-v.z*v.z/27.));}
 h+=rust*(1.3*fb(p+5.,3.2,3)+.6*fb(p+77.,9.,2))-rust*.3;
 for(int i=0;i<uN;i++){vec4 b4=uB[i];vec2 d=p-b4.xy;float R=b4.z,r=length(d);
  float W=R*1.42;float w=smoothstep(W+.35,W-1.1,r)*R*.2;
  float hx=hexd(d,b4.w),side=smoothstep(R*.95+.28,R*.95-.55,hx),top=R*.62-max(0.,r-R*.86)*.75;float hh=side*max(0.,top);
  bool nut=fract(b4.w*7.3)>.5;if(nut){float th=smoothstep(R*.52,R*.46,r);hh=mix(hh,R*.62*.45+smoothstep(R*.45,R*.36,r)*R*.62*(.95)+.12*sin(r*9.),th);}
  else{hh-=side*.22*smoothstep(.5,.2,abs(r-R*.6));}
  h+=w+hh;if(r<W)h+=-.10*vn(d*3.+40.,uD);}
 return h;}
vec3 env(vec3 d){if(uM==7||uM==8)return vec3(.045,.048,.055)+vec3(.30,.305,.31)*pow(max(d.z,0.),2.5)+vec3(2.3,2.25,2.15)*smoothstep(.70,.82,d.z)*smoothstep(.96,.86,d.z);float up=-d.y;vec3 c=mix(vec3(.10,.105,.115),vec3(.34,.36,.39),smoothstep(-.7,.8,up));
 c+=vec3(3.1,3.1,3.05)*smoothstep(.10,.34,up)*smoothstep(.86,.52,up)*smoothstep(1.,.6,abs(d.x+.12));
 c+=vec3(1.05,1.1,1.2)*smoothstep(.34,.6,-d.x)*smoothstep(.98,.75,-d.x)*smoothstep(.7,.1,abs(d.y));
 c+=vec3(1.0,.86,.68)*.75*smoothstep(.42,.7,d.x)*smoothstep(.6,.0,abs(d.y+.05));
 c+=vec3(.30,.27,.23)*smoothstep(.25,.9,-up);c+=vec3(.55)*smoothstep(.6,1.,d.z);return c;}
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
vec4 shade(vec2 p,vec2 fc){float rv=rustM(p),lo=uM==1?.655:.635;float rust=smoothstep(lo,lo+.05,rv),stain=smoothstep(lo-.13,lo+.02,rv);
 float a=1.;float E=edge(p);
 if(uM==0){float s=min(sA(p),sB(p));a=smoothstep(.5,-.5,s);}
 if(uM==3||uM==5||uM==6)a=smoothstep(-.5,.5,E);
 if(uM==7)a=smoothstep(.2,1.6,wheelH(p-60.));if(uM==8)a=smoothstep(.5,3.,flyH(p-140.));
 float sh=1.,W=0.;bool on=false;
 for(int i=0;i<uN;i++){vec4 b=uB[i];vec2 d=p-b.xy;float r=length(d),Rw=b.z*1.42;if(r<Rw)on=true;W=max(W,smoothstep(Rw+.5,Rw-.5,r));
  sh*=1.-.62*exp(-max(r-Rw,0.)/2.4)*step(Rw,r);vec2 o=d-vec2(1.6,3.2);sh*=1.-.5*smoothstep(Rw+3.,Rw-2.,length(o))*step(Rw,r);
  float hx=hexd(d,b.w);sh*=1.-.6*exp(-max(hx-b.z*.95,0.)/1.2)*step(b.z*.95,hx)*step(r,Rw);}
 if(uM==2)a=max(W,0.);
 if(uM==0&&sB(p)>0.){float s=sB(p);sh*=1.-.62*exp(-s/5.);}
 if(uM==0||uM==5){float g=E-8.;sh*=1.-.35*exp(-g*g/1.6);}
 float e=.22;float h=H(p,rust);vec2 g=vec2(H(p+vec2(e,0),rust)-h,H(p+vec2(0,e),rust)-h)/e;vec3 n=normalize(vec3(-g*(rust>.5?.8:on?1.0:.62),1.));
 vec2 cp=uM==0?vec2(520.,58.):uM==3?vec2(92.):uM==2?uRes*.5/uS:p;if(uM==5)cp=uD*.5-vec2(0.,20.);if(uM==6)cp=floor(p/96.)*96.+48.;vec2 q=(p-cp)*(uM==5?vec2(.0013,.0026):uM==6?vec2(.004,.0085):uM==0?vec2(.0016,.0105):uM==3?vec2(.0065):vec2(0.));
 vec3 V=normalize(vec3(-q+vec2(0.,uM==0?-.10:uM==7||uM==8?0.:uM==5?-.13:-.18),1.));
 vec2 b=brush(p);vec3 T=normalize(vec3(b,0.)-n*dot(n,vec3(b,0.))),B=cross(n,T);
 float ox=fb(p+200.,30.,4);float ro=mix(.13,.24,ox);vec2 al=on?vec2(.15):vec2(ro*.7,ro*1.9);al=mix(al,vec2(.62),max(rust,stain*.45));
 vec3 L=vec3(0.),Df=vec3(0.);const int K=40;float js=h1(fc+.5);
 for(int i=0;i<K;i++){float u=(float(i)+js)/float(K),v=fract(float(i)*.61803+h1(fc+9.1));float r=sqrt(u/(1.0001-u));float ph=TAU*v;vec3 m=normalize(T*al.x*r*cos(ph)+B*al.y*r*sin(ph)+n);
  vec3 l=reflect(-V,m);if(l.z<0.)l.z=-l.z*.3;L+=min(env(l),vec3(4.));
  float z=sqrt(1.-u);vec3 dd=normalize(T*sqrt(u)*cos(ph)+B*sqrt(u)*sin(ph)+n*z);Df+=env(dd);}
 L/=float(K);Df/=float(K);
 vec3 F=mix(vec3(.262,.270,.276),vec3(.178,.180,.180),smoothstep(.30,.74,ox));F*=mix(1.08,.80,fb(p+400.,7.,4));F*=1.-.22*smoothstep(.55,.78,fb(p+640.,17.,5));
 F=mix(F,F*vec3(.74,.52,.36),stain*.85);if(on)F=mix(F,vec3(.31,.31,.305),.75);
 F*=1.-.25*clamp(scr(p),0.,1.)*0.;F+=.075*clamp(scr(p),0.,1.);
 vec3 metal=L*F;
 float rc=fb(p+7.,7.,4),rd=fb(p+63.,2.4,2);vec3 rcol=mix(vec3(.040,.018,.011),vec3(.185,.066,.022),smoothstep(.3,.72,rc));rcol=mix(rcol,vec3(.34,.145,.05),smoothstep(.60,.80,rd)*.6);rcol*=.75+.5*fb(p+17.,1.6,2);
 if(uM==7||uM==8){float an=abs(atan(p.x-ctr(),-(p.y-ctr()))),rr0=length(p-ctr());float ch=smoothstep(.63,.67,fb(p+300.,9.,5)+.10*smoothstep(2.,8.,g.x*g.x+g.y*g.y));float mk=uM==7?1.:smoothstep(.066,.058,an)*step(100.,rr0)*step(rr0,120.);float am=uM==7?smoothstep(.30,.28,an)*step(33.,rr0):1.;
  vec3 pc=mix(vec3(.30,.026,.014),vec3(.80,.27,.012),am);pc*=.60+.7*fb(p+55.,5.,3);vec3 paint=pc*Df*mix(.25,1.55,n.z*n.z)+L*.028;metal=mix(metal,paint,mk*(1.-ch));rust*=mix(1.,.55,mk*(1.-ch));}
 vec3 c=mix(metal,rcol*Df*1.15+L*.012,rust);
 if(uM==7){float r0=length(p-60.);c*=1.-.55*smoothstep(38.,33.,r0)*smoothstep(26.,36.,r0)-.45*exp(-pow(r0-15.,2.)/6.);}
 if(uM==8){float r0=length(p-140.);c*=1.1-.25*smoothstep(97.,40.,r0);c*=1.-.45*exp(-pow(r0-97.,2.)/14.)-.5*exp(-pow(r0-45.,2.)/9.);}
 if(uM==9){float s=seam(p);c*=1.-.6*exp(-s*s/6.);vec3 v=rivet(p);c*=1.-.5*smoothstep(9.5,5.,length(v.xy-vec2(1.,2.4)))*step(5.2,v.z);}
 if(E<90.)c+=metal*.5*exp(-pow(E-1.6,2.)/.7)*(1.-rust);
 if(E<90.)c*=1.-.42*exp(-max(E-2.6,0.)/7.)*smoothstep(.3,.62,fb(p+820.,14.,4));c*=sh;c=aces(c*1.12);c=pow(c,vec3(1./2.2));
 // bayangan jatuh ke luar pelat
 if(uM==0&&a<1.){float s=min(sA(p-vec2(0,2)),sB(p-vec2(0,2)));float k=.62*exp(-max(s,0.)/4.6);float A=a+k*(1.-a);c=c*a/max(A,1e-4);a=A;}
 if(uM==3&&a<1.){float s=max(-E,0.);float r=length(p-92.);float k=r>83.?.7*exp(-s/1.2):.0;float A=a+k*(1.-a);c=c*a/max(A,1e-4);a=A;}
 if(uM==5&&a<1.){float s=max(sC(p-vec2(0.,4.)),0.);float k=.7*exp(-s/5.5);float A=a+k*(1.-a);c=c*a/max(A,1e-4);a=A;}
 if(uM==2){vec2 d=p-uB[0].xy;float r=length(d),Rw=uB[0].z*1.42;float k=max(.55*exp(-max(r-Rw,0.)/2.2),.5*smoothstep(Rw+3.,Rw-2.,length(d-vec2(1.4,3.))));
   float rs=smoothstep(.56,.68,rv)*smoothstep(Rw+18.,Rw+1.,r);vec3 rr=pow(aces(rcol*Df*1.3),vec3(1./2.2));float A2=max(k,rs*.85);vec3 cc=mix(vec3(.02),rr,rs*.85/max(A2,1e-3));c=mix(cc,c,a);a=max(a,A2*(1.-a)+a);}
 if(uM==4){float y=p.y/uD.y;float m=fb(p,34.,6)*.72+fb(p+91.,8.,4)*.28;float th=mix(.84,.50,pow(clamp(y,0.,1.),1.6));float r=smoothstep(th,th+.05,m),st=smoothstep(th-.13,th+.02,m)*smoothstep(0.,.35,y);
   float hh=1.3*fb(p+5.,3.2,3);vec3 nn=normalize(vec3(-(1.3*fb(p+vec2(e,0)+5.,3.2,3)-hh)/e*.8,-(1.3*fb(p+vec2(0,e)+5.,3.2,3)-hh)/e*.8,1.));float l=.55+.75*max(0.,dot(nn,normalize(vec3(-.35,-.6,.7))));
   vec3 rr=pow(aces(rcol*l*1.7),vec3(1./2.2));vec3 sc=vec3(.25,.13,.06);float A=max(r,st*.42);return vec4(mix(sc,rr,r),A);}
 return vec4(c,a);}
void main(){vec2 f=vec2(gl_FragCoord.x,uRes.y-gl_FragCoord.y);vec4 s=vec4(0.);for(int i=0;i<4;i++){vec2 o=vec2(i&1,i>>1)*.5+.25-.5;vec4 c=shade((f+o)/uS+uOrg,f*4.+vec2(i,i*7));s+=vec4(c.rgb*c.a,c.a);}
 s/=4.;O=vec4(s.rgb/max(s.a,1e-4),s.a);}`;
const cv=document.createElement('canvas');cv.width=o.w*o.s;cv.height=o.h*o.s;const g=cv.getContext('webgl2',{alpha:true,premultipliedAlpha:false,preserveDrawingBuffer:true});
const mk=(t,s)=>{const x=g.createShader(t);g.shaderSource(x,s);g.compileShader(x);if(!g.getShaderParameter(x,g.COMPILE_STATUS))throw new Error(g.getShaderInfoLog(x));return x};
const p=g.createProgram();g.attachShader(p,mk(g.VERTEX_SHADER,'#version 300 es\nvoid main(){gl_Position=vec4(vec2(gl_VertexID==1?3:-1,gl_VertexID==2?3:-1),0,1);}'));g.attachShader(p,mk(g.FRAGMENT_SHADER,FS));g.linkProgram(p);if(!g.getProgramParameter(p,g.LINK_STATUS))throw new Error(g.getProgramInfoLog(p));g.useProgram(p);
const U=n=>g.getUniformLocation(p,n);g.uniform2f(U('uOrg'),o.x||0,o.y||0);g.uniform2f(U('uRes'),cv.width,cv.height);g.uniform2f(U('uD'),...(o.D||[1400,260]));g.uniform1f(U('uS'),o.s);g.uniform1i(U('uM'),o.m);g.uniform1f(U('uSeed'),o.seed||0);g.uniform1f(U('uAmt'),o.amt??1);
const B=new Float32Array(64);(o.b||[]).forEach((b,i)=>B.set(b,i*4));g.uniform4fv(U('uB'),B);g.uniform1i(U('uN'),(o.b||[]).length);
g.viewport(0,0,cv.width,cv.height);g.enable(g.SCISSOR_TEST);const st=96;for(let y=0;y<cv.height;y+=st)for(let x=0;x<cv.width;x+=st){g.scissor(x,y,st,st);g.drawArrays(g.TRIANGLES,0,3);g.finish()}
const c2=document.createElement('canvas');c2.width=cv.width;c2.height=cv.height;c2.getContext('2d').drawImage(cv,0,0);
const bl=await new Promise(r=>c2.toBlob(r,'image/webp',o.q||.86));const l=document.createElement('a');l.href=URL.createObjectURL(bl);l.download=o.f;l.click();return o.f};
HUD.all=async()=>{const r=[];
r.push(await HUD.plate({f:'deck.webp',m:0,x:-60,y:-20,w:1160,h:128,s:2,seed:3,b:[[15,55,7.6,.3],[1,91,7.6,1.02],[1025,55,7.6,.71],[1039,91,7.6,.12],[361,40,4.7,.4],[361,90,4.7,1.1],[679,40,4.7,.86],[679,90,4.7,.2]]}));
r.push(await HUD.plate({f:'plate.webp',m:1,w:512,h:256,s:2,D:[512,256],seed:5,q:.8}));
r.push(await HUD.plate({f:'rust.webp',m:4,w:512,h:30,s:2,D:[512,30],seed:8,q:.8}));
r.push(await HUD.plate({f:'bolt-a.webp',m:2,w:48,h:48,s:2,D:[600,240],seed:4,b:[[24,21,9.6,.33]]}));
r.push(await HUD.plate({f:'bolt-b.webp',m:2,w:48,h:48,s:2,D:[600,240],seed:9,b:[[24,21,9.6,.9]]}));
r.push(await HUD.plate({f:'ring.webp',m:3,w:184,h:184,s:2,D:[720,240],seed:6,b:[0,1,2,3,4,5,6,7].map(i=>{const a=(i+.5)*Math.PI/4;return[92+83*Math.cos(a),92+83*Math.sin(a),4.5,a*1.7+i*.37]})}));
return r.join(' | ')};
HUD.mini=async(k)=>{const r=[],A={
panel:()=>({f:'panel.webp',m:5,w:1000,h:700,s:1.5,D:[1000,700],seed:12,q:.8,b:[[58,58,10,.3],[942,58,10,1.02],[58,642,10,.71],[942,642,10,.12]]}),
tile:()=>({f:'tile.webp',m:6,w:384,h:96,s:2,D:[384,96],seed:15,q:.82,b:[0,1,2,3].flatMap(i=>[[12,12],[84,12],[12,84],[84,84]].map(([x,y],j)=>[x+i*96,y,3.1,i*.7+j*.9]))}),
wheel:()=>({f:'wheel.webp',m:7,w:120,h:120,s:2.5,D:[300,240],seed:21,q:.86,b:[]}),
fly:()=>({f:'flywheel.webp',m:8,w:280,h:280,s:2,D:[880,280],seed:23,q:.82,b:[0,1,2,3,4,5].map(i=>{const a=(i+.5)*Math.PI/3;return[140+29*Math.cos(a),140+29*Math.sin(a),4.2,a]})}),
sign:()=>({f:'sign.webp',m:5,w:880,h:220,s:1.5,D:[880,220],seed:33,q:.82,b:[[52,52,10,.3],[828,52,10,1.02],[52,168,10,.71],[828,168,10,.12]]}),
desk:()=>({f:'desk.webp',m:5,w:1240,h:220,s:1.5,D:[1240,220],seed:38,q:.8,b:[[52,52,10,.9],[1188,52,10,.2],[52,168,10,.41],[1188,168,10,.62]]}),
wall:()=>({f:'wall.webp',m:9,w:640,h:480,s:1,D:[640,480],seed:27,q:.72,b:[]})};
for(const n of (k?k.split(','):Object.keys(A)))r.push(await HUD.plate(A[n]()));return r.join(' | ')};
HUD.all().then(() => HUD.mini());
