shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float dusk;
instance uniform float offset;
instance uniform bool subterranean=false;
varying float depth;
void vertex(){
	depth=length(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	VERTEX.z+=1.39*pow(max(0.,UV.y),2.);
}
float hash(vec2 p) {
    vec3 p3=fract(vec3(p.xyx)*.1031);
    p3+=dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
    vec2 a=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),f.x),f.y);
}
void fragment(){
	float t=TIME*.83;
	vec2 p=UV+offset;
	float curtain=noise(p*vec2(7.,2.)-vec2(0.,.14*t));
	float side=abs(UV.x-.5);
	float base=smoothstep(.69,.98,UV.y);
	float boundary=1.-smoothstep(.347,.516,side-.106*(curtain-.46)-.131*base);
	float down=pow(max(0.,UV.y+.121),.724);
	vec2 point=vec2(p.x+.017*curtain+.007*sin(4.1*t+UV.y*8.),down);
	float broad=noise(point*vec2(9.,4.)-vec2(.0,2.85*t));
	float strings=noise(point*vec2(47.,11.)-vec2(.0,8.21*t));
	float foam=noise(point*vec2(79.,38.)-vec2(.0,31.*t));
	float wash=clamp(broad*.31+strings*.443+foam*.182+.297*base,.0,1.);
	vec3 color=mix(vec3(.161,.531,.624),vec3(1.174,1.411,1.453),wash);
	float mist=1.-exp(-depth*.0089);
	ALBEDO=mix(color*mix(vec3(1.),vec3(.137,.292,.51),dusk),mix(vec3(.396,.589,.716),vec3(.036,.086,.154),dusk),mist);
	if (subterranean) {
		ALBEDO=mix(vec3(.018,.057,.136),vec3(.169,.468,.641),pow(wash,1.27));
		boundary*=.58+.16*curtain;
	}
	ALPHA=boundary*(.285+.69*curtain+.19*wash)*smoothstep(.0,.128,UV.y)*(1.-smoothstep(.923,1.,UV.y));
}
