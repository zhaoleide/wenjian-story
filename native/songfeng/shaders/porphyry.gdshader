shader_type spatial;
render_mode cull_disabled,ambient_light_disabled,fog_disabled,specular_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform sampler2D design: filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_map:filter_linear_mipmap,repeat_enable;
uniform vec3 gilt;
uniform vec3 base;
uniform vec3 enamel;
uniform vec3 glint;
uniform vec3 skyline;
uniform float night;
uniform float clock;
uniform float flash;
uniform bool span;
uniform int province;
uniform vec3 spark;
uniform vec3 source;
varying vec3 world;
varying vec2 disk;
varying float haze;
float strip(float x,float w,float feather){
    return 1.-smoothstep(w,w+feather,abs(x));
}
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    disk=UV*2.-1.;
    float d=haze_distance(distance(world,CAMERA_POSITION_WORLD));
    haze=min(.984,1.-exp(-max(0.,d-9.)*.0053));
    haze=mix(haze,1.,smoothstep(260.,444.,d));
}
void fragment(){
    vec2 p=world.xz;
    vec3 view=normalize(CAMERA_POSITION_WORLD-world);
    float a=span?abs(UV.x*2.-1.):length(disk);
    float pixel=clamp(fwidth(a)*.936,.000037,.04);
    vec3 tex=texture(grain,p*.187).rgb;
    vec3 grainy=texture(noise_map,p*.048).rgb;
    vec3 high=texture(noise_map,p*.183).rgb;
    vec3 sweep=texture(noise_map,p*.0072+vec2(clock*.0021,.033)).rgb;
    float broad=grainy.r*.243+sweep.g*.589+tex.b*.168;
    float light=clamp(.83+.71*tex.r+.273*high.b+.26*grainy.g,.48,1.35);
    vec3 stone=base*mix(.824,1.142,smoothstep(.18,.733,broad))*light;
    // Square insets meet differently sized perimeter courses.
    vec2 coord=p*.526;
    if(a>.672 && !span)coord=vec2(atan(disk.x,disk.y)*15.27887,a*18.);
    if(span)coord=UV*vec2(4.,1.);
    vec2 width0=clamp(fwidth(coord),vec2(.00001),vec2(.34));
    vec2 v=fract(coord);
    vec2 gap=min(v,1.-v);
    vec2 seam=1.-smoothstep(vec2(.0021),.0045+width0*.696,gap);
    float joined=mix(.28,1.,1.-smoothstep(.034,.284,length(width0)));
    float edge=max(seam.x,seam.y)*joined;
    vec2 bev=(1.-smoothstep(vec2(.0015),.0088+width0*.933,gap))*sign(.5-v);
    float cloud=smoothstep(.376,.777,sweep.r*.617+sweep.g*.383);
    float r=span?1.:a;
    float golden=.0;
    float jade=.0;
    vec3 inlay=vec3(.0);
    if(!span){
        float wheel=province==2?.404:.451;
        if(a<wheel)inlay=texture(design,disk/(2.*wheel)+.5).rgb;
        jade=clamp(inlay.r+strip(a-.702,.024,pixel)+strip(a-.949,.027,pixel),0.,1.);
        golden=strip(a-.659,.0014,pixel)+strip(a-.731,.0028,pixel)+strip(a-.909,.002,pixel)+strip(a-.983,.004,pixel);
        golden+=inlay.g*.89+inlay.b*.163;
        float rad=length(disk);
        float wind=sin(24.*atan(disk.x,disk.y)+.33)*.5+.5;
        float leaf=strip(abs(a-.583)-wind*.048,.002,pixel);
        golden+=leaf*.674;
    }else{
        jade=strip(a-.746,.042,pixel)+strip(a-.961,.031,pixel);
        golden=strip(a-.691,.012,pixel)+strip(a-.821,.011,pixel)+strip(a-.944,.018,pixel);
        float fret=abs(fract(UV.y*.36)-.5);
        golden+=strip(abs(a-.463)+.28*fret-.115,.0055,pixel);
    }
    float bevel=(bev.x+bev.y)*.052*(1.-edge);
    float vein=grainy.r+.16*high.b+.153*sin(sweep.g*12.+grainy.g*5.1);
    float cracks=.36*strip(vein-.626,.001,clamp(fwidth(vein)*.461,.001,.08))*(1.-smoothstep(.061,.27,fwidth(vein)));
    stone*=1.-.23*edge-.172*cracks;
    stone+=vec3(.81,.926,1.)*bevel;
    vec3 color=mix(stone,enamel*(.769+.431*grainy.r),min(.787,jade));
    float metal=clamp(golden*(.59+.41*high.g),0.,1.);
    color=mix(color,gilt*(.713+.44*grainy.b),metal);
    float d=distance(world,source);
    vec3 rim=glint*inlay.b*(.43+.134*cos(clock*1.513+a*33.));
    vec3 ambient=(.33*color+.029*base)*mix(vec3(.926,1.,1.12),vec3(.559,.624,1.),night);
    float fresnel=pow(max(.0,1.-abs(view.y)),3.81);
    vec3 spec=skyline*(.81+.381*grainy.r)*fresnel;
    ambient+=rim+spec*.467+spark*exp(-.236*d)*.48;
    float spot=pow(max(.0,dot(view,normalize(vec3(.316,.624,.74)))),24.);
    ambient+=gilt*metal*(.19+spot*.731+fresnel*.541);
    float level=1.-.169*cloud;
    ALBEDO=color*(1.-haze)*level;
    ROUGHNESS=.753-.47*metal;
    EMISSION=mix(ambient*level+glint*flash*.116,skyline,haze);
}
void light(){
    DIFFUSE_LIGHT+=LIGHT_COLOR*(.31831*max(0.,dot(normalize(NORMAL),LIGHT)))*ATTENUATION;
}
