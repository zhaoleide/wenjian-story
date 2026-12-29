shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float age=0.;
uniform float lift=0.;
varying float height;
varying float glow;
varying float fade;

void vertex(){
    height=VERTEX.y;
    float seed=INSTANCE_CUSTOM.x;
    float phase=fract(INSTANCE_CUSTOM.z+age*(.016+.012*seed));
    float rise=sin(seed*482.+age*.719);
    float scale=mix(.683,1.23,INSTANCE_CUSTOM.g);
    fade=smoothstep(.0,.075,phase)*(1.-smoothstep(.86,1.,phase));
    glow=1.+.18*rise+.121*sin(16.*age+seed*64.);
    VERTEX*=scale*fade;
    VERTEX.y+=phase*32.-1.4+.633*rise+lift*(1.2+seed*4.);
    VERTEX.x+=1.65*sin(age*.38+122.*seed)+.91*lift;
}

void fragment(){
    float metal=abs(height)>.265 ? 1. : 0.;
    float lit=pow(1.-smoothstep(.0,.336,abs(height+.121)),1.33);
    vec3 orange=vec3(1.711,.221,.076)*glow;
    vec3 paper=mix(orange,vec3(3.56,1.442,.449),lit);
    ALBEDO=mix(paper,vec3(.584,.154,.038),metal)*(.55+.45*fade);
}
