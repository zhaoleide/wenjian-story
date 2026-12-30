shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, fog_disabled, specular_disabled;
#include "res://shaders/sight.gdshaderinc"
uniform float breeze = 0.;
uniform sampler2D turf: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sand: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D street: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int zone;
uniform float dusk;
uniform vec3 aura;
uniform vec3 origin;
uniform vec3 horizon=vec3(.422,.601,.666);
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
	float eye_range=length(world-CAMERA_POSITION_WORLD);
	float d=haze_distance(eye_range);
	// Dissolve into the sky before the far clip plane can bisect a summit.
	if(eye_range>147.){
		float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
		if(grain<smoothstep(147.,196.,eye_range)) discard;
	}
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
	// The packed land survey stores metres to the closest lane or bridge.
	float approach_road=1.-smoothstep(1.67,3.86,UV.y+.82*(small-.5)+.93*(mottle-.5));
	lane=mix(lane,approach_road,smoothstep(24.,54.,length(p)));
	vec3 slabs=road*vec3(1.11,1.45,1.64)*mix(.83,1.28,cloud);
	vec3 dust=ground*vec3(1.837,1.771,1.499);
	float paved=smoothstep(.169,.783,cloud)*smoothstep(.0,.463,small);
	c=mix(c,mix(dust,slabs,.694*paved),lane*.931);
	if(zone==4){
		vec2 a=abs(p);
		float b=UV.y+.118*(mottle-.5);
		b=min(b,min(a.x,abs(a.y))+(smoothstep(28.,48.,length(a))*4.));
		float curb=1.-smoothstep(.0,.048,abs(b-3.069));
		float clean=1.-smoothstep(3.1,3.22,b);
		vec3 block=stones*vec3(.767,1.031,1.124)*(.841+.351*cloud);
		c=mix(c,mix(block,slabs*1.052,clean)+curb*vec3(.11,.089,.049),smoothstep(.01,2.17,border+cloud*3.-.861));
		float shade=1.-smoothstep(.5,3.,min(abs(a.x-16.),abs(a.y-21.)));
		c*=1.-shade*.28*(1.-smoothstep(22.,36.,length(a)));
		float garden=smoothstep(4.1,7.4,UV.y+cloud*.87+small*.6)*smoothstep(17.,23.,UV2.y);
		float verge=smoothstep(10.,15.,UV2.x)*smoothstep(26.,44.,length(p));
		vec3 lawn=mix(vec3(.073,.174,.118),vec3(.419,.377,.152),cloud)*(.14+3.46*grain);
		c=mix(c,lawn,verge*garden*.916);
		vec2 court=p-vec2(156.,-108.);
		float radius=length(court);
		float ring=1.-smoothstep(.02,.115,min(abs(radius-8.),abs(radius-13.)));
		float bloom=cos(8.*atan(court.y,court.x));
		float badge=1.-smoothstep(.08,.219,abs(radius-10.31-1.61*bloom));
		c=mix(c,mix(slabs,stones,.347),1.-smoothstep(14.,15.,radius));
		c=mix(c,vec3(.582,.308,.106),max(ring,badge)*(.774+.21*small));
		float borderstone=1.-smoothstep(10.5,12.2,UV2.x);
		c=mix(c,slabs*vec3(.739,.853,.922),borderstone);
		c+=vec3(.223,.176,.064)*(1.-smoothstep(.05,.124,abs(UV2.x-10.61)));
	}
	float fissure=noise(p*.169+vec2(.92*mottle,.58*small));
	float cracks=1.-smoothstep(.0,.036,abs(fissure-.512));
	// Frost follows the lee side of each drift. Thin ice is left in
	// the ruts where passing feet have compressed the snow.
	float sparkle=.0;
	if(zone==5){
		vec3 pine=vec3(.031,.131,.105)*(.37+4.1*grain);
		c=mix(mix(pine,c,.37),dust*vec3(.89,.742,.71),lane*.753);
	}else if(zone==6){
		c=mix(c,vec3(.623,.232,.267)*(.52+2.71*grain),.42*smoothstep(.263,.74,mottle));
		float blossom=smoothstep(.68,.77,noise(p*13.53))*smoothstep(.35,.721,cloud+.27*small);
		c=mix(c,vec3(.97,.47,.51),blossom*.887);
	}else if(zone==7){
		// UV.y is the distance to the nearest pass. Both banks and the
		// snowy upper slopes follow the continuous metre grid across tiles.
		float blot=noise(rot*.045+cloud*.31);
		float west=1.-smoothstep(-134.,-102.,p.x+19.*blot-9.);
		float south=smoothstep(69.,135.,p.y+24.*blot);
		float forest=west*(1.-smoothstep(32.,86.,abs(p.y)));
		float charred=smoothstep(48.,136.,p.x+blot*42.)*(1.-smoothstep(51.,99.,p.y));
		float slate=smoothstep(.53,.81,.36*small+.29*cloud+.18*fissure+.28*mottle);
		vec3 moor=mix(vec3(.042,.137,.126),vec3(.13,.29,.168),blot);
		moor=mix(moor,vec3(.039,.199,.111),forest);
		moor=mix(moor,mix(vec3(.164,.127,.097),vec3(.38,.229,.118),cloud),max(west*(1.-forest)*.79,south*.84));
		moor=mix(moor,vec3(.128,.112,.146),charred*.91);
		vec3 grass=moor*(.242+4.7*grain)*(.63+.63*mottle+.31*cloud);
		vec3 grit=ground*vec3(.919,1.183,1.329);
		grass=mix(grass,grit*(.56+.59*cloud),slate*(.23+charred*.43));
		float windward=UV2.y+(mottle-.5)*6.+(blot-.5)*28.;
		vec3 rime=mix(vec3(.298,.431,.562),vec3(.642,.785,.812),cloud)*(.57+1.73*grain);
		grass=mix(grass,rime,(1.-smoothstep(22.,83.,windward))*(.49+.49*small));
		vec3 shingle=mix(grit*.68,stones*vec3(.429,.67,.817),.18+.37*small);
		grass=mix(grass,shingle,1.-smoothstep(8.,13.3,UV2.x+1.8*small+1.1*cloud));
		float court=1.-smoothstep(18.,37.,length(p)+6.*(blot-.5));
		float yard=1.-smoothstep(18.,30.,length(p-vec2(112.,92.))+3.*fissure);
		float approach=1.-smoothstep(1.6,3.83,UV.y+(small-.5)*1.05+1.04*(mottle-.5));
		vec3 flagstone=mix(stones*vec3(.583,.882,1.12),slabs*vec3(.582,.724,.904),.39+.51*approach);
		vec3 trail=mix(dust*vec3(.809,.823,.912),flagstone,.16+.64*smoothstep(.13,.96,mottle+small*.17));
		c=mix(grass,trail,approach*(.91+.087*cloud));
		c=mix(c,flagstone,max(max(court,yard),1.-smoothstep(12.,16.,UV2.y)));
		c*=.76+.51*fissure;
	}else if(zone==8){
		float drift=noise(vec2(rot.x*.97,rot.y*5.43)+cloud*3.5+.57*mottle);
		float streak=pow(max(.0,1.-abs(drift-.61)*4.),3.);
		float thaw=clamp(.091+.71*lane+.37*(mottle-.5)+.21*(small-.5),.0,1.);
		float film=smoothstep(.41,.65,thaw);
		vec3 snow=mix(vec3(.463,.639,.822),vec3(.771,.852,.89),.27+.49*mottle+.24*drift)+.14*grain;
		snow*=.903+.105*drift+.053*streak;
		vec3 frosted=vec3(.138,.297,.441)+.219*ground+.13*road+.094*noise(p*1.9);
		float seam=abs(noise(rot*.427+.184*mottle)-.49);
		float hairline=1.-smoothstep(.002,.021,seam);
		vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
		vec3 ice=vec3(.63,.846,.91)*(.166+.462*pow(1.-abs(eye.y),4.)+.31*hairline);
		c=mix(snow,frosted+ice,film*.682+.142*thaw);
		c=mix(c,stones*vec3(1.29,1.46,2.12),smoothstep(.55,.843,cloud)*smoothstep(.348,.701,mottle));
		float flake=hash(floor(rot*83.));
		sparkle=smoothstep(.978,1.,flake)*pow(.5+.5*sin(43.*dot(eye.xz,vec2(.61,.93))+flake*921.+.47*breeze+82.*small),8.)*(1.-smoothstep(5.,12.,d));
	}else if(zone==9){
		vec3 ash=mix(stones*vec3(1.16,.601,.461),dust*vec3(.97,.423,.334),cloud*.92);
		float slab=abs(noise(rot*.68+.31*mottle+.072*small)-.461);
		float seam=(1.-smoothstep(.0,.029,slab))*smoothstep(.39,.761,cloud);
		float soot=smoothstep(.154,.689,small*.47+cloud*.21+grain);
		c=mix(ash,slabs*vec3(1.36,.589,.424),.71*lane)*(.594+.411*soot);
		c=mix(c,vec3(.081,.049,.069)*(.517+grain*3.),smoothstep(.19,.92,cloud)*.516);
		c*=1.-seam*.641;
		c+=vec3(.35,.064,.015)*seam*smoothstep(.5,.67,small);
		c*=1.-.819*cracks;
	}
	if(zone!=7 && zone!=4){
		float bank=1.-smoothstep(9.1,13.8,UV2.x+1.86*small+.81*cloud);
		vec3 gravel=zone==8?vec3(.467,.618,.746):zone==9?vec3(.277,.107,.087):vec3(.101,.18,.172);
		c=mix(c,gravel*(.427+grain*2.51),bank*.893);
		float circle=1.-smoothstep(11.,15.63,UV2.y+1.8*mottle);
		c=mix(c,slabs*mix(vec3(.863,.935,1.),vec3(.997,.571,.47),float(zone==9)),circle*.729);
		c+=vec3(.19,.136,.065)*(1.-smoothstep(.04,.212,abs(UV2.y-10.73)));
	}
	c*=.822+.307*mottle;
    vec2 wind=vec2(breeze*.028,.0);
    float canopy=noise(.192*p+wind)+.284*noise(.741*p-wind*1.343);
    float sunlit=smoothstep(.474,.865,canopy);
    float cloud_shadow=(1.-sunlit)*(1.-dusk)*((zone==8 || zone==9)?.46:.928);
    c*=mix(vec3(1.038,1.041,1.011),vec3(.632,.681,.843),cloud_shadow);
    float ridge=smoothstep(.144,.591,grain+small*.096);
    c*=.917+ridge*.156;
	c=mix(c,ground*vec3(.717,.916,1.337),1.-smoothstep(-5.,.1,border));
	// From above, retain enough contrast to follow the road to the next block.
	float overhead=smoothstep(8.,21.,CAMERA_POSITION_WORLD.y-world.y);
	float fog=clamp(1.-exp(-max(.0,d-7.)*(.0041+mix(.0093,.0038,overhead)*smoothstep(12.,73.,d))),.0,.971);
	vec3 glow=vec3(.611,.943,1.24)*sparkle;
	if(zone==4){
		vec2 tile=vec2(abs(p.x)-4.,abs(p.y)-8.);
		float pool=exp(-.157*dot(tile,tile))+.86*exp(-.143*dot(p,p));
		glow=vec3(.446,.198,.031)*pool*(.124+.487*dusk);
	}
	if(zone==9){
		glow+=vec3(1.6,.295,.023)*pow(cracks,2.)*smoothstep(.24,.619,mottle)*(.563+.367*sin(breeze*.91+cloud*5.));
	} else if(zone==7){
		float storm=max(1.-smoothstep(20.,59.,length(p)),max(smoothstep(65.,126.,p.x),smoothstep(92.,150.,p.y)));
		glow+=vec3(.051,.268,.539)*storm*cracks*smoothstep(.49,.8,cloud)*(.76+.235*sin(1.64*breeze+p.x*.21));
	}
	if(zone!=4 && p.y>29.) {
        vec2 local=p-vec2(float(zone%5-2)*3.,51.);
        float depth=length(local);
        float inner=1.-smoothstep(6.8,11.7,depth);
        c=mix(c,(.065+stones)*vec3(.35,.55,.69),inner);
        glow*=1.-inner;
        vec3 minerals=vec3(.025,.194,.246)*exp(-abs(depth-6.9));
        float z=sin(atan(local.y,local.x)*8.0);
        glow+=minerals*(.61+.19*z+.117*cos(2.31*breeze));
        float rim=1.-smoothstep(.0,.07,abs(depth-4.112));
        glow+=vec3(.127,.243,.298)*(rim+step(.97,z)*.387)*inner;
    }
	glow+=aura*.115*max(0.,1.-dot(origin-world,origin-world)/19.);
	float far_bank=smoothstep(97.,174.,eye_range);
	ALBEDO=c*(1.-fog)*(1.-far_bank);
	vec3 haze=zone==7?vec3(.103,.204,.353):vec3(.395,.59,.716);
	EMISSION=mix(c*mix(vec3(.391,.435,.581),vec3(.087,.136,.271),dusk)+glow,mix(haze,vec3(.036,.086,.154),dusk),fog);
	EMISSION=mix(EMISSION,horizon,far_bank);
}
void light(){
	float ndl=dot(normalize(NORMAL),LIGHT);
	DIFFUSE_LIGHT+=LIGHT_COLOR*(.31831*mix(smoothstep(-.16,.32,ndl),max(ndl,0.),.522))*ATTENUATION;
}
