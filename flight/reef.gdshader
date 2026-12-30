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
uniform int visual_style;
uniform vec3 key;
uniform float exposure;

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

// Period two on each axis, including the warp. A cell wrap is invisible.
// Sample four octaves once, then shift their weights by one at the handoff.
vec3 strata(vec3 p) {
 return sin(TAU*p+1.35*cos(PI*p.yzx+phase));
}

struct Surface {
 vec3 grain;
 vec3 fleck;
 vec3 normal;
 vec3 view;
 float rim;
 float occlusion;
 float reach;
 float detail;
};

void mineral_layers(vec3 tile, float footprint, inout Surface rock) {
 vec3 a=strata(tile);
 tile=tile*3.+shift;
 vec3 b=strata(tile);
 tile=tile*3.+shift;
 vec3 c=strata(tile);
 tile=tile*3.+shift;
 vec3 d=strata(tile);
 rock.grain=mix(.66*b+.24*c+.10*d,.66*a+.24*b+.10*c,coarse);
 // The shortest wavelengths disappear first, including at reduced resolution.
 float filter_width=footprint*mix(3.,1.,coarse);
 rock.detail=(1.-smoothstep(.016,.073,filter_width));
 rock.fleck=mix(d,c,coarse)*(1.-smoothstep(.004,.028,filter_width));
}

vec3 lumina(Surface rock) {
 vec3 g=rock.grain;
 float gleam=max(dot(reflect(rock.view,rock.normal),key),0.);
 float wash=.5+.5*sin(4.*g.z+2.6*g.x+phase-drift*.54);
 float tide=.5+.5*sin(2.7*g.y+1.5*g.x+phase-drift*.32);
 float ridge=abs(g.x+.34*g.y+.115*rock.fleck.z+.09);
 float branch=abs(g.z-.36*g.y+.10*rock.fleck.x);
 float vein=min(ridge,branch+.21*abs(g.x));
 float core=1.-smoothstep(.008,.055,vein);
 float halo=1./(1.+75.*vein*vein);
 float pulse=(.15+.85*wash*wash)*(.28+.72*tide);
 float diffuse=max(dot(rock.normal,key),0.);
 vec3 deep=mix(sky,vec3(.096,.062,.24),.31);
 vec3 skin=mix(body*.56,lit*.77,smoothstep(-.82,.98,g.y+g.z*.48));
 vec3 col=deep*(.24+.5*rock.rim)+skin*rock.occlusion*(.31+.38*diffuse+.78*rock.reach);
 // Broad cavity scatter and a much narrower, independently pulsing core.
 float hollow=(1.-rock.occlusion)*(.32+.68*tide);
 col+=lit*(hollow*(.084+.29*halo)+.13*rock.rim*rock.rim);
 col+=mix(lit,vec3(1.),.26)*pulse*(.63*halo+1.15*core)*rock.detail;
 float gilded=abs(g.x-.33*g.z+.08*rock.fleck.y-.85);
 float gold=.44/(1.+180.*gilded*gilded)+.65*(1.-smoothstep(.012,.063,gilded));
 col+=ember*gold*(.28+1.1*tide)*rock.detail;
 return col+mix(ember,lit,.6)*pow(gleam,23.)*rock.reach*.7;
}

vec3 iridescence(Surface rock) {
 vec3 g=rock.grain;
 vec3 r=reflect(rock.view,rock.normal);
 // Keep reflections broad on distant or tightly occluded facets.
 float visible=smoothstep(.20,.95,rock.occlusion)*rock.detail;
 float fresnel=rock.rim*rock.rim;
 float flow=sin(3.4*g.z+phase+drift*.28);
 float film=4.7*g.y+2.*flow+1.1*rock.view.x+.2*rock.fleck.x;
 film+=(2.6*rock.rim+.62*r.x)*(.26+.74*visible);
 vec3 spectral=.60+.40*cos(film+vec3(0.,2.094,4.189));
 // An offset second lobe simulates light emerging from below the facets.
 vec3 inside=refract(rock.view,rock.normal,.67);
 float inner=.5+.5*sin(5.*dot(g,inside)+flow+drift*.19);
 float caustic=pow(inner,4.)*rock.detail;
 vec3 jewel=mix(body,lit,.26+.26*inner);
 vec3 pearl=mix(lit,vec3(1.,.96,1.),.74);
 float fill=.15+.50*rock.occlusion+.45*rock.reach;
 vec3 col=(jewel*(.47+.39*spectral)+spectral*.19+pearl*.055)*fill;
 col+=mix(spectral*lit,ember,.25)*(.07+.37*caustic)*(.23+.77*rock.occlusion);
 // Broad spectral reflections and a narrow ribbon of white along their edges.
 float arc=abs(dot(r,vec3(.46,.81,-.36))+.13*g.z);
 float band=1.-smoothstep(.01,.32,arc);
 float spec=pow(max(dot(r,key),0.),14.);
 col+=(spectral*.37+pearl*.23)*(fresnel+.54*band)*(.12+.88*visible);
 col+=pearl*(spec*.84+pow(band,5.)*.29)*visible;
 return col;
}

vec3 monolith(Surface rock) {
 vec3 g=rock.grain;
 float seam=abs(g.x+.44*g.y+.14*rock.fleck.x);
 float gold=(1.-smoothstep(.01,.068,seam))*smoothstep(-.15,.58,g.z)*rock.detail;
 float glass=smoothstep(.22,.64,g.y-.27*g.z);
 vec3 stone=mix(body*.94,lit,.31+.22*g.x);
 float value=dot(stone,vec3(.29,.57,.14));
 stone=mix(stone,vec3(value),.42);
 vec3 mineral=mix(stone,mix(sky,body,.19),glass);
 mineral=mix(mineral,ember,gold*.87);
 // Perturb only the normal used for lighting, never the distance field.
 vec3 n=normalize(rock.normal+.091*rock.fleck*(1.-.83*glass));
 float sun=max(dot(n,key),0.);
 float glint=max(dot(reflect(rock.view,n),key),0.);
 float shine=mix(pow(glint,11.)*.24,pow(glint,47.)*1.8,max(glass,gold));
 float contact=rock.occlusion*rock.occlusion;
 vec3 warm=mix(vec3(1.,.94,.82),ember,.29);
 vec3 col=sky*.24+mineral*(.085+.38*contact);
 col+=warm*(mineral*(.68*sun+1.44*rock.reach)+shine)*contact;
 col+=warm*(1.18*gold+.35*glass*rock.rim*rock.rim)*(.11+.89*rock.reach);
 col+=lit*.085*rock.rim*contact;
 return col;
}

// Two periodic masks normal to the sun (-2,3,1). Integrate their waves
// over the visible segment of the ray. This keeps shafts fixed in the rock.
float shafts(vec3 start, vec3 delta) {
 vec2 slope=PI*vec2(delta.x+2.*delta.z,delta.x+delta.y-delta.z);
 vec2 origin=PI*vec2(start.x+2.*start.z,start.x+start.y-start.z);
 vec2 middle=origin+.5*slope+phase;
 vec2 waves=cos(middle)/(1.+.06*slope*slope);
 return pow(.5+dot(waves,vec2(.31,.19)),4.);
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
 float sun=max(0.,dot(rd,key));
 float back=max(0.,dot(rd,normalize(vec3(.62,-.36,-.64))));
 vec3 haze=sky*(.72+.36*rd.y)+lit*(.039+.37*pow(sun,6.))+ember*pow(sun,28.)*.71;
 haze+=mix(lit,ember,.27)*.19*pow(back,5.);
 if(visual_style==1) haze+=mix(lit,ember,.38)*(.10+.08*rd.y);
 if(visual_style==2) haze=mix(haze,vec3(.66,.64,.62),.23+.17*rd.y);
 vec3 col=haze;
 if(hit){
  vec3 p=rd*t;
  float e=eps*1.24;
  vec2 s=vec2(1.,-1.);
  vec3 n=normalize(s.xyy*field(p+s.xyy*e,eps)+s.yyx*field(p+s.yyx*e,eps)
        +s.yxy*field(p+s.yxy*e,eps)+s.xxx*field(p+s.xxx*e,eps)+vec3(1.e-7));
  float radius=clamp(t*.12,.11,1.35);
  float occ=clamp(field(p+n*radius,eps)/radius,0.,1.);
  Surface rock;
  rock.normal=n;
  rock.view=rd;
  rock.rim=1.-clamp(dot(n,-rd),0.,1.);
  rock.reach=clamp(field(p+key*radius+n*(eps*3.),eps)/radius,0.,1.);
  rock.occlusion=mix(.17,1.,occ)*mix(1.,.42,smoothstep(7.,52.,trace));
  mineral_layers(eye+p*clearance,eps*clearance,rock);
  float near_detail=1.-smoothstep(2.,13.,t);
  rock.detail*=near_detail;
  rock.fleck*=near_detail;
  rock.grain*=.38+.62*near_detail;
  if(visual_style==0) col=lumina(rock);
  else if(visual_style==1) col=iridescence(rock);
  else col=monolith(rock);
  float fog=1.-exp(-t*(visual_style==2 ? .072 : .047));
  fog=mix(fog,1.,smoothstep(14.,29.,t));
  col=mix(col,haze,fog);
  col=mix(col,haze*.82,smoothstep(33.,52.,trace));
 }else if(t<29.){col=haze*.82;}
 if(visual_style==2) {
  vec3 segment=rd*(min(t,29.)*clearance);
  float rays=mix(shafts(eye*3.+shift,3.*segment),shafts(eye,segment),coarse);
  col+=mix(ember,vec3(1.),.57)*rays*(1.-exp(-.24*t))*(.55+.57*sun);
 }
 float vignette=clamp(1.-.19*dot(xy,xy),.59,1.);
 col*=exposure*vignette;
 // A soft shoulder retains highlights in the compatibility renderer.
 vec3 peak=max(col-.58,vec3(0.));
 ALBEDO=min(col,vec3(.58))+.42*peak/(.42+peak);
}
