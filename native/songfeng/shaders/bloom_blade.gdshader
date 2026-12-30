shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
instance uniform vec4 radiance;
instance uniform float flow;
void fragment(){
    float rim = pow(1. - abs(UV.x), 3.);
    float chased = 1.-smoothstep(.01,.12,abs(fract(UV.y*.65-flow*.65+COLOR.b)-.5));
    float jade = COLOR.g;
    vec3 fire = mix(vec3(1.36,.58,.107),radiance.rgb, jade);
    vec3 edge = mix(vec3(1.79,1.45,.715),vec3(1.72,1.94,1.95),jade);
    vec3 coat = mix(fire*(.263+.57*step(.0,UV.x)),edge,clamp(.74*rim+.67*smoothstep(.74,.97,abs(UV.x)),.0,1.));
    ALBEDO = coat + (.4*chased+.18*rim)*radiance.rgb*radiance.a;
}
