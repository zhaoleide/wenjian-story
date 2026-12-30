shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/mirrors.gdshaderinc"
uniform float clock;
uniform vec3 horizon=vec3(.422,.601,.666);
uniform float dusk;
uniform float flash;
uniform int district=7;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float edge=abs(UV.x);
	vec2 v=vec2(UV.x*10.,UV.y);
	float t=clock*(district==8?.019:district==4?.261:district==9?.318:.81);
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
	float white=district==7?1.-smoothstep(0.,16.,abs(UV.y+172.)):0.;
	vec3 result=mix(depth,sky,.262+.51*fr)+vec3(.205,.367,.432)*(froth+white*b);
	result+=vec3(.93,.96,1.)*pow(max(.0,reflect(-eye,n).y),14.)*smoothstep(.53,.91,b)*.32;
	if(district==8){
		float vein=1.-smoothstep(.003,.027,abs(noise(v*.57+.053*c)-.52));
		result=mix(result,vec3(.45,.736,.918)*(.49+.52*a),.724)+vein*.243;
	}else if(district==9){
		float lava=smoothstep(.367,.703,.31*a+.49*b+.22*c);
		result=mix(vec3(.12,.036,.073),vec3(1.79,.322,.064),lava*.88);
	}else if(district==6 || district==2){
		result+=vec3(.121,.035,.099)*(.423+fr);
	}else if(district==4 || district==1){
		result*=vec3(.66,1.22,.907);
		result+=dusk*vec3(.85,.391,.077)*pow(edge,6.)*smoothstep(.46,.77,a+.27*b);
	}
	result*=mix(vec3(1.),vec3(.32,.54,.76),dusk);
	result+=vec3(.102,.214,.341)*flash*(.22+.472*c);
	if(district==7){
		ALBEDO=mix(result,vec3(.093,.188,.327)*(1.-dusk*.68),smoothstep(32.,151.,dist));
	}else{
		vec3 haze=mix(vec3(.395,.59,.716),vec3(.036,.086,.154),dusk);
		ALBEDO=mix(result,haze,smoothstep(46.,171.,dist));
	}
	ALBEDO=mix(ALBEDO,horizon,smoothstep(93.,174.,dist));
}
