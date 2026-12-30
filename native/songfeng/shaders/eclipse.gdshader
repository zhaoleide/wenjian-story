shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,fog_disabled,depth_draw_never,shadows_disabled;
uniform float clock;
uniform float lightning;
uniform float wrath;
void fragment() {
    vec2 p=UV*2.-1.;
    float r=max(.0001,length(p));
    float a=atan(p.y,p.x);
    float t=clock;
    float swirl=a-r*3.+t*.24;
    float rays=pow(.5+.5*cos(swirl*16.+1.7*cos(a*5.+t*.29)),4.);
    float lens=exp(-9.*r)+.46*exp(-6.*r*r);
    float ring=exp(-36.*abs(r-.729))+.51*exp(-52.*abs(r-.583));
    float aurora=.53+.37*sin(swirl*8.-r*19.+t*.47);
    float flare=exp(-abs(p.y)*61.-p.x*p.x*3.74);
    float energy=lens*(.61+.387*rays)+ring*(.27+.117*aurora)+.078*aurora*(1.-smoothstep(.54,.87,r));
    vec3 tint=mix(vec3(.059,.586,1.197),vec3(.754,.161,1.326),wrath);
    ALBEDO=tint*energy+vec3(.51,1.27,2.76)*(.39*flare+.128*lens);
    ALPHA=clamp(.73+.177*lightning+.09*wrath,0.,1.);
}
