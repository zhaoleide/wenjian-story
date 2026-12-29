// The orbit can be much longer than the distance across a fight. Preserve
// atmospheric perspective beyond the clearing, even when looking straight down.
global uniform vec4 combat_view;

float haze_distance(float d) {
    return max(0., d - 22.5*combat_view.w);
}

// Keep scenery beside the player intact. Thin just the parts in the way,
// with a feathered border as a trunk or tiled roof passes over the fight.
bool obscures(vec3 p, vec3 eye, float limit, vec2 pixel) {
    float near_eye=distance(p,eye);
    if (limit<=0. || near_eye>=limit) return false;
    vec3 axis=combat_view.xyz-eye;
    float u=clamp(dot(p-eye,axis)/max(.001,dot(axis,axis)),0.,1.);
    float d=distance(eye+u*axis,p);
    float r=clamp(.508*near_eye, 3.04, 5.22+2.28*combat_view.w);
    float visibility=smoothstep(r*.79,r*1.28,d);
    float grain=fract(52.982*fract(dot(pixel,vec2(.06711,.005837))));
    return visibility<grain || visibility==0.;
}
