shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled, shadows_disabled, fog_disabled;
uniform float dive;
uniform vec3 centre;
varying vec3 place;
void vertex() {
    place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    float d = length(place-centre);
    float rim = pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.), 1.62);
    float solar = smoothstep(.06,.62,dot(vec3(.28,.67,.05),COLOR.rgb));
    float light = .5+.5*dot(NORMAL,normalize(vec3(-.68,.57,.47)));
    vec3 coat = mix(vec3(.092,.006,.014),vec3(.614,.074,.016),light);
    vec3 gold = mix(vec3(1.19,.293,.031),vec3(1.88,1.26,.467),light);
    float wake = pow(.5+.5*cos(d*4.1+dive*21.9),5.);
    vec3 c = mix(coat,gold,solar);
    float jade = smoothstep(.16,.52,COLOR.g-COLOR.r);
    float scales = 1.-smoothstep(.015,.09,COLOR.g+COLOR.r);
    c=mix(c,vec3(.041,.013,.06)+light*vec3(.271,.052,.014),scales*.72);
    c=mix(c,vec3(1.81,1.54,.73),jade*.873);
    c=mix(c,vec3(2.12,1.79,.264),smoothstep(.46,.81,COLOR.r-COLOR.b));
    c += vec3(.74,.331,.063)*(.79*rim+.124*wake);
    float open = smoothstep(.0,.28,dive-d*.022+.094);
    float dissolve = 1.-smoothstep(1.01,1.67,dive+.04*d-.094*rim);
    ALBEDO = c+vec3(1.76,.79,.139)*(1.-dissolve);
    ALPHA = (.91+.09*rim)*open*dissolve;
}
