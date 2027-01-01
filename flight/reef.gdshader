shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, cull_disabled;

#include "res://effects.gdshaderinc"

// Rays, their footprints and light probes use units of camera clearance.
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
uniform vec4 plane_room;
uniform vec4 support_room;
uniform ivec2 room_motif;
uniform float coarse;
uniform vec3 shift;
uniform float clearance;
uniform float view_scale = 1.;
uniform float light_quality = 1.;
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

// A tangent is accurate near the eye but creates an infinite opening if
// extended across the entire room. Bound it with its original periodic cut.
float bounded_plane(vec4 tangent,vec4 room,int variant,vec3 delta,float radius){
 float d=tangent.w+dot(delta,tangent.xyz);
 if(room.w>0. && d>0. && d+radius>.002*room.w){
  float inside=cut(room.xyz+delta/room.w,variant)*room.w;
  d=min(d,max(0.,max(inside,.002*room.w-radius)));
 }
 return d;
}

float field(vec3 ray, float footprint) {
 vec3 delta=ray*clearance;
 float radius=length(ray)*clearance;
 float d=bounded_plane(plane,plane_room,room_motif.x,delta,radius);
 float reach=radius+6.*footprint*clearance+.0001;
 // Keep exact ancestor silhouettes across zooms. Only the outermost
 // cell blends into its tangent, well beyond the scale of distant arches.
 if(depth>=6 && reach>=far_skip.z){
  d=max(d,cut(sixth+delta/729.,motif)*729.);
  if(coarse<1.)d=mix(bounded_plane(support,support_room,room_motif.y,delta,radius),d,coarse);
 }
 if(depth>=5 && reach>=far_skip.y) d=max(d,cut(fifth+delta/243.,(motif+1)%3)*243.);
 if(depth>=4 && reach>=far_skip.x) d=max(d,cut(fourth+delta/81.,(motif+2)%3)*81.);
 if(depth>=3 && reach>=skip_radius.z) d=max(d,cut(great+delta/27.,motif)*27.);
 if(depth>=2 && reach>=skip_radius.y) d=max(d,cut(grand+delta/9.,(motif+1)%3)*9.);
 if(depth>=1 && reach>=skip_radius.x) d=max(d,cut(outer+delta/3.,(motif+2)%3)*3.);
 vec3 p=eye+delta;
 float amp=1.;
 // Maxima of the three cuts are .51, .896 and width+.037+.19.
 // A smaller octave cannot alter an accepted hit or a longer safe step.
 // Use the actual pores of Organic Abyss even at a distance.
 float bound=family==1 ? .896 : (family==0 ? .51 : width+.227);
 float limit=clearance*footprint;
 int variant=motif;
 for(int i=0;i<10;i++){
  if(amp*bound<=max(d,limit))break;
  d=max(d,amp*cut(p,variant));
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
 // Integrate the obsidian mask over unresolved facets. Narrow glass
 // highlights otherwise alternate between black and white in motion.
 float glass=smoothstep(.17,.74,g.y-.27*g.z)*(.32+.68*rock.detail);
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
 float contact=rock.occlusion*(.55+.45*rock.occlusion);
 vec3 warm=mix(vec3(1.,.94,.82),ember,.29);
 vec3 col=sky*.18+mineral*(.19+.36*contact);
 col+=warm*(mineral*(.51*sun+.94*rock.reach)+shine*effects.y*rock.detail)*contact;
 col+=warm*(.94*gold*effects.x+.35*glass*rock.rim*rock.rim*effects.y)*(.11+.89*rock.reach);
 col+=lit*.085*rock.rim*contact;
 return col;
}

// Pick wavelengths from the actual parent cells. As the local units
// change by three, the same physical octave moves one slot in this stack.
vec3 broad_grain(vec3 delta,float footprint){
 // During the handoff octave -1 is the next coordinate system's
 // octave 0. Avoid clamping both representations to different cells.
 float lod=clamp(log(footprint*44.)*.91023923,coarse-1.,float(depth));
 vec3 a=eye+delta;
 vec3 b=outer+delta/3.;
 if(lod<0.){b=a; a=a*3.+shift;}
 if(lod>=1.){a=b; b=grand+delta/9.;}
 if(lod>=2.){a=b; b=great+delta/27.;}
 if(lod>=3.){a=b; b=fourth+delta/81.;}
 if(lod>=4.){a=b; b=fifth+delta/243.;}
 if(lod>=5.){a=b; b=sixth+delta/729.;}
 if(lod>=6.)a=b;
 return mix(strata(a),strata(b),smoothstep(0.,1.,fract(lod)));
}

void fragment(){
 vec2 xy=vec2((SCREEN_UV.x-.5)*aspect,.5-SCREEN_UV.y)*2.;
 vec3 rd=normalize(frame*vec3(xy*aperture,-1.));
 float t=.97;
 float trace=0.;
 float eps=.001;
 bool hit=false;
 // No moving far plane. Trace through the opening to its enclosing cell.
 float tolerance=ultra ? .0014 : .0023;
 float budget=ultra ? 224. : 160.;
 float extra=0.;
 float lower=0.;
 float upper=0.;
 float lighting=1.;
 vec3 n=vec3(0.);
 float occ=0.;
 float reach=0.;
 float radius=0.;
 // Keep a single field() call site. Inlining this large distance function
 // seven times stalls Adreno even when the render target is small.
 // -1 marches the ray, 0..3 sample a tetrahedral normal, 4..5 measure
 // occlusion and sunlight. Most rays finish in the conservative pass.
 // Reserve a second search for grazing rays across very large chambers.
 int probe=-1;
 vec2 s=vec2(1.,-1.);
 for(int j=0;j<224+304+6;j++){
  vec3 p=rd*t;
  vec3 axis=probe==0 ? s.xyy : (probe==1 ? s.yyx : (probe==2 ? s.yxy : s.xxx));
  if(probe<0){
   eps=t*tolerance;
  }else if(probe<4){
   p+=axis*(eps*1.65);
  }else if(probe==4){
   p+=n*radius;
  }else{
   p=p+key*radius+n*(eps*3.);
  }
  float d=field(p,eps);
  if(probe<0){
   // Only accept an extended step when the two empty spheres overlap.
   // Otherwise retry at the conservative point, even if the trial hit rock.
   if(extra>0. && d<=extra+eps){
    t-=extra;
    extra=0.;
    trace+=1.;
    continue;
   }
   // Once a long-range sample brackets the wall, refine its near
   // boundary. Only a measured hit can supply the normal and material.
   if(lower>0. && (upper>0. || d<eps)){
    if(d<eps)upper=t;
    else lower=t;
    if(upper-lower>eps*.25){
     t=(lower+upper)*.5;
     continue;
    }
    if(d>=eps){
     t=upper;
     continue;
    }
   }
   if(d<eps){
    hit=true;
    // Resolution affects shading only, never the silhouette or hit test.
    eps=max(eps,t*pixel);
    radius=min(t*.12,1.35*view_scale);
    // Smoothly hand off to diffuse skylight on remote, subpixel features.
    float span=t/view_scale;
    lighting=1.-smoothstep(6.,18.,span/mix(.5,1.,light_quality));
    probe=0;
   }else{
    float safe=t+d*.977;
    trace+=1.;
    if(trace>=budget){
     // On almost parallel walls the signed gap can grow by less than
     // a percent per step. Search in log distance until the ray enters
     // the next real wall, keeping the last known empty point.
     lower=safe;
     t=max(safe,t*(1.+min(.14,.025+.003*(trace-budget))));
     extra=0.;
     continue;
    }
    // Don't speculate near a hit. A failed trial must stay in budget.
    extra=max(0.,d*.44-4.*eps);
    t=safe+extra;
   }
  }else if(probe<4){
   n+=axis*d;
   if(probe==3){
    n=normalize(n+vec3(1.e-7));
    if(lighting<=0.)break;
   }
   probe++;
  }else if(probe==4){
   occ=clamp(d/radius,0.,1.);
   probe++;
  }else{
   reach=clamp(d/radius,0.,1.);
   break;
  }
 }
 vec3 col;
 if(!hit){
  // Only open rays see the sky. Surface colors never blend into it.
  float sun=max(0.,dot(rd,key));
  col=sky*(.65+.28*rd.y)+lit*.19*pow(sun,8.)+ember*.41*pow(sun,28.);
 }else{
  vec3 p=rd*t;
  Surface rock;
  rock.normal=n;
  rock.view=rd;
  rock.rim=1.-clamp(dot(n,-rd),0.,1.);
  // Trace length depends on angle and step scheduling. Lighting should
  // depend on the surface itself, including on grazing rays.
  rock.reach=mix(.11+.68*max(dot(n,key),0.),reach,lighting);
  rock.occlusion=mix(.63+.22*n.y,mix(.17,1.,occ),lighting);
  mineral_layers(eye+p*clearance,eps*clearance,rock);
  float near_detail=1.-smoothstep(3.,20.,t/view_scale);
  rock.detail*=near_detail;
  rock.fleck*=near_detail;
  // Retain the broad palette as subpixel veins and mirror lobes fade out.
  float footprint=eps*clearance;
  float broad=smoothstep(.006,.035,footprint*mix(3.,1.,coarse));
  if(broad>0.)rock.grain=mix(rock.grain,broad_grain(p*clearance,footprint)*.71,broad);
  rock.grain*=.78+.22*effects.w;
  rock.detail*=.42+.58*effects.w;
  if(visual_style==0) col=lumina(rock);
  else if(visual_style==1) col=iridescence(rock);
  else col=monolith(rock);
  // A cool opposing key separates back-facing facets from the sunlit
  // edges. Both lights stay anchored to the world throughout the flight.
  float back=max(0.,dot(n,vec3(.62017,-.35852,-.69748)));
  col+=mix(body,lit,.64)*(.08+.13*rock.rim)*back*rock.occlusion;
 }
 float vignette=clamp(1.-.19*dot(xy,xy),.59,1.);
 col*=exposure*vignette;
 ALBEDO=shoulder(tone(col));
}
