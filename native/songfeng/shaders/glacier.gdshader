shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
instance uniform float shatter;
instance uniform float cycle;
varying vec3 here;
varying float gleam;
void vertex(){
    vec3 launch = COLOR.rgb*2.-1.;
    float u=max(.0,shatter);
    float reach = u*(1.65-.65*u);
    gleam = .5+.5*sin(cycle*3.17+COLOR.a*17.);
    vec3 p = VERTEX;
    if(shatter>0.) {
        vec3 axis = normalize(vec3(launch.z,.1,-launch.x));
        float angle = (2.027+COLOR.a*7.14)*u;
        p = p*cos(angle)+cross(axis,p)*sin(angle)+axis*dot(p,axis)*(1.-cos(angle));
        p = p*(1.-.93*u)+vec3(0.,.21,0.)+launch*reach*vec3(3.,3.1,3.)-vec3(0.,1.8,0.)*u*u;
    }
    VERTEX=p;
    here=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
}
void fragment(){
    vec3 n=normalize(cross(dFdx(here),dFdy(here)));
    float v=abs(dot(n,VIEW));
    float key=.5+.5*dot(n,vec3(.52,.58,-.627));
    float vein=1.-smoothstep(.047,.149,min(UV.x,1.-UV.x));
    float heart=pow(max(.0,UV.y),2.44);
    vec3 c=mix(vec3(.172,.046,.467),vec3(.296,.911,1.54),key*(1.12-.39*v));
    c+=vec3(.778,.772,1.342)*(.44*vein+.42*heart+.151*gleam);
    ALBEDO=c;
    ALPHA=(.55+.17*vein-.229*v+.12*heart)*(1.-smoothstep(.36,.98,shatter));
}
