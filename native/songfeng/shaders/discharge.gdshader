shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform float gauge;
varying float seed;
varying float width;
varying float branch;

void vertex(){
    // Re-strike the channel without detaching a fork from its parent.
    float z = VERTEX.z;
    float n = floor(progress*5.91);
    float shift = .011*smoothstep(.0,.13,z)*(1.-smoothstep(.812,1.,z));
    VERTEX.xy += shift*vec2(sin(z*78.2+n*13.47),cos(z*52.71+n*7.65));
    vec4 world = MODEL_MATRIX*vec4(VERTEX,1.);
    vec3 axis = mat3(MODEL_MATRIX)*NORMAL;
    vec2 edge = (mat3(VIEW_MATRIX)*axis).xy;
    vec2 normal = vec2(-edge.y,edge.x)/max(.000001,length(edge));
    vec4 view = VIEW_MATRIX*world;
    float lift = smoothstep(8.,38.,-view.z);
    float w = gauge * (.264+.736*COLOR.r) * (1.+.677*lift);
    view.xy += normal*UV.x*max(w,.000891*(-view.z));
    POSITION = PROJECTION_MATRIX*view;
    width=COLOR.r;
    seed=COLOR.g;
    branch=1.-step(.98,COLOR.b);
}

void fragment(){
    float r=abs(UV.x);
    float beam=.065+.096*width;
    float soft=min(.245,.53*fwidth(UV.x));
    float filament=1.-smoothstep(.0,beam+soft,r);
    float inner=1.-smoothstep(.0,.36+soft,r);
    float halo=pow(max(.0,1.-r),3.);
    float t=progress;
    float flicker=.9+.10*sin(53.*t+6.*seed);
    float reach=1.-smoothstep(.13,.96,UV.y)*branch;
    float end=1.-smoothstep(.1,.894,t);
    float surge=(.58+.42*end)*flicker;
    vec3 fire=mix(.32*dye.rgb,1.84*dye.rgb,inner);
    ALBEDO = mix(fire,vec3(3.42,3.67,3.81),filament);
    ALPHA=clamp((.423*halo+.652*inner+1.5*filament)*dye.a*surge*(1.-.14*branch)*reach,.0,1.);
}
