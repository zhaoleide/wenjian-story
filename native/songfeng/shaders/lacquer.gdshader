shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, fog_disabled, specular_disabled;
uniform vec3 local_tint=vec3(1.);
uniform sampler2D court: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D silk: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dusk=0.0;
uniform float camera_space=0.;
uniform vec3 spirit_light=vec3(0.);
uniform vec3 surge=vec3(0.);
uniform float ember=0.0;
uniform vec3 aura;
uniform vec3 origin;

varying vec3 pos;
varying vec3 world_n;
varying flat float brush;
varying float occ;
varying float haze;
varying float metal;
varying float skin;
varying vec3 view_dir;


void vertex(){
    pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX * NORMAL);
    brush=floor(UV2.x*16.+.5);
    occ=1.-UV2.y;
    if(brush==11.){
        VERTEX.x+=.058*sin(pos.x*1.59+TIME*1.97+pos.z)*UV.x;
        VERTEX.z+=.03*cos(pos.z*1.44+TIME*.93+pos.x)*UV.x;
    }
    if(brush==9.){
        VERTEX.z+=.077*sin(pos.x*1.59+TIME*2.2+pos.y*2.27)*(1.-smoothstep(-.32,2.,pos.y));
    }
    view_dir=CAMERA_POSITION_WORLD-pos;
    float dist=length(view_dir);
    haze=clamp(1.-exp(-max(0.,dist-5.)*(.0038+.0071*smoothstep(18.,86.,dist))),0.,.961);
    metal=brush==1.?1.:brush==6.?.78:brush==4.?.32:0.;
    skin=(brush==0. || brush==12.)?1.:0.;
}
float hash(vec2 p) {
    vec3 p3=fract(vec3(p.xyx)*.1031);
    p3+=dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float valnoise(vec2 p){
    vec2 a=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),f.x),f.y);
}
void fragment(){
    float k=brush;
    vec3 mist=mix(vec3(.395,.59,.716),vec3(.036,.086,.154),dusk)*local_tint;
    if(camera_space>0. && pos.y>.117 && dot(pos.xz,pos.xz)>144. && length(view_dir)<camera_space) discard;
    vec3 eye=normalize(view_dir);
    vec3 normal=normalize(world_n);
    if(dot(normal,eye)<0.) normal=-normal;
    float f=clamp(dot(eye,normal),0.,1.);
    float rim=pow(1.-f,3.7);
    float sky=smoothstep(-.95,.82,normal.y);
    float above=clamp(pos.y*.163+.18,0.,1.);
    vec3 c = clamp(COLOR.rgb,vec3(.0),vec3(1.4));
    vec2 q=pos.xz+pos.y*vec2(.45,.37);
    vec2 tri=abs(fract(q*.253)*2.-1.);
    if(k==7.) {
        c=texture(court,UV).rgb*vec3(.917,1.021,1.08);
        vec3 grainy=texture(grain,tri*.472+vec2(.012)).rgb;
        c*=vec3(.793)+.848*grainy;
        c*=mix(.928,1.126,valnoise(q*.603));
    } else if (k==9.) {
        c*=texture(silk,UV).rgb*vec3(1.12,1.43,1.52);
    } else if(k==2. || k==10.) {
        vec2 p=pos.xz+vec2(1.,.641)*pos.y;
        vec3 rock=texture(grain,tri*.472+vec2(.012)).rgb;
        float n=valnoise(p*1.79)+.34*valnoise(p*13.75);
        c*=(.562+rock*1.122+.282*n);
        c*=1.-.19*smoothstep(0.,.85,-pos.y);
        if(k==10.) c*=vec3(.727,1.125,.446);
    } else if (k==3.) {
        vec2 wood=vec2(2.313*pos.y+q.x,50.22*(q.x-.413*q.y)-10.72*pos.y);
        float veins=valnoise(wood);
        float wear=valnoise(pos.xz*4.23+pos.y);
        c*=(.824+.191*veins+.144*wear);
        c*=mix(vec3(.819,.611,.628),vec3(1.07,.975,.904),smoothstep(.19,1.,above+sky*.3));
    } else if (k==14.) {
        // Rounded glazed tiles with staggered seams. Filter out subpixel rows.
        vec2 footprint=clamp(fwidth(UV),vec2(.006),vec2(1.));
        vec2 tile=fract(UV+vec2(.5,.047));
        float seam=abs(tile.x-.5);
        float detail=1.-smoothstep(.36,.951,max(footprint.x,footprint.y));
        float bevel=1.-smoothstep(.09,.32,seam);
        float line=1.-smoothstep(.002,.13+footprint.y,abs(tile.y-.5));
        float ridge=1.-smoothstep(.018,.08+footprint.x*.46,abs(tile.x-.414));
        float weather=valnoise(q*1.453);
        c*=mix(.746,1.146,weather)*mix(1.,.626+.715*bevel+.493*ridge-.178*line,detail);
        c+=vec3(.039,.062,.081)*ridge*detail*sky;
    } else if (k==4.) {
        float r=fract(UV.y*13.);
        c*=.971+.13*sin(r*6.28);
    } else if(k==1.){
        c*=mix(vec3(.722,.526,.41),vec3(1.02,1.09,1.116),smoothstep(-.38,.92,normal.y));
    }
    float contrast=mix(.66,1.,smoothstep(.013,.124,f));
    vec3 glow=vec3(0.);
    if(k==5.){
        if(spirit_light.g>0. && c.r<.49) c=spirit_light*max(c.b,c.g);
        glow=c*(2.16+ember*1.2+sin(TIME*2.44+pos.x*.15+pos.z*.049)*.098+dusk*.711);
        c*=.031;
    }
    if(k==13.){
        float side=abs(fract(UV.x)-.5)*2.;
        float top=abs(UV.y-.5)*2.;
        float thickness=clamp(fwidth(UV.x)*1.13,.033,.48);
        float horizontal=1.-smoothstep(.018,.049+thickness*.33,abs(top-.502));
        float bar=1.-smoothstep(.015,.058+thickness,abs(side-.051));
        float diamond=1.-smoothstep(.017,.047+thickness*.59,abs(side*.727+top*1.426-1.313));
        float frame=max(horizontal,max(.832*bar,.934*diamond));
        float broad=.5+.5*sin(pos.x*.914+pos.z*1.249+floor(pos.y*.41)*1.69);
        float lit=mix(.176,1.,smoothstep(.083,.568,broad));
        vec3 paper=mix(vec3(1.,.38,.071),vec3(1.,.724,.275),smoothstep(.0,.723,UV.y));
        glow=paper*lit*(1.-frame*.903)*(.474+.893*dusk)*(.751+.199*(1.-top));
        c=mix(vec3(.985,.587,.213),vec3(.13,.039,.027),frame);
    }
    if(k==6.) glow+=c*(.122+rim*.696);
    if(k==12.) glow+=c*.39;
    c*=mix(1.,contrast,skin*.79+metal*.33);
    vec3 bounce=mix(vec3(.192,.163,.189),vec3(.383,.451,.583),sky);
    vec3 spec=vec3(.23,.138,.082)*metal*sky*rim;
    vec3 gold=vec3(1.,.661,.292)*pow(max(0.,dot(normal,normalize(vec3(.58,.58,.57)+eye))),31.)*metal*.636;
    float edgeLight=max(0.,dot(normal,vec3(-.55,.34,-.61)));
    vec3 amb=(bounce*clamp(occ,.0,1.)*c+rim*edgeLight*vec3(.33,.144,.063)+spec+gold)*mix(1.,.95,dusk);
    amb*=mix(vec3(1.),vec3(.213,.303,.609),dusk);
    if(dusk>.0){
        float d=length(pos.xz);
        float radius=exp(-pow(abs(d-12.733)*.625,2.)*.587);
        float pool=pow(abs(sin(atan(pos.x,pos.z)*12.)),5.);
        amb+=dusk*(.242+.519*pool)*radius*c*vec3(1.1,.554,.198);
        amb+=dusk*.076*rim*vec3(.493,.677,.954);
    }
    vec3 offset=pos-origin;
    amb+=aura*(.071+.091*c)*max(.0,1.-dot(offset,offset)/18.)*sky;
    amb+=surge*(rim+.093);
    ALBEDO=clamp(c*clamp(occ,.0,1.)*(1.-haze),vec3(0.),vec3(1.65));
    EMISSION=clamp(mix(amb+glow,mist,haze),vec3(.0),vec3(3.));
}
void light(){
    float ndl=dot(normalize(NORMAL),LIGHT);
    float bands=mix(smoothstep(-.14,.31,ndl),max(ndl,0.),.405);
    float lit=mix(bands,smoothstep(.061,.24,ndl),skin*.44);
    DIFFUSE_LIGHT+=LIGHT_COLOR*(.31831*lit)*ATTENUATION;
}
