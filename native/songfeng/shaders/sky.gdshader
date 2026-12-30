shader_type sky;
uniform vec3 mist = vec3(.615,.769,.853);
uniform sampler2D range_map : source_color, filter_linear_mipmap, repeat_disable;
uniform float dusk=0.;
uniform vec3 local_tint=vec3(1.);
uniform float storm;
uniform float clock;
uniform bool abyss;
uniform float lightning;
float value(vec2 p) {
    vec3 s=fract(p.xyx*vec3(.1031,.103,.0973));
    s+=dot(s,s.yzx+33.33);
    return fract((s.x+s.y)*s.z);
}
float noise2(vec2 p) {
    vec2 a=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(value(a),value(a+vec2(1.,0.)),f.x),mix(value(a+vec2(0.,1.)),value(a+1.),f.x),f.y);
}
float billow(vec2 p) {
    mat2 warp=mat2(vec2(1.612,-1.223),vec2(1.223,1.612));
    float weight=.511;
    float sum=.0;
    for (int i=0;i<6;i++) {
        sum+=noise2(p)*weight;
        p=warp*p;
        weight*=.497;
    }
    return sum;
}
vec3 cyclone(vec3 ray,vec3 ridges) {
    float up=max(ray.y,0.);
    vec2 p=ray.xz/(up+.186);
    vec2 drift=vec2(.023,-.039)*clock;
    vec2 uv=p*.944+drift;
    float low=billow(uv);
    float crest=billow(uv*1.61+vec2(low,-low)*1.49+.54*drift);
    float cover=smoothstep(.341,.667,.34*low+.66*crest);
    float beam=pow(max(0.,dot(ray,normalize(vec3(-.397,.337,-.91)))),14.);
    float rim=1.-smoothstep(.02,.26,abs(crest-.419));
    vec3 open=vec3(.117,.24,.432)+vec3(.641,.906,1.43)*beam;
    vec3 bank=mix(vec3(.091,.174,.309),vec3(.006,.014,.048),min(1.,cover+.33*up));
    vec3 c=mix(open,bank,cover)+rim*beam*vec3(.16,.35,.61);
    c+=vec3(.76,.641,1.)*lightning*(.07+rim*.25+.61*beam);
    c*=1.-.39*dusk;
    c=mix(c,vec3(.016,.023,.088)*(.62+1.14*low)+vec3(.123,.156,.313)*rim*(.11+lightning),abyss?.83:0.);
    vec3 far=ridges*vec3(.218,.366,.667)+vec3(.019,.032,.061);
    return mix(far,c,smoothstep(.042,.376,up+low*.087));
}
float random21(vec2 p){
    return fract(53.415*fract(dot(p,vec2(.06711056,.00583715))));
}
void sky(){
    vec3 ray=normalize(EYEDIR);
    float x=abs(fract(atan(ray.x,-ray.z)/PI+.304)*2.-1.);
    float y=clamp(.696-ray.y*1.37,.003,.997);
    vec3 tint=texture(range_map,vec2(x,y)).rgb;
    vec3 horizon=mix(mist*.869,vec3(.036,.086,.149),dusk);
    float light=smoothstep(.072,.925,ray.y);
    vec3 sunset=vec3(.997,.748,.441);
    vec3 dir=normalize(vec3(-.39,.291,-.932));
    float separation=distance(ray,dir);
    float halo=exp(-separation*4.613)+.357*exp(-separation*12.27);
    float body=1.-smoothstep(.0434,.0456,separation);
    vec3 sky_tint=mix(tint,vec3(.059,.239,.39),smoothstep(.399,.889,ray.y));
    sky_tint*=vec3(.884,.961,1.032);
    sky_tint+=sunset*(.353*halo+.955*body);
    float lum=dot(tint,vec3(.213,.715,.072));
    vec3 blue=mix(vec3(.054,.142,.239),vec3(.004,.009,.043),smoothstep(.155,.56,ray.y));
    vec3 night=blue*(.21+lum*.915)+vec3(.031,.036,.104)*lum;
    vec2 grid=ray.xz/(1.+ray.y*.86)*611.;
    vec2 st=fract(grid)-.5;
    float seed=random21(floor(grid));
    float glint=(1.-smoothstep(.026,.272,length(st)))*smoothstep(.993714,1.,seed);
    night+=vec3(.564,.863,1.23)*(halo*.33+body*1.64+glint*light);
    vec3 high=mix(sky_tint,night,dusk);
    vec3 sky_color=mix(horizon,high,smoothstep(-.021,.127,ray.y))*local_tint;
    if (storm>.001) {
        sky_color=mix(sky_color,cyclone(ray,tint),storm);
    }
    COLOR=sky_color;
}
