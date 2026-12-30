shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform float period;
varying float clear;
void vertex(){
    float v=UV.y;
    float pulse=fract(progress*1.649/period);
    VERTEX.y*=.81+.19*(1.-smoothstep(.07,.62,pulse));
    VERTEX.xz*=1.-.069*v*v;
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    clear=mix(.416,1.,smoothstep(-.3,.17,dot(normalize(p-MODEL_MATRIX[3].xyz),normalize(p-CAMERA_POSITION_WORLD))));
}
float line(float x,float w) {
    return 1.-smoothstep(w*.41,w+min(.047,fwidth(x)*.516),abs(x));
}
void fragment(){
    float sweep=progress*1.649/period;
    float beat=fract(sweep);
    float pulse=1.-smoothstep(.003,.63,beat);
    float x=UV.x*8.+.5;
    float u=fract(x)-.5;
    float v=UV.y;
    float curl=.114+.112*pow(abs(cos(PI*x)),2.);
    float ripple=.022*sin(x*9.424+progress*21.);
    float base=line(v-.063,.008)+.52*line(v-.104,.005);
    base+=.871*line(v-curl-ripple,.007)+.51*line(v-curl*.709+ripple,.006);
    float rod=exp(-72.*abs(u))*(1.-smoothstep(.22,.91,v));
    float seal=abs(u)*2.64+abs(v-.481);
    float gem=line(seal-.267,.014)+.739*line(seal-.217,.007);
    float core=1.-smoothstep(.009,.09,seal);
    float zig=line(u-.027*sign(v-.479)-.069*sin((v-.477)*18.),.005)*step(seal,.138);
    float arc=pow(max(.0,cos((u+v*.133)*31.416)),3.);
    float hum=arc*exp(-v*4.6);
    float ascension=line(v-beat*.694,.039)*exp(-4.*v);
    vec3 gold=vec3(1.43,.728,.235)*(gem+zig);
    vec3 c=dye.rgb*(.38*hum+.439*ascension+base*.72+.646*rod)+gold*.714+vec3(1.32,1.38,1.617)*(core+.22*rod+.16*base);
    ALBEDO=c*(.86+.619*pulse);
    ALPHA=dye.a*clear*(1.-smoothstep(.651,.987,v));
}
