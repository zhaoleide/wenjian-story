shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float breeze = 0.;
uniform float dusk;
uniform bool autumn;
uniform bool prairie=false;
uniform vec2 plain_origin;
uniform int zone;
uniform vec3 traveler;
uniform float clip_distance=38.;
varying vec3 paint;
varying float dust;
void vertex(){
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 offset=pos-traveler;
	float faraway=distance(pos,CAMERA_POSITION_WORLD);
	float stubble=1.-smoothstep(.57*clip_distance,clip_distance,faraway);
	float flatten=1.-smoothstep(.26,1.03,length(offset.xz));
	float wind=sin(pos.x*.716+pos.z*.613+breeze*1.61);
	float fit=UV.y;
	float field=sin(pos.x*.646+sin(pos.z*.467))+cos(pos.z*.799-pos.x*.153);
	float streak=sin(2.433*pos.z+2.081*wind+.883*pos.x);
	float gleam=clamp(.428+.293*field+.14*wind+.162*COLOR.r,.0,1.);
	vec3 deep=autumn?vec3(.104,.072,.091):vec3(.011,.064,.042);
	vec3 mid=autumn?vec3(.463,.282,.236):vec3(.131,.279,.092);
	vec3 gold=autumn?vec3(.863,.619,.31):vec3(.578,.616,.134);
	if(zone==5){ deep*=.72;mid=vec3(.053,.17,.107);gold=vec3(.419,.513,.116); }
	if(zone==6){ mid=vec3(.24,.227,.211);gold=vec3(.95,.496,.48); }
	if(zone==7){ deep=vec3(.006,.027,.061);mid=vec3(.031,.115,.176);gold=vec3(.267,.379,.641); }
	if(zone==8){ deep=vec3(.106,.187,.291);mid=vec3(.281,.446,.479);gold=vec3(.818,.93,1.); }
	if(zone==9){ deep=vec3(.071,.016,.037);mid=vec3(.272,.116,.071);gold=vec3(.672,.348,.091); }
	if(prairie){
		float warm=smoothstep(61.,142.,pos.z-plain_origin.y)+.74*(1.-smoothstep(-101.,-51.,pos.z-plain_origin.y));
		float ash=smoothstep(48.,132.,pos.x-plain_origin.x);
		deep=mix(vec3(.009,.042,.041),vec3(.027,.041,.075),ash);
		mid=mix(vec3(.043,.211,.119),vec3(.117,.176,.243),ash);
		gold=mix(vec3(.315,.521,.26),vec3(.622,.741,.887),ash);
		mid=mix(mid,vec3(.263,.206,.107),warm*(1.-ash));
		gold=mix(gold,vec3(.653,.523,.15),warm*(1.-ash));
	}
	paint=mix(deep,mix(mid,gold,gleam),(.049+.934*pow(fit,.782))*(.71+.233*COLOR.r+.162*streak));
	paint+=fit*fit*vec3(.051,.069,.067);
	if(UV.x>1.6){
        vec3 bloom=zone==7?vec3(.146,.536,1.233):autumn?vec3(.983,.146,.189):vec3(.203,.246,.91);
        vec3 centre=mix(vec3(.995,.447,.024),vec3(1.242,.778,.101),COLOR.r);
        paint=COLOR.b>.5?centre:mix(bloom,vec3(1.129,1.014,.879),.123+.349*COLOR.g+.346*COLOR.r);
    }else if(UV.x>.51){
		vec3 light0=zone==7?vec3(.164,.627,1.063):autumn?vec3(.963,.314,.297):vec3(.156,.421,.891);
		paint=mix(light0,zone==7?vec3(.82,1.131,1.479):vec3(1.084,.871,.549),COLOR.r*COLOR.r)*(.617+.341*fit);
	}
	float fleck=.5+.5*sin(pos.x*.537+pos.z*.249+1.139*cos(pos.z*.741)+breeze*.227);
    float back=pow(max(.0,dot(normalize(CAMERA_POSITION_WORLD-pos),vec3(.56,-.12,-.81))),3.);
    paint*=mix(vec3(.531,.637,.836),vec3(1.193,1.108,.983),fleck);
    paint+=vec3(.213,.149,.024)*back*pow(fit,4.)*fleck;
    paint*=mix(vec3(1.),vec3(.177,.267,.443),dusk);
	paint=mix(paint,mix(zone==7?vec3(.052,.123,.279):vec3(.395,.59,.716),vec3(.036,.086,.154),dusk),1.-exp(-max(.0,faraway-7.)*.0069));
	vec3 sway=vec3(.091*wind+.027*streak,.0,.041*wind-.013*streak);
	sway.xz+=offset.xz*flatten*.836;
	sway.y=-flatten*.196;
	vec3 bend=inverse(mat3(MODEL_MATRIX))*sway;
	VERTEX+=bend*(fit*fit);
	VERTEX.y*=stubble*smoothstep(.61,1.684,faraway);
	dust=faraway;
}
void fragment(){ALBEDO=paint;}
