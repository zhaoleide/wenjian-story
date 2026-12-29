shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
void fragment() {
    // Thin ivory edge, dark central fuller, gilded quillons and moving reflection.
    float gold = COLOR.r;
    float white = COLOR.g;
    float line = smoothstep(.70,.965,abs(UV.x));
    float pulse = 1.-smoothstep(.0,.09,abs(UV.y-progress*1.51+.12));
    float inlay = 1.-smoothstep(.019,.091,abs(abs(UV.x)-.413));
    vec3 edge = vec3(2.18,2.03,1.62);
    vec3 base = (.086+.813*pow(abs(UV.x),1.37))*dye.rgb;
    base += vec3(.038,.137,.179)*step(.0,UV.x);
    base += inlay*vec3(1.09,.64,.254);
    vec3 color = mix(base,mix(vec3(.835,.266,.042),edge,line),gold);
    ALBEDO=mix(color,edge,clamp(white+line+.498*pulse,0.,1.));
    ALPHA=clamp(dye.a*(.91+.09*line),.0,1.);
}
