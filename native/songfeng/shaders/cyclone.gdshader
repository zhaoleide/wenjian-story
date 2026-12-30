shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
varying float eye;
float seed(vec2 p){
    vec3 x=fract(p.xyx*vec3(.1041,.1041,.1073));
    x+=dot(x,x.zxy+33.61);
    return fract(x.z*(x.x+x.y));
}
float plume(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(seed(i),seed(i+vec2(1.,0.)),f.x),mix(seed(i+vec2(0.,1.)),seed(i+1.),f.x),f.y);
}
void vertex(){
    float r=UV.y;
    VERTEX.y+=.046*r*sin(18.84956*UV.x-progress*6.1+r*1.11);
    vec3 dir=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
    eye=1.-.86*smoothstep(.194,.684,normalize(dir).y);
}
void fragment(){
    float r=UV.y;
    float a=UV.x*TAU+1.94*r+1.73*progress;
    vec2 p=r*vec2(cos(a),sin(a));
    vec2 q=vec2(11.,-8.)+p*3.11;
    float n=.54*plume(q)+.277*plume(q*2.27)+.14*plume(q*5.2)+.093*plume(q*10.936);
    float heart=pow(max(.0,1.-r),6.);
    float rim=1.-smoothstep(.52,.967,r+.48*(n-.41));
    float curl=.5+.5*cos(6.*a+2.*sin(3.*a+r*2.7)+n*5.);
    float fissure=1.-smoothstep(.004,.033+fwidth(n),abs(n-.497));
    float bolt=pow(max(.0,curl),4.)*fissure;
    float flash=pow(max(.0,sin(progress*PI*3.66-.671)),6.);
    vec3 shell=mix(vec3(.005,.009,.036),dye.rgb*.172,smoothstep(.269,.724,n));
    vec3 charge=(dye.rgb*.858+vec3(.11,.34,.543))*(bolt*(.363+.728*flash)+.893*heart+.073*curl);
    float active=smoothstep(.012,.26,progress);
    ALBEDO=shell+charge*active;
    ALPHA=dye.a*eye*rim*clamp(.614+n*.38,0.,1.);
}
