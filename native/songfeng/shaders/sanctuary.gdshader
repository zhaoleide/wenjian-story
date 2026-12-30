shader_type spatial;
render_mode ambient_light_disabled, fog_disabled, specular_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D decor:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D inlay : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 tint:source_color;
uniform int zone;
uniform float scale0;
uniform float dusk;
uniform float breeze;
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
	float t=breeze;
	float petals=zone==10?9.:zone==11?4.:zone==12?8.:zone==13?12.:6.;
	float crest=stroke(r-13.11,.03)+stroke(r-13.17,.023);
	crest+=stroke(r-2.2,.031)+stroke(r-2.48,.032)+stroke(r-5.97,.019);
	crest+=stroke(r-14.99,.033)+stroke(r-15.31,.047)+stroke(r-9.48,.024);
	float ribs=(1.-smoothstep(.04,.11,abs(sin(a*48.))))*smoothstep(15.,15.1,r)*(1.-smoothstep(15.2,15.34,r));
	float pulse=pow(.5+.5*cos(a*floor(petals*.5)-t*.481),4.);
	// Separate enamel, engraved brass edges and polished cabochons.
	vec3 design=texture(inlay,xz/31.3+.5).rgb;
	float shine=pow(max(0.,cos(r*1.587-a*2.+t*.919)),9.);
	float flank=pow(.5+.5*sin(a*2.+r*.387),2.);
	vec3 tiles=texture(stone,xz*.207).rgb;
	vec3 relief=texture(decor,xz*.0317+.5).rgb;
	vec3 base=mix(tiles*1.377,relief,.76-.16*smoothstep(4.,11.,r));
	vec3 c=base*mix(vec3(.217,.286,.382),tint.rgb,.243)*1.87;
	vec3 glaze=mix(vec3(.031,.052,.117),tint.rgb,.095+.081*flank+.071*shine);
	c=mix(c,c*.42+glaze,design.r*.861);
	vec3 alloy=mix(vec3(.456,.186,.052),vec3(.952,.71,.375),.31+.42*flank+.17*shine);
	c=mix(c,alloy,min(1.,design.g+crest*.671+ribs*.536)*.867);
	vec3 gem=tint.rgb*(.317+.237*pulse+.129*sin(t*1.21+2.*a));
	vec3 glow=gem*(design.b*(.661+.661*shine)+.053*design.g+.071*design.r+.071*crest);
	glow+=alloy*(.061+.12*shine)*design.g;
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
