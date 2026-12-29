shader_type canvas_item;
render_mode unshaded;
void fragment(){
    vec4 brush=texture(TEXTURE,UV);
    float paper=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
    vec3 gold=mix(vec3(1.,.959,.837),vec3(.952,.743,.45),smoothstep(.165,.991,UV.y));
    vec3 color=mix(gold,vec3(.964,.268,.153),smoothstep(.274,.579,brush.r-brush.g));
    COLOR=vec4(color*(.947+.053*paper), brush.a);
}
