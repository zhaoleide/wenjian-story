shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;

// Concentric linework, eight outer trigrams and a pair of counter-rotating
// diamond borders. All the line widths are antialiased in screen space.
float stroke(float d, float w){
    return 1.-smoothstep(w*.48,w+min(.031,.68*fwidth(d)),abs(d));
}

void fragment(){
    vec2 p=UV*2.-1.;
    float r=length(p);
    float a=atan(p.y,p.x+.000001);
    float t=progress;
    float theta=a+t*.493;
    float sector=PI*.25;
    float j=mod(floor((theta+sector*.5)/sector),8.);
    float v=mod(theta+sector*.5,sector)-sector*.5;
    float u=abs(v);
    float line=stroke(r-.952,.0051)+.61*stroke(r-.931,.0027)+.66*stroke(r-.729,.0051);
    float dot0=stroke(length(vec2((v+.344)*.866,r-.835))-.028,.005);
    float row=floor((r-.769)/.048);
    float bars=stroke(r-(.789+clamp(row,.0,2.)*.048),.0104);
    float solid=mod(floor(j/exp2(row)),2.);
    bars*=1.-smoothstep(.159,.171,u);
    bars*=mix(smoothstep(.021,.029,u),1.,solid);
    float edge=r*cos(v);
    float diamond=abs(cos(a-.62*t))+abs(sin(a-.62*t));
    float other=abs(cos(a-.62*t+.7854))+abs(sin(a-.62*t+.7854));
    float lattice=stroke(r*diamond-.621,.0048)+stroke(r*other-.621,.0048);
    float spikes=stroke(edge-.663,.0039)*(.5+.38*cos(24.*theta));
    spikes+=stroke(abs(v)*.321+abs(r-.647)-.063,.0044);
    float heart=.67*stroke(r-.308,.0047)+.37*stroke(r-.331,.0036);
    float ring=.744*stroke(r-.895,.0063)*smoothstep(.69,.87,cos(64.*theta));
    float sweep=pow(max(.0,cos(4.*theta-13.7*t)),4.);
    float corona=exp(-16.*abs(r-.886));
    float surge=1.-smoothstep(.0,.237,abs(r-fract(2.87*t)));
    float start=1.-smoothstep(.0,.164,r-.126-t*7.71);
    float energy=(.62*line+dot0+bars+spikes+.376*lattice+heart+ring);
    vec3 color=mix(dye.rgb,vec3(1.592,1.402,.838),.23*line+.7*bars+.16*sweep);
    ALBEDO=color*(.937+.553*sweep+.369*surge);
    ALPHA=clamp(dye.a*start*(energy+.187*corona+.115*surge*(1.-smoothstep(.78,1.,r))),.0,1.);
}
