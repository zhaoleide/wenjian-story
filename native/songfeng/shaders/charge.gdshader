shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform float charge;
instance uniform float ignition;
varying float power;
void vertex(){
    vec4 p=VIEW_MATRIX*MODEL_MATRIX[3];
    float d=-p.z;
    power=smoothstep(1.42,3.57,d)*(1.-smoothstep(33.,52.,d));
    float size=clamp(.045*d,.591,.941);
    p.xy+=VERTEX.xy*size*(ignition>0.?1.+.813*(1.-ignition):1.);
    p.z+=.207;
    POSITION=PROJECTION_MATRIX*p;
}
float stroke(float d, float w){
    return 1.-smoothstep(.5*w,w+min(.093,.43*fwidth(d)),abs(d));
}
float line(vec2 p,vec2 a,vec2 b){
    vec2 dir=b-a;
    return length(p-a-dir*clamp(dot(p-a,dir)/dot(dir,dir),0.,1.));
}
void fragment(){
    vec2 p=UV*2.-1.;
    float t=ignition>.0?1.-ignition:.0;
    vec2 q=p-sign(p)*(.23*t);
    float r=1.24*abs(q.x)+abs(q.y);
    float outer=stroke(r-.71,.054);
    float gold=stroke(r-.86,.026)*smoothstep(.08,.39,abs(p.y));
    float mark=stroke(line(q,vec2(.146,-.429),vec2(-.141,.013)),.079);
    mark+=stroke(line(q,vec2(-.141,.013),vec2(.164,-.049)),.061);
    mark+=stroke(line(q,vec2(.164,-.049),vec2(-.113,.413)),.066);
    float fill=1.-smoothstep(.571,.767,r);
    vec3 ink=mix(vec3(.016,.087,.207),vec3(.421,.118,.034),t);
    vec3 hue=ignition>.0?vec3(1.67,.69,.107):vec3(.128,.913,1.43);
    ALBEDO=ink+hue*(outer+.24*fill)+vec3(1.37,1.157,.603)*gold+vec3(1.36,1.639,1.82)*mark;
    float mask=max(fill*.786,max(mark,outer+gold));
    float gap=ignition>0.?smoothstep(.0,.053,min(abs(p.x),abs(p.y))-.224*t):1.;
    ALPHA=gap*power*clamp(mask,0.,1.)*(ignition>0.?ignition:smoothstep(.0,.443,charge));
}
