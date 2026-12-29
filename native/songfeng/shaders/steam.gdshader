shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

uniform float age = .0;
varying float start;

void vertex() {
    start = MODEL_MATRIX[3].x * 6.2;
    vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz,1.);
    POSITION = PROJECTION_MATRIX * (p + vec4(VERTEX,0.));
}

void fragment() {
    vec2 q = vec2(UV.x-.5,1.-UV.y);
    float veil = 0.;
    for (int i=0;i<4;i++){
        float n = float(i);
        float t = age * (1.717 + .151*n) + n * 1.454 + start;
        float d = .043 + q.y*.076;
        float x = q.x - (.064*sin(n*3.91)+(.052+.079*q.y)*sin(q.y*6.32-t)+q.y*.118*cos(t*.43));
        veil += (1.-smoothstep(0.,d,abs(x))) * (.62+.31*sin(8.96*q.y-t*1.129));
    }
    ALBEDO = vec3(1.74,1.37,1.11);
    ALPHA = .092*veil*smoothstep(.0,.11,q.y)*(1.-smoothstep(.17,.96,q.y));
}
