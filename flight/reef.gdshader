shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, cull_disabled;
// The camera is expressed in units of the currently visible fractal cell.
// Carve connected voids at successive triadic scales. Positive = flyable.
uniform vec3 eye;
uniform mat3 frame;
uniform float aspect;
uniform float aperture;
uniform int family;
uniform float phase;
uniform float width;
uniform vec3 outer;
uniform vec3 grand;
uniform int depth;
uniform vec4 plane;
uniform vec3 shift;
uniform float clearance;
uniform float drift;
uniform vec3 sky;
uniform vec3 body;
uniform vec3 lit;
uniform vec3 ember;
void vertex(){POSITION=vec4(VERTEX.xy,-.99999,1.);}
float cut(vec3 p){
 vec3 q=abs(fract(p*.5+.5)*2.-1.);
 float lo=min(q.x,min(q.y,q.z));
 float hi=max(q.x,max(q.y,q.z));
 float mid=max(min(q.x,q.y),min(max(q.x,q.y),q.z));
 if(family==1) return max(.958-length(q),width-length(vec2(mid,lo)));
 if(family==0) return max(width-max(mid,.72*(mid+lo)),(.83-hi-.31*mid)*.95);
 return width-mid;
}
float map(vec3 delta) {
 float d=plane.w+dot(delta,plane.xyz);
 if(depth>=2) d=max(d,cut(grand+delta*(1./9.))*9.);
 if(depth>=1) d=max(d,cut(outer+delta*(1./3.))*3.);
 vec3 p=eye+delta;
 float amp=1.;
 for(int i=0;i<6;i++){
  d=max(d,amp*cut(p));
  amp*=.33333333;
  if(d>=amp)break;
  p=p*3.+shift;
 }
 return d;
}
vec3 pattern_at(vec3 p){
 return sin(p*6.2831853+cos(p.yzx*3.14159265+phase));
}
void fragment(){
 vec2 xy=vec2((SCREEN_UV.x-.5)*aspect,.5-SCREEN_UV.y)*2.;
 vec3 rd=normalize(frame*vec3(xy*aperture,-1.));
 float t=.0;
 float it=.0;
 float far_d=clearance*32.;
 float margin=.001;
 bool hit=false;
 for(int j=0;j<54;j++){
  float d=map(rd*t);
  margin=max(.00004,t*.0016);
  if(d<margin){hit=true;break;}
  t+=d;
  it+=1.;
  if(t>far_d)break;
 }
 vec3 p=rd*t;
 float sun=dot(rd,normalize(vec3(-.65,.6,-.55)));
 vec3 bg=sky*(.48+max(sun,0.)*.54)+lit*pow(max(0.,sun),8.)*.41;
 vec3 col=bg;
 if(hit){
  float e=margin*.92;
  vec2 s=vec2(1.,-1.);
  vec3 n=normalize(s.xyy*map(p+s.xyy*e)+s.yyx*map(p+s.yyx*e)+s.yxy*map(p+s.yxy*e)+s.xxx*map(p+s.xxx*e)+vec3(1.e-7));
  vec3 key=normalize(vec3(.55,.76,-.37));
  float light=.51+.48*dot(n,key);
  float rim=1.-max(0.,dot(n,-rd));
  float ao=clamp(1.16-it*.021,.14,1.);
  float reach=max(.1*clearance,min(clearance,t*.12));
  float occ=clamp(map(p+n*reach)/reach,.0,1.);
  ao*=.32+.68*occ;
  float blend=smoothstep(.061,.183,clearance);
  vec3 tile=eye+p;
  vec3 grain=mix(pattern_at(tile*3.+shift),pattern_at(tile),blend);
  float tide=dot(grain,vec3(.16,.15,.12))+.51+.13*sin(drift*.18+phase);
  vec3 detailq=abs(fract(tile*40.5+.5)-.5);
  float fine=dot(detailq,vec3(.3,.4,.3));
  float pattern=clamp(tide+.07*float(family)-.11*rim,0.,1.);
  vec3 stone=mix(body,lit,smoothstep(.05,.95,pattern));
  stone=mix(stone,ember,smoothstep(.73,1.08,tide)*.97);
  vec3 luminance=stone*(.21+1.25*light+.25*rim+fine*.4);
  vec3 glow=ember*pow(max(0.,tide),4.)*.34;
  col=(luminance+glow)*ao+stone*ao*.22;
  col+=lit*(.026+.09*rim*rim);
  float fog=1.-exp(-1.42*t/far_d);
  col=mix(col,bg,fog);
 }else if(t<far_d){
  col=bg*.68;
 }
 col+=lit*pow(max(0.,sun),16.)*.17;
 float vignette=clamp(1.-.25*dot(xy,xy),.41,1.);
 ALBEDO=col*vignette*1.17;
}
