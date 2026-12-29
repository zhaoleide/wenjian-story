shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 ink=vec4(1.,.38,.041,1.);
instance uniform float fill=0.;
instance uniform float rune=0.;
instance uniform float spin=0.;
float stroke(float n, float width) {
    return 1.-smoothstep(width,width+max(fwidth(n),.0021),abs(n));
}
void fragment() {
    vec2 p=(UV-.5)*2.08;
    float r=length(p);
    float a=atan(p.y,p.x)+spin;
    float edge=stroke(r-.983,.0119);
    float inner=stroke(r-.897,.0037);
    float dots=step(.128,cos(a*32.))*stroke(r-.933,.009);
    float core=stroke(r-.64-.119*cos(a*8.),.009);
    float arc=stroke(r-.47-.213*cos(a*8.),.007);
    float fine=stroke(r-.376-.079*cos(a*8.),.005);
    float petal=core+.73*arc+.42*fine+.25*stroke(r-.251,.008);
    float star=abs(fract(a*4./PI+.5)-.5);
    float marker=step(star*1.53,clamp((r-.758)*.69,.006,.099))*step(.721,r)*step(r,.926);
    float frame=edge+inner+.45*dots+marker;
    float warning=step(r,.972)*(.137+.163*fill+.118*pow(r,4.));
    float time_ring=stroke(r-fill*.925,.018)*.794;
    float line=frame+(1.-step(.5,rune))*time_ring+min(rune,1.)*.635*petal;
    if(rune>1.5) line=frame*.865+marker*.723;
    float amount=clamp(line+(rune<.5?warning:0.),0.,1.);
    ALBEDO=ink.rgb*(.548+.91*line);
    ALPHA=amount*ink.a;
}
