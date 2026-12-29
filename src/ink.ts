import * as T from 'three'

// Keep Three's shadow, normal, skinning and colour-space passes. Shade the
// local palette in broad bands, then let lights in the world tint those bands.
// The face is already painted, so it needs much less contrast than the silk.
const common = /* glsl */ `
vec3 gaze = isOrthographic ? vec3(0.,0.,1.) : normalize(vViewPosition);
float towards = max(0.,dot(normal, gaze));
float key = dot(normal, vec3(-.417, .637, .649));
float light = smoothstep(.085, .19, key);
float rim = pow(1.-towards, 3.1);
float edge = smoothstep(.06, .165, towards);
vec3 albedo = diffuseColor.rgb;
vec3 sceneLight = totalDiffuse / max(vec3(.042), albedo);
vec3 bounce = clamp(sceneLight, vec3(.16), vec3(1.42));
vec3 reflected = min(vec3(1.5), totalSpecular);
`

const ink = {
  portrait: /* glsl */ `
    vec3 paper = mix(vec3(.941,.862,.889),vec3(1.,.999,.992),smoothstep(-.43,.25,key));
    vec3 wash = albedo * paper * mix(vec3(1.), bounce, .058);
    // Very thin warm line at the jaw. Do not light the painted nostrils twice.
    outgoingLight = wash * mix(vec3(.62,.45,.45),vec3(1.),smoothstep(.025,.103,towards));
  `,
  painted: /* glsl */ `
    vec3 silk = mix(vec3(.908,.91,.988),vec3(1.04,1.02,1.03),light);
    outgoingLight = albedo * silk * mix(vec3(1.),bounce,.082) + min(.052, rim*.066)*vec3(.63,.6,.74);
  `,
  eye: /* glsl */ `
    outgoingLight = albedo * vec3(1.012,1.014,1.012) + .034*reflected;
  `,
  hair: /* glsl */ `
    float glint = smoothstep(.60,.64,key) - smoothstep(.75,.847,key);
    float top = smoothstep(.23,.72,normal.y);
    vec3 ink = albedo * mix(vec3(.71,.77,.89), vec3(1.16,1.14,1.21), light);
    vec3 sheen = vec3(.028,.028,.044) * glint * top;
    float backLight = max(0.,dot(normal,vec3(.84,.42,-.22)));
    vec3 sky = vec3(.084,.156,.218) * max(0.,dot(normal,vec3(-.87,.274,-.05)));
    vec3 gold = vec3(.297,.125,.067) * backLight;
    outgoingLight = mix(ink, ink*bounce, .097) + sheen + rim*(gold+sky) + .31*reflected;
    outgoingLight *= mix(.34,1.,edge);
  `,
  silk: /* glsl */ `
    vec3 silk = mix(vec3(.55,.614,.767),vec3(1.077,1.056,1.037),light);
    vec3 shade = albedo * silk * mix(vec3(1.),bounce,.23);
    float stroke = mix(.60,1.,edge);
    vec3 reflection = rim*vec3(.24,.34,.365)*(1.-.57*light);
    outgoingLight = (shade + .42 * reflected + reflection)*stroke + totalEmissiveRadiance;
  `,
  filigree: /* glsl */ `
    vec3 gilded = mix(vec3(.535,.448,.411),vec3(1.09,1.06,1.049),light);
    float shine = smoothstep(.706,.817,dot(normal,vec3(-.33,.566,.74)));
    vec3 gloss = (.11 + .26 * shine) * vec3(1., .842,.583) * (rim+.76*shine);
    outgoingLight = (albedo * gilded + .74 * reflected + gloss)*mix(.64,1.,edge) + totalEmissiveRadiance;
  `,
}

function palette(name: string): keyof typeof ink {
  if (['Face', 'Ear', 'Skin'].includes(name)) return 'portrait'
  if (['Hairline', 'JadeDrop', 'Collar'].includes(name)) return 'painted'
  if (['Eyes', 'Lashes'].includes(name)) return 'eye'
  if (['Locks', 'Wisps'].includes(name)) return 'hair'
  if (['Ornaments', 'Jian', 'Trim'].includes(name)) return 'filigree'
  return 'silk'
}

export function paintImmortal(node: T.SkinnedMesh) {
  const finish = palette(node.name)
  const mat = (node.material as T.MeshStandardMaterial).clone()
  if (mat.map) mat.map.anisotropy = 4
  if (node.name === 'Porcelain') mat.color.setRGB(1.235, 1.255, 1.28)
  if (node.name === 'SilkTie') mat.color.setRGB(2.5, 1.39, 1.23)
  if (node.name === 'JadeSilk' || node.name === 'Crane') mat.color.setRGB(1.1, 1.54, 1.59)
  if (node.name === 'Wisps') {
    mat.alphaToCoverage = true
    mat.alphaTest = 0.23
    node.castShadow = false
  }
  mat.customProgramCacheKey = () => 'jianxian-' + finish
  mat.onBeforeCompile = shader => {
    const end = '#include <opaque_fragment>'
    shader.fragmentShader = shader.fragmentShader.replace(end, common + ink[finish] + end)
  }
  node.material = mat
  return mat
}
