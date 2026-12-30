shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
void vertex() {
    // Fold along the shoulders. The long primary feathers lag behind.
    float s = sign(VERTEX.x);
    if (COLOR.r > .5 && abs(VERTEX.x) > .165) {
        float x = abs(VERTEX.x)-.165;
        float a = .21 + .618 * sin(19.91 * progress - x * 1.432);
        VERTEX.xy = vec2(s*(.165+x*cos(a)),VERTEX.y+x*sin(a));
        VERTEX.z -= .046*x*cos(19.91*progress);
    }
}
void fragment() {
    vec3 paper = mix(vec3(.86,.55,.25),vec3(1.58,1.443,1.144),COLOR.g);
    vec3 ink = vec3(.011,.117,.156)+.19*dye.rgb*COLOR.g;
    float line=1.-smoothstep(.01,.067,abs(fract(7.*UV.x+UV.y+1.3*progress)-.5));
    vec3 paint=mix(paper,ink,COLOR.b);
    ALBEDO=paint+line*COLOR.r*.327*dye.rgb+(.15+.14*sin(progress*12.))*dye.rgb;
    ALPHA=dye.a;
}
