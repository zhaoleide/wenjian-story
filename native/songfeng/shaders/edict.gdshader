shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// One texture fetch for the original line art. Highlights chase the tips.
uniform sampler2D diagram : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform float gate;
void fragment() {
    vec2 q = UV * 2.0 - 1.0;
    float r = length(q);
    float a = atan(q.y, q.x + 0.00001);
    vec4 sample_ink = texture(diagram,UV);
    float etch = sample_ink.a;
    float glint = sample_ink.g;
    float fine = sample_ink.b;
    float stroke = sin(a * 4.0 + progress * 13.9 - r * 4.0);
    float chase = smoothstep(0.48,1.0,stroke);
    float halo = max(0.0,1.0-abs(r-.78)*4.5);
    float rush = 1.0-smoothstep(.01,.14,abs(r-fract(progress*1.7)));
    float mask = etch*(.83+glint*.25-fine*.32+chase*.44+rush*.23);
    float lit = (.019+.153*halo*halo+.026*chase)*smoothstep(.0,.58,r)*(1.0-smoothstep(.83,1.0,r));
    float reveal = 1.0-smoothstep(.0,.19,r-min(1.03,progress*5.64+.07));
    vec3 color = mix(dye.rgb,vec3(1.65,1.71,1.47),glint*.73+chase*.11);
    ALBEDO = color * (1.08+.46*chase+gate*.21);
    ALPHA = clamp((mask+lit)*dye.a*reveal,0.,1.);
}
