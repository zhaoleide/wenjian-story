shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// The paper shell occludes the core. Its soft red fringe follows the same
// instance transform as the lantern, even on the low graphics setting.
varying float amplitude;
void vertex() {
    float size = length(MODEL_MATRIX[0].xyz);
    vec3 p = MODELVIEW_MATRIX[3].xyz;
    amplitude = smoothstep(1.5, 6.0, -p.z) * (1.0 - smoothstep(55.0, 105.0, -p.z));
    POSITION = PROJECTION_MATRIX * vec4(p + vec3(VERTEX.xy * size, 0.0), 1.0);
}
void fragment() {
    vec2 offset = UV - vec2(.5);
    float d = dot(offset, offset);
    float core = exp(-95.0*d);
    ALBEDO = mix(vec3(1.12, .19, .016), vec3(1.41, .43, .08), core);
    ALPHA = amplitude * (.177*exp(-20.0*d) + .424*core) * (1.0-smoothstep(.17,.249,d));
}
