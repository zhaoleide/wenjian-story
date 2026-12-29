shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform float age=0.;
uniform float dusk=0.;
uniform bool lamp=false;
varying vec3 ink;
varying float brightness;
void vertex(){
    vec3 center=MODEL_MATRIX[3].xyz;
    vec4 seed=INSTANCE_CUSTOM;
    float t=age*(.43+.57*seed.x)+seed.y*TAU;
    float width=length(MODEL_MATRIX[0].xyz);
    ink=COLOR.rgb;
    if(lamp){
        brightness=.191+.016*sin(t*3.7+center.x)+dusk*.265;
    }else{
        center+=vec3(.911*sin(t+.41*center.x),.36*sin(t*1.18+1.7),.663*cos(t*.664+seed.w));
        brightness=smoothstep(-.24,.976,sin(t*2.+seed.w*21.))*(.77+dusk*.7);
        width*=.526+.446*brightness;
    }
    float near_limit=length(center-CAMERA_POSITION_WORLD);
    brightness*=smoothstep(.815,3.77,near_limit);
    vec4 local=VIEW_MATRIX*vec4(center,1.);
    local.xy+=VERTEX.xy*width;
    if(lamp)local.z+=width*.194;
    POSITION=PROJECTION_MATRIX*local;
}

void fragment(){
    vec2 q=abs(2.*UV-1.);
    float r=clamp(length(q),0.,1.);
    float halo=pow(1.-r,2.497);
    float core=1.-smoothstep(.035,.194,r);
    float ray=pow(max(.0,1.-min(q.x,q.y)*16.),2.)*pow(1.-r,1.387);
    ALBEDO=clamp(ink,vec3(0.),vec3(1.32));
    ALPHA=clamp((halo+(lamp?0.:core+.532*ray))*brightness,0.,1.);
}
