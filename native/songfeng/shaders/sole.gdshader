shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock;
uniform int zone;
uniform float dusk;
varying vec3 sole;
void vertex(){
    sole=INSTANCE_CUSTOM.xyz;
}
float imprint(vec2 q) {
    q.x+=.034*sin(14.*q.y);
    float toe=length(vec2(q.x+.011,q.y+.074)/vec2(.081,.132));
    float heel=length(vec2(q.x-.026,q.y-.107)/vec2(.071,.083));
    return min(toe,heel);
}
void fragment(){
    vec2 p=(UV-.5)*vec2(1.17*sole.z,1.17);
    float age=clamp((clock-sole.x)/max(.1,sole.y),.0,1.);
    float a=imprint(p);
    float fade=1.-smoothstep(.14,1.,age);
    float pressed=1.-smoothstep(.72,1.109,a);
    float rim=1.-smoothstep(.013,.211,abs(a-1.06));
    vec3 paint=vec3(.056,.031,.037);
    float coverage=.41*pressed;
    if(zone==7 || zone==2){
        float r=length(p);
        float wave=1.-smoothstep(.0,.024,abs(r-.041-.517*sqrt(age)));
        wave+=.6*(1.-smoothstep(.0,.014,abs(r-.022-.319*age)));
        paint=mix(vec3(.028,.081,.111),vec3(.349,.726,.931),min(wave,1.));
        coverage=.31*pressed+.51*wave;
    }else if(zone==8){
        float creases=smoothstep(.31,.79,sin(129.*p.y+abs(p.x)*51.));
        paint=mix(vec3(.084,.231,.372)+.061*creases,vec3(.959,.997,1.13),rim);
        coverage=.681*pressed+.484*rim;
    }else if(zone==9){
        paint+=vec3(1.115,.171,.012)*rim*(1.-smoothstep(.0,.25,age));
        coverage=.592*pressed+.451*rim;
    }else if(zone==6){
        float petals=1.-smoothstep(.0,.024,abs(length(p)-.106-.276*sqrt(age))+.117*(.5+.5*cos(9.*atan(p.y,p.x)+5.*age)));
        paint=mix(paint,vec3(.987,.394,.549),petals);
        coverage+=.731*petals;
    }
    ALBEDO=paint*mix(vec3(1.),vec3(.227,.348,.537),dusk);
    ALPHA=clamp(coverage*fade,.0,1.);
}
