shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 tint=vec4(.22,.88,1.,1.);
instance uniform float style=0.;
instance uniform float phase=0.;
void fragment(){
    float x=clamp(UV.x,0.,1.);
    float y=clamp(UV.y,0.,1.);
    float mask=1.;
    vec3 rgb=tint.rgb;
    if(style<.5) {
        float ripple=sin(x*25.+phase*6.4)*.03;
        float outer=1.-smoothstep(.011,.083,abs(y-.822-ripple));
        float second=1.-smoothstep(.002,.027,abs(y-.962+ripple*.37));
        mask=(.473*smoothstep(.026,.88,y)+outer+.543*second)*(1.-smoothstep(.9,1.,y));
        mask*=pow(max(.0,sin(PI*x)),.43);
        rgb=mix(rgb*.677,vec3(1.32,1.287,1.058),outer*.939);
    } else if(style<1.5){
        mask=smoothstep(.031,.965,x)*(.169+y*.57+smoothstep(.874,.993,y)*.438);
        rgb=mix(rgb*.56,vec3(1.11,1.171,1.),pow(y,5.));
    } else if(style<2.5){
        float r=abs(y-.5)*2.;
        mask=(1.-smoothstep(.04,.996,r))*pow(max(0.,sin(PI*x)),.536);
        rgb+=vec3(.669,.745,.742)*(1.-smoothstep(.038,.23,r));
    } else if(style<3.5){
        float r=length(UV-.5)*2.;
        mask=pow(max(0.,1.-r),2.276);
    } else if(style<4.5){
        float d=abs(x-.5)*2.;
        mask=pow(1.-d,2.)*pow(1.-y,1.212);
        rgb+=vec3(.68)*pow(1.-d,14.);
    } else if(style<5.5){
        mask=.755+.245*y;
        rgb*=clamp(COLOR.rgb,vec3(.0),vec3(1.37));
    }
    ALBEDO=clamp(rgb,vec3(.0),vec3(2.));
    ALPHA=clamp(mask*tint.a,.0,1.);
}
