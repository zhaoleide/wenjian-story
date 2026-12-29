shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform float breeze = 0.;
uniform vec3 local_tint=vec3(1.);
uniform sampler2D surface_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D opacity_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool pine = false;
uniform float dusk = 0.;
uniform float camera_space = 0.;
varying vec3 p;
varying vec3 axis;
void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    float phase = dot(p,vec3(.95,.74,.64));
    float sway = smoothstep(.5,1.,1.-UV2.y) * (pine ? .058 : .023);
    VERTEX.xz += sway * vec2(sin(breeze*1.49+phase), .46*cos(breeze*1.79+2.4*phase));
}
void fragment() {
    float dist = length(CAMERA_POSITION_WORLD-p);
    float opacity = texture(opacity_map, UV).r;
    float cutoff = mix(pine ? .275 : .421, pine ? .181 : .273, smoothstep(4.,44.,dist));
    if(opacity < cutoff || obscures(p,CAMERA_POSITION_WORLD,camera_space,FRAGCOORD.xy)) discard;
    vec3 scan = texture(surface_map, UV).rgb;
    float lum = dot(scan,vec3(.34,.52,.14));
    float ao = (1. - UV2.y);
    vec3 tint = COLOR.rgb;
    vec3 color;
    vec3 n = normalize(axis);
    float side = .44 + .37*abs(dot(n,vec3(.589,.71,.412)));
    if(pine){
        color = mix(vec3(.007,.043,.049), vec3(.145,.28,.154), ao*ao);
        color *= .372 + .38*side + min(1.46, 1.293*lum);
        color *= mix(vec3(.49,.648,.863), vec3(1.475,1.492,1.262), tint);
        color += smoothstep(2.,6.,p.y)*vec3(.023,.014,.0);
    } else {
        color = (.014 + scan*vec3(1.311,1.527,1.63)) * (ao * side * 1.41);
        color += smoothstep(.68,.99,ao)*vec3(.119,.105,.021) * side;
        color *= mix(vec3(.746,.69,.87),vec3(1.32,1.48,1.27),tint);
        color += pow(abs(dot(normalize(CAMERA_POSITION_WORLD-p),vec3(-.61,-.61,-.508))),4.) * ao * vec3(.13,.079,.009);
    }
    dist=haze_distance(dist);
    float haze = 1. - exp(-max(0.,dist-5.)*(.004+.008*smoothstep(15.,86.,dist)));
    color *= mix(vec3(1.),vec3(.183,.333,.644),dusk);
    ALBEDO = mix(color,mix(vec3(.395,.59,.716),vec3(.036,.086,.154),dusk)*local_tint,haze);
}
