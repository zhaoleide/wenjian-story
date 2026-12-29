shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform float stroke;
void fragment(){
    vec2 q=abs(2.*UV-1.);
    float r=length(q);
    float aura=pow(max(.0,1.-r),2.916);
    float shine=1.-smoothstep(.0,.118,r);
    float mask=.469*aura;
    if(stroke<.5){
        float armX=pow(max(.0,1.-q.y*17.),2.)*pow(1.-q.x,1.45);
        float armY=pow(max(.0,1.-q.x*22.),2.)*pow(1.-q.y,1.96);
        mask+=.78*aura+armX+.71*armY+shine;
    } else if(stroke<1.5) {
        float strand=.5+.5*sin(q.x*101.+sin(UV.y*12.+progress*8.7));
        float core=1.-smoothstep(.0,.13,q.x);
        mask=(core+.486*strand*strand*pow(1.-q.x,2.29))*(1.-smoothstep(.0,.83,UV.y))*smoothstep(.0,.14,UV.y);
    } else {
        mask+=.126*aura;
    }
    ALBEDO=dye.rgb+shine*vec3(1.714,1.73,1.52)*float(stroke<.5);
    ALPHA=clamp(mask*dye.a,0.,1.);
}
