shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform bool wet;
varying float layer;
varying float energy;
void vertex(){
    float t=progress;
    float v=UV.y;
    layer=COLOR.r;
    float a=UV.x*TAU;
    float r;
    energy=1.;
    if(layer<.74) {
        float u=clamp((t-.23*layer)*(1.412-.09*layer),0.,1.);
        r=.081+(1.-pow(1.-u,2.746))*(1.-.537*layer);
        float flicker=.57+.18*sin(9.*a+11.*t)+.16*cos(7.*a-9.*t);
        float lip=(.124+.589*layer)*(.213+.787*sin(PI*u))*(wet?1.28:.847);
        r-=v*(.069+.133*layer)*(.391+.57*flicker);
        r+=.019*sin(3.*a+t*3.4+layer)*u;
        VERTEX.y=.039+.181*u+v*lip*flicker;
        energy=(1.-smoothstep(.091,.996,u))*(.731+.411*flicker)*smoothstep(.0,.071,u);
    } else {
        float fly=clamp(t*(1.+COLOR.b*.68)-.073*COLOR.g,0.,1.);
        float u=max(.0,fly-.107*v*(.31+COLOR.g));
        r=.069+(1.-pow(1.-u,2.1))*(.17+.917*COLOR.b);
        VERTEX.y=4.*u*(1.-u)*(.211+.868*COLOR.g);
        energy=(.427+.619*COLOR.g)*(1.-smoothstep(.317,1.,fly));
    }
    VERTEX.xz*=max(.0,r);
}
void fragment(){
    float v=UV.y;
    float c;
    if(layer<.74) {
        float ring=exp(-v*5.)+.427*exp(-59.*abs(v-.093));
        float s=UV.x*TAU;
        float chop=.51+.23*sin(17.*s+3.*v)+.17*sin(27.*s-13.*v)+.137*cos(73.*s);
        float tip=1.-smoothstep(.012,.114,abs(v-chop));
        c=ring*(1.-layer)+.36*tip*chop+.24*(1.-v)*chop;
    } else {
        c=(1.-smoothstep(.069,.5,abs(UV.x-.5)))*(1.-v);
    }
    vec3 edge=mix(vec3(1.693,1.41,1.014),vec3(.538,1.338,1.953),wet?.786:.31);
    ALBEDO=mix(dye.rgb,edge,layer<.74?.41:.841);
    ALPHA=clamp(dye.a*c*energy,0.,1.);
}
