shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform vec4 dye=vec4(.31,.72,1.,1.);
instance uniform float clock=0.;
instance uniform float charge=0.;
instance uniform float strand=0.;

void vertex(){
    if(strand>.5){
        float f=sin(PI*UV.y);
        float a=UV.y*12.3+clock*4.167;
        VERTEX.xz+=f*(vec2(sin(a),cos(a))*.061+vec2(.0,.14));
    }
}

float line(float x,float width){
    return 1.-smoothstep(width*.32,width+max(.002,fwidth(x)),abs(x));
}

void fragment(){
    vec3 tint=dye.rgb;
    float mask;
    if(strand>.5){
        float pulse=pow(.5+.5*cos(UV.y*28.+clock*12.),5.);
        mask=.371+pulse*.704;
        tint+=vec3(.55,.47,.313)*pulse;
    }else{
        float a=(UV.x+clock*.036)*TAU;
        float v=1.-UV.y;
        float wave=sin(a*8.+clock*2.)*.048;
        float edge=line(v-.16-wave,.011)+line(v-.847+wave,.008);
        vec2 r=vec2(fract(16.*UV.x+clock*.832)-.5,(v-.5)*1.26);
        float tile=abs(r.x)+abs(r.y);
        float gem=line(tile-.26,.019);
        float flare=1.-smoothstep(.014,.145,length(r));
        float drift=pow(.5+.5*cos(a*5.+clock*2.),4.);
        float net=line(fract(UV.x*32.-clock*.31+v*3.)-.5,.018)*.23;
        float lower=pow(1.-v,3.52)*(.3+drift*.29);
        mask=(edge*.77+gem*.73+flare+net+lower+.063)*(.426+.418*charge);
        tint=mix(tint,vec3(1.64,1.3,.82),clamp(flare+edge*.56,0.,1.));
        mask*=smoothstep(.0,.073,v)*(1.-smoothstep(.91,1.,v));
    }
    ALBEDO=tint;
    ALPHA=clamp(mask,.0,1.);
}
