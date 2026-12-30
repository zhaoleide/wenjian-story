shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D crests : source_color, filter_linear_mipmap, repeat_disable;
instance uniform float stamp;
void vertex(){
    vec4 mid=MODELVIEW_MATRIX[3];
    vec2 size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
    mid.xy += VERTEX.xy*size*clamp(-mid.z*.097,1.,2.42);
    POSITION=PROJECTION_MATRIX*mid;
}
void fragment(){
    vec2 p=UV;
    p.x=(clamp(p.x,.006,.994)+stamp-1.)*.25;
    vec4 cell=texture(crests,p);
    ALBEDO=cell.rgb*1.676;
    ALPHA=cell.a;
}
