shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
void vertex(){
    VERTEX.y += .264*VERTEX.x*VERTEX.x*cos(progress*8.7-1.46);
    VERTEX.z -= .394*progress*UV.x;
}
void fragment(){
    float t=UV.x;
    float q=abs(UV.y-.5)*2.;
    float a=sin(74.*t+10.*q-progress*19.);
    float tip=smoothstep(.28,1.,t);
    float light=(1.-smoothstep(.0,.108,q))+.466*smoothstep(.79,.95,q);
    ALBEDO=mix(vec3(.54,.007,.016),dye.rgb,smoothstep(.0,.76,t)) + tip*vec3(.09,.296,.024)+light*vec3(1.024,.711,.103);
    ALPHA=dye.a*clamp(.572+.087*a+.173*tip+.464*light,.0,1.)*smoothstep(.0,.443,t);
}
