// Tad as a clay figure in a shader: the same body from any side, to give Meshy as its reference picture.
// node clay.js <out folder> [yaw ...]
const {chromium}=require('playwright');const fs=require('fs');
const FS=`#version 300 es
precision highp float; out vec4 o; uniform vec2 R; uniform float yaw; uniform vec2 off;
float sm(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float el(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/k1;}
float rc(vec3 p,vec3 a,vec3 b,float r1,float r2){vec3 ba=b-a;float l2=dot(ba,ba),rr=r1-r2,a2=l2-rr*rr,il=1./l2;vec3 pa=p-a;float y=dot(pa,ba),z=y-l2;vec3 q=pa*l2-ba*y;float x2=dot(q,q),y2=y*y*l2,z2=z*z*l2,k=sign(rr)*rr*rr*x2;if(sign(z)*a2*z2>k)return sqrt(x2+z2)*il-r2;if(sign(y)*a2*y2<k)return sqrt(x2+y2)*il-r1;return(sqrt(x2*a2*il)+y*rr)*il-r1;}
float tor(vec3 p,float R,float r){return length(vec2(length(p.xz)-R,p.y))-r;}
float cyl(vec3 p,float r,float h,float e){vec2 d=abs(vec2(length(p.xz),p.y))-vec2(r,h)+e;return min(max(d.x,d.y),0.)+length(max(d,0.))-e;}
vec2 mn(vec2 a,float d,float m){return d<a.x?vec2(d,m):a;}
// 1 leather 2 dark leather 3 cream 4 yellow 5 red 6 feather 7 face 8 green 9 trousers 10 cuff 11 white 12 moustache 13 brass 14 glass 15 fleece 16 lid 17 dark green 18 brow
vec2 map(vec3 p){
 vec3 q=vec3(abs(p.x),p.yz); vec2 r=vec2(1e3,0.);
 float d=rc(q,vec3(.17,.08,0),vec3(.17,.46,0),.042,.042);
 for(int i=-1;i<2;i++){float a=float(i)*.55+.12;d=sm(d,rc(q,vec3(.17,.05,0),vec3(.17+sin(a)*.23,.035,cos(a)*.23),.048,.036),.05);}
 d=sm(d,rc(q,vec3(.17,.05,0),vec3(.17,.035,-.15),.042,.03),.04); r=mn(r,d,4.);
 d=sm(el(p-vec3(0,.72,0),vec3(.35,.17,.3)),rc(q,vec3(.18,.68,0),vec3(.17,.51,0),.17,.13),.08); r=mn(r,d,9.);
 r=mn(r,cyl(q-vec3(.17,.45,0),.158,.045,.025),10.);
 d=sm(el(p-vec3(0,.96,.02),vec3(.41,.31,.36)),el(p-vec3(0,1.14,0),vec3(.31,.2,.26)),.12); d=max(d,.76-p.y);
 float arm=sm(rc(q,vec3(.29,1.13,0),vec3(.56,.98,0),.115,.115),rc(q,vec3(.56,.98,0),vec3(.77,.86,.02),.115,.1),.05);
 r=mn(r,sm(d,arm,.05),1.);
 r=mn(r,cyl((p-vec3(0,.765,.01))/vec3(1.08,1.,.96),.36,.055,.03),2.);
 vec3 ad=normalize(vec3(.21,-.12,.02)); vec3 c=q-vec3(.79,.848,.02); float h=dot(c,ad); r=mn(r,max(length(c-ad*h)-.118,abs(h)-.035),3.);
 d=rc(q,vec3(.8,.84,.02),vec3(.89,.79,.03),.085,.08); for(int i=0;i<3;i++){float z=(float(i)-1.)*.075;d=sm(d,rc(q,vec3(.88,.795,.03+z*.6),vec3(1.02-abs(z)*.4,.71,.03+z),.05,.034),.03);}
 d=sm(d,rc(q,vec3(.86,.81,.07),vec3(.88,.79,.18),.04,.028),.03); r=mn(r,d,6.);
 r=mn(r,tor((p-vec3(0,1.2,.03))/vec3(1.1,1,1),.235,.075),15.);
 vec3 s=p-vec3(0,1.29,.02); s.y+=.03*sin(atan(s.x,s.z)*2.+.6); r=mn(r,sm(tor(s,.19,.078),tor(s-vec3(0,-.07,0),.2,.07),.02),3.);
 vec3 H=vec3(0,1.56,0); d=el(p-H,vec3(.325,.32,.31)); r=mn(r,d,7.);
 float op=el(p-vec3(0,1.51,.36),vec3(.265,.255,.36)); d=max(el(p-H,vec3(.36,.355,.35)),-op); d=max(d,-(p.y-1.30)); d=sm(d,el(q-vec3(.325,1.42,.03),vec3(.05,.15,.12)),.04); r=mn(r,d,1.);
 r=mn(r,max(abs(op)-.018,abs(el(p-H,vec3(.365,.36,.355)))-.016),2.);
 vec3 t=p-vec3(0,1.735,-.005); float ca=cos(-.16),sa=sin(-.16); t.yz=mat2(ca,-sa,sa,ca)*t.yz; r=mn(r,max(max(abs(length(t.xz)-.312)-.022,abs(t.y)-.032),p.z-.19),2.);
 vec3 g=q-vec3(.115,1.80,.262); vec3 gd=normalize(vec3(.22,.42,1.)); float gh=dot(g,gd); float gr=length(g-gd*gh); r=mn(r,length(vec2(gr-.082,gh))-.026,13.); r=mn(r,max(gr-.08,abs(gh)-.014)-.006,14.);
 r=mn(r,rc(p,vec3(-.03,1.80,.29),vec3(.03,1.80,.29),.018,.018),13.);
 vec3 k=p; k.x*=1.8; d=length(k-vec3(0,1.92,.17))-.115; d=sm(d,length(k-vec3(0,2.02,.04))-.14,.03); d=sm(d,length(k-vec3(0,1.985,-.12))-.125,.03); d=sm(d,length(k-vec3(0,1.86,-.24))-.09,.03);
 d=max(d,-(length(k.yz-vec2(2.165,.085))-.045)); r=mn(r,d*.5,5.);
 vec3 E=vec3(.125,1.575,.245); d=length(q-E)-.112; r=mn(r,d,11.);
 r=mn(r,max(length(q-E)-.121,-(dot(q-E,normalize(vec3(.17,1.,-.36)))-.030)),16.);
 r=mn(r,rc(q,vec3(.05,1.692,.322),vec3(.22,1.682,.262),.022,.014),18.);
 d=rc(p,vec3(0,1.49,.29),vec3(0,1.455,.47),.088,.055); d=sm(d,rc(p,vec3(0,1.455,.47),vec3(0,1.385,.565),.05,.014),.04); r=mn(r,d,4.);
 d=rc(q,vec3(.03,1.385,.40),vec3(.17,1.35,.385),.055,.07); d=sm(d,rc(q,vec3(.17,1.35,.385),vec3(.30,1.235,.33),.064,.02),.04); d=sm(d,rc(q,vec3(.12,1.34,.39),vec3(.2,1.225,.37),.05,.02),.03); d+=.005*sin(q.x*75.+q.y*42.); r=mn(r,d*.8,12.);
 r=mn(r,sm(el(q-vec3(.05,1.24,.36),vec3(.045,.10,.035)),1.,.01),5.);
 for(int i=0;i<3;i++){float f=float(i);vec3 b=vec3(.0+f*.03,.88,-.28);float an=f*.5;vec3 u=vec3(sin(an),cos(an),0.);vec3 m=b+u*(.52-.05*f)+vec3(0,0,-.32);vec3 e=b+u*(.62-.04*f)+vec3(sin(an)*.12,-.16,-.60);
  d=sm(rc(q,b,m,.06,.105),rc(q,m,e,.105,.035),.1); r=mn(r,d,f==1.?17.:8.);}
 for(int i=0;i<3;i++) r=mn(r,length(p-vec3(.075,1.10-.12*float(i),.325+.03*float(i)))-.022,13.);
 return r;}
vec3 col(float m,vec3 p){int i=int(m+.5);vec3 c=vec3(1);
 if(i==1){c=vec3(.50,.29,.17); if(p.y<1.12&&p.y>.8){ if(abs(p.x-.02)<.007&&p.z>0.)c*=.55; vec2 a=abs(vec2(p.x+.17,p.y-.99)); if(p.z>0.&&max(a.x,a.y)<.085){c=vec3(.66,.42,.25);if(max(a.x,a.y)>.068&&mod(floor((p.x+p.y)*48.),2.)>0.5)c=vec3(.3,.17,.1);} }}
 if(i==2)c=vec3(.36,.2,.115); if(i==3)c=vec3(.95,.89,.75); if(i==4)c=vec3(.92,.64,.2); if(i==5)c=vec3(.78,.22,.15); if(i==6)c=vec3(.66,.33,.16);
 if(i==7){c=mix(vec3(.88,.62,.34),vec3(.66,.33,.16),smoothstep(.14,.25,length(vec2(abs(p.x)-.1,(p.y-1.52)*.9))));}
 if(i==8)c=vec3(.2,.42,.33); if(i==17)c=vec3(.14,.3,.25); if(i==9)c=vec3(.72,.55,.35); if(i==10)c=vec3(.83,.67,.46);
 if(i==11){vec3 e=normalize(vec3(abs(p.x),p.yz)-vec3(.125,1.575,.245));float a=dot(e,normalize(vec3(-.02,-.06,1.)));c=a>.80?vec3(.13,.1,.13):vec3(.99,.97,.93); if(dot(normalize(p-vec3(sign(p.x)*.125,1.575,.245)),normalize(vec3(.26,.2,1.)))>.972)c=vec3(1.);}
 if(i==12)c=vec3(.52,.27,.145)*(1.+.18*sin(abs(p.x)*75.+p.y*42.)); if(i==13)c=vec3(.83,.62,.24); if(i==14)c=vec3(.72,.87,.87); if(i==15)c=vec3(.90,.80,.61); if(i==16)c=vec3(.58,.28,.13); if(i==18)c=vec3(.34,.17,.09);
 return c;}
void main(){vec3 tot=vec3(0);
 for(int s=0;s<4;s++){vec2 u=(gl_FragCoord.xy+off+vec2(float(s&1)*.5+.25,float(s>>1)*.5+.25)-.5-R*.5)/R.y; 
 float cy=cos(yaw),sy=sin(yaw); mat3 M=mat3(cy,0,-sy,0,1,0,sy,0,cy);
 vec3 ro=M*vec3(u.x*2.4,u.y*2.4+1.08,3.),rd=M*vec3(0,0,-1);
 float t=1.;vec2 h=vec2(0);bool hit=false;for(int i=0;i<140;i++){h=map(ro+rd*t);if(h.x<.0012){hit=true;break;}t+=h.x*.75;if(t>5.)break;}
 vec3 c=vec3(1);
 if(hit){vec3 p=ro+rd*t;vec2 e=vec2(.002,0);vec3 n=normalize(vec3(map(p+e.xyy).x-map(p-e.xyy).x,map(p+e.yxy).x-map(p-e.yxy).x,map(p+e.yyx).x-map(p-e.yyx).x));
  float l=dot(n,M*normalize(vec3(-.4,.7,.75)))*.5+.5; float ao=clamp(map(p+n*.07).x/.07,0.,1.); c=col(h.y,p)*(.62+.45*l)*(.78+.22*ao);}
 tot+=c;} o=vec4(tot/4.,1);}`;
(async()=>{const [out,...ys]=process.argv.slice(2);const yaws=ys.length?ys.map(Number):[25];const N=+(process.env.SIZE||1024);
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage();
for(const y of yaws){const r=await p.evaluate(async([FS,N,yaw])=>{const T=128,c=document.createElement('canvas');c.width=c.height=T;const g=c.getContext('webgl2',{preserveDrawingBuffer:true});if(!g)return 'no gl';
const sh=(t,s)=>{const x=g.createShader(t);g.shaderSource(x,s);g.compileShader(x);const l=g.getShaderInfoLog(x);if(l)throw Error(l);return x};const P=g.createProgram();g.attachShader(P,sh(g.VERTEX_SHADER,'#version 300 es\nvoid main(){gl_Position=vec4(vec2((gl_VertexID<<1)&2,gl_VertexID&2)*2.-1.,0,1);}'));g.attachShader(P,sh(g.FRAGMENT_SHADER,FS));g.linkProgram(P);g.useProgram(P);
g.uniform2f(g.getUniformLocation(P,'R'),N,N);g.uniform1f(g.getUniformLocation(P,'yaw'),yaw*Math.PI/180);const O=document.createElement('canvas');O.width=O.height=N;const x=O.getContext('2d');
for(let j=0;j<N;j+=T)for(let i=0;i<N;i+=T){g.uniform2f(g.getUniformLocation(P,'off'),i,j);g.drawArrays(g.TRIANGLES,0,3);g.finish();x.drawImage(c,i,N-j-T);}
return O.toDataURL('image/png')},[FS,N,y]);fs.writeFileSync(`${out}/clay_${y}.png`,Buffer.from(r.split(',')[1],'base64'));}
await b.close()})()
