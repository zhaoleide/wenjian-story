shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform float breeze = 0.;
uniform vec3 mist = vec3(.615,.769,.853);
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float camera_space=0.;
uniform float dusk=0.;
varying vec3 p;
varying vec3 world_n;
void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX * NORMAL);
    VERTEX.x+=.063*sin(p.x*1.47+breeze*1.43+p.z+UV.y)*(.3+.7*UV.x);
    VERTEX.y+=.042*sin(p.z*1.94+breeze*1.73+p.y+UV.x*1.81);
}
void fragment(){
    if(camera_space>0. && obscures(p,CAMERA_POSITION_WORLD,camera_space,FRAGCOORD.xy)) discard;
    vec4 leaf=texture(foliage,UV);
    if(leaf.a<.48) discard;
    float glow=max(0.,dot(-normalize(p-CAMERA_POSITION_WORLD),vec3(.79,-.31,.65)));
    float light=smoothstep(2.72,7.72,p.y);
    vec3 c=leaf.rgb*clamp(COLOR.rgb,vec3(0.),vec3(1.5))*vec3(1.085,1.02,.793);
    c*=mix(vec3(.415,.206,.249),vec3(1.573,1.68,1.052),light);
    c*=.734+.46*(1.-UV2.y);
    c+=vec3(.061,.007,.003)+vec3(.255,.066,.003)*glow*(1.-UV.y);
    vec3 normal=normalize(world_n);
    float slant=abs(dot(normal,normalize(vec3(-.537,.628,.582))));
    float vein=.5+.5*sin(p.x*1.087+p.y*.973+cos(p.z*2.03+breeze*.43));
    float ember=smoothstep(.299,.95,.57*slant+.39*vein+.16*light);
    c*=mix(vec3(.631,.672,.924),vec3(1.246,1.184,1.081),ember);
    c+=vec3(.126,.057,.009)*pow(ember,4.)*light;
    float dist=haze_distance(distance(p,CAMERA_POSITION_WORLD));
    c*=mix(vec3(1.),vec3(.368,.303,.624),dusk);
    vec3 horizon=mix(mist*.779,vec3(.033,.073,.159),dusk);
    ALBEDO=mix(clamp(c,vec3(.0),vec3(1.62)),horizon,clamp(1.-exp(-max(0.,dist-6.)*.0071),0.,.87));
}
