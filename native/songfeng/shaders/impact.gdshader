shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
varying flat float family;
varying flat float seed;
varying float life;

void vertex(){
    family=floor(COLOR.r*8.+.5);
    seed=COLOR.g;
    float t=clamp((progress-seed*.107)*1.17,.0,1.);
    life=t;
    float radius=.106+.894*(1.-pow(1.-t,3.17));
    VERTEX*=radius;
    if(family==2. || family==5.){
        VERTEX.y+=.274*sin(t*PI)-.673*t*t;
        float turn=(seed-.5)*t*(family==5.?2.14:.883);
        VERTEX.xz=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*VERTEX.xz;
    } else if(family==4.){
        VERTEX.y+=.322*t+.062*sin(t*8.+seed*9.);
        VERTEX.x+=t*.091*cos(seed*22.+7.*t);
    } else if(family==3.){
        VERTEX.xy*=.935+.112*sin(t*21.+seed);
    } else {
        VERTEX.y-=.471*t*t;
    }
}

void fragment(){
    float t=life;
    float w=abs(UV.y);
    float centre=1.-smoothstep(.0,.68,w);
    float end=1.-smoothstep(.69,1.,UV.x);
    float ease=smoothstep(.0,.073,t)*(1.-smoothstep(.32+.32*seed,1.,t));
    vec3 pearl=vec3(2.31,2.07,1.56);
    vec3 c=dye.rgb;
    float a=1.;
    if(family==2.){
        float edge=min(min(UV.x,UV.y),1.-UV.x-UV.y);
        float glint=1.-smoothstep(.0,.068+fwidth(edge),edge);
        float faceted=COLOR.b;
        c=mix(vec3(.038,.155,.434),dye.rgb,faceted);
        c=mix(c,vec3(.88,1.94,2.63),.592*glint+.39*faceted);
        a=.714+.23*glint;
    }else if(family==3.){
        c=mix(dye.rgb*1.47,vec3(1.98,2.01,2.55),centre);
        a=(.518+.482*centre)*(.753+.241*sin(24.*t+seed*12.));
    }else if(family==4.){
        float wick=1.-smoothstep(.04,.71,w+.681*UV.x-.115);
        c=mix(vec3(1.263,.032,.004),vec3(2.66,.716,.043),.733*centre+.227*end);
        c=mix(c,pearl,wick*.942);
        a=(.537+.332*centre)*end*(1.-smoothstep(.067,.733,t-UV.x));
    }else if(family==5. || family==1.){
        c=mix(c*.564,vec3(.83,1.874,1.373),.152+.71*centre+.127*COLOR.b);
        c=mix(c,pearl,smoothstep(.69,.91,w)*.831);
        a=.639+.222*centre;
    }else{
        float line=1.-smoothstep(.0,.23,w);
        c=mix(dye.rgb*1.48,pearl,.78*line+.19*centre);
        a=(.544+.456*centre)*smoothstep(.04,.28,UV.x+(1.-t)*.36);
    }
    ALBEDO=c;
    ALPHA=clamp(a*ease*dye.a,.0,.995);
}
