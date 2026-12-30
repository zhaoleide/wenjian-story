shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, fog_disabled, specular_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform float breeze = 0.;
uniform vec3 mist = vec3(.615,.769,.853);
uniform float storm;
uniform float lightning;
uniform vec3 local_tint=vec3(1.);
uniform sampler2D court: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D spring: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D silk: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dusk=0.0;
uniform float camera_space=0.;
uniform bool walkable=false;
uniform bool aether=false;
uniform vec3 spirit_light=vec3(0.);
uniform vec3 surge=vec3(0.);
uniform vec3 contact_glow=vec3(0.);
uniform float charge=0.;
uniform float scorch=0.;
uniform vec4 aspect=vec4(0.);
uniform bool creature=false;
uniform float resonance=0.;
uniform bool repousse=false;
uniform bool practice=false;
uniform float dissolve=0.;
varying vec3 grain_pos;
uniform float ember=0.0;
uniform vec3 aura;
uniform vec3 origin;

varying vec3 pos;
varying vec3 world_n;
varying flat float brush;
varying float occ;
uniform vec3 horizon=vec3(.422,.601,.666);
varying float haze;
varying float skyline;
varying float metal;
varying float skin;
varying vec3 view_dir;


void vertex(){
    grain_pos=VERTEX;
    pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX * NORMAL);
    brush=floor(UV2.x*16.+.5);
    occ=1.-UV2.y;
    if(brush==11.){
        float gust=UV.x>1.5?.36+1.11*UV.y:UV.x;
        VERTEX.x+=.058*sin(pos.x*1.59+breeze*1.97+pos.z)*gust;
        VERTEX.z+=.03*cos(pos.z*1.44+breeze*.93+pos.x)*gust;
    }
    if(brush==9.){
        if(storm>0.) {
            VERTEX.x+=storm*.561*sin(pos.x*1.57+pos.y*1.98+breeze*3.46)*UV.y;
            VERTEX.z+=storm*.499*cos(pos.y*1.97+breeze*3.46)*UV.y;
        }
        VERTEX.z+=.077*sin(pos.x*1.59+breeze*2.2+pos.y*2.27)*(1.-smoothstep(-.32,2.,pos.y));
    }
    view_dir=CAMERA_POSITION_WORLD-pos;
    float dist=haze_distance(length(view_dir));
    skyline=smoothstep(85.,171.,length(view_dir));
    float height=VERTEX.y;
    float boundary=1.-smoothstep(1.6,17.,height);
    float low=(.687+.283*sin(pos.x*.25+pos.z*.139+breeze*.077))*boundary;
    haze=clamp(1.-exp(-max(0.,dist-6.)*(.0031+.0059*smoothstep(17.,81.,dist)+.0052*low*smoothstep(16.,61.,dist))),0.,.959);
    if(aether){
        skyline=smoothstep(184.,420.,length(view_dir));
        haze=1.-exp(-max(.0,dist-10.)*.00337);
        haze=max(haze,1.-smoothstep(72.,109.,pos.y));
    }
    haze=mix(haze,1.,skyline);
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
    vec3 bank=mix(mist*.779,vec3(.031,.077,.15),dusk)*mix(vec3(1.),local_tint,.743);
    if(!walkable && camera_space>0. && pos.y>.117 && dot(pos.xz,pos.xz)>144. && obscures(pos,CAMERA_POSITION_WORLD,camera_space,FRAGCOORD.xy)) discard;
    if(aether && pos.y<105.){
        float air=pos.y+2.93*sin(pos.x*.196+pos.z*.207);
        float seed=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
        if(smoothstep(82.,101.,air)<seed)discard;
    }
    float release = 0.;
    if (dissolve>.0){
        // Keep the edge attached to each falling limb in object space.
        vec2 plane = grain_pos.xz + .72*grain_pos.y*vec2(.58,1.);
        float ink = .69*valnoise(plane*6.1) + .31*valnoise(plane*21.);
        float sweep = ink*.79 + .21*smoothstep(-.38,1.23,grain_pos.y);
        if (sweep<dissolve) discard;
        release = (1.-smoothstep(.0,.127,sweep-dissolve))*smoothstep(.0,.137,dissolve);
    }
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
    if(k==11. && UV.x>1.5){
        vec4 flower=texture(spring,vec2(UV.x-2.,UV.y));
        if(flower.a<mix(.436,.234,smoothstep(7.,37.,length(view_dir)))) discard;
        c*=vec3(.316,.413,.458)+flower.rgb*vec3(1.046,1.229,.941);
        c+=pow(flower.r,4.)*.063*sky;
    } else if(k==7.) {
        c=texture(court,UV).rgb*vec3(.917,1.021,1.08);
        vec3 grainy=texture(grain,tri*.472+vec2(.012)).rgb;
        c*=vec3(.793)+.848*grainy;
        c*=mix(.846,1.167,valnoise(q*.603));
        float shadow=valnoise(.147*q+vec2(breeze*.046,.22));
        c*=mix(vec3(.64,.71,.883),vec3(1.157,1.092,1.021),smoothstep(.19,.82,shadow));
    } else if (k==9.) {
        c*=texture(silk,UV).rgb*vec3(1.12,1.43,1.52);
        if(storm>0.) {
            vec2 crest=(UV-.5)*vec2(1.,3.2);
            float edge=abs(crest.x);
            float border=1.-smoothstep(.009,.032,abs(edge-.414));
            float cloud=1.-smoothstep(.017,.052,abs(edge+.44*abs(crest.y)-.303));
            c=mix(c,vec3(1.3,.78,.211),max(border,cloud)*storm);
        }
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
        glow=c*(2.16+ember*1.2+sin(breeze*2.44+pos.x*.15+pos.z*.049)*.098+dusk*.711);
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
    if(creature){
        // Preserve colour through the lightest fur. Etched metal and
        // layered tufts have a different roughness response under the sun.
        float white=max(c.r,max(c.g,c.b));
        c*=mix(1.,.772,smoothstep(.21,1.,white));
        if(k==0. || k==15.){
            float flow = grain_pos.x*.674 + grain_pos.z*.714;
            float nap = 16.*flow+sin(grain_pos.y*7.+flow*2.3)*1.34;
            float strands = .5+.5*sin(nap*3.8+2.1*cos(4.7*nap+grain_pos.y*5.12));
            float fibre = mix(.5,strands,1.-smoothstep(.4,1.7,fwidth(nap)*3.8));
            float gloss = pow(max(.0,dot(normal,normalize(eye+vec3(-.644,.681,.359)))),6.);
            c *= vec3(.846,.88,.945)+vec3(.107,.099,.082)*(sky+fibre*.51);
            c *= .903+.12*fibre+.047*cos(nap);
            glow += (.042+.088*fibre)*gloss*c;
            if(k==15.) glow+=vec3(.053,.06,.073)*rim;
        }
        // Draw paired gold scrolls on the fired enamel. The y coordinate
        // follows the folds, so these motifs do not swim during a strike.
        if(k==8.){
            vec2 cloth=vec2(abs(UV.x-.5)*2.,UV.y);
            float stripe=abs(cloth.x-.593-.192*sin(cloth.y*13.6));
            float mark=abs(cloth.x-abs(.548-cloth.y)*2.17);
            float footprint=1.-smoothstep(.091,.267,length(fwidth(cloth)));
            float tracer=(1.-smoothstep(.018,.081,min(stripe,mark)))*footprint;
            float sheen=pow(max(.0,dot(normal,normalize(eye+vec3(.619,.49,.367)))),23.);
            c=mix(c,vec3(.887,.614,.28),.743*tracer);
            c*=.792+.361*sky;
            glow+=c*(.068+.31*rim+.491*sheen)+vec3(.2,.22,.23)*sheen;
            glow+=resonance*(.164+tracer*.617+rim*.336)*vec3(1.479,.427,.072);
        }
        if(k==6.) glow+=resonance*c*(.76+.628*rim);
        if(k==1.) c*=.894+.128*sky;
        glow*=.77;
    }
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
    if(creature){
        amb*=mix(vec3(.73,.797,.904),vec3(1.014,1.036,1.071),sky);
        amb+=vec3(.081,.164,.225)*rim*(1.-sky*.56);
        amb+=vec3(.39,.16,.084)*metal*pow(max(0.,dot(normal,normalize(eye+vec3(-.712,.145,.192)))),29.);
    }
    if(repousse && k==1.){
        // A chased lattice is stamped into each casting before assembly.
        // Fade the etching when there is less than a pixel per groove.
        vec2 local=grain_pos.xy+grain_pos.z*vec2(.37,.53);
        vec2 mark=vec2(local.x+local.y,local.x-local.y)*19.;
        vec2 edge=abs(fract(mark)-.5);
        float mask=1.-smoothstep(.11,.79,length(fwidth(mark)));
        float stamp=(1.-smoothstep(.017,.119,min(edge.x,edge.y)))*mask;
        float copper=smoothstep(.0,.201,c.r-c.b);
        vec3 alloy=mix(vec3(.032,.218,.267),vec3(.729,.334,.112),copper);
        c=mix(c,alloy,.211)*(1.-.48*stamp);
        amb*=mix(vec3(.377,.643,.727),vec3(.899,.846,.766),copper)*(1.-.371*stamp);
        vec3 reflection=reflect(-eye,normal);
        float band=pow(max(.0,1.-abs(reflection.y-.315)),13.);
        amb+=mix(vec3(.136,.437,.632),vec3(.59,.373,.132),copper)*band*(.43+rim)*(1.-stamp);
        amb+=vec3(.67,.262,.05)*pow(max(.0,dot(normal,normalize(eye+vec3(.7,.28,.15)))),72.);
    }
    if(creature && aspect.a>0.){
        float runs=pos.y*1.35+.176*sin(pos.x*4.61+pos.z*2.91)-aspect.w;
        float edge=1.-smoothstep(.012,.049+min(.1,fwidth(runs)),abs(fract(runs)-.5));
        amb+=aspect.rgb*(.084+.737*rim+edge*.129);
        c=mix(c,c*vec3(.57,.58,.63)+aspect.rgb*.156,.596);
    }
    if(practice){
        c=mix(c,vec3(.13,.35,.44),.287);
        amb+=vec3(.046,.547,.646)*(.048+.671*rim);
    }
    if(scorch>.0){
        vec2 coord=pos.xz+vec2(.319,-.173)*pos.y;
        float turn=floor((1.-scorch)*5.);
        float y=pos.y*6.3+turn;
        float zig=.152*valnoise(vec2(y,turn))+.042*valnoise(vec2(y*2.46,turn));
        float fork=abs(fract(dot(coord,vec2(1.18,.97))+zig*2.43+turn*.3)-.5);
        float spark=1.-smoothstep(.007,.021+min(.052,fwidth(fork)),fork);
        vec3 streak=vec3(.28,.87,1.64)*(spark+.16*exp(-12.*fork))*(.62+.377*rim);
        amb+=streak*smoothstep(.0,.41,scorch);
    }
    if(charge>.0){
        float k0=pos.y+sin(pos.x*5.+pos.z*4.)*.094+.032*sin(pos.x*17.+pos.z*14.);
        float band=1.-smoothstep(.005,.058,abs(fract(.82*k0+charge*.601)-.5));
        amb+=vec3(.046,.649,1.408)*smoothstep(.0,.471,charge)*(.236*rim+.491*band);
    }
    amb+=surge*(rim+.093)+contact_glow*(.223+.846*rim);
    glow=mix(glow,vec3(1.73,1.79,1.36)*(.784+.216*sin(grain_pos.y*21.)),release);
    if(storm>0.) {
        vec3 blue=vec3(.39,.588,.84);
        amb*=mix(vec3(1.),blue,storm);
        if(k==13.) {
            glow*=mix(vec3(1.),vec3(1.83,1.17,.61),storm);
        }
        if(k==1.) {
            amb+=storm*vec3(.164,.085,.03)*(.17+rim);
        }
        c*=mix(vec3(1.),vec3(.578,.746,.911),storm);
        amb+=lightning*vec3(.082,.216,.41)*(.126+.789*rim);
        bank=mix(bank,vec3(.059,.122,.23)*(.78+.577*lightning-.37*dusk),storm);
    }
    if(aether) bank=mix(bank,horizon,.584);
    bank=mix(bank,horizon,skyline);
    ALBEDO=clamp(c*clamp(occ,.0,1.)*(1.-haze),vec3(0.),vec3(1.65));
    EMISSION=clamp(mix(amb+glow,bank,haze),vec3(.0),vec3(3.));
}
void light(){
    float ndl=dot(normalize(NORMAL),LIGHT);
    float bands=mix(smoothstep(-.14,.31,ndl),max(ndl,0.),.405);
    float lit=mix(bands,smoothstep(.061,.24,ndl),skin*.44);
    DIFFUSE_LIGHT+=LIGHT_COLOR*(.31831*lit)*ATTENUATION;
}
