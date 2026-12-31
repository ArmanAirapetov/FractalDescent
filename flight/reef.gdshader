shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, cull_disabled;

#include "res://effects.gdshaderinc"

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
uniform vec3 great;
uniform vec3 fourth;
uniform vec3 fifth;
uniform vec3 sixth;
uniform vec3 far_skip;
uniform vec3 skip_radius;
uniform int motif;
uniform bool ultra;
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

// Periodic signed clearance, positive inside passages. Keep in sync with
// Dive.carved(). All primitives are at most one cell radius wide.
float cut(vec3 p, int variant){
 vec3 q=abs(fract(p*.5+.5)*2.-1.);
 float small=min(q.x,q.z);
 float large=max(q.x,q.z);
 float w=width+.037*float(variant-1);
 if(family==0){
  float tier=max(min(.73-large,.36-q.y),min(.59-large,.51-q.y));
  tier=max(tier,min(.45-large,.67-q.y));
  float arch=min(w-small,.53-length(vec2(small,max(0.,q.y-.06))));
  float arcade=min(.105-abs(small-.63),.22+.074*float(variant)-q.y);
  return max(max(tier,w-large),max(arch,arcade));
 }
 float mid=max(small,min(large,q.y));
 if(family==1){
  float lo=min(small,q.y);
  vec3 pores=vec3(large-.81,small-(.12+float(variant)*.17),q.y-.42);
  float vault=max(.81+.043*float(variant)-length(q),w-length(vec2(lo,mid)));
  float hollow=max(vault,.35-.028*float(variant)-length(pores));
  vec3 bud=vec3(large-.52,small-(.31-float(variant)*.105),q.y-.57);
  return min(hollow,length(bud)-.217);
 }
 float hi=max(large,q.y);
 float rim=max(min(w+.19-mid,.59-hi),min(w+.09-mid,.78-hi));
 return max(w-mid,rim);
}

float field(vec3 ray, float footprint) {
 vec3 delta=ray*clearance;
 float d=plane.w+dot(delta,plane.xyz);
 float reach=(length(ray)+6.*footprint)*clearance+.0001;
 // Keep exact ancestor silhouettes across zooms. Only the outermost
 // cell blends into its tangent, well beyond the scale of distant arches.
 if(depth>=6 && reach>=far_skip.z){
  d=max(d,cut(sixth+delta/729.,motif)*729.);
  d=mix(support.w+dot(delta,support.xyz),d,coarse);
 }
 if(depth>=5 && reach>=far_skip.y) d=max(d,cut(fifth+delta/243.,(motif+1)%3)*243.);
 if(depth>=4 && reach>=far_skip.x) d=max(d,cut(fourth+delta/81.,(motif+2)%3)*81.);
 if(depth>=3 && reach>=skip_radius.z) d=max(d,cut(great+delta/27.,motif)*27.);
 if(depth>=2 && reach>=skip_radius.y) d=max(d,cut(grand+delta/9.,(motif+1)%3)*9.);
 if(depth>=1 && reach>=skip_radius.x) d=max(d,cut(outer+delta/3.,(motif+2)%3)*3.);
 vec3 p=eye+delta;
 float amp=1.;
 // Keep architectural openings identical to Dive.field() at all distances.
 // cut() never exceeds one, so smaller cells cannot change a ray hit once
 // their amplitude is below the tracing tolerance. Only Organic Abyss uses
 // distance-dependent relief for its pores.
 float range=max(length(delta),.0001);
 float limit=family==1 ? max(clearance*(ultra ? .0005 : .001),range*(ultra ? .0038 : .0055))
                       : clearance*footprint;
 int variant=motif;
 for(int i=0;i<10;i++){
  if(d>=amp || amp<=limit || (family==1 && !ultra && i>=8))break;
  float child=amp*cut(p,variant);
  if(family==1){
   child-=amp*(1.-smoothstep(limit,limit*2.6,amp));
   if(i>0 || depth>0){
    float relief=mix(.46,2.3,smoothstep(.036*range,.132*range,amp));
    child=min(child,max(d,-1.25*amp)+relief*amp);
   }
  }
  d=max(d,child);
  amp*=.33333333;
  variant=variant==2 ? 0 : variant+1;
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
 rock.detail=1.-smoothstep(.007,.048,filter_width);
 rock.fleck=mix(d,c,coarse)*(1.-smoothstep(.002,.018,filter_width))*effects.w;
}

vec3 lumina(Surface rock) {
 vec3 g=rock.grain;
 float gleam=max(dot(reflect(rock.view,rock.normal),key),0.);
 float wash=.5+.5*effects.z*sin(4.*g.z+2.6*g.x+phase-drift*.29);
 float tide=.5+.5*effects.z*sin(2.7*g.y+1.5*g.x+phase-drift*.18);
 float ridge=abs(g.x+.34*g.y+.115*rock.fleck.z+.09);
 float branch=abs(g.z-.36*g.y+.10*rock.fleck.x);
 float vein=min(ridge,branch+.21*abs(g.x));
 float core=(1.-smoothstep(.012,.115,vein))*effects.w;
 float halo=1./(1.+75.*vein*vein);
 float pulse=(.28+.72*wash)*(.42+.58*tide);
 float diffuse=max(dot(rock.normal,key),0.);
 vec3 deep=mix(sky,vec3(.096,.062,.24),.31);
 vec3 skin=mix(body*.56,lit*.77,smoothstep(-.82,.98,g.y+g.z*.48));
 vec3 col=deep*(.24+.5*rock.rim)+skin*rock.occlusion*(.48+.27*diffuse+.51*rock.reach);
 // Broad cavity scatter and a much narrower, independently pulsing core.
 float hollow=(1.-rock.occlusion)*(.32+.68*tide);
 col+=lit*(hollow*(.105+.24*halo*effects.x)+.09*rock.rim*rock.rim);
 col+=mix(lit,vec3(1.),.26)*effects.x*pulse*(.75*halo+.85*core)*rock.detail;
 float gilded=abs(g.x-.33*g.z+.08*rock.fleck.y-.85);
 float gold=.42/(1.+86.*gilded*gilded)+.44*effects.w*(1.-smoothstep(.012,.11,gilded));
 col+=ember*gold*(.15+effects.x)*(.32+.85*tide)*rock.detail;
 return col+mix(ember,lit,.6)*pow(gleam,15.)*rock.reach*.68*effects.y*rock.detail;
}

vec3 iridescence(Surface rock) {
 vec3 g=rock.grain;
 vec3 r=reflect(rock.view,rock.normal);
 // Keep reflections broad on distant or tightly occluded facets.
 float visible=smoothstep(.20,.95,rock.occlusion)*rock.detail;
 float fresnel=rock.rim*rock.rim;
 float flow=sin(3.4*g.z+phase+effects.z*sin(drift*.23));
 float film=4.7*g.y+2.*flow+1.1*rock.view.x+.2*rock.fleck.x;
 film+=(2.6*rock.rim+.62*r.x)*(.26+.74*visible);
 vec3 spectral=.60+.40*cos(film+vec3(0.,2.094,4.189));
 // An offset second lobe simulates light emerging from below the facets.
 vec3 inside=refract(rock.view,rock.normal,.67);
 float inner=.5+.5*sin(5.*dot(g,inside)+flow+effects.z*sin(drift*.17));
 float caustic=pow(inner,4.)*rock.detail*effects.w;
 vec3 jewel=mix(body,lit,.26+.26*inner);
 vec3 pearl=mix(lit,vec3(1.,.96,1.),.74);
 float fill=.15+.50*rock.occlusion+.45*rock.reach;
 vec3 col=(jewel*(.47+.39*spectral)+spectral*.19+pearl*.055)*fill;
 col+=mix(spectral*lit,ember,.25)*(.06+.46*effects.x*caustic)*(.23+.77*rock.occlusion);
 // Broad spectral reflections and a narrow ribbon of white along their edges.
 float arc=abs(dot(r,vec3(.46,.81,-.36))+.13*g.z);
 float band=1.-smoothstep(.01,.32,arc);
 float spec=pow(max(dot(r,key),0.),14.);
 col+=(spectral*.37+pearl*.23)*(fresnel+.54*band)*(.08+.92*visible)*effects.y;
 col+=pearl*(spec*.84+pow(band,5.)*.29)*visible*effects.y;
 return col;
}

vec3 monolith(Surface rock) {
 vec3 g=rock.grain;
 float seam=abs(g.x+.44*g.y+.14*rock.fleck.x);
 float gold=(1.-smoothstep(.01,.118,seam))*smoothstep(-.15,.58,g.z)*rock.detail;
 float glass=smoothstep(.22,.64,g.y-.27*g.z);
 vec3 stone=mix(body*.94,lit,.31+.22*g.x);
 float value=dot(stone,vec3(.29,.57,.14));
 stone=mix(stone,vec3(value),.42);
 vec3 mineral=mix(stone,mix(sky,body,.19),glass);
 mineral=mix(mineral,ember,gold*(.23+.6*effects.w));
 // Perturb only the normal used for lighting, never the distance field.
 vec3 n=normalize(rock.normal+.091*rock.fleck*(1.-.83*glass));
 float sun=max(dot(n,key),0.);
 float glint=max(dot(reflect(rock.view,n),key),0.);
 float shine=mix(pow(glint,11.)*.24,pow(glint,47.)*1.8,max(glass,gold));
 float contact=rock.occlusion*rock.occlusion;
 vec3 warm=mix(vec3(1.,.94,.82),ember,.29);
 vec3 col=sky*.24+mineral*(.085+.38*contact);
 col+=warm*(mineral*(.68*sun+1.44*rock.reach)+shine*effects.y*rock.detail)*contact;
 col+=warm*(.94*gold*effects.x+.35*glass*rock.rim*rock.rim*effects.y)*(.11+.89*rock.reach);
 col+=lit*.085*rock.rim*contact;
 return col;
}

// Two periodic masks normal to the sun (-2,3,1). Integrate their waves
// over the visible segment of the ray. This keeps shafts fixed in the rock.
float shafts(vec3 start, vec3 delta) {
 vec2 slope=PI*vec2(delta.x+2.*delta.z,delta.x+delta.y-delta.z);
 vec2 origin=PI*vec2(start.x+2.*start.z,start.x+start.y-start.z);
 vec2 middle=origin+.5*slope+phase+effects.z*sin(drift*.19);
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
 float far_limit=ultra ? 84. : 60.;
 float budget=ultra ? 96. : 64.;
 vec3 n=vec3(0.);
 float occ=0.;
 float reach=0.;
 float radius=0.;
 // Keep a single field() call site. Inlining this large distance function
 // seven times stalls Adreno even when the render target is small.
 // -1 marches the ray, 0..3 sample a tetrahedral normal, 4..5 measure
 // occlusion and sunlight. Only marching spends the 64/96 step budget.
 int probe=-1;
 vec2 s=vec2(1.,-1.);
 for(int j=0;j<96+6;j++){
  vec3 p=rd*t;
  vec3 axis=probe==0 ? s.xyy : (probe==1 ? s.yyx : (probe==2 ? s.yxy : s.xxx));
  if(probe<0){
   eps=max(ultra ? .00052 : .001,t*(ultra ? .0014 : .0023));
  }else if(probe<4){
   p+=axis*(eps*1.65);
  }else if(probe==4){
   p+=n*radius;
  }else{
   p=p+key*radius+n*(eps*3.);
  }
  float d=field(p,eps);
  if(probe<0){
   if(d<eps){
    hit=true;
    // Resolution affects shading only, never the silhouette or hit test.
    eps=max(eps,t*pixel);
    radius=clamp(t*.12,.11,1.35);
    probe=0;
   }else{
    t+=d*.977;
    trace+=1.;
    if(t>far_limit || trace>=budget)break;
   }
  }else if(probe<4){
   n+=axis*d;
   if(probe==3)n=normalize(n+vec3(1.e-7));
   probe++;
  }else if(probe==4){
   occ=clamp(d/radius,0.,1.);
   probe++;
  }else{
   reach=clamp(d/radius,0.,1.);
   break;
  }
 }
 float sun=max(0.,dot(rd,key));
 float back=max(0.,dot(rd,normalize(vec3(.62,-.36,-.64))));
 vec3 haze=sky*(.72+.36*rd.y)+lit*(.039+.37*pow(sun,6.))+ember*pow(sun,20.)*(.18+.5*effects.x);
 haze+=mix(lit,ember,.27)*.19*pow(back,5.);
 if(visual_style==1) haze+=mix(lit,ember,.38)*(.10+.08*rd.y);
 if(visual_style==2) haze=mix(haze,vec3(.66,.64,.62),.23+.17*rd.y);
 // Backlight the far rock with cooler, diffuse light. The near facets keep
 // their contrast while the vanishing point remains visible through a shaft.
 haze+=mix(sky,lit,.47)*(.085+.10*max(0.,-rd.y));
 vec3 col=haze;
 if(hit){
  vec3 p=rd*t;
  Surface rock;
  rock.normal=n;
  rock.view=rd;
  rock.rim=1.-clamp(dot(n,-rd),0.,1.);
  rock.reach=reach;
  rock.occlusion=mix(.17,1.,occ)*mix(1.,.42,smoothstep(8.,budget,trace));
  mineral_layers(eye+p*clearance,eps*clearance,rock);
  float near_detail=1.-smoothstep(2.,14.,t);
  rock.detail*=near_detail;
  rock.fleck*=near_detail;
  // Retain the broad palette as subpixel veins and mirror lobes fade out.
  rock.grain*=(.36+.64*near_detail)*(.78+.22*effects.w);
  rock.detail*=.42+.58*effects.w;
  if(visual_style==0) col=lumina(rock);
  else if(visual_style==1) col=iridescence(rock);
  else col=monolith(rock);
  float fog=1.-exp(-t*(visual_style==2 ? .041 : .027));
  fog=mix(fog,1.,smoothstep(far_limit*.5,far_limit,t));
  vec3 scatter=mix(lit,sky,.4)*(.14+.1*back);
  col=mix(col,haze,fog)+scatter*(fog*(1.-fog)*3.);
  col=mix(col,haze,smoothstep(budget*.74,budget,trace));
 }
 if(visual_style==2) {
  vec3 segment=rd*(min(t,far_limit)*clearance);
  float rays=mix(shafts(eye*3.+shift,3.*segment),shafts(eye,segment),coarse);
  col+=mix(ember,vec3(1.),.57)*rays*(1.-exp(-.24*t))*(.55+.57*sun)*(.16+.84*effects.x);
 }
 float vignette=clamp(1.-.19*dot(xy,xy),.59,1.);
 col*=exposure*vignette;
 ALBEDO=shoulder(tone(col));
}
