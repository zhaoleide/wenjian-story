shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/mirrors.gdshaderinc"
uniform float clock;
uniform float dusk;
uniform float flash;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float edge=abs(UV.x);
	vec2 v=vec2(UV.x*10.,UV.y);
	float t=clock*.81;
	float a=noise(v*vec2(.54,.27)-vec2(.14,1.04)*t);
	float b=noise(v*vec2(1.57,2.73)+.44*a+vec2(.35,-1.21)*t);
	float c=noise(v*vec2(3.91,6.71)-vec2(.63,1.87)*t);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
	vec3 n=normalize(vec3(.16*(a-.5),1.,.22*(b-.5)+.05*c));
	float fr=pow(clamp(1.-dot(n,eye),0.,1.),3.);
	float dist=distance(CAMERA_POSITION_WORLD,pos);
	vec3 ray=reflect(-eye,n);
	vec3 depth=mix(vec3(.009,.065,.129),vec3(.028,.236,.241),smoothstep(.02,.79,edge*.55+a*.46));
	vec3 sky=mix(vec3(.071,.161,.278),vec3(.216,.381,.487),a);
	if (steps>0 && dist<45.) {
		vec4 reflected=reflection(VERTEX+mat3(VIEW_MATRIX)*n*.038,mat3(VIEW_MATRIX)*ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,b);
		sky=mix(sky,reflected.rgb,reflected.a*(1.-smoothstep(32.,45.,dist)));
	}
	float ripple=sin(112.*UV.x+14.*a+3.6*b-2.31*t);
	float froth=smoothstep(.31,.72,edge*.57+.28*b+.08*ripple)*smoothstep(.4,.65,c);
	float white=1.-smoothstep(0.,16.,abs(UV.y+172.));
	vec3 result=mix(depth,sky,.262+.51*fr)+vec3(.205,.367,.432)*(froth+white*b);
	result+=vec3(.93,.96,1.)*pow(max(.0,reflect(-eye,n).y),14.)*smoothstep(.53,.91,b)*.32;
	result*=mix(vec3(1.),vec3(.32,.54,.76),dusk);
	result+=vec3(.102,.214,.341)*flash*(.22+.472*c);
	ALBEDO=mix(result,vec3(.093,.188,.327)*(1.-dusk*.68),smoothstep(32.,151.,dist));
}
