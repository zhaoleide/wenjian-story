shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_always,fog_disabled;
uniform vec3 local_tint=vec3(1.);
uniform sampler2D range_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D scene_color : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float dusk=0.;
uniform int steps=14;
varying vec3 pos;

float hash21(vec2 xy) {
    vec3 p=fract(xy.xyx*.1031);
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
float noise(vec2 x) {
    vec2 st=fract(x);
    vec2 f=floor(x);
    st=st*st*(3.-2.*st);
    return mix(mix(hash21(f),hash21(f+vec2(1.,0.)),st.x),
               mix(hash21(f+vec2(0.,1.)),hash21(f+1.),st.x),st.y);
}
void vertex() {
    pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float distance_at(vec2 uv, mat4 inv_proj) {
    float z=textureLod(scene_depth,uv,0.).r;
    vec4 p=inv_proj*vec4(uv*2.-1.,z,1.);
    return -p.z/p.w;
}

// March in view space, stopping on the first bank, tree or tile above the water.
// Blend to the painted sky at screen edges and when a nearer object hides the hit.
vec4 reflection(vec3 origin, vec3 ray, mat4 proj, mat4 inv_proj, float jitter) {
    vec4 hit=vec4(0.);
    float last=.0;
    for (int i=0; i<steps; i++) {
        float v=(float(i)+.59+jitter*.29)/float(steps);
        float stride=.033+v*(3.52+v*32.4);
        vec3 p=origin+ray*stride;
        vec4 q=proj*vec4(p,1.);
        vec2 uv=q.xy/q.w*.5+.5;
        vec2 edge=min(uv,1.-uv);
        float border=min(edge.x,edge.y);
        if(border<=0.) break;
        float scene=distance_at(uv,inv_proj);
        if(scene < -p.z) {
            if(scene < -origin.z-.162) break;
            for(int j=0; j<3; j++){
                float d=(last+stride)*.5;
                vec3 probe=origin+ray*d;
                vec4 clip=proj*vec4(probe,1.);
                vec2 sample_uv=clip.xy/clip.w*.5+.5;
                float delta=distance_at(sample_uv,inv_proj)+probe.z;
                if(delta<0.) {
                    stride=d;
                    uv=sample_uv;
                    p=probe;
                } else last=d;
            }
            float gap=abs(distance_at(uv,inv_proj)+p.z);
            float trust=(1.-smoothstep(.28,1.8+.08*stride,gap))*smoothstep(0.,.063,border);
            hit=vec4(textureLod(scene_color,uv,0.).rgb,trust);
            break;
        }
        last=stride;
    }
    return hit;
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
    ALBEDO=mix(surface,mist,smoothstep(43.,122.,dist));
    ALPHA=1.;
}
