shader_type spatial;
render_mode unshaded, cull_back;
#include "res://effects.gdshaderinc"
// Per-batch palette and per-piece relief. All calculations are in local coordinates.
global uniform float room_exposure;
uniform vec3 rock;
uniform vec3 glint;
uniform vec3 mist;
uniform float kind;
uniform float distance_unit = 1.;
uniform vec3 room_origin;
uniform float room_scale = 1.;
uniform float dissolve = 0.;
uniform float growth = 0.;
varying vec3 n;
varying vec3 p;
varying vec4 code;
varying float depth;
varying float caustic;
void vertex(){
 code=INSTANCE_CUSTOM;
 p=VERTEX;
 if(code.w>0.5){
  VERTEX *= (1.0+growth*0.18)*(1.-dissolve);
 }
 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 vec3 world=((MODEL_MATRIX*vec4(VERTEX,1.)).xyz-room_origin)/room_scale;
 caustic = .5+.25*sin(world.x*.8+world.z*.54+sin(world.y*1.47))+.25*effects.z*sin(world.y*.42-world.z*.33+scene_time*.24);
 depth = -(MODELVIEW_MATRIX * vec4(VERTEX,1.)).z;
}
void fragment(){
 vec3 norm=normalize(n);
 vec3 q=abs(p);
 vec2 t=q.xy;
 if(q.x>max(q.y,q.z)) t=q.yz;
 else if(q.y>q.z)t=q.xz;
 t=t*2.;
 float r=max(abs(t.x),abs(t.y));
 float bands=0.;
 float seam=0.;
 float freq=length(fwidth(t));
 if(kind<0.5 || kind>1.5) {
  vec2 tile=abs(fract(t*1.5+0.5)-0.5);
  float a=max(tile.x,tile.y);
  vec2 inner=abs(fract(tile*3.+0.5)-0.5);
  float b=max(inner.x,inner.y);
  bands=(step(0.18,a)*.16+step(.38,a)*.12-step(.46,a)*.29)*(1.-smoothstep(.07,.26,freq));
  bands+=(step(.17,b)-step(.43,b))*.16*(1.-smoothstep(.025,.09,freq));
  seam=(1.-smoothstep(.008,.028+freq,abs(a-.32)))*(1.-smoothstep(.01,.12,freq));
  if(kind>1.5) bands-=step(a,.16)*.42;
 }else{
  float web=sin(p.x*23.+sin(p.y*19.))*sin(p.z*22.+p.y*13.);
  bands=web*.13;
  seam=smoothstep(.67,.95,web);
 }
 float key=dot(norm,normalize(vec3(-.5,.82,.55)));
 float wash=caustic*.75+code.z*.25;
 vec3 base=mix(rock,glint,smoothstep(.56,1.06,code.z)*(.44+caustic*.53));
 float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
 float strength=(.4+key*.54+bands*effects.w)*(.58+.72*code.y)*(.3+1.12*wash);
 vec3 col=base*max(.037,strength)+rock*(.32*rim+.01);
 col+=glint*seam*effects.w*(.038+.13*code.y)*wash;
 col+=glint*effects.y*(.18*smoothstep(.92,.99,r)+.27*rim)*code.y;
 if(code.x>.5) col=mix(glint,vec3(1.),.31+code.y*.28)*(.58+.38*effects.x+.08*effects.z*sin(scene_time*.5+code.z*16.));
 if(code.w>.5) col=mix(vec3(1.,.46,.065),vec3(1.,.98,.74),.52+.45*key)+glint*(growth*.58);
 float fog=1.-exp(-max(0.,depth/distance_unit-2.)*.034);
 vec3 light=mix(col,mist,fog*(code.w>.5?.22:.82));
 ALBEDO=shoulder(tone((light*light*.41+light*.70+mist*.08)*room_exposure));
}
