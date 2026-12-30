shader_type spatial;
render_mode ambient_light_disabled, fog_disabled, specular_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D decor:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 tint:source_color;
uniform int zone;
uniform float scale0;
uniform float dusk;
uniform vec3 aura;
uniform vec3 origin;
varying vec3 world;
varying vec2 xz;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	xz=VERTEX.xz/scale0;
}
float stroke(float d,float width){
	return 1.-smoothstep(width*.46,width+max(.008,fwidth(d)*.61),abs(d));
}
void fragment(){
	float r=length(xz);
	if(r>15.71) discard;
	float a=atan(xz.y,xz.x);
	float d=haze_distance(length(world-CAMERA_POSITION_WORLD));
	float t=TIME;
	float petals=zone==10?9.:zone==11?4.:zone==12?8.:zone==13?12.:6.;
	float spokes=cos(a*petals);
	float small=cos(a*petals*2.);
	float rose=5.13+spokes*.718;
	float crown=11.9+small*.39;
	float crest=stroke(r-rose,.046)+stroke(r-rose*.926,.021);
	crest+=stroke(r-6.57,.028)+stroke(r-6.74,.05)+stroke(r-7.12,.024);
	crest+=stroke(r-9.76,.046)+stroke(r-10.03,.026);
	crest+=stroke(r-14.22,.029)+stroke(r-14.53,.074)+stroke(r-15.31,.024);
	float ribs=(1.-smoothstep(.04,.11,abs(sin(a*48.))))*smoothstep(14.56,14.62,r)*(1.-smoothstep(15.21,15.31,r));
	float marks=stroke(abs(spokes)*1.91+abs(r-8.42)-.97,.033);
	float pulse=pow(.5+.5*cos(a*3.-t*.481),4.);
	float seal=stroke(r-crown,.046)+stroke(r-crown*1.056,.018)+stroke(r-2.83-.451*spokes,.033);
	float chain=stroke(abs(sin(a*petals*.5))*2.43+abs(r-12.11)-1.972,.042);
	vec3 tiles=texture(stone,xz*.207).rgb;
	vec3 relief=texture(decor,xz*.0317+.5).rgb;
	vec3 base=mix(tiles*1.377,relief,.76-.16*smoothstep(4.,11.,r));
	vec3 c=base*mix(vec3(.217,.286,.382),tint.rgb,.243)*1.87;
	c=mix(c,vec3(.733,.436,.18),min(1.,crest+marks+ribs)*.746);
	vec3 gem=tint.rgb*(.362+.28*pulse+.114*sin(t*1.74+2.*a));
	vec3 glow=gem*(seal+.667*chain+.507*marks+.173*ribs);
	glow+=aura*.16*max(0.,1.-dot(origin-world,origin-world)/19.);
	float fog=clamp(1.-exp(-max(.0,d-8.)*(.0041+.0093*smoothstep(12.,73.,d))),.0,.971);
	if (zone==12) {
		c*=vec3(.694,.81,1.104);
		glow*=vec3(.617,1.217,1.356);
	}
	ALBEDO=c*(1.-fog);
	EMISSION=mix(glow+c*mix(vec3(.367,.416,.51),vec3(.146,.203,.331),dusk),mix(zone==12?vec3(.081,.146,.279):vec3(.395,.59,.716),vec3(.036,.086,.154),dusk),fog);
}
void light(){
	DIFFUSE_LIGHT+=LIGHT_COLOR*.31831*max(dot(normalize(NORMAL),LIGHT),0.)*ATTENUATION;
}
