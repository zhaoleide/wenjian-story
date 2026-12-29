shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 tint;
instance uniform float beam;
varying float dist;
void vertex(){
	dist=length(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
}
float stroke(float p,float w){return 1.-smoothstep(w,w+.011,abs(p));}
void fragment(){
	vec2 v=(UV-.5)*2.;
	float r=length(v);
	float angle=atan(v.y,v.x);
	float t=TIME;
	float glow=.0;
	if(beam>.5){
		float streak=sin(UV.x*TAU*11.+t*1.49)+.251*sin(23.*TAU*UV.x-t*.86);
		float pulse=pow(.5+.5*sin(t*3.7+UV.y*7.),4.);
		glow=(.094+.29*pow(max(0.,streak*.78),6.)+.106*pulse)*pow(UV.y,2.);
	} else {
		float pattern=cos(angle*6.+t*1.182);
		float star=.621+.142*pattern;
		glow=.422*stroke(r-.887,.006)+.831*stroke(r-.799,.013)+stroke(r-star,.008)+.27*stroke(r-.31,.011);
		glow+=.193*smoothstep(.09,.51,r)*(1.-smoothstep(.726,.969,r));
		glow+=stroke(r-.905,.046)*smoothstep(.832,.99,pattern);
	}
	ALBEDO=tint*1.52;
	ALPHA=glow*(1.-smoothstep(47.,99.,dist));
}
