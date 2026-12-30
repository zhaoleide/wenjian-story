shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Palette roles live on disconnected pieces, so colour changes stay within
// the fabric they belong to even at a distance. The pattern is linear data.
uniform sampler2D stitches : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 primary;
uniform vec3 secondary;
uniform vec3 lining;
uniform vec3 thread;
uniform vec3 jewel;
uniform vec3 aura;
uniform vec4 lantern;
uniform float dusk;
uniform float age;
uniform int look;
uniform float inlay=0.;
varying vec3 local;
varying float role;

void vertex() {
    local=VERTEX;
    role=dot(step(vec3(.5),COLOR.rgb),vec3(1.,2.,4.));
}

void fragment() {
    int id=int(role+.5);
    vec3 n=normalize(NORMAL);
    if (dot(VIEW,n)<0.) n=-n;
    float central=max(.0,dot(n,VIEW));
    float rim=pow(1.-min(central,1.),3.13);
    float key=dot(n,vec3(-.457,.685,.565));
    float lit=smoothstep(.075,.217,key);
    vec3 milk=vec3(.967,.881,.773);
    vec3 cloth=id==1 ? primary : id==2 ? secondary : id==4 ? lining :
        id==5 ? secondary*.24+vec3(.004,.005,.012) : id==7 ? milk :
        id==6 ? jewel : id==3 ? thread : vec3(.006,.008,.015);
    vec3 motif=texture(stitches,UV).rgb;
    float shine=pow(max(0.,dot(n,normalize(VIEW+vec3(-.71,.53,.17)))),18.);
    float needle=pow(max(0.,dot(n,normalize(VIEW+vec3(.39,.62,-.48)))),39.);
    float pleat=sin(dot(local,vec3(53.,19.,4.)) + n.x*4.2);
    float threadlight=.78+.18*pleat+.15*lit;
    vec3 silk=cloth*mix(vec3(.451,.498,.632),vec3(1.127,1.053,1.031),
        smoothstep(-.55,.71,key)*.678+.322*lit);
    silk+=mix(milk,jewel,.33)*(.086*shine*threadlight+.057*rim);
    float band=smoothstep(.33,.61,abs(dot(n,vec3(.34,.57,.73))));
    float glint=pow(.5+.5*cos(local.y*13.+local.x*6.+age*1.83),15.);
    vec3 metal=thread*(.39+.37*lit+.41*band+.287*rim+glint*.231) +
        milk*(needle*.88+.25*shine+glint*.218);
    float pulse=.53+.47*sin(age*4.6+local.y*14.+.86*sin(local.x*7.));
    vec3 gem=jewel*(.671+.54*lit+.403*rim+.293*pulse)+milk*(needle+.27*shine);
    if(id==6) silk=gem;
    if(id==7) silk+=.24*needle;
    // Snow fur casts a soft blue shadow at its roots.
    if(look==2 && id==7) silk*=vec3(.917,.956,.995)*(.753+.247*lit);
    if(id==3) silk=metal;
    if (look==3) gem+=jewel*1.184*pow(pulse,5.);
    float embroider=(id==1 || id==2 || id==4) ? 1. : 0.;
    vec3 rgb=mix(silk,mix(secondary,gem,.511),motif.b*.92*embroider);
    rgb=mix(rgb,mix(lining,milk,.687)*(.624+.389*lit),motif.g*embroider);
    rgb=mix(rgb,metal,motif.r*embroider);
    if(look==3) rgb+=gem*(.21+1.41*pulse*pulse*pulse)*(motif.r*.344+motif.g*.725+(id==6?.745:0.));
    if(look==5) rgb+=jewel*.287*rim*(.59+.41*pulse);
    if(id!=3 && id!=6) {
        // Preserve highlights on ivory fabric under the warm daylight.
        rgb*=1.-.183*smoothstep(.37,1.03,max(max(rgb.r,rgb.g),rgb.b));
        rgb*=mix(.89,1.,smoothstep(.08,.64,central));
    }
    rgb*=mix(.638,1.,smoothstep(.054,.151,central));
    float moon=max(.0,dot(n,vec3(-.68,.593,.35)));
    rgb*=mix(vec3(1.),vec3(.545,.639,.956),dusk);
    rgb+=dusk*rim*(vec3(.239,.427,.661)*moon+vec3(.276,.107,.069)*max(.0,n.x));
    if(lantern.w>.0){
        vec3 delta=(VIEW_MATRIX*vec4(lantern.xyz,1.)).xyz-VERTEX;
        float brightness=clamp(.72*dot(n,normalize(delta))+.31,.0,1.);
        float flame=lantern.w*(1.-smoothstep(.173,5.47,length(delta)))*(.12+.88*brightness);
        rgb+=vec3(1.081,.461,.164)*flame*(.53*rgb+.124+.327*rim)*.862;
    }
    if(look==6){
        float candle=.69+.119*sin(age*4.17)+.076*cos(age*9.87+local.y*4.);
        rgb+=jewel*candle*(id==6?1.21:motif.b*embroider*.342);
    }
    if(look==7){
        float star=pow(.5+.5*sin(age*2.3+UV.y*21.+3.8*cos(16.*UV.x)),6.);
        rgb+=jewel*(motif.r*star*1.138+motif.g*(.139+.501*star))*embroider;
        rgb+=jewel*(id==6?1.5*pulse:rim*.261);
    }
    // The four court robes use the same bound attributes as the boutique,
    // with an additional glint on seams linked to equipped armour.
    if(look>=12){
        // Separate the satin highlights from the animated jewel inlay.
        float flow=age*1.86+UV.y*10.+local.y*2.1;
        float hem=motif.g*embroider;
        if(look==12){
            float sun=pow(.5+.5*sin(flow-UV.x*12.),4.);
            rgb+=thread*(.128+.34*sun)*(hem+rim*.283);
        }
        if(look==13){
            float frost=pow(.5+.5*sin(flow*.614+local.z*11.),8.);
            rgb+=jewel*(.127+.671*frost)*(rim*.42+hem);
        }
        if(look==14){
            float bolt=pow(.5+.5*sin(age*5.+UV.y*18.+cos(21.*UV.x)),7.);
            rgb+=jewel*((id==6?1.28:.0)*pulse+(.114+1.639*bolt)*hem);
        }
        if(look==15){
            float ripple=pow(.5+.5*cos(flow+sin(UV.x*18.)),5.);
            rgb+=jewel*(.15+.48*ripple)*(id==6?1.27:hem*.665);
        }
    }
    if(look>=8 && look<12){
        float t=age*1.6+local.y*10.+cos(16.*UV.x+local.z);
        float sweep=pow(.5+.5*cos(t),9.);
        float lit_stitch=motif.r*embroider;
        float wire=id==3?1.:.0;
        rgb+=jewel*((wire*.21+lit_stitch)*(.15+inlay+.654*sweep)+rim*.12);
        if(look==8)rgb+=jewel*motif.g*embroider*(.21+.87*sweep);
        if(look==9)rgb+=vec3(1.,.19,.06)*pow(pulse,3.)*rim*.28;
        if(look==10)rgb+=thread*rim*.146*(.5+.5*cos(t));
        if(look==11){
            float spark=pow(.5+.5*sin(35.*UV.x+13.*UV.y+age*3.8),12.);
            rgb+=jewel*(id==6?1.186*pulse:motif.g*embroider*(.57+1.76*spark));
        }
    }
    ALBEDO=clamp(rgb+aura*(.414*rim+.068*max(.0,-n.y)),vec3(.0),vec3(2.41));
}
