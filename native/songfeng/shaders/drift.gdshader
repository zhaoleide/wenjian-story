shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float age=0.;
uniform float dusk=0.;
uniform bool falling=false;
varying vec3 pigment;
varying float fold;

mat2 turn(float a){
    float s=sin(a), c=cos(a);
    return mat2(vec2(c,s),vec2(-s,c));
}

void vertex(){
    vec4 seed=INSTANCE_CUSTOM;
    vec3 center=MODEL_MATRIX[3].xyz;
    vec3 v=(MODEL_MATRIX*vec4(VERTEX,0.)).xyz;
    if(falling){
        float speed=.382+seed.x*.417;
        float angle=seed.y*TAU;
        float t=age*speed;
        float h=mod(center.y-t,9.17);
        // Each leaf is caught in a different eddy. Wrap high and at ground level.
        center.x=mod(center.x+age*(.29+seed.z*.724)+17.,34.)-17.;
        center.xz+=vec2(sin(t*1.638+angle)*1.019,sin(t*1.32+angle*2.1)+.211*cos(age*1.51+angle));
        center.y=h+.043+.153*sin(age*2.116+angle)*smoothstep(.0,.5,h);
        vec3 folded=v;
        folded.xy=turn(1.34*sin(2.019*t+angle)+angle*.46)*folded.xy;
        folded.yz=turn(.616*sin(1.414*t-angle*3.)+1.784*t+angle)*folded.yz;
        folded.xz=turn(angle+t*.978)*folded.xz;
        float fade=smoothstep(.03,.492,h)*(1.-smoothstep(8.36,9.17,h));
        v=mix(v,folded,smoothstep(.1,1.,h))*fade;
        fold=.731+.383*abs(cos(angle+t*1.81));
    }else{
        fold=.892;
    }
    float gap=length(center-CAMERA_POSITION_WORLD);
    v*=smoothstep(1.176,2.59,gap);
    POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(center+v,1.));
    pigment=COLOR.rgb*fold*mix(vec3(1.07,.995,.868),vec3(.438,.517,.87),dusk);
}

void fragment(){
    vec3 c=clamp(pigment,vec3(.0),vec3(1.34));
    ALBEDO=c;
}
