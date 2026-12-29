shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D foliage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float camera_space=0.;
uniform float dusk=0.;
varying vec3 p;
varying vec3 world_n;
void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX * NORMAL);
    VERTEX.x+=.063*sin(p.x*1.47+TIME*1.43+p.z+UV.y)*(.3+.7*UV.x);
    VERTEX.y+=.042*sin(p.z*1.94+TIME*1.73+p.y+UV.x*1.81);
}
void fragment(){
    if(camera_space>0. && distance(p,CAMERA_POSITION_WORLD)<camera_space) discard;
    vec4 leaf=texture(foliage,UV);
    if(leaf.a<.48) discard;
    float glow=max(0.,dot(-normalize(p-CAMERA_POSITION_WORLD),vec3(.79,-.31,.65)));
    float light=smoothstep(2.72,7.72,p.y);
    vec3 c=leaf.rgb*clamp(COLOR.rgb,vec3(0.),vec3(1.5))*vec3(1.085,1.02,.793);
    c*=mix(vec3(.415,.206,.249),vec3(1.573,1.68,1.052),light);
    c*=.734+.46*(1.-UV2.y);
    c+=vec3(.061,.007,.003)+vec3(.255,.066,.003)*glow*(1.-UV.y);
    float dist=distance(p,CAMERA_POSITION_WORLD);
    c*=mix(vec3(1.),vec3(.368,.303,.624),dusk);
    vec3 horizon=mix(vec3(.397,.571,.704),vec3(.033,.073,.159),dusk);
    ALBEDO=mix(clamp(c,vec3(.0),vec3(1.62)),horizon,clamp(1.-exp(-max(0.,dist-6.)*.0071),0.,.87));
}
