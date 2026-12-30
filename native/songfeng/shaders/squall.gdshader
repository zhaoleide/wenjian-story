shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float clock;
uniform float lightning;
uniform float strength;
varying float weight;

void vertex(){
    // Wrap world positions, not screen UVs, so rain has parallax even mid-dodge.
    vec3 span=vec3(39.,24.,39.);
    float seed=INSTANCE_CUSTOM.w;
    float gust=sin(clock*1.18+3.*seed);
    vec3 wind=vec3(-3.27-.8*gust,-16.2-6.9*seed,1.27);
    vec3 shift=vec3(-3.27,wind.y,1.27)*clock+vec3(.68*cos(clock*1.18+3.*seed),0.,0.);
    vec3 p=mod(INSTANCE_CUSTOM.xyz*span+shift-CAMERA_POSITION_WORLD,span)-span*.5;
    float d=length(p);
    float body=mix(.19,.58,seed);
    vec3 axis=normalize(wind);
    vec3 side=normalize(cross(axis,p)+vec3(1.e-5));
    p+=axis*VERTEX.y*body+side*VERTEX.x*(.006+.00133*d);
    VERTEX=p;
    weight=(.106+.277*seed)*smoothstep(.95,3.7,d)*(1.-smoothstep(10.,19.3,d));
}

void fragment(){
    float line=1.-smoothstep(.11,.49,abs(UV.x-.5));
    float drop=line*smoothstep(.0,.48,UV.y)*(1.-smoothstep(.76,1.,UV.y));
    ALBEDO=vec3(.38,.709,1.13)+lightning*vec3(.49,.62,.83);
    ALPHA=drop*strength*weight;
}
