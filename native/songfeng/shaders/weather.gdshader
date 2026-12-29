shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform float breeze = 0.;
uniform int zone;
uniform vec4 tint:source_color;
varying float alpha;
varying float energy;
void vertex(){
	vec4 pick=INSTANCE_CUSTOM;
	vec3 center=MODEL_MATRIX[3].xyz;
	float t=breeze;
	bool rain=zone==7 || zone==12;
	bool flower=zone==2 || zone==6;
	bool snow=zone==8;
	float rate=(rain?1.26:flower?.203:snow?.175:.199)*(.76+.561*pick.x);
	float phase=fract(pick.y+t*rate);
	float drift=pick.w*TAU;
	float h=(rain||flower||snow?1.-phase:phase)*(rain?12.:flower||snow?9.:5.);
	float wobble=sin(t*.932+drift);
	center+=vec3((phase-.5)*2.44+1.272*wobble,h+.062,.98*cos(t*.912+pick.y*7.));
	float d=length(CAMERA_POSITION_WORLD-center);
	float width=(rain?.038:flower?.173:snow?.091:.094)*(.65+.684*pick.z);
	float height=rain?.681*pick.z+.173:width;
	float angle=rain?.121:drift+t*.827;
	if(flower) width*=.27+.73*abs(sin(drift+2.14*t));
	vec2 move=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*(VERTEX.xy*vec2(width,height));
	vec3 place=center+INV_VIEW_MATRIX[0].xyz*move.x+INV_VIEW_MATRIX[1].xyz*move.y;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(place,1.);
	alpha=smoothstep(.0,.111,phase)*(1.-smoothstep(.814,1.,phase))*smoothstep(1.,4.,d)*(1.-smoothstep(17.,45.,d));
	energy=pick.z*.86+.64+.241*sin(drift+t*1.836);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	if(zone==2||zone==6){
		p.x*=1.57-.41*p.y;
		ALBEDO=mix(tint.rgb,vec3(1.,.731,.853),UV.y)*1.37;
		ALPHA=alpha*(1.-smoothstep(.78,1.,length(p)));
	}else if(zone==7||zone==12){
		ALBEDO=tint.rgb*1.64;
		ALPHA=.486*alpha*(1.-smoothstep(.03,1.,r));
	}else{
		ALBEDO=tint.rgb*energy*(zone==8?1.3:2.6);
		ALPHA=alpha*(1.-smoothstep(.136,1.,r));
	}
}
