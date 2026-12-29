shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D color_buffer : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_buffer : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus=5.;
uniform float opening=1.;
void vertex(){
    POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment() {
    vec2 uv=SCREEN_UV;
    float raw=textureLod(depth_buffer,uv,0.).r;
    vec4 p=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,raw,1.);
    float d=max(0.,-p.z/p.w);
    float far_amount=smoothstep(focus+.79,focus+10.18,d);
    float lod=opening*far_amount;
    vec3 c=textureLod(color_buffer,uv,lod).rgb;
    vec2 axis=(uv-.5)*vec2(1.52,1.16);
    float edge=smoothstep(.31,.97,length(axis));
    float lum=dot(c,vec3(.222,.713,.065));
    c=mix(vec3(lum),c,1.045);
    c=max(vec3(.0),c*vec3(1.033,1.031,1.048)-vec3(.005,.003,.0));
    c*=1.-.188*edge;
    ALBEDO=c;
    ALPHA=1.;
}
