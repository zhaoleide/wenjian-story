shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform vec3 local_tint=vec3(1.);
uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dusk = 0.;
uniform float camera_space = 0.;
uniform bool coast = false;
varying vec3 pos;
varying vec3 axis;

void vertex() {
    pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec3 eye = CAMERA_POSITION_WORLD - pos;
    float dist = length(eye);
    if (pos.y > .119 && obscures(pos,CAMERA_POSITION_WORLD,camera_space,FRAGCOORD.xy)) discard;
    vec3 n = normalize(axis);
    vec3 scan = texture(surface_map, UV).rgb;
    float value = dot(scan, vec3(.38,.46,.16));
    float natural = clamp(sqrt(max(.0, value)) * 1.61 + .04, .017, 1.15);
    // Tilt shale into the key light and soften the original ochre palette.
    float light = dot(n, normalize(vec3(.572, .71, .413)));
    float ink = .33 * smoothstep(-.34, .22, light) + .62 * max(.0, light);
    float pool = smoothstep(-1.62, .34, pos.y);
    float height = smoothstep(-2., 18., pos.y);
    float moss = smoothstep(.56, .965, n.y + .39 * natural - .251);
    vec3 dark = vec3(.022, .056, .085);
    vec3 warm = vec3(.48, .422, .329);
    vec3 rock = mix(dark, vec3(.17, .235, .277), .66 * natural + .22 * height);
    rock = mix(rock, warm, ink * (.231 + natural * .627));
    rock *= .47 + .743 * natural;
    if (coast) {
        rock = mix(.79 * rock, scan * vec3(1.28, 1.46, 1.549), .486);
        rock *= .491 + 1.23 * ink;
    }
    vec3 mossy = mix(vec3(.021,.075,.069),vec3(.287,.334,.11),ink*.51+natural*.35);
    rock = mix(rock, mossy, moss * (.55 + .29 * natural));
    rock *= (.46 + .54 * pool) * (.56 + .47 * (1. - UV2.y));
    rock *= mix(vec3(1.), vec3(.132, .241, .511), dusk);
    float storm=1.-smoothstep(.282,.439,local_tint.r);
    rock*=mix(vec3(1.),vec3(.243,.446,.763),storm);
    // Low-lying pockets of mist break the rock/water boundary.
    dist=haze_distance(dist);
    float fog = 1. - exp(-max(0., dist-7.) * (.004 + .009 * smoothstep(15., 86., dist)));
    float low = (1. - smoothstep(-2.,6.31,pos.y))*smoothstep(25.,78.,dist);
    vec3 atmosphere = mix(vec3(.404,.59,.693), vec3(.036,.091,.169), dusk)*local_tint;
    atmosphere*=mix(vec3(1.),vec3(.461,.621,.709),storm);
    ALBEDO = mix(rock, atmosphere, clamp(fog + low * .19, 0., .984));
}
