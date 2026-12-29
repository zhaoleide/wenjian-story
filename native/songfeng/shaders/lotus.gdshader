shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float age = 0.;
varying vec3 ink;

void vertex() {
    vec3 seed = INSTANCE_CUSTOM.rgb;
    float phase = seed.z*77.78;
    float angle = sin(phase + age*.777);
    vec3 paper = mix(vec3(1.71,.142,.074),vec3(1.856,.67,.089),seed.x);
    vec3 tip = mix(vec3(.86,.08,.117),vec3(1.46,.31,.09),seed.y);
    float wick = 1. - smoothstep(.058,.17,length(VERTEX.xz));
    float glow = 1.+.093*angle+.047*sin(age*14. + phase);
    ink = mix(mix(paper,tip,smoothstep(.04,.25,VERTEX.y)),vec3(4.9,2.699,1.095),wick)*glow;
    VERTEX *= .854 + .77*seed.z;
    VERTEX += vec3(.427*angle, .029*sin(phase + age*1.17), .681*cos(age*.362+phase));
}

void fragment() {
    ALBEDO = ink;
}
