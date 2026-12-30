shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform bool textured = true;
uniform vec3 tint = vec3(1.0);
uniform int family;
uniform bool flyaway;
uniform bool silver = false;
uniform vec3 aura;
uniform vec4 lantern;
uniform vec3 accent;
uniform float luminosity;
uniform float heat = 0.;
uniform bool inscribed = false;
uniform vec3 gem;
uniform float dye_ratio;
uniform float age;
uniform bool steel;
varying vec3 local;
void vertex() { local=VERTEX; }
uniform float dusk=0.;

void fragment(){
    vec4 pixel = textured ? texture(atlas, UV) : vec4(1.);
    if (flyaway && pixel.a < 0.235) discard;
    vec3 albedo = (textured ? pixel.rgb : COLOR.rgb) * tint;
    vec3 n = normalize(NORMAL);
    if (dot(n, VIEW)<0.) n=-n;
    float towards = max(0., dot(n, VIEW));
    float key = dot(n, vec3(-.417,.637,.649));
    float lit = smoothstep(.085,.19,key);
    float rim = pow(max(0.,1.-towards),3.1);
    float edge = smoothstep(.06,.165,towards);
    vec3 rgb;
    if (family==0) {
        vec3 paper=mix(vec3(.941,.862,.889),vec3(1.,.999,.992),smoothstep(-.43,.25,key));
        rgb=albedo*paper*mix(vec3(.62,.45,.45),vec3(1.),smoothstep(.025,.103,towards));
    } else if (family==1) {
        rgb=albedo*mix(vec3(.908,.91,.988),vec3(1.04,1.02,1.03),lit)+min(.052,rim*.066)*vec3(.63,.60,.74);
    } else if (family==2) {
        rgb=albedo*vec3(1.012,1.014,1.012);
    } else if (family==3) {
        // Broad curved bands slide across the combed hair. UV fibres
        // interrupt the reflected light so it separates into fine strokes.
        float comb = n.y + .38*n.x + .31*n.z + .069*sin(local.y*12.+local.x*8.);
        float glint=1.-smoothstep(.025,.20,abs(comb-.56));
        float fibre = textured ? smoothstep(.003,.038,albedo.b) : .55;
        float fall = smoothstep(.856,1.94,local.y);
        vec3 ink=albedo*mix(vec3(.71,.77,.89),vec3(1.16,1.14,1.21),lit);
        vec3 sky=vec3(.084,.156,.218)*max(0.,dot(n,vec3(-.87,.274,-.05)));
        vec3 gold=vec3(.297,.125,.067)*max(0.,dot(n,vec3(.84,.42,-.22)));
        vec3 gloss=vec3(.042,.045,.069)*glint*(.21+fibre)*(.42+.58*fall);
        gloss+=vec3(.014,.013,.023)*fibre*(1.-smoothstep(.0,.085,abs(comb+.19)));
        rgb=(ink+gloss+rim*(sky+gold))*mix(.42,1.,edge);
    } else if (family==4) {
        vec3 gilded=mix(vec3(.37,.297,.263),vec3(1.05,1.02,.986),smoothstep(-.27,.468,key));
        float flash=pow(max(0.,dot(n,normalize(VIEW+vec3(.638,.647,-.35)))),42.);
        float shine=smoothstep(.706,.817,dot(n,vec3(-.33,.566,.74)));
        vec3 gloss=(.11+.26*shine)*vec3(1.,.842,.583)*(rim+.76*shine);
        rgb=(albedo*gilded+gloss*.72+vec3(.98,.83,.606)*flash)*mix(.64,1.,edge);
    } else {
        // Diffuse folds plus a softer second lobe for the silk warp.
        float sweep = smoothstep(-.44,.71,key);
        vec3 silk=mix(vec3(.421,.499,.662),vec3(1.076,1.042,1.024),.658*sweep+.342*lit);
        float lustre = pow(max(0.,dot(n,normalize(VIEW+vec3(-.714,.454,.051)))),13.);
        float glancing = .5+.5*cos(local.y*15.+local.x*8.+3.1*n.x);
        silk+=vec3(.187,.166,.141)*lustre*(.32+.68*glancing);
        rgb=(albedo*silk+rim*vec3(.164,.271,.312)*(1.-.57*lit))*mix(.614,1.,edge);
        if (family==7) rgb+=vec3(.082,.138,.138)*lustre*glancing;
    }
    if(family==6){
        float metal = smoothstep(.09,.25,key);
        float band = smoothstep(.12,.35,abs(dot(n,vec3(-.44,.55,.711))));
        vec3 foil = albedo*mix(vec3(.472,.386,.539),vec3(1.138,1.112,1.034),metal);
        float dust = .5+.5*cos(18.*local.y+7.*local.x+age*2.7);
        float flint=pow(.5+.5*sin(dot(local,vec3(.594,1.,.348))*13.-4.*age),17.);
        vec3 gilding=.177*vec3(1.,.75,.391)*band*rim;
        rgb = foil + gilding + (albedo+accent*.277)*luminosity*(.134+dust*.53+rim+flint);
        if (heat > 0.) {
            float ripple = dot(local,vec3(8.7,17.1,13.6)) - age*(2.8+heat*.64);
            float edge_wave = pow(max(0.,cos(ripple)),12.);
            float bands = pow(max(0.,cos(ripple*1.77+age*3.61)),22.);
            vec3 vein = accent*(edge_wave+.55*rim) + vec3(.98,.674,.24)*bands;
            rgb += vein*min(.65,heat*.084)*(steel ? 1.96 : .73);
        }
        if (inscribed) {
            // Chiselled diamonds and a soft travelling reflection. The pattern
            // follows the skinned surface and shares the animation pause clock.
            float axial = local.y*3.6 + local.z*2.6;
            vec2 v = abs(fract(vec2((local.x+.31*local.z)*9.1,axial)*1.4)-.5);
            float etch = 1.-smoothstep(.016,.064+min(.23,fwidth(axial)),abs(v.x+v.y-.34));
            float glow = pow(.5+.5*sin(axial*2.58+local.x*4.7-age*5.),4.);
            float shine = pow(.5+.5*cos(axial*7.-age*6.7),14.);
            vec3 veins = gem*(.214*rim+.103+etch*(.22+.637*glow))+vec3(1.49,1.08,.501)*shine*glow;
            rgb = rgb*(steel?.76:.923)+veins*(steel?1.16:.731);
        }
        if(steel) rgb+=accent*(.083+.34*flint+.188*rim)+vec3(.27,.246,.129)*flint;
    }
    if(dye_ratio>.0){
        float luminance=dot(rgb,vec3(.24,.66,.10));
        float fold=family==3?min(1.16,pow(luminance,.62)*3.74):luminance;
        vec3 dye=accent*(.054+fold*1.371)+vec3(.114,.096,.091)*fold;
        if(family==3)dye+=vec3(.135,.15,.238)*rim;
        if(family==7) dye += vec3(.088,.145,.155)*fold;
        if(family==5){
            float brocade=pow(.5+.5*sin(UV.x*137.+cos(UV.y*177.)*1.4),15.);
            dye+=vec3(.097,.052,.029)*brocade*fold;
        }
        float weight = dye_ratio;
        if(family==3 && textured) weight*=smoothstep(.09,.686,UV.y);
        if(family==7) weight*=smoothstep(.007,.08,albedo.g-albedo.r);
        if(family==1) weight*=smoothstep(.02,.18,rgb.g-rgb.r);
        rgb=mix(rgb,dye,weight);
    }
    if(silver) {
        float body=dot(rgb,vec3(.28,.596,.124));
        float lock=pow(clamp(body*5.17,.0,1.),.71);
        vec3 pearl=mix(vec3(.083,.064,.105),vec3(.871,.867,1.),lock);
        if(family==1) pearl=mix(rgb,pearl,1.-smoothstep(.12,.37,body));
        rgb=pearl+vec3(.17,.163,.202)*rim;
    }
    vec3 shade = family==0||family==2 ? vec3(.832,.81,.965) : vec3(.472,.58,.912);
    float moon=max(0.,dot(n,vec3(-.69,.615,.276)));
    rgb*=mix(vec3(1.),shade,dusk);
    rgb+=dusk*rim*(vec3(.241,.424,.68)*moon+vec3(.259,.087,.043)*max(.0,n.x));
    if(lantern.w>.0){
        vec3 delta=(VIEW_MATRIX*vec4(lantern.xyz,1.)).xyz-VERTEX;
        float attenuation=1.-smoothstep(.173,5.47,length(delta));
        float shaped=clamp(.72*dot(n,normalize(delta))+.31,.0,1.);
        float flame=lantern.w*attenuation*(.12+.88*shaped);
        vec3 warmth=vec3(1.081,.461,.164);
        rgb+=warmth*(.53*rgb+.124+.327*rim)*flame*(family==0?.437:.862);
    }
    ALBEDO = clamp(rgb + aura * (.391*rim+.067*max(.0,-n.y)),vec3(0.),vec3(2.));
}
