shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,fog_disabled,depth_draw_never,shadows_disabled;
uniform float clock;
uniform float power;
varying vec4 tone;
void vertex(){
    vec4 p=VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.);
    float d=length(p.xyz);
    p.xy+=VERTEX.xy*INSTANCE_CUSTOM.xy;
    float flicker=.895+.081*sin(clock*2.9+INSTANCE_CUSTOM.w*3.415);
    vec3 tint=mix(vec3(1.41,.426,.047),vec3(.019,.414,1.223),INSTANCE_CUSTOM.z);
    tone=vec4(tint,flicker*smoothstep(1.,5.,d)*(1.-smoothstep(77.,117.,d)));
    POSITION=PROJECTION_MATRIX*p;
}
void fragment(){
    vec2 p=UV*2.-1.;
    float d=length(p);
    float cloud=exp(-4.*d*d)*.127+exp(-14.*d*d)*.137;
    float crosslight=.13*exp(-19.*abs(p.y))*exp(-3.*p.x*p.x);
    ALBEDO=tone.rgb;
    ALPHA=power*tone.a*(cloud+crosslight)*(1.-smoothstep(.71,.99,d));
}
