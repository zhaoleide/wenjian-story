shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
varying float glow;
void vertex(){
    vec2 heading=2.*COLOR.rg-1.;
    float seed=COLOR.b;
    float t=clamp((progress-seed*.117)*1.13,.0,1.);
    float a=t*(3.+seed*8.);
    VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
    VERTEX*=1.-smoothstep(.62,1.,t);
    VERTEX.xz+=heading*(.16+seed*.241+(.63-.24*seed)*(1.-pow(1.-t,2.91)));
    VERTEX.y+=(.651+seed*.881)*t*(1.-t);
    glow=1.-smoothstep(.0,.59,t);
}
void fragment(){
    vec3 stone=mix(vec3(.039,.021,.028),vec3(.489,.375,.285),COLOR.a);
    ALBEDO=stone+glow*dye.rgb*(.21+2.31*pow(COLOR.a,3.));
    ALPHA=dye.a;
}
