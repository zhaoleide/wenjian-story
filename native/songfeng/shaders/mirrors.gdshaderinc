uniform sampler2D scene_color : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform int steps=14;
float hash21(vec2 xy) {
    vec3 p=fract(xy.xyx*.1031);
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float noise(vec2 x) {
    vec2 st=fract(x);
    vec2 f=floor(x);
    st=st*st*(3.-2.*st);
    return mix(mix(hash21(f),hash21(f+vec2(1.,0.)),st.x),
               mix(hash21(f+vec2(0.,1.)),hash21(f+1.),st.x),st.y);
}
float distance_at(vec2 uv, mat4 inv_proj) {
    float z=textureLod(scene_depth,uv,0.).r;
    vec4 p=inv_proj*vec4(uv*2.-1.,z,1.);
    return -p.z/p.w;
}

// March in view space, stopping on the first bank, tree or tile above the water.
// Blend to the painted sky at screen edges and when a nearer object hides the hit.
vec4 reflection(vec3 origin, vec3 ray, mat4 proj, mat4 inv_proj, float jitter) {
    vec4 hit=vec4(0.);
    float last=.0;
    for (int i=0; i<steps; i++) {
        float v=(float(i)+.59+jitter*.29)/float(steps);
        float stride=.033+v*(3.52+v*32.4);
        vec3 p=origin+ray*stride;
        vec4 q=proj*vec4(p,1.);
        vec2 uv=q.xy/q.w*.5+.5;
        vec2 edge=min(uv,1.-uv);
        float border=min(edge.x,edge.y);
        if(border<=0.) break;
        float scene=distance_at(uv,inv_proj);
        if(scene < -p.z) {
            if(scene < -origin.z-.162) break;
            for(int j=0; j<3; j++){
                float d=(last+stride)*.5;
                vec3 probe=origin+ray*d;
                vec4 clip=proj*vec4(probe,1.);
                vec2 sample_uv=clip.xy/clip.w*.5+.5;
                float delta=distance_at(sample_uv,inv_proj)+probe.z;
                if(delta<0.) {
                    stride=d;
                    uv=sample_uv;
                    p=probe;
                } else last=d;
            }
            float gap=abs(distance_at(uv,inv_proj)+p.z);
            float trust=(1.-smoothstep(.28,1.8+.08*stride,gap))*smoothstep(0.,.063,border);
            hit=vec4(textureLod(scene_color,uv,0.).rgb,trust);
            break;
        }
        last=stride;
    }
    return hit;
}
