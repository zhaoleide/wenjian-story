shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// A burst is a single indexed mesh. Each group of four vertices shares a seed.
// Only the simulation phase advances, so pausing freezes every fleck.
instance uniform vec4 dye;
instance uniform vec3 spread;
instance uniform float progress;
instance uniform float shape;
varying vec3 chroma;
varying float energy;
void vertex() {
    vec4 seed=COLOR;
    float t = clamp((progress-seed.y*.168)*(.969+.44*seed.z),0.,1.);
    float v = 1.-pow(max(.0,1.-t),2.57);
    float a = seed.x*TAU;
    float r = v*(.27+.73*seed.y);
    float h = sin(t*2.59)*(.11+.89*seed.z);
    float size = (.119+.234*seed.w)*spread.z;
    if (shape > .5 && shape < 3.5) {
        a += (1.4+1.8*seed.z)*t;
        r = (.32+v*.68)*(.29+.71*seed.y);
        h = (.111+.65*seed.z)*sin(t*2.351)+.096*cos(a*4.3);
    }
    vec3 center = vec3(r*cos(a)*spread.x, h*spread.y-.221*t*t,r*sin(a)*spread.x);
    vec4 eye=MODELVIEW_MATRIX*vec4(center,1.);
    float turn = a+(seed.x-.54)*8.0*t;
    vec2 offset=VERTEX.xy;
    if (shape < .5) {
        vec3 aim=mat3(MODELVIEW_MATRIX)*center;
        turn=atan(aim.y,aim.x+.00001);
        offset.x*=2.1-1.413*v;
        offset.y*=.484;
    }
    if(shape>3.5){
        // Iron filings. First flight under gravity, then one short skip on
        // the floor. Align each tapered stroke with its screen velocity.
        float life=clamp((progress-.139*seed.w)*1.16,0.,1.);
        float flight=.426+.295*seed.z;
        float u=life/flight;
        float fall=u>1.?min((u-1.)*2.84,1.):u;
        float bounce=u>1.?.149:1.;
        float height=spread.y*(.166+.832*seed.z*seed.z)*bounce;
        float width=spread.x*(.261+.816*seed.y);
        vec3 dir=vec3(cos(a),0.,sin(a));
        vec3 axis=vec3(0.,1.,0.);
        float reach=1.-pow(1.-life,2.42);
        center=dir*(.031+width*reach)+axis*(4.*fall*(1.-fall)*height);
        vec3 velocity=2.42*width*pow(1.-life,1.42)*dir+axis*(4.*height*(1.-2.*fall)/flight);
        eye=MODELVIEW_MATRIX*vec4(center,1.);
        vec2 trail=(mat3(MODELVIEW_MATRIX)*velocity).xy;
        turn=atan(trail.y,trail.x+.00001);
        float len=clamp(length(trail)*.048,.054,.636)*mix(.47,1.,bounce);
        offset.x*=len/size+.27;
        offset.y*=.463+.078*seed.z;
        energy=smoothstep(.0,.027,life)*(1.-smoothstep(flight*.54,flight*1.374,life));
        chroma=mix(dye.rgb,vec3(1.79,1.67,1.51),.21+.391*seed.y);
    }
    offset=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*offset;
    eye.xy+=offset*size*(1.1-.34*t);
    POSITION=PROJECTION_MATRIX*eye;
    if(shape<3.5) {
        energy=smoothstep(.0,.086,t)*(1.-smoothstep(.41,1.,t))*(.706+.294*sin(seed.z*21.+14.*t));
        chroma = mix(dye.rgb,vec3(1.56,1.74,1.33),step(.69,seed.w));
    }
}
void fragment(){
    vec2 p = 2.*UV-1.;
    vec2 q = abs(p);
    float r = length(q);
    float halo = pow(max(0.,1.-r),2.4);
    float ray = max(.0,1.-q.y*8.)*(1.-smoothstep(.08,1.,q.x));
    float f = 1.-smoothstep(.032,.20,r);
    if (shape<.5) {
        f += ray+.17*halo;
    } else if (shape<1.5) {
        float a = atan(p.y,p.x+.00001);
        float m = cos(6.*a);
        float flake=smoothstep(.71,.988,m)*(1.-smoothstep(.56,1.,r));
        float ring=1.-smoothstep(.012,.111,abs(r-.468-.12*m));
        f += flake+ring*.579+halo*.83;
    } else if (shape<2.5){
        f+=ray+.806*halo+max(.0,1.-q.x*9.)*(1.-smoothstep(.0,.69,q.y));
    } else if(shape<3.5) {
        float contour = max(0.,1.-abs(q.y*2.-.93+.97*q.x*q.x)*4.);
        f+= (.424*contour+1.-smoothstep(.0,.521,abs(p.y+.169*p.x*p.x))) * (1.-smoothstep(.0,1.,q.x));
    }
    if(shape>3.5){
        float head=length(vec2(p.x-.417,p.y));
        float line=exp(-9.7*q.y)*(1.-smoothstep(.44,.627,p.x))*smoothstep(-1.,.344,p.x);
        f=1.754*line+.49*exp(-4.*head)+.23*halo;
    }
    ALBEDO=chroma*1.39;
    ALPHA=clamp(f*dye.a*energy,0.,1.);
}
