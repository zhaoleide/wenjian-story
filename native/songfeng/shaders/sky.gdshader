shader_type sky;
uniform vec3 mist = vec3(.615,.769,.853);
uniform sampler2D range_map : source_color, filter_linear_mipmap, repeat_disable;
uniform float dusk=0.;
uniform vec3 local_tint=vec3(1.);
uniform float storm;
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
    float flash=pow(max(.0,sin(TIME*.731+1.138)),37.)*pow(max(.0,sin(TIME*6.12)),6.);
    float bank=smoothstep(.071,.411,ray.y+.07*sin(ray.x*15.+TIME*.067));
    high=mix(high,vec3(.194,.147,.32)*(.47+.43*ray.y)+vec3(.43,.37,.72)*flash,storm*bank*.913);
    COLOR=mix(horizon,high,smoothstep(-.021,.127,ray.y))*local_tint;
}
