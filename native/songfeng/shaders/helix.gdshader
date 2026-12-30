shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform bool rush;
varying float tone;
void vertex(){
    float t=UV.y;
    tone=COLOR.r;
    float spin=progress*(rush?5.73:4.18);
    mat2 rot=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
    VERTEX.xy=rot*VERTEX.xy*(.69+progress*1.147);
    vec4 p=VIEW_MATRIX*MODEL_MATRIX*vec4(VERTEX,1.);
    vec2 tangent=(VIEW_MATRIX*MODEL_MATRIX[2]).xy;
    vec2 across=normalize(vec2(-tangent.y,tangent.x)+vec2(1.e-5));
    float width=(rush?.166:.079)*(.571+.427*sin(PI*t));
    p.xy+=across*UV.x*max(width,-.0019*p.z);
    POSITION=PROJECTION_MATRIX*p;
}
void fragment(){
    float t=UV.y;
    float x=abs(UV.x);
    float front=progress*(rush?1.88:2.92)-tone*.086;
    float tip=exp(-29.*abs(t-front));
    float pressure=exp(-4.*abs(t-front));
    float rise=1.-smoothstep(.02,.22,t-front);
    float line=1.-smoothstep(.018,.247+.327*fwidth(UV.x),x);
    float halo=pow(max(.0,1.-x),2.);
    vec3 tail=mix(dye.rgb,vec3(.457,1.086,1.49),tone);
    ALBEDO=tail*(.52+.93*pressure)+vec3(1.,1.11,1.46)*(.533*line+1.83*tip);
    ALPHA=dye.a*(.427*halo+.619*line)*(.72+.28*pressure)*rise;
}
