shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,fog_disabled;
#include "res://shaders/mirrors.gdshaderinc"
uniform float clock;
uniform float lightning;
uniform float strength;
uniform bool underground;
uniform float radius;
uniform vec4 echo = vec4(0.);
uniform vec3 color = vec3(.16,.73,1.7);
varying vec3 pos;
varying vec2 local;
varying vec3 up;
void vertex(){
    local=VERTEX.xz;
    VERTEX.y+=.006;
    pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    up=MODEL_NORMAL_MATRIX*NORMAL;
}
vec3 splash(vec2 p,float t){
    vec2 id=floor(p);
    float seed=hash21(id);
    vec2 point=fract(p)-.5-.332*(vec2(seed,hash21(id.yx+.3))-.5);
    float r=length(point);
    float age=fract(t*(.712+.64*seed)+61.28*seed);
    float front=r-.31*age;
    float feather=clamp(fwidth(r)*.5,.014,.048);
    float ring=sin(92.*front)*(1.-smoothstep(.0,.084+feather,abs(front)));
    float power=ring*(1.-smoothstep(.06,.94,age))*smoothstep(.0,.08,age);
    return vec3(point/max(r,.001),.79)*power;
}

void fragment(){
    vec3 v=CAMERA_POSITION_WORLD-pos;
    float d=length(v);
    if ((underground && length(local)>radius) || (!underground && UV.x<0.) || d>49.) discard;
    vec3 eye=v/max(d,.001);
    vec2 x=local;
    float flecks=noise(x*4.1);
    float pool=.61*noise(x*.37+flecks*.076)+.26*noise(x*1.16)+.13*flecks;
    float wet=smoothstep(.373,.56,pool);
    if (!underground) {
        float paved=max(1.-smoothstep(1.7,3.7,UV.y),1.-smoothstep(19.,39.,length(local)));
        paved=max(paved,1.-smoothstep(18.,31.,length(local-vec2(112.,92.))));
        wet*=mix(.22,1.,paved);
        if (wet<.025 || UV2.x<9.) discard;
    }
    vec3 rain=vec3(.0);
    vec2 distortion=vec2(noise(x*vec2(9.,16.)+clock),noise(x*vec2(13.,8.)-clock))-.5;
    if (!underground && d<22.) {
        rain=(splash(x*1.49,clock*1.36)+splash(x*2.2+.731,clock*1.73))*(1.-smoothstep(11.,22.,d));
    }
    float reach=distance(echo.xz,pos.xz);
    float wake=echo.w*exp(-.27*reach);
    vec2 nudge=.062*rain.xy+distortion*(underground?.016:.049)*(1.-.6*wet);
    vec3 n=normalize(up+vec3(nudge.x,0.,nudge.y));
    vec3 ray=reflect(-eye,n);
    float fresnel=pow(clamp(1.-dot(eye,n),0.,1.),3.);
    float horizon=1.-smoothstep(.07,.61,ray.y);
    vec3 sky=mix(vec3(.031,.067,.133),vec3(.186,.357,.574),horizon)*(.71+.57*pool);
    if (underground) {
        sky*=vec3(.35,.49,.64);
        wet=.22+.58*wet;
    }
    vec4 bounce=vec4(.0);
    if (steps>0 && d<30. && wet>.16) {
        bounce=reflection(VERTEX+mat3(VIEW_MATRIX)*n*.024,mat3(VIEW_MATRIX)*ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,flecks);
        bounce.a*=1.-smoothstep(19.,30.,d);
    }
    vec3 glaze=mix(sky,bounce.rgb*vec3(.81,.962,1.05),bounce.a);
    glaze+=vec3(.41,.69,.95)*(.156*lightning+.49*max(rain.z,0.));
    glaze+=color*wake*(.11+.52*pow(max(dot(ray,normalize(echo.xyz-pos+vec3(0.,4.,0.))),.0),15.));
    ALBEDO=glaze;
    ALPHA=strength*wet*(.271+.361*fresnel)*(1.-smoothstep(28.,49.,d));
}
