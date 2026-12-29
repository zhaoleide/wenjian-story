shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

instance uniform vec4 dye;
instance uniform float progress;

// Two superimposed octaves with fixed contact points. Each branch starts at
// the same point on the leader, even during the brief return stroke.
float hash(float u) {
	return fract(sin(u*17.831+1.62)*315.921)-.5;
}
float noise(float v) {
	return mix(hash(floor(v)),hash(floor(v)+1.),fract(v));
}
float leader(float t,float cycle) {
	float path=.289*noise(t*7.+cycle)+.101*noise(t*21.+cycle)+.046*noise(t*43.+cycle);
	return path*smoothstep(0.,.25,t);
}
float discharge(float d,float width){
	float w=width+min(.02,.47*fwidth(d));
	return 1.47*(1.-smoothstep(0.,w,abs(d)))+.738*exp(-39.*abs(d));
}
void fragment(){
	float t=1.-UV.y;
	float x=UV.x-.5;
	float k=floor(progress*6.75)*2.67;
	float d=x-leader(t,k);
	float arc=discharge(d,.013);
	for(int j=0;j<4;j++){
		float origin=.317+.18*float(j);
		float u=(origin-t)/.279;
		float spread=(j%2==0?.278:-.26);
		float a=x-leader(origin,k)-u*spread-.112*noise(14.*u+k)*u;
		arc+=discharge(a,.007)*(1.-smoothstep(.07,.99,u))*step(.0,u);
	}
	float fade=smoothstep(.0,.035,t)*(1.-smoothstep(.75,.995,t));
	ALBEDO=dye.rgb+vec3(.93,1.15,1.31)*(1.-smoothstep(.0,.012,abs(d)));
	ALPHA=clamp(dye.a*fade*arc,0.,1.);
}
