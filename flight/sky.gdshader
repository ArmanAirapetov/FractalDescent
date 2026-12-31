shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "res://effects.gdshaderinc"
global uniform float room_exposure;
uniform vec3 tint;
void vertex(){POSITION=vec4(VERTEX.xy, -0.99999, 1.);}
void fragment(){
 vec2 uv=SCREEN_UV-.5;
 float haze=exp(-4.3*length(uv));
 float rays=sin(13.*uv.x+scene_time*.11+sin(uv.y*8.))*sin(18.*uv.y+scene_time*.08);
 ALBEDO=tone(tint*room_exposure*(.37+haze*.72+.1*effects.z*rays));
}
