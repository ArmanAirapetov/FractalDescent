shader_type canvas_item;
render_mode unshaded;
void fragment(){
 vec2 h=.25*fwidth(UV);
 vec4 hero=(texture(TEXTURE,UV+h)+texture(TEXTURE,UV-h)
           +texture(TEXTURE,UV+vec2(h.x,-h.y))+texture(TEXTURE,UV+vec2(-h.x,h.y)))*.25;
 vec2 dx=TEXTURE_PIXEL_SIZE*vec2(3.,0.);
 vec2 dy=TEXTURE_PIXEL_SIZE*vec2(0.,3.);
 float halo=texture(TEXTURE,UV+dx).a+texture(TEXTURE,UV-dx).a
           +texture(TEXTURE,UV+dy).a+texture(TEXTURE,UV-dy).a;
 float shade=clamp(halo*.29,0.,.68)*(1.-hero.a);
 float alpha=hero.a+shade;
 // Transparent viewports contain premultiplied colour. Return straight alpha.
 COLOR=vec4((hero.rgb+vec3(.01,.043,.09)*shade)/max(.0001,alpha),alpha);
}
