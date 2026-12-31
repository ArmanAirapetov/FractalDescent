// Glow, specular response, wave amplitude, fine material detail.
global uniform vec4 effects;
global uniform vec2 grade;
global uniform float scene_time;

vec3 tone(vec3 color) {
 return max(vec3(0.), (color - .32) * grade.y + .32) * grade.x;
}

vec3 shoulder(vec3 color) {
 vec3 peak=max(color-.48,vec3(0.));
 return min(color,vec3(.48))+.48*peak/(.48+peak);
}
