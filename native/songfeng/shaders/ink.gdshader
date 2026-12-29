shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform bool textured = true;
uniform vec3 tint = vec3(1.0);
uniform int family;
uniform bool flyaway;
uniform vec3 aura;
uniform float dusk=0.;

void fragment(){
    vec4 pixel = texture(atlas, UV);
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
        float glint=smoothstep(.60,.64,key)-smoothstep(.75,.847,key);
        vec3 ink=albedo*mix(vec3(.71,.77,.89),vec3(1.16,1.14,1.21),lit);
        vec3 sky=vec3(.084,.156,.218)*max(0.,dot(n,vec3(-.87,.274,-.05)));
        vec3 gold=vec3(.297,.125,.067)*max(0.,dot(n,vec3(.84,.42,-.22)));
        rgb=(ink+vec3(.028,.028,.044)*glint*smoothstep(.23,.72,n.y)+rim*(sky+gold))*mix(.34,1.,edge);
    } else if (family==4) {
        vec3 gilded=mix(vec3(.535,.448,.411),vec3(1.09,1.06,1.049),lit);
        float shine=smoothstep(.706,.817,dot(n,vec3(-.33,.566,.74)));
        vec3 gloss=(.11+.26*shine)*vec3(1.,.842,.583)*(rim+.76*shine);
        rgb=(albedo*gilded+gloss)*mix(.64,1.,edge);
    } else {
        vec3 silk=mix(vec3(.55,.614,.767),vec3(1.077,1.056,1.037),lit);
        rgb=(albedo*silk+rim*vec3(.24,.34,.365)*(1.-.57*lit))*mix(.60,1.,edge);
    }
    vec3 shade = family==0||family==2 ? vec3(.832,.81,.965) : vec3(.472,.58,.912);
    float moon=max(0.,dot(n,vec3(-.69,.615,.276)));
    rgb*=mix(vec3(1.),shade,dusk);
    rgb+=dusk*rim*(vec3(.241,.424,.68)*moon+vec3(.259,.087,.043)*max(.0,n.x));
    ALBEDO = clamp(rgb + aura * (.391*rim+.067*max(.0,-n.y)),vec3(0.),vec3(2.));
}
