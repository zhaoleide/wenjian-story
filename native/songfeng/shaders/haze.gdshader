shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform vec3 mist;
uniform bool shaft;
uniform bool gloom;
uniform bool valley;
uniform float power;
uniform float breeze;
uniform float dusk;
uniform vec3 beam;
varying vec4 mood;
varying float strength;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    vec4 r=INSTANCE_CUSTOM;
    float t=breeze*.081;
    float d=distance(root,CAMERA_POSITION_WORLD);
    vec3 right=INV_VIEW_MATRIX[0].xyz;
    float height=.5+VERTEX.y;
    vec3 w=root;
    if(shaft){
        float y=height*(8.9+8.6*r.x);
        w+=beam*(y-.367);
        w+=right*(VERTEX.x*(4.+r.w*5.)*(1.-.467*height)+.376*sin(t+TAU*r.y));
        strength=smoothstep(4.7,10.3,d)*(1.-smoothstep(27.,52.,d));
    }else{
        w+=right*(VERTEX.x*(13.1+12.91*r.y)+1.7*sin(2.*t+r.x*TAU));
        w.y+=height*(1.76+4.2*r.w)-.665+r.z*.946;
        strength=smoothstep(valley?6.:9.,valley?14.:18.,d)*(1.-smoothstep(47.,97.,d));
    }
    strength*=1.-.91*combat_view.w;
    mood=r;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(w,1.);
}

void fragment(){
    vec2 v=UV-.5;
    float f=breeze*.11+mood.x*TAU;
    float a=1.;
    if(shaft){
        float x=v.x+.016*sin(2.*f+v.y*1.76);
        float fringe=smoothstep(.0,.066,UV.y)*(1.-smoothstep(.732,1.,UV.y));
        float broad=1.-smoothstep(.0,.342,abs(x));
        float split=.5+.5*sin(x*42.+sin(x*34.+f)*1.67+f*.74);
        float line=.5+.5*cos(x*129.61+.42*f);
        float penumbra=broad*(.25+.517*split+.28*line);
        penumbra+=.69*(1.-smoothstep(.0,.047,abs(x+.217)));
        a=penumbra*fringe*(gloom?.051:.123)*(1.-dusk);
        ALBEDO=mix(mist,vec3(1.318,1.122,.721),gloom?.07:.764);
    }else{
        float x=UV.x*5.+mood.y*13.;
        float y=v.y+.061*sin(2.1*x+f)+.023*sin(x*4.24-f);
        float ridges=.67+.161*cos(x*3.+f)+.154*sin(x*7.+.721*f+y*4.7);
        float bell=(1.-smoothstep(.0,.49,abs(v.x)))*(1.-smoothstep(.0,.427,abs(y)));
        a=bell*ridges*(valley?.363:.481)*(.711+.38*mood.z);
        ALBEDO=mix(mist*.841+vec3(.103,.128,.164),mist*vec3(.069,.114,.261),dusk);
    }
    ALPHA=clamp(a*strength*power,.0,.68);
}
