shader_type spatial;
varying vec3 rock_position;
float hash3(vec3 p){p=fract(p*0.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){VERTEX*=1.0+0.13*sin(VERTEX.x*7.0+VERTEX.y*5.0)+0.08*cos(VERTEX.z*9.0);rock_position=VERTEX;}
void fragment(){float grain=noise3(rock_position*22.0);float pits=noise3(rock_position*6.0);ALBEDO=mix(vec3(0.08,0.075,0.08),vec3(0.27,0.24,0.22),grain)*(0.7+pits*0.5);ROUGHNESS=0.98;}
