shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 traveler;
uniform vec3 aura;
uniform vec3 origin;
uniform float breeze;
uniform float dusk;
uniform float reach=31.;
varying vec3 tone;
varying float vein;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float distance0=distance(pos,CAMERA_POSITION_WORLD);
    float lod=1.-smoothstep(reach*.715,reach,distance(root,CAMERA_POSITION_WORLD));
    // Fold whole stalks down smoothly along the line from the lens to
    // the hem. Use the plant pivot so petals never tear away from stems.
    vec3 axis=traveler+vec3(0.,.43,0.)-CAMERA_POSITION_WORLD;
    float u=clamp(dot(root-CAMERA_POSITION_WORLD,axis)/max(.01,dot(axis,axis)),.0,1.);
    vec3 gap=root-(CAMERA_POSITION_WORLD+u*axis);
    gap.y*=.66;
    lod*=smoothstep(.71,1.78,length(gap));
    vec3 delta=pos-traveler;
    float flatten=(1.-smoothstep(.224,1.117,length(delta.xz)))*(1.-smoothstep(.4,2.6,abs(delta.y)));
    float wave=sin(pos.x*.661+pos.z*.889+breeze*1.71);
    float rip=sin(pos.z*1.833+wave*1.311+breeze*2.29);
    float kind=round(UV2.x*16.);
    float light0=float(kind==5.);
    float petal=float(kind==9.);
    float blade=float(kind==8.);
    float flex=clamp(VERTEX.y,0.,1.);
    vec3 drift=vec3(.084*wave,.0,.031*rip)+vec3(.021*rip,-.193*flatten,.0);
    drift.xz+=delta.xz*flatten*1.06;
    VERTEX+=inverse(mat3(MODEL_MATRIX))*drift*flex*(.27+.73*flex);
    VERTEX*=lod;
    vec3 normal0=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    vec3 view=normalize(CAMERA_POSITION_WORLD-pos);
    float light=abs(dot(normal0,normalize(vec3(.71,.82,.597))));
    float rim=pow(1.-abs(dot(normal0,view)),3.);
    float inner=.68+.32*(1.-UV2.y);
    float patch=.5+.5*sin(root.x*2.19+root.z*1.831);
    vec3 sun=mix(vec3(.64,.856,1.01),vec3(1.216,1.09,.943),patch);
    vec3 base=COLOR.rgb*inner*(.589+.462*light+.24*petal)*sun;
    base+=rim*mix(vec3(.017,.043,.01),vec3(.131,.079,.051),petal);
    base*=mix(vec3(1.),vec3(.193,.279,.477),dusk);
    base+=COLOR.rgb*light0*(1.031+.63*dusk+.173*rip);
    base+=aura*.147*max(0.,1.-dot(origin-pos,origin-pos)/20.);
    tone=mix(base,mix(vec3(.366,.497,.59),vec3(.046,.105,.186),dusk),smoothstep(6.,57.,distance0)*.57);
    vein=blade+.672*petal;
}
void fragment(){
    float rib=1.-smoothstep(.018,.055+fwidth(UV.x)*.37,abs(UV.x-.5));
    float fibers=smoothstep(.731,1.,sin(31.*UV.y-13.*abs(UV.x-.5)));
    ALBEDO=tone*(1.+vein*(rib*.183+.086*fibers)*(1.-smoothstep(.019,.11,fwidth(UV.y))));
}
