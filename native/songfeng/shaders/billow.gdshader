shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
// Wrap a fixed number of wind-borne petals around the orbit. Use world space
// so a fast pass through a flock does not drag the flock along with the eye.
uniform float clock;
uniform int province;
varying flat float mask;
varying flat vec3 pigment;
varying flat float kind;
float n(float x){
    return fract(sin(x*12.947+93.46)*6713.325);
}
void vertex(){
    float id=float(INSTANCE_ID);
    float phase=n(id);
    float turn=phase*clock*3.06+id;
    vec3 velocity=vec3(1.169,-.864,.274);
    if(province==1)velocity=vec3(-.537,-.763,.288);
    if(province==2)velocity=vec3(-5.73,-4.434,2.66);
    vec3 range0=vec3(47.,21.,47.);
    vec3 p=vec3(n(id+92.),n(id+178.),phase)*range0;
    p+=velocity*clock*(.53+.72*phase)+vec3(sin(turn),.36*cos(turn*.75),cos(turn))*1.407;
    vec3 focus=CAMERA_POSITION_WORLD;
    p=mod(p-focus+.5*range0,range0)-.5*range0;
    float d=length(p);
    mask=smoothstep(2.3,6.3,d)*(1.-smoothstep(.61,1.,max(abs(p.y)/10.5,d/23.5)));
    vec4 view=VIEW_MATRIX*vec4(p+focus,1.);
    float s=.046+.138*phase;
    kind=float(province);
    vec2 pixel=VERTEX.xy*vec2(s*.718,s);
    if(province==0){
        pixel.x*=.66+.342*sin(7.*phase+clock*2.68);
        pixel=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*pixel;
        pigment=mix(vec3(.973,.122,.179),vec3(1.46,.877,.927),phase);
    }else if(province==1){
        pigment=vec3(.829,1.226,1.876);
    }else{
        vec2 down=(VIEW_MATRIX*vec4(velocity,0.)).xy;
        vec2 dir=normalize(down+vec2(.0001));
        pixel=vec2(-dir.y,dir.x)*pixel.x*.246+dir*pixel.y*2.68;
        pigment=vec3(.434,.776,1.372);
    }
    view.xy+=pixel;
    POSITION=PROJECTION_MATRIX*view;
}
void fragment(){
    vec2 p=UV*2.-1.;
    float a=length(p);
    if(kind<.5){
        a+=abs(p.y)*.177+p.x*.161;
        float tip=abs(p.y-.241)*.133;
        ALBEDO=pigment*(.94+.28*smoothstep(.0,.217,p.x));
        ALPHA=mask*.924*(1.-smoothstep(.69-tip,1.,a));
    }else if(kind<1.5){
        float star=pow(max(.0,1.-abs(p.x*p.y)*18.-a*.918),2.);
        ALBEDO=pigment;
        ALPHA=mask*clamp(.96*star+1.-smoothstep(.04,.38,a),.0,1.);
    }else{
        ALBEDO=pigment;
        ALPHA=mask*.496*(1.-smoothstep(.03,.82,abs(p.x)))*(1.-smoothstep(.43,1.,abs(p.y)));
    }
}
