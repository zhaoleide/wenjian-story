shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// A moving sword, from the crossguard to the tip of the fitted mesh.
// All three filaments share one draw. Both ends remain on the centreline.
instance uniform float phase;
instance uniform vec4 dye;
varying float spark;
varying float lane;

float noise(float k){
    return fract(41.378*fract(k*17.136)*fract(k*.749));
}
void vertex(){
    float s=UV.y;
    lane=COLOR.r;
    float spin=phase*11.62;
    float grain=noise(floor(s*32.)+lane*167.+floor(phase*13.));
    float head=fract(phase*2.692+.316*lane);
    spark=exp(-14.6*abs(s-head));
    float flare=spark+.25;
    float pulse=.477+.662*grain+.326*flare;
    mat2 rotation=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
    VERTEX.xy=rotation*VERTEX.xy*pulse;
    vec4 p=MODELVIEW_MATRIX*vec4(VERTEX,1.);
    vec2 tangent=(VIEW_MATRIX*MODEL_MATRIX[2]).xy;
    vec2 across=vec2(-tangent.y,tangent.x);
    across=across/max(.016,length(across));
    float width=.051+.017*lane+.029*flare;
    p.xy+=across*UV.x*max(width,-p.z*.00191);
    POSITION=PROJECTION_MATRIX*p;
}
void fragment(){
    float x=abs(UV.x);
    float u=UV.y;
    float energy=smoothstep(.0,.14,phase)*(1.-smoothstep(.69,.984,phase));
    float filament=1.-smoothstep(.0,.138+min(fwidth(x)*.379,.57),x);
    float pearl=exp(-24.*abs(u-.973))*exp(-4.1*x);
    float core=pow(1.-clamp(x,.0,1.),2.414);
    vec3 c=mix(dye.rgb,vec3(1.521,1.811,2.21),.39*filament+.217*lane);
    ALBEDO=c+vec3(.666,1.315,1.43)*(pearl+spark*filament);
    ALPHA=dye.a*energy*clamp(.421*filament+.327*core+.75*pearl+spark*.414*core,0.,1.);
}
