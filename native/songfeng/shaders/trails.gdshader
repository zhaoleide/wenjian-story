shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, fog_disabled, specular_disabled;
uniform sampler2D turf: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sand: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D street: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int zone;
uniform float dusk;
uniform vec3 aura;
uniform vec3 origin;
varying vec3 world;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 seed){
	vec3 v=fract(vec3(seed.xyx)*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 seed){
	vec2 v=floor(seed), f=fract(seed); f=f*f*(3.-2.*f);
	return mix(mix(hash(v),hash(v+vec2(1.,0.)),f.x),mix(hash(v+vec2(0.,1.)),hash(v+1.),f.x),f.y);
}
void fragment(){
	float d=length(world-CAMERA_POSITION_WORLD);
	float border=UV.x;
	float small=noise(p*2.64);
	float cloud=noise(p*.141);
	float mottle=noise(p*.57);
	vec2 rot=mat2(vec2(.79,.613),vec2(-.613,.79))*p;
	vec3 leaves=texture(turf,rot*.1433).rgb;
	vec3 ground=texture(sand,rot*.264).rgb;
	vec3 road=texture(street,p*.196).rgb;
	vec3 stones=texture(moss,p*.291).rgb;
	float grain=dot(leaves,vec3(.32,.57,.11))+.451*dot(ground,vec3(.34,.51,.15));
	vec3 fern=zone==2?vec3(.199,.193,.226):vec3(.063,.19,.098);
	vec3 sunny=zone==2?vec3(.49,.33,.237):vec3(.329,.412,.087);
	vec3 c=mix(fern,sunny,smoothstep(.28,.93,cloud*.68+.24*mottle+.23*small));
	c*=.181+3.71*grain;
	float path=abs(p.x+sin(p.y*.183)*4.137+cos(p.y*.127)*1.763);
	float branch=abs(p.y+sin(p.x*.169)*5.53+p.x*.47);
	float width=min(path,branch)+2.47*mottle+1.298*small;
	float lane=1.-smoothstep(2.21,5.96,width);
	vec3 slabs=road*vec3(1.11,1.45,1.64)*mix(.83,1.28,cloud);
	vec3 dust=ground*vec3(1.837,1.771,1.499);
	float paved=smoothstep(.169,.783,cloud)*smoothstep(.0,.463,small);
	c=mix(c,mix(dust,slabs,.694*paved),lane*.931);
	if(zone==4){
		vec2 a=abs(p);
		float b=min(a.x,a.y)+mottle*.212;
		float curb=1.-smoothstep(.0,.048,abs(b-3.069));
		float clean=1.-smoothstep(3.1,3.22,b);
		vec3 block=stones*vec3(.767,1.031,1.124)*(.841+.351*cloud);
		c=mix(c,mix(block,slabs*1.052,clean)+curb*vec3(.11,.089,.049),smoothstep(.01,2.17,border+cloud*3.-.861));
		float shade=1.-smoothstep(.5,3.,min(abs(a.x-16.),abs(a.y-21.)));
		c*=1.-shade*.28;
	}
	c*=.839+.338*mottle;
	c=mix(c,ground*vec3(.717,.916,1.337),1.-smoothstep(-5.,.1,border));
	float fog=clamp(1.-exp(-max(.0,d-7.)*(.0041+.0093*smoothstep(12.,73.,d))),.0,.971);
	vec3 glow=vec3(.0);
	if(zone==4){
		vec2 tile=vec2(abs(p.x)-4.,abs(p.y)-8.);
		float pool=exp(-.157*dot(tile,tile))+.86*exp(-.143*dot(p,p));
		glow=vec3(.6,.265,.04)*pool*(.136+.81*dusk);
	}
	glow+=aura*.115*max(0.,1.-dot(origin-world,origin-world)/19.);
	ALBEDO=c*(1.-fog);
	EMISSION=mix(c*mix(vec3(.391,.435,.581),vec3(.087,.136,.271),dusk)+glow,mix(vec3(.395,.59,.716),vec3(.036,.086,.154),dusk),fog);
}
void light(){
	float ndl=dot(normalize(NORMAL),LIGHT);
	DIFFUSE_LIGHT+=LIGHT_COLOR*(.31831*mix(smoothstep(-.16,.32,ndl),max(ndl,0.),.522))*ATTENUATION;
}
