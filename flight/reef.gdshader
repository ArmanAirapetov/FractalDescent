shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, cull_disabled;

// Rays, their footprints and the atmosphere use units of camera clearance.
// Only the periodic carving function uses the underlying fractal cell units.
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
uniform vec4 support;
uniform float coarse;
uniform vec3 shift;
uniform float clearance;
uniform float drift;
uniform float pixel;
uniform vec3 sky;
uniform vec3 body;
uniform vec3 lit;
uniform vec3 ember;

void vertex() {
 POSITION=vec4(VERTEX.xy,-.99999,1.);
}

float cut(vec3 p){
 vec3 q=abs(fract(p*.5+.5)*2.-1.);
 float lo=min(q.x,min(q.y,q.z));
 float hi=max(q.x,max(q.y,q.z));
 float mid=max(min(q.x,q.y),min(max(q.x,q.y),q.z));
 if(family==1) return max(.958-length(q),width-length(vec2(mid,lo)));
 if(family==0) return max(width-max(mid,.72*(mid+lo)),(.83-hi-.31*mid)*.95);
 return width-mid;
}

float field(vec3 ray, float footprint) {
 vec3 delta=ray*clearance;
 float d=plane.w+dot(delta,plane.xyz);
 if(depth>=2) {
  d=max(d,cut(grand+delta/9.)*9.);
  d=mix(support.w+dot(delta,support.xyz),d,coarse);
 }
 if(depth>=1) d=max(d,cut(outer+delta/3.)*3.);
 vec3 p=eye+delta;
 float amp=1.;
 float limit=clearance*max(.006,footprint*1.45);
 // A newly visible octave starts below the pixel footprint. Blend its
 // distance contribution, never two independently moving screen images.
 for(int i=0;i<7;i++){
  float fade=1.-smoothstep(limit,limit*2.6,amp);
  d=max(d,amp*(cut(p)-fade));
  amp*=.33333333;
  if(d>=amp || amp<=limit)break;
  p=p*3.+shift;
 }
 return d/clearance;
}

vec3 veins(vec3 p) {
 return sin(p*6.2831853+cos(p.yzx*3.14159265+phase));
}
vec3 rock_grain(vec3 p) {
 return veins(p)*.67+veins(p*3.+shift)*.23+veins((p*3.+shift)*3.+shift)*.10;
}

void fragment(){
 vec2 xy=vec2((SCREEN_UV.x-.5)*aspect,.5-SCREEN_UV.y)*2.;
 vec3 rd=normalize(frame*vec3(xy*aperture,-1.));
 float t=.97;
 float trace=0.;
 float eps=.001;
 bool hit=false;
 for(int j=0;j<52;j++){
  eps=max(.001,t*pixel);
  float d=field(rd*t,eps);
  if(d<eps){hit=true;break;}
  t+=d*.977;
  trace+=1.;
  if(t>29.)break;
 }
 vec3 key=normalize(vec3(.49,.79,-.38));
 float sun=max(0.,dot(rd,key));
 float back=max(0.,dot(rd,normalize(vec3(-.62,.36,.64))));
 vec3 haze=sky*(.64+.43*rd.y)+lit*(.04+.32*pow(sun,6.))+ember*pow(sun,28.)*.67;
 haze+=mix(lit,ember,.38)*.23*pow(back,5.);
 vec3 col=haze;
 if(hit){
  vec3 p=rd*t;
  float e=eps*1.24;
  vec2 s=vec2(1.,-1.);
  vec3 n=normalize(s.xyy*field(p+s.xyy*e,eps)+s.yyx*field(p+s.yyx*e,eps)
        +s.yxy*field(p+s.yxy*e,eps)+s.xxx*field(p+s.xxx*e,eps)+vec3(1.e-7));
  float ndl=dot(n,key);
  float rim=1.-clamp(dot(n,-rd),0.,1.);
  float occRadius=clamp(t*.12,.11,1.35);
  float occ=clamp(field(p+n*occRadius,eps)/occRadius,0.,1.);
  float sunReach=clamp(field(p+key*occRadius+n*(eps*3.),eps)/occRadius,0.,1.);
  float ao=mix(.24,1.,occ)*mix(1.,.38,smoothstep(7.,52.,trace));
  // Material lobes use exactly the same recurrence as the surface. When
  // p becomes 3p+shift its colour, highlight and emission agree.
  vec3 tile=eye+p*clearance;
  vec3 grain=mix(rock_grain(tile*3.+shift),rock_grain(tile),coarse);
  float ore=dot(grain,vec3(.28,.225,-.18))+.52+.117*sin(drift*.19+phase);
  float filament=smoothstep(.64,.88,ore)*(.38+.62*smoothstep(-.28,.44,grain.y));
  vec3 mineral=mix(body*.69,lit,smoothstep(.1,.88,ore));
  mineral=mix(mineral,ember,smoothstep(.63,.96,ore)*.9);
  float diffuse=.23+.6*max(0.,ndl)+.84*sunReach;
  vec3 shade=sky*.5+lit*.095;
  float glint=pow(max(0.,dot(reflect(rd,n),key)),13.)*sunReach;
  col=mineral*diffuse*ao+shade*(.21+.35*occ+.42*rim);
  col+=ember*(.46*filament+.36*glint)*(.4+.6*occ);
  col+=lit*rim*rim*(.035+.155*sunReach);
  float fog=1.-exp(-.044*t);
  fog=mix(fog,1.,smoothstep(15.,29.,t));
  col=mix(col,haze,fog);
  col=mix(col,haze*.72,smoothstep(33.,52.,trace));
 }else if(t<29.){col=haze*.72;}
 col+=mix(lit,ember,.41)*pow(sun,10.)*.12;
 float vignette=clamp(1.-.21*dot(xy,xy),.52,1.);
 ALBEDO=(col*1.28/(vec3(.89)+.39*col))*vignette;
}
