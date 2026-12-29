import * as T from 'three'
import ranges from '../assets/ranges.webp'

// View-dependent distant mountains. The horizon stays fixed relative to north
// as the player moves and disappears into the same fog as the terrain.
export function mountains() {
  const sky = new T.TextureLoader().load(ranges)
  sky.colorSpace = T.SRGBColorSpace
  sky.wrapS = T.MirroredRepeatWrapping
  const material = new T.ShaderMaterial({
    side: T.BackSide,
    depthWrite: false,
    uniforms: { ranges: { value: sky }, mist: { value: new T.Color() } },
    vertexShader: /* glsl */ `
      varying vec2 sampleUV;
      varying float rise;
      void main(){
        rise = position.y / 84.;
        sampleUV = vec2(uv.x*2.+.19, .073+rise*.963);
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.);
      }
    `,
    fragmentShader: /* glsl */ `
      uniform vec3 mist;
      uniform sampler2D ranges;
      varying vec2 sampleUV;
      varying float rise;
      void main(){
        vec3 dawn = texture2D(ranges,sampleUV).rgb;
        float brightness = dot(mist,vec3(.35,.48,.17));
        vec3 shade = mix(vec3(.057,.155,.32), vec3(1.03,1.,.949),smoothstep(.05,.41,brightness));
        vec3 sky = dawn * shade;
        gl_FragColor = vec4(mix(mist,sky,smoothstep(-.008,.145,rise)),1.);
        #include <colorspace_fragment>
      }
    `,
  })
  const dome = new T.Mesh(new T.SphereGeometry(84, 88, 40), material)
  dome.frustumCulled = false
  dome.renderOrder = 11
  return dome
}

// Only in portrait view, isolate the subject optically. Render the actual
// surroundings at lower resolution through the same lens. The full-resolution
// character keeps hardware MSAA, including fine alpha-tested hair and lashes.
export class PortraitFocus {
  private buffer = new T.WebGLRenderTarget(1, 1, { colorSpace: T.SRGBColorSpace })
  private backdrop = new T.Scene()
  private ortho = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1)
  private step = new T.Vector2()
  constructor() {
    const blur = new T.ShaderMaterial({
      uniforms: { image: { value: this.buffer.texture }, stepSize: { value: this.step } },
      depthWrite: false,
      depthTest: false,
      vertexShader: /* glsl */ `
        varying vec2 sampleUV;
        void main(){
          sampleUV=uv;
          gl_Position=vec4(position.xy,0.,1.);
        }
      `,
      fragmentShader: /* glsl */ `
        uniform sampler2D image;
        uniform vec2 stepSize;
        varying vec2 sampleUV;
        void main(){
          vec3 sum=vec3(0.);
          float weight=0.;
          vec2 direction=vec2(.0,1.);
          for(int i=0;i<24;++i){
            float r=sqrt((float(i)+.5)/24.);
            vec3 c=texture2D(image,sampleUV+direction*stepSize*r).rgb;
            float w=1.+dot(c,vec3(1.54,1.7,1.21));
            sum+=c*w;
            weight+=w;
            direction=mat2(-.73737,.67549,-.67549,-.73737)*direction;
          }
          vec2 p=sampleUV-.5;
          vec3 result=sum/weight;
          gl_FragColor=vec4(result*(.94-.88*dot(p,p)),1.);
          #include <colorspace_fragment>
        }
      `,
    })
    this.backdrop.add(new T.Mesh(new T.PlaneGeometry(2, 2), blur))
  }

  draw(renderer: T.WebGLRenderer, scene: T.Scene, lens: T.PerspectiveCamera, actor: T.Group, distance: number) {
    const width = Math.ceil(innerWidth * 0.46),
      height = Math.ceil(innerHeight * 0.46)
    this.buffer.setSize(width, height)
    const radius = 0.013 / Math.max(1, distance * 0.56)
    this.step.set(radius / lens.aspect, radius)
    const layer = 1
    const background = scene.background
    const shadows = renderer.shadowMap.autoUpdate
    const clear = renderer.autoClear
    const mask = lens.layers.mask
    const target = renderer.getRenderTarget()
    const visible = actor.visible
    try {
      actor.visible = false
      renderer.setRenderTarget(this.buffer)
      renderer.render(scene, lens)
      actor.visible = visible
      renderer.setRenderTarget(target)
      renderer.render(this.backdrop, this.ortho)
      actor.traverse(o => o.layers.enable(layer))
      scene.traverseVisible(o => {
        if (o instanceof T.Light) o.layers.enable(layer)
      })
      lens.layers.set(layer)
      scene.background = null
      renderer.autoClear = false
      renderer.shadowMap.autoUpdate = false
      renderer.clearDepth()
      renderer.render(scene, lens)
    } finally {
      renderer.autoClear = clear
      renderer.shadowMap.autoUpdate = shadows
      lens.layers.mask = mask
      scene.background = background
      actor.visible = visible
      renderer.setRenderTarget(target)
    }
  }
}
