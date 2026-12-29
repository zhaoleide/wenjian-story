shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
instance uniform vec4 dye;
instance uniform float progress;
instance uniform float stroke; // 0 sweeping edge, 1 blade history, 2 projectile wake, 3 lotus
float thread(float d,float w) {
    return 1.-smoothstep(w,w+max(.003,fwidth(d)),abs(d));
}
void fragment() {
    float x = UV.x;
    float y = UV.y;
    float p = progress;
    float direction = 10.2*x - 8.5*p;
    float wave = .049*sin(1.41*direction+y*4.) + .014*sin(direction*4.67+.42*y);
    float flow = .52+.48*sin(119.*y-2.42*direction+3.74*sin(22.*y+direction));
    float grains = .5+.5*sin(377.*y+3.03*sin(201.*y+x*22.-p*7.)-4.3*direction);
    float edge = .79+.044*sin(x*8.-p*3.)+.36*wave;
    float bank = 1.-smoothstep(.0,.77,abs(edge-y));
    float core = thread(y-edge,.018);
    float fibre = thread(y-edge-.093-.25*wave,.005);
    float hook = thread(y-edge+.168+wave,.006);
    float outside = 1.-smoothstep(.854,1.,y);
    float brush = (.146+.239*flow+.146*grains)*pow(bank,1.61)*outside;
    float gild = thread(y-edge+.41+wave+sin(direction)*.105,.006);
    float mid = 1.-smoothstep(.02,.156,abs(y-edge));
    float mask = brush+core*.881+fibre*.586+hook*.34+gild*.684+mid*.51;
    float curve = pow(max(0.,sin(PI*x)),.62);
    float width = .036+.19*flow+.061*grains;
    float head = min(1.31, p*3.73+.11);
    float enter = 1.-smoothstep(head-width,head+.039,x);
    float tail = smoothstep(-.22,.06,x-max(0.,(p-.44)*1.81)+.077*flow);
    vec3 color = mix(dye.rgb,vec3(1.33,1.74,1.82),.86*core+.17*fibre);
    color = mix(color,vec3(1.68,.949,.324),gild*.93);
    if (stroke < .5) {
        mask *= curve * enter * tail;
    } else if (stroke < 1.5) {
        mask = (.051+.468*pow(y,1.63)+.509*thread(y-.931,.021)+.129*flow+.078*grains)*smoothstep(.02,.98,x);
        mask *= (1.-smoothstep(.934,1.,y))*smoothstep(.01,.14,y);
        color = mix(dye.rgb,vec3(1.8,1.62,1.3),.64*smoothstep(.83,.963,y));
    } else if (stroke < 2.5) {
        float d = abs(y-.5+.31*wave);
        float point = 1.-smoothstep(.012,.077,d);
        mask = (point+.493*pow(max(.0,1.-d*2.),2.)+.119*flow*outside
            +.311*thread(d-.29-wave,.008)) * smoothstep(.0,.74,x) * smoothstep(.01,.24,y);
        color = mix(dye.rgb,vec3(1.52,1.63,1.46),.642*point);
    } else {
        float d = abs(y-.5)*2.;
        float line = thread(d-.737,.022);
        float center = thread(d,.027);
        float zone = 1.-smoothstep(.741,1.,d);
        mask = (.087+.102*flow+.123*grains+.186*pow(x,2.)+.21*center)*zone+line*.555;
        mask *= curve*(1.-smoothstep(.0,.2,x-p*4.));
        color = mix(dye.rgb,vec3(.89,1.71,2.1),.761*line);
    }
    ALBEDO = color * 1.27;
    ALPHA = clamp(mask*dye.a,0.,1.);
}
