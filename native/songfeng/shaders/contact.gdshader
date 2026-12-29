shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform float density = 1.;
void fragment() {
    float r=length((UV-.5)*2.);
    ALBEDO=vec3(.011,.017,.027);
    ALPHA=(1.-smoothstep(.067,1.,r))*(.284+.246*(1.-smoothstep(.0,.437,r)))*density;
}
