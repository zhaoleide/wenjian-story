shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 glow;
uniform float clock;
uniform int pattern;
uniform sampler2D mist:filter_linear_mipmap,repeat_enable;
varying float d;
void vertex(){
    d=distance((MODEL_MATRIX*vec4(VERTEX,1.)).xyz,CAMERA_POSITION_WORLD);
}
void fragment(){
    float u=abs(UV.x-.5)*2.;
    float v=UV.y;
    float t=clock;
    float mask=.0;
    float k=.0;
    float fade=1.-smoothstep(82.,230.,d);
    if(pattern==0){
        // Wind lane. Staggered pairs of chevrons point downwind.
        float z=abs(fract(v*.174-t*1.751+u*.264)-.5);
        float wave=.5+.5*sin(v*1.723-t*11.421+u*.76);
        float edge=1.-smoothstep(.01,.041,abs(u-.896+.024*wave));
        float tracer=1.-smoothstep(.008,.08,z);
        float inner=1.-smoothstep(.52,.82,u);
        mask=.433*edge*(.59+.45*wave)+inner*tracer*.731+.042*inner;
        k=tracer*inner*.71;
    }else if(pattern==1){
        // Waterfall, fine filaments falling at different speeds.
        vec2 q=vec2(UV.x*.26,.149*v-.318*t);
        vec3 g=texture(mist,q*vec2(1.687,.183)).rgb;
        vec3 r=texture(mist,q*vec2(1.146,.327)+g.r*.021+vec2(.073,-t*.194)).rgb;
        float tail=1.-smoothstep(.391,.993,v);
        float soft=1.-smoothstep(.38,1.,u+g.r*.184);
        mask=tail*soft*(.256+g.r*.458+r.g*.529);
        k=tail*(.43*g.r+.517*r.g);
    }else if(pattern==3){
        // A narrow column of rising golden threads follows the active point.
        float a=UV.x*TAU;
        float strip=sin(a*8.+.692*t+v*.793);
        float run=1.-smoothstep(.06,.21,abs(fract(v+clock*.76)-.5));
        float lines=pow(max(.0,strip),18.);
        float falloff=smoothstep(.07,.93,v);
        mask=falloff*(.142+.38*lines+.337*run);
        k=.89*lines+.354*run;
    }else{
        // Counter sigil. A thin bright outside band stays visible between foes.
        vec2 a=UV-.5;
        float r=length(a)*2.;
        float theta=atan(a.x,a.y);
        float petal=sin(8.*theta+2.*clock);
        float outer=1.-smoothstep(.023,.059,abs(r-.875));
        float tracer=1.-smoothstep(.009,.045,abs(r-.593-.113*petal));
        k=outer+.56*tracer;
        mask=k+.29*(1.-smoothstep(.727,1.,r))+.24*pow(1.-min(r,1.),2.);
    }
    ALBEDO=mix(glow,vec3(1.17,1.214,1.16),k*.754);
    ALPHA=fade*clamp(mask,.0,1.);
}
