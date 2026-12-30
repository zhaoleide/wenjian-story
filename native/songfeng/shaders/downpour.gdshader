shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
varying float front;
void vertex(){
    float v=UV.y;
    float t=progress;
    vec3 n=VERTEX;
    n.y=0.;
    vec3 ray=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    front=dot(normalize((MODEL_MATRIX*vec4(n,0.)).xyz),normalize(ray));
    float swell=.064+.108*v+.127*pow(1.-v,24.);
    swell+=.103*(1.-smoothstep(0.,.211,t));
    VERTEX.xz*=swell*(1.-.387*t);
    VERTEX.x+=v*(.229*sin(v*12.11+t*5.193)+.147*sin(33.17*v)+.076*cos(v*79.));
    VERTEX.z+=v*(.26*cos(v*15.21+t*2.3)+.096*cos(64.*v));
}
void fragment(){
    float a=TAU*UV.x;
    float v=UV.y;
    float t=progress;
    float ripple=.5+.5*cos(9.*a-7.38*v+t*12.+1.47*sin(21.*v+t*7.63));
    float spiral=pow(max(.0,ripple),6.);
    float surge=exp(-17.*abs(v-2.31*t));
    float root=exp(-12.*v);
    float bright=.113+.465*spiral+.156*surge+.119*root;
    float falloff=1.-smoothstep(.369,.973,v);
    vec3 center=vec3(1.26,1.46,1.783)*(.257+.71*max(.0,front));
    ALBEDO=dye.rgb*.51+center*.82;
    ALPHA=clamp(bright*falloff*(.741+.326*front)*dye.a*(1.-.823*t),0.,.91);
}
