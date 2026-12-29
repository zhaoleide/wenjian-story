shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, fog_disabled, shadows_disabled;
uniform float life;
uniform vec3 silk;
void fragment(){
    float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
    float ripple=.5+.5*sin(VERTEX.y*78.+life*11.);
    ALBEDO=mix(silk,vec3(1.,1.54,1.67),pow(rim,3.));
    ALPHA=life*(.056+.395*rim*rim+.024*ripple);
}
