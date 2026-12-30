shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never,depth_test_disabled,shadows_disabled;
uniform vec2 point;
uniform vec3 tint;
uniform float force;
uniform float age;
uniform float charge;
void vertex(){
    POSITION=vec4(VERTEX.xy,1.,1.);
}
float hash(float id) {
    return fract(14.71*fract(12.479*fract(id*.7841)+.136));
}
void fragment(){
    vec2 p=SCREEN_UV-point;
    p.x*=VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
    float d=length(p);
    float bearing=atan(p.y,p.x+.00001);
    float u=bearing*39.47;
    float f=hash(floor(u));
    float line=1.-smoothstep(.022,.057+.19*f+min(.28,fwidth(u)),abs(fract(u)-.5));
    line*=smoothstep(.047,.64,f)*smoothstep(.245+.276*f+age*.261,.864,d);
    float speed=force*(1.-smoothstep(.07,.916,age));
    float front=.046+.838*(1.-pow(1.-age,2.));
    float pressure=exp(-68.*abs(d-front))*smoothstep(.063,.29,front);
    vec2 edge=2.*abs(SCREEN_UV-.5);
    float far_edge=smoothstep(.45,1.24,length(edge));
    float dark=far_edge*(charge*.287+speed*.347);
    float glint=(.191*line+.112*pressure)*speed;
    ALBEDO=mix(vec3(.009,.023,.061),tint,glint/max(.0001,glint+dark));
    ALPHA=clamp(dark+glint,0.,.48);
}
