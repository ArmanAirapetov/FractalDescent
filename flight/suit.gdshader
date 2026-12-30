shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float wave;
uniform float flex;
uniform float fold;
uniform bool aquatic;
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
 lit+=vec3(.64,.87,1.)*(edge*.42+spec*.57);
 lit+=vec3(1.,.61,.26)*(.36*max(0.,-n.y)*edge);
 ALBEDO=mix(lit,pigment*1.21,glow);
}
