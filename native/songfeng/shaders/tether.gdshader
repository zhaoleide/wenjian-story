shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float age=0.;
void fragment(){
    float side=abs(UV.y-.5)*2.;
    float p=UV.x*12.-age*2.619;
    float ribbon=abs(UV.y-.5+.182*cos(p*1.412));
    float nodes=pow(.5+.5*cos(3.1415926*p),15.);
    vec3 light=mix(vec3(.053,1.014,1.575),vec3(1.,.851,.423),nodes);
    float core=1.-smoothstep(.0,.09,side);
    ALBEDO=light+.76*core;
    ALPHA=clamp(.63*core+.317*(1.-smoothstep(0.,.059,ribbon))+(.27+nodes*.74)*pow(1.-side,2.),0.,1.);
}
