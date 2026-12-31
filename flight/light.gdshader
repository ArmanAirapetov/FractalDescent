shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
#include "res://effects.gdshaderinc"
uniform vec3 color;
uniform float strength;
uniform float sigil;
varying float dist;
void vertex(){
 dist= -(MODELVIEW_MATRIX * vec4(0.,0.,0.,1.)).z / length(MODEL_MATRIX[0].xyz);
}
void fragment(){
 vec2 uv=UV*2.-1.;
 float r=length(uv)*1.75;
 float a=atan(uv.y,uv.x+0.0001);
 float edge=abs(r-1.);
 float warm=cos(12.*a+effects.z*sin(scene_time*.4));
 float bloom=.50*exp(-edge*6.)+.8*exp(-edge*53.);
 float rays=pow(max(0.,warm),8.)*sigil;
 float glow=bloom*(.78+warm*.18)+sigil*.32*exp(-r*r*1.8)+rays*.7*exp(-edge*4.);
 float p=smoothstep(.02,.72,dist)*strength;
 ALBEDO=color*glow*p*effects.x*grade.x;
 ALPHA=1.;
}
