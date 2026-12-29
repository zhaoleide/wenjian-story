shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Embroidery from the hero's robes becomes a cut-paper stamp. Angular
// projection keeps the paper continuous across the lantern's 24 facets.
uniform sampler2D print_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float glow;
uniform float size;
varying vec3 pos;
varying float kind;
void vertex() {
    pos=VERTEX;
    kind=floor(UV2.x*16.+.5);
}
void fragment() {
    vec3 n=normalize(NORMAL);
    float facing=abs(dot(n,VIEW));
    vec3 rgb=COLOR.rgb;
    int brush=int(kind+.5);
    if(brush==5) {
        float angle=atan(pos.x,pos.z);
        float center_mask=1.-smoothstep(.19,.32,abs(pos.y));
        float band=.96+.04*sin(294.*pos.y);
        float sheen=pow(.5+.5*cos(angle*12.),4.);
        float heat=pow(1.-smoothstep(.0,.318,abs(pos.y+.087)),.85);
        vec3 paper=mix(vec3(.69,.035,.013),vec3(1.56,.296,.024),heat*.86+.14*center_mask);
        paper+=vec3(.241,.137,.018)*heat*sheen;
        float around=fract(angle*(2./3.141593)+.5)-.5;
        vec2 p=vec2(around*.54,-pos.y);
        vec3 stamp=texture(print_mask,vec2(.5,.717)+p*size).rgb;
        float cut=clamp(dot(stamp,vec3(.95,1.,.93)),.0,1.)*(1.-smoothstep(.141,.166,length(p)));
        paper=mix(paper,vec3(.381,.053,.021),cut);
        float edge=abs(length(p)-.175);
        paper=mix(paper,vec3(2.15,1.114,.394),1.-smoothstep(.002,.006,edge));
        rgb=paper*band*(.621+.433*facing)*glow;
    } else if(brush==1) {
        float shine=pow(max(.0,dot(n,normalize(VIEW+vec3(-.5,.54,-.1)))),11.);
        rgb=vec3(.661,.255,.037)*(.386+1.5*max(.0,n.y))+
            vec3(1.406,.881,.439)*(.17+shine+.272*(1.-facing));
    } else {
        rgb*=.675+.884*facing;
        rgb+=vec3(.137,.033,.01);
    }
    ALBEDO=rgb;
}
