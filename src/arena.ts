import { angle, dist, type Pos } from './common'
import type { Arena } from './realms'
import { separate } from './bounds'

// Each boundary is shared by the mesh, the map and the combat solver.
export function radiusAt(kind:Arena,a:number){
  const x=Math.abs(Math.sin(a)),z=Math.abs(Math.cos(a))
  function box(u:number,v:number,n=7){return Math.pow((x/u)**n+(z/v)**n,-1/n)}
  switch(kind){
    case 'bridge':return box(8.9,17)
    case 'aisle':return box(16,9.4)
    case 'court':return box(14,13)
    case 'ring':return 13.7
    case 'cross':return Math.max(box(7.3,16),box(16,7.3))
    case 'hall':return box(11.7,16,3.7)
    case 'isle':return 13.35+1.39*Math.sin(5*a)+.81*Math.cos(3*a+.74)+.62*Math.sin(8*a)
    case 'spiral':return 13.1+1.82*Math.sin(3*a)+.71*Math.sin(6*a)
    case 'octagon':return 13.4/Math.cos(a-Math.PI/4*Math.round(a*4/Math.PI))
  }
}
export function posts(shape:Arena){
  if(shape==='hall'||shape==='court'||shape==='aisle')return [-1,1].flatMap(d=>[-1,1].map(z=>({x:d*(shape==='aisle'?9.5:7),z:z*(shape==='aisle'?4.95:8.6)})))
  if(shape==='spiral')return Array.from({length:3},(_,i)=>({x:Math.sin(i*2.094)*8,z:Math.cos(i*2.094)*8}))
  return []
}
const center={x:0,z:0}
export function keepInside(p:Pos,shape:Arena,r:number,obstacles:Pos[]){
  for(const o of obstacles)separate(p,o,r+.73)
  const limit=radiusAt(shape,angle(center,p))-r
  const d=dist(center,p)
  if(d>limit){p.x*=limit/d;p.z*=limit/d}
}
