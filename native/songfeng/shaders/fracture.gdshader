shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
void fragment(){
    float t=progress;
    float radius=UV.x;
    float head=1.-pow(1.-clamp(t*2.66,.0,1.),3.8);
    float edge=abs(UV.y);
    float alpha=.0;
    vec3 c=dye.rgb;
    if(COLOR.r>.5){
        float mark=radius-head;
        float sweep=1.-smoothstep(.005,.071,abs(mark));
        float thin=1.-smoothstep(.0,.013,abs(mark+.086));
        float ripple=1.-smoothstep(.0,.183,abs(mark+.14));
        alpha=(.491*sweep+.138*ripple+.564*thin)*(1.-smoothstep(.116,.367,t));
        c=mix(c,vec3(2.21,1.82,1.39),thin+.38*sweep);
    }else{
        float show=1.-smoothstep(head-.046,head+.039,radius*.911);
        float rim=1.-smoothstep(.633,.99,edge);
        float core=1.-smoothstep(.0,.436,max(.0,edge-.062));
        float heat=(1.-smoothstep(.069,.765,t))*(.796+.204*sin(27.*radius+COLOR.g*9.));
        c=mix(vec3(.029,.012,.018),dye.rgb*1.97,heat*core);
        c+=vec3(1.32,.788,.196)*pow(core,8.)*heat;
        alpha=rim*show*.971*(1.-smoothstep(.71,1.,radius));
    }
    ALBEDO=c;
    ALPHA=dye.a*alpha;
}
