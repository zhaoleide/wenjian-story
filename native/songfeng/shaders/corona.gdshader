shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 tint = vec4(.13,.58,1.,1.);
instance uniform float beat = 0.;
instance uniform float flame = 0.;
float rnd(float n){
    return fract(sin(mod(n,211.)*53.17)*1342.37);
}
float zig(float u,float shift){
    float i=floor(u);
    return mix(rnd(i+shift),rnd(i+shift+1.),fract(u))-.5;
}
void vertex(){
    VERTEX.y+=sin(UV.x*TAU*3.+beat*2.32)*.087;
}
void fragment(){
    float u=UV.x;
    float tick=floor(beat*11.);
    float bend=.51*zig(24.*u,tick)+.24*zig(58.*u,tick+44.);
    float strand=UV.y-.5-bend*.63;
    float d=abs(strand);
    float glow=1.-smoothstep(.0,.157,d);
    float narrow=clamp(fwidth(strand)*.51,.009,.062);
    float core=1.-smoothstep(.0,.019+narrow,d);
    float second=abs(strand+sin(u*48.-beat*11.)*.147);
    float fork=(1.-smoothstep(.0,narrow+.012,second))*.517;
    float energy=pow(.5+.5*cos(u*TAU*3.+beat*2.1),1.6);
    float alpha=.316*glow+core+fork;
    vec3 rgb=mix(tint.rgb*1.49,vec3(2.45,2.8,3.2),core);
    if(flame>.5){
        float arc=.49+.49*sin(13.*TAU*u+beat*4.);
        float top=.456+.196*arc+.483*bend;
        float blaze=smoothstep(.03,.52,UV.y)*(1.-smoothstep(.03,top+.3,UV.y));
        rgb=mix(tint.rgb*1.6,vec3(2.72,1.137,.32),glow);
        alpha=blaze+.386*glow+.27*core;
    }
    ALBEDO=rgb;
    ALPHA=clamp(alpha*(.38+.62*energy)*tint.a,.0,1.);
}
