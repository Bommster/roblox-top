import * as T from 'three'

// Low, medium and solid opacity plus a soft light layer. One draw call per layer.
export function newTrails(scene){
  const unit=new T.BoxGeometry(1,1,1)
  const lanes=[0.28,0.65,1,0.14].map((opacity,i)=>{
    const mat=new T.MeshBasicMaterial({transparent:true,depthWrite:false,opacity,
      blending:i===3?T.AdditiveBlending:T.NormalBlending})
    const batch=new T.InstancedMesh(unit,mat,600)
    batch.frustumCulled=false
    batch.instanceMatrix.setUsage(T.DynamicDrawUsage)
    batch.renderOrder=i+3
    batch.count=0
    scene.add(batch)
    return batch
  })
  const obj=new T.Object3D(),start=new T.Vector3(),end=new T.Vector3()
  const colors=new Map()
  function draw(i,width,len,color){
    const batch=lanes[i]
    if(batch.count>=600)return
    obj.scale.set(width,width,len+width*0.33)
    obj.updateMatrix()
    batch.setColorAt(batch.count,color)
    batch.setMatrixAt(batch.count++,obj.matrix)
  }
  return strokes=>{
    for(const batch of lanes)batch.count=0
    if(strokes)for(const entry of strokes.split('|')){
      const [x,y,z,u,v,w,width,hex,alpha]=entry.split(',')
      start.set(+x,+y,+z)
      end.set(+u,+v,+w)
      const len=start.distanceTo(end)
      if(len<0.01)continue
      if(!colors.has(hex))colors.set(hex,new T.Color('#'+hex))
      obj.position.addVectors(start,end).multiplyScalar(0.5)
      obj.lookAt(end)
      draw(alpha>.8?2:alpha>.43?1:0,+width,len,colors.get(hex))
      if(alpha>.6)draw(3,+width*2.6,len,colors.get(hex))
    }
    for(const batch of lanes){
      if(!batch.count)continue
      batch.instanceMatrix.needsUpdate=true
      batch.instanceColor.needsUpdate=true
    }
  }
}
