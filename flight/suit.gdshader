shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://effects.gdshaderinc"
uniform float wave;
uniform float flex;
uniform float fold;
uniform bool aquatic;
uniform bool in_dive;
uniform vec3 sunlight;
uniform vec3 reflection;
uniform vec3 accent;
uniform int visual_style;
varying vec3 pigment;
varying float glow;

void vertex(){
 // Keep the centre of the airfoil rigid, with increasing flex towards the tips.
 if(aquatic){
  float tip = smoothstep(.15,1.48,abs(VERTEX.x));
  float tail = smoothstep(.42,1.65,VERTEX.z);
  VERTEX.y+=tip*(.19*sin(wave*2.65-abs(VERTEX.x)*1.62)+flex*VERTEX.x);
  VERTEX.x+=tail*(.108*sin(wave*3.1-VERTEX.z*4.));
  VERTEX.y+=tail*(.105*sin(wave*2.3-VERTEX.z*3.));
  VERTEX.z+=tip*fold*.47;
  VERTEX.x*=1.-fold*tip*.42;
 }
 pigment=COLOR.rgb;
 glow=COLOR.a;
}

void fragment(){
 vec3 n=normalize(NORMAL);
 if(dot(n,VIEW)<0.)n=-n;
 vec3 key=normalize(vec3(-.51,.77,.65));
 float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),2.8);
 float diffuse=max(dot(n,key),0.);
 float spec=pow(max(dot(n,normalize(key+VIEW)),0.),26.);
 vec3 fill=vec3(.29,.42,.56)+vec3(.22,.2,.19)*max(n.y,0.);
 vec3 lit=pigment*(fill+diffuse*vec3(.76,.7,.61));
 lit+=vec3(.64,.87,1.)*(edge*.42+spec*.57*effects.y);
 lit+=vec3(1.,.61,.26)*(.36*max(0.,-n.y)*edge);
 vec3 color=mix(lit,pigment*(.93+.28*effects.x),glow);
 if(in_dive){
  // The portrait camera stays fixed. The world's sun rotates into its frame.
  vec3 ray=reflect(-VIEW,n);
  float streak=pow(max(dot(ray,sunlight),0.),16.);
  float facing=.5+.5*dot(n,sunlight);
  vec3 env=mix(reflection,accent,smoothstep(.24,.87,ray.y));
  if(visual_style==1) env=mix(env,.58+.42*cos(6.*ray.x+vec3(0.,2.1,4.2)),.47);
  if(visual_style==2) env=mix(env,vec3(1.,.91,.76),.36);
  vec3 rim=mix(env,vec3(1.),.57);
  color=color*(.73+.25*facing)+env*(.045+.14*facing);
  color+=rim*(.8*streak*effects.y+edge*(.58+.42*facing));
  vec3 peak=max(color-.73,vec3(0.));
  color=min(color,vec3(.73))+.27*peak/(.27+peak);
 }
 // A fixed rim and the dark outline keep the pilot legible at zero glow.
 ALBEDO=mix(color,tone(color),.4);
}
