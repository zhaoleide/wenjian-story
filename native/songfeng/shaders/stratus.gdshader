shader_type sky;
// The upper layers drift independently. Below the platforms trace through
// several heights of billowing mist so a sword flight has real parallax.
uniform sampler2D nimbus: filter_linear_mipmap,repeat_enable;
uniform float clock;
uniform float night;
uniform float flash;
uniform vec3 observer;
uniform vec3 skyline;
uniform int province;
uniform int samples_count=10;

float noise1(vec2 p){return textureLod(nimbus,p,0.).r;}
float spokes(vec2 uv,float n){
    float a=atan(uv.y,uv.x)*n;
    return pow(.5+.5*sin(a),6.);
}
float loop_ink(float d,float r,float width){
    return 1.-smoothstep(width*.36,width,abs(d-r));
}
vec3 upper(vec3 v,vec3 sun){
    float h=max(.0,v.y);
    float d=length(v-sun);
    vec2 p=v.xz/(h+.071);
    float beam=exp(-d*3.9);
    vec3 zenith=province==0?vec3(.02,.18,.51):province==1?vec3(.077,.066,.317):vec3(.008,.021,.106);
    zenith=mix(zenith,vec3(.004,.011,.052),night*.96);
    vec3 c=mix(skyline,zenith,smoothstep(.014,.921,pow(h,.721)));
    vec3 fire=province==0?vec3(.94,.464,.171):province==1?vec3(.833,.586,1.2):vec3(.271,.743,1.2);
    fire=mix(fire,vec3(.447,.647,1.19),night);
    float wind=.00167*clock;
    vec2 q=vec2(.059,.106)*p+observer.xz*.00014+vec2(wind,0.);
    vec3 tex=textureLod(nimbus,q,1.).rgb;
    float veil=noise1(q*1.28+tex.g*.17)+tex.r*.379;
    float light=clamp(2.43*tex.g-.763,.0,1.);
    float clouds=smoothstep(.628,.92,veil)*.87;
    vec3 pearl=mix(vec3(.908,.941,1.04),vec3(.249,.376,.649),night);
    if(province==1)pearl*=vec3(.859,.71,.982);
    if(province==2)pearl*=vec3(.282,.396,.627);
    vec3 vapour=mix(c*.73,pearl*1.07,.52+light*.48);
    c=mix(c,vapour,clouds*smoothstep(.0,.124,h));
    c+=fire*beam*(.251+.184*light);
    vec2 local=vec2(dot(v,normalize(cross(sun,vec3(0.,1.,0.)))),v.y-sun.y);
    float radius=province==1?.091:province==2?.068:.058;
    float rim=loop_ink(d,radius*1.467,.002)+loop_ink(d,radius*1.568,.00096);
    float ring=loop_ink(d,radius*2.76,.00126);
    ring+=loop_ink(d,radius*2.847,.011)*spokes(local,96.);
    float disc=1.-smoothstep(radius-.0014,radius+.001,d);
    float corona=pow(max(.0,dot(sun,v)),47.)*(.193+.271*spokes(local,17.)+.122*spokes(local,31.));
    if(province==2){
        float swirl=atan(local.y,local.x)+d*7.52-clock*.057;
        float spiral=noise1(vec2(cos(swirl),sin(swirl))*d*.423+vec2(.51,.167));
        c=mix(c,c*vec3(.21,.37,.708),smoothstep(.433,.7,spiral)*smoothstep(.051,.17,d));
        c+=fire*(.53+flash*.57)*loop_ink(d,radius*1.01,.017);
        c=mix(c,vec3(.025,.044,.176),disc*.866);
        c+=vec3(.24,.352,.521)*flash*(.159+.811*light)*(.226+.83*beam);
    }else{
        c+=fire*(.309*exp(-d*8.51)+.46*rim+.232*ring+corona);
        vec3 body=mix(vec3(2.52,1.738,.991),vec3(1.45,1.92,2.29),night);
        if(province==1)body=vec3(1.66,1.923,2.11)*(.783+noise1(local*.757+.813)*.39);
        c=mix(c,body,disc);
    }
    vec2 coord=vec2(atan(v.z,v.x),v.y)*vec2(173.,95.);
    float salt=fract(sin(dot(floor(coord),vec2(21.74,15.93)))*4417.);
    float stars=step(.988,salt)*max(0.,1.-length(fract(coord)-.5)*5.66);
    c+=vec3(.871,1.,1.48)*stars*(night+.76*float(province>0))*(.731+.34*cos(2.*clock+salt*514.));
    return mix(skyline,c,smoothstep(-.033,.076,h));
}

vec3 bank(vec3 v,vec3 sun){
    vec3 low=province==0?vec3(.249,.448,.607):province==1?vec3(.171,.139,.439):vec3(.029,.081,.202);
    vec3 crest=province==0?vec3(1.062,1.027,1.046):province==1?vec3(1.004,.729,1.016):vec3(.419,.632,.837);
    float fill=.0;
    vec3 c=vec3(.0);
    float altitude=observer.y+32.;
    float facing=clamp(dot(v.xz,sun.xz),.0,1.);
    float depth=max(.025,-v.y);
    float offset=clock*.00277;
    float scale=1./float(samples_count);
    float mip=clamp(log2(1.+.83/depth)-.713,0.,4.7);
    for(int i=0;i<18;i++){
        if(i>=samples_count || fill>.995)break;
        float t=(float(i)+.39)*scale;
        vec2 p=(observer.xz+v.xz*(altitude+t*21.)/depth)*.00467+vec2(offset,0.);
        vec3 grain=textureLod(nimbus,p+textureLod(nimbus,p*.43,mip).rg*.119,mip).rgb;
        float shadow=textureLod(nimbus,p+sun.xz*.027,mip).r;
        float ridge=grain.r*.903+grain.g*.291+.142*grain.b;
        float fog=smoothstep(-.11,.33,ridge+t-.96);
        float k=fog*min(1.,6.97*scale)*(1.-fill);
        float halo=.218*grain.b+.244*facing*grain.g;
        float light=clamp(.58-1.11*(shadow-grain.r)+halo-t*.65,.03,1.);
        vec3 color=mix(low,crest,light);
        color+=max(.0,grain.g-.673)*.47*vec3(1.,.883,.629);
        c+=color*k;
        fill+=k;
    }
    c+=low*(1.-fill);
    c=mix(c,c*vec3(.137,.221,.406),night*.889);
    c+=vec3(.45,.642,1.)*flash*.373;
    return mix(skyline,c,smoothstep(.008,.286,-v.y));
}

void sky(){
    vec3 v=normalize(EYEDIR);
    vec3 sun=normalize(vec3(province==1?.23:-.307,.167,-1.));
    if(AT_CUBEMAP_PASS){COLOR=skyline;}
    else{COLOR=v.y>0.?upper(v,sun):bank(v,sun);}
}
