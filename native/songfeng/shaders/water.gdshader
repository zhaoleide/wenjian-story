shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_always,fog_disabled;
uniform vec3 local_tint=vec3(1.);
uniform vec3 horizon=vec3(.422,.601,.666);
uniform sampler2D range_map : source_color, filter_linear_mipmap, repeat_disable;
#include "res://shaders/mirrors.gdshaderinc"
uniform float dusk=0.;
varying vec3 pos;

void vertex() {
    pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
    float t=TIME*.271;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
    float dist=distance(CAMERA_POSITION_WORLD,pos);
    vec2 p=pos.xz;
    mat2 rot=mat2(vec2(.801,-.598),vec2(.598,.801));
    float swell=noise(p*.309 + vec2(.157,-.314)*t);
    vec2 q=rot*p + vec2(swell,-swell*.83);
    float a=noise(q*vec2(.793,3.216) + vec2(.93,-1.29)*t);
    float b=noise((rot*q)*vec2(1.643,5.353) + vec2(-.783,1.354)*t);
    float c=noise((p+.07*vec2(a,b))*vec2(2.443,9.91) + vec2(1.67,-2.367)*t);
    float d=noise((rot*p.yx+vec2(.102*b,.063*a))*vec2(6.13,14.439) + vec2(-1.773,3.54)*t);
    vec3 n=normalize(vec3(.068*(a-.5)+.051*(c-.5)+.027*(swell-.5),1.,.094*(b-.5)+.04*(d-.5)));
    vec3 ray=reflect(-eye,n);
    float x=abs(fract(atan(ray.x,-ray.z)/PI+.304)*2.-1.);
    float y=clamp(.701-ray.y*.882+.044*b,.02,.997);
    vec3 painted=textureLod(range_map,vec2(x,y),1.62).rgb;
    float fresnel=pow(1.-clamp(dot(eye,n),0.,1.),3.);
    float shore=1.-smoothstep(.112,1.68,abs(distance_at(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z));
    vec3 jade=mix(vec3(.013,.099,.14),vec3(.064,.318,.322),.16+.541*swell+.116*a+.183*shore);
    vec3 sky=painted*vec3(.728,.874,.953);
    vec3 pigment=mix(vec3(1.),vec3(.079,.184,.337),dusk);
    jade*=pigment;
    sky*=pigment;
    vec3 surface=mix(jade,sky,.19+fresnel*.617);
    vec4 r=reflection(VERTEX,mat3(VIEW_MATRIX)*ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,d);
    surface=mix(surface,r.rgb*vec3(.69,.855,.926),r.a*(.58+.373*fresnel));
    vec3 light=normalize(vec3(-.39,.291,-.932));
    float glint=clamp(dot(light,ray),0.,1.);
    float shallow=smoothstep(.34,.73,c*b+.21*a);
    float flicker=.15*pow(glint,44.)+pow(glint,268.)*(.31+1.29*shallow);
    float sparkle=smoothstep(.591,.872,b*c)*smoothstep(.451,.86,d);
    vec3 moon=mix(vec3(1.62,1.156,.571),vec3(.438,.794,1.216),dusk);
    surface+=moon*(flicker*(1.-r.a*.84)+.316*sparkle);
    surface+=vec3(.279,.476,.415)*pigment*shore*shallow*.44;
    vec3 mist=mix(vec3(.422,.601,.666),vec3(.036,.086,.149),dusk)*local_tint;
    ALBEDO=mix(mix(surface,mist,smoothstep(43.,122.,dist)),horizon,smoothstep(84.,169.,dist));
    ALPHA=1.;
}
