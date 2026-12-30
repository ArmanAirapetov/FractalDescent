shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 tint;
void vertex(){POSITION=vec4(VERTEX.xy, -0.99999, 1.);}
void fragment(){
 vec2 uv=SCREEN_UV-.5;
 float haze=exp(-4.3*length(uv));
 float rays=sin(13.*uv.x+TIME*.11+sin(uv.y*8.))*sin(18.*uv.y+TIME*.08);
 ALBEDO=tint*(.37+haze*.72+.1*rays);
}
