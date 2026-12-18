import * as T from 'three'
import {LuauState} from 'luau-web'
import geo from '../build/geometry.json'
const $=id=>document.getElementById(id)
const scene=new T.Scene()
const camera=new T.PerspectiveCamera(48,1,.2,600)
const renderer=new T.WebGLRenderer({antialias:true,alpha:false})
renderer.setPixelRatio(Math.min(1.6,devicePixelRatio))
renderer.shadowMap.enabled=true
renderer.shadowMap.type=T.PCFShadowMap
document.body.prepend(renderer.domElement)
scene.background=new T.Color(0x197d97)
const sun=new T.DirectionalLight(0xfff1d0,2.15)
sun.position.set(-30,80,28)
sun.castShadow=true
Object.assign(sun.shadow.camera,{left:-104,right:104,top:105,bottom:-105,far:220})
sun.shadow.mapSize.set(2048,2048)
sun.shadow.bias=-.00023
sun.shadow.normalBias=.035
scene.add(sun,new T.HemisphereLight(0xfffeef,0xcae2fe,1.91))
function resize(){
  camera.aspect=innerWidth/innerHeight
  camera.updateProjectionMatrix()
  renderer.setSize(innerWidth,innerHeight)
}
resize()
window.onresize=resize
const unit={Block:new T.BoxGeometry(),Ball:new T.SphereGeometry(.5,16,10),Cylinder:new T.CylinderGeometry(.5,.5,1,36).rotateZ(-Math.PI/2)}
function basis(part){
  const [x,y,z,a,b,c,d,e,f,g,h,i]=part.cf
  const m=new T.Matrix4().set(a,b,c,x,d,e,f,y,g,h,i,z,0,0,0,1)
  return m.scale(new T.Vector3(...part.size))
}
const packs={},covers={}
for(const o of geo.stage){
  const key=[o.color,o.shape,o.group||''].join('-')
  ;(packs[key]??=[]).push(o)
}
for(const arr of Object.values(packs)){
  const o=arr[0]
  const mesh=new T.InstancedMesh(unit[o.shape],new T.MeshStandardMaterial({color:'#'+o.color}),arr.length)
  arr.forEach((p,i)=>mesh.setMatrixAt(i,basis(p)))
  mesh.castShadow=mesh.receiveShadow=true
  scene.add(mesh)
  if(o.group)(covers[o.group]??=[]).push(mesh)
}
function ring(color,r=2.7){
  const obj=new T.Mesh(new T.RingGeometry(r-.24,r,60),new T.MeshBasicMaterial({color,side:T.DoubleSide}))
  obj.rotation.x=-Math.PI/2
  scene.add(obj)
  return obj
}
const rigs=[]
function pirate(name,id){
  const g=new T.Group(),moving=[]
  for(const bit of geo.rigs[name]){
    const obj=new T.Mesh(unit[bit.shape],new T.MeshStandardMaterial({color:'#'+bit.color}))
    obj.castShadow=true
    obj.receiveShadow=true
    const base=basis(bit)
    if(bit.color==='53ffd8')obj.material.color.setHex(id?0x50ffdd:0xff6157)
    if(bit.joint){
      const leg=bit.joint.startsWith('leg'),s=bit.joint.includes('-')?-1:1
      const pivot=new T.Group()
      pivot.position.set(s*(leg ? .47 : 1.27),leg?1.82:3.61,0)
      base.premultiply(new T.Matrix4().makeTranslation(-pivot.position.x,-pivot.position.y,0))
      pivot.add(obj)
      g.add(pivot)
      moving.push({pivot,s,leg})
    }else g.add(obj)
    obj.applyMatrix4(base)
  }
  scene.add(g)
  const mark=ring(id?0x20ffce:0xff5839)
  rigs[id]={g,moving,mark,name,attack:0}
}
const skills=[
  [['Mist Veil','Sigilo'],['Hilt Bash','Aturdir'],['Gale Cut','Corte'],['Flurry','Furia']],
  [['Chain Shot','Frenar'],['Powder Seal','Silencio'],['Deadeye','Precisión'],['Fire Flask','Fuego']]
]
const classes=['Corsair','Gunslinger'],keys=['Q','E','R','F']
const buttons=[...$('skills').children]
let selected=0,charm=1,active=false,now=0,phase='waiting',previous='',tick,screenData
let queued=[],held=new Set(),zones=[],effects=[],lastMove=false
function refresh(){
  $('description').replaceChildren(...skills[selected].map(([s],i)=>{
    const d=document.createElement('div')
    d.innerHTML='<kbd>'+keys[i]+'</kbd>'+s
    return d
  }))
  for(const [name,idx] of [['classes',selected],['items',charm-1]]){
    ;[...$(name).children].forEach((el,i)=>el.classList.toggle('on',i===idx))
  }
}
for(let i=0;i<2;i++){
  $('classes').children[i].onclick=()=>{selected=i;refresh()}
  $('items').children[i].onclick=()=>{charm=i+1;refresh()}
}
refresh()
function dispose(obj){
  scene.remove(obj)
  obj.traverse(o=>{if(o.material)o.material.dispose();if(o.geometry&&!Object.values(unit).includes(o.geometry))o.geometry.dispose()})
}
function start(){
  for(const v of rigs){dispose(v.g);dispose(v.mark)}
  pirate(classes[selected],1)
  pirate(classes[1-selected],0)
  active=true;queued=[[classes[selected],charm]]
  $('menu').hidden=true
  $('hud').hidden=false
  $('labels').hidden=false
  $('finish').hidden=true
  previous='';screenData=null
}
$('start').onclick=start
$('replay').onclick=()=>{ $('menu').hidden=false;$('finish').hidden=true }
function command(name,x=0,z=0){
  if(active&&queued.length<6)queued.push([name,x,z])
}
$('lock').onclick=()=>command('lock')
for(let i=0;i<4;i++)buttons[i].onclick=()=>command('skill',i+1)
window.onkeydown=e=>{
  if(e.repeat)return
  const k=e.key.toUpperCase()
  held.add(k)
  if(keys.includes(k))command('skill',keys.indexOf(k)+1)
  if(/^[1-4]$/.test(k))command('skill',Number(k))
  if(k==='T')command('lock')
  if(k==='X')command('release')
}
window.onkeyup=e=>held.delete(e.key.toUpperCase())
window.onblur=()=>held.clear()
const vec=(...p)=>new T.Vector3(...p)
const mouse=new T.Raycaster()
renderer.domElement.onpointerdown=e=>{
  if(!active||!screenData)return
  const pt=project(rigs[0].g.position.clone().add(vec(0,3,0)))
  if(Math.hypot(pt.x-e.clientX,pt.y-e.clientY)<42){command('lock');return}
  mouse.setFromCamera({x:e.clientX/innerWidth*2-1,y:1-e.clientY/innerHeight*2},camera)
  const goal=mouse.ray.intersectPlane(new T.Plane(vec(0,1,0),0),vec())
  if(goal)command('go',goal.x,goal.z)
}
function project(v){
  v.project(camera)
  return {x:(v.x+1)*innerWidth/2,y:(1-v.y)*innerHeight/2}
}
function place(el,v){
  const p=project(v)
  el.style.left=p.x+'px';el.style.top=p.y+'px'
}
function fx(event){
  const [kind,a,b,n,x,z,u,v]=event.split(',')
  const from=vec(+x,3,+z),end=vec(+u,3,+v)
  if(kind==='hit'){
    const el=document.createElement('div')
    el.className='damage';el.textContent='−'+n
    $('labels').append(el)
    effects.push({end,el,start:now})
  }else if(kind==='swing'||kind==='skill'){
    rigs[+a].attack=now+.28
    const col=+a?0x66ffff:0xffb239
    if(kind==='skill'&&rigs[+a].name==='Corsair'&&(+n===1||+n===4)){
      const o=ring(col,4)
      o.position.copy(from);o.position.y=.6
      effects.push({o,start:now})
    }else{
      const o=new T.Mesh(unit.Block,new T.MeshBasicMaterial({color:col,transparent:true}))
      o.scale.set(.21,kind==='skill' ? .58 : .2,from.distanceTo(end))
      o.position.copy(from.lerp(end,.5));o.lookAt(end)
      scene.add(o);effects.push({o,start:now})
    }
  }
}
const focus=vec()
function draw(dt){
  let dist=95
  if(active&&screenData){
    const [p,q,status]=screenData
    const desired=vec(p[0]+Math.max(-11,Math.min(11,(q[0]-p[0])*.28)),1,p[1]+(q[1]-p[1])*.23)
    focus.lerp(desired,1-Math.exp(-11*dt))
    dist=61*Math.max(1,Math.min(1.7,1/camera.aspect))
    camera.position.copy(focus).add(vec(0,.85,.527).multiplyScalar(dist))
    camera.lookAt(focus)
    camera.updateMatrixWorld()
    for(const [id,a] of [[1,p],[0,q]]){
      const rig=rigs[id],g=rig.g
      const tag=$('tag'+id)
      g.visible=rig.mark.visible=a[4]>0
      tag.hidden=!g.visible
      if(!g.visible)continue
      g.position.set(a[0],a[8]?Math.abs(Math.sin(now*14))*.15:0,a[1])
      g.rotation.y=Math.atan2(-a[2],-a[3])
      const strike=Math.max(0,rig.attack-now)
      for(const limb of rig.moving){
        limb.pivot.rotation.x=a[8]?Math.sin(now*14)*limb.s*(limb.leg ? .55 : -.19):0
        if(!limb.leg)limb.pivot.rotation.y=strike*3.5
      }
      rig.mark.position.set(a[0],.64,a[1])
      const condition=['Aturdido','Silencio','Furia','Sigilo','Protección','Lento'].find((_,i)=>a[i+9]>now)
      tag.textContent=condition||(id?'Vos':(status!=='Elegí un objetivo'?'▼ Rook':'Rook'))
      tag.style.color=id?'#98ffdb':'#fff1d1'
      place(tag,g.position.clone().add(vec(0,7,0)))
    }
    for(const [k,group] of Object.entries(covers)){
      const bounds=group[0].userData
      if(!bounds.box){
        bounds.box=new T.Box3()
        for(const o of group)bounds.box.expandByObject(o)
      }
      const b=bounds.box
      const dim=[p,q].some(a=>a[0]>b.min.x-1&&a[0]<b.max.x+1&&a[1]<b.min.z+1&&a[1]>b.min.z-9)
      for(const o of group){
        o.material.transparent=dim;o.material.opacity=dim ? .22 : 1
      }
    }
    for(const e of [...effects]){
      const age=now-e.start
      if(e.el){
        place(e.el,e.end.clone().add(vec(age*3,2+age*7,0)))
        e.el.style.opacity=1-age*1.45
      }else e.o.material.opacity=Math.max(0,1-age*5)
      if(age>(e.el ? .67 : .2)){
        if(e.el)e.el.remove();else dispose(e.o)
        effects.splice(effects.indexOf(e),1)
      }
    }
  }else{
    camera.position.set(48,75,53); camera.lookAt(-5,0,-3)
  }
  renderer.render(scene,camera)
}
const chart=$('chart').getContext('2d')
chart.setTransform(2,0,0,2,136,96)
$('chart').onclick=()=>command('lock')
function updateUI(p,q,end,status){
  chart.clearRect(-68,-48,136,96)
  chart.fillStyle='#68818a'
  for(const [x,z,w,h] of geo.cover)chart.fillRect(x-w/2,z-h/2,w,h)
  for(const [actor,color] of [[q,'#ff8877'],[p,'#76e8cb']]){
    if(actor[4]<=0)continue
    chart.fillStyle=color
    chart.beginPath()
    chart.arc(actor[0],actor[1],actor===q&&status!=='Elegí un objetivo'?6:4.5,0,Math.PI*2)
    chart.fill()
  }
  $('hp').textContent=p[4]+' / '+p[5]
  $('botHp').textContent=q[4]+' / '+q[5]
  $('life').style.width=p[4]/p[5]*100+'%'
  $('botLife').style.width=q[4]/q[5]*100+'%'
  $('me').textContent=rigs[1].name+' · '+p[6]+' bajas'
  $('bot').textContent=rigs[0].name+' · '+q[6]+' bajas'
  const sec=Math.max(0,Math.ceil(end-now))
  $('timer').textContent=[Math.floor(sec/60),sec%60].map(n=>String(n).padStart(2,'0')).join(':')
  $('hint').textContent=(q[4]<=0?'Rook reaparece en '+Math.ceil(q[7]-now)+' s':status)+'   ·   '+Math.round(Math.hypot(p[0]-q[0],p[1]-q[1]))+' studs'
  const banner=$('banner')
  banner.hidden=phase!=='ready'&&p[4]>0
  banner.textContent=phase==='ready'?'En guardia  ·  '+sec:'Volvés en '+Math.max(1,Math.ceil(p[7]-now))+' s'
  for(let i=0;i<4;i++){
    const b=buttons[i],cd=p[15+i]-now
    const html='<b>'+(cd>0?cd.toFixed(1):keys[i])+'</b>'+skills[selected][i][1]
    if(b.innerHTML!==html)b.innerHTML=html
    b.classList.toggle('cool',cd>0||p[9]>now||p[10]>now)
  }
}
async function step(dt){
  const horizontal=Number(held.has("D"))-Number(held.has("A"))
  const vertical=Number(held.has("S"))-Number(held.has("W"))
  const [action,x,z]=queued.shift()||['',0,0]
  const move=Boolean(horizontal||vertical)
  const args=await tick(dt,action,x||0,z||0,move||lastMove,horizontal,vertical)
  lastMove=move
  const [stage,time,end,left,right,events,areas,status,result]=args
  const p=left.split(',').map(Number),q=right.split(',').map(Number)
  now=time;phase=stage
  screenData=[p,q,status]
  if(events)events.split('|').forEach(fx)
  if(areas!==previous){
    zones.forEach(dispose);zones=[]
    previous=areas
    if(areas)for(const area of areas.split('|')){
      const [x,z]=area.split(',').map(Number)
      const fire=ring(0xff5311,6);fire.position.set(x,.71,z);zones.push(fire)
      const disc=new T.Mesh(new T.CircleGeometry(6,36),new T.MeshBasicMaterial({color:0xff6300,transparent:true,opacity:.35}))
      disc.rotation.x=-Math.PI/2;disc.position.set(x,.69,z);scene.add(disc);zones.push(disc)
    }
  }
  updateUI(p,q,end,status)
  if(phase==='results'){
    $('finish').hidden=false;$('hud').hidden=true;$('labels').hidden=true
    $('result').textContent=result
    $('score').textContent='Vos  '+p[6]+'   /   '+q[6]+'  Rook'
    active=false
    for(const v of rigs){v.g.visible=false;v.mark.visible=false}
    for(const e of effects){if(e.el)e.el.remove();else dispose(e.o)}
    effects=[];zones.forEach(dispose);zones=[]
  }
}
let last=performance.now()
async function frame(ms){
  const dt=Math.max(0,Math.min(.18,(ms-last)/1000))
  last=ms
  if(active)await step(dt)
  draw(dt)
  requestAnimationFrame(frame)
}
draw(0)
const state=await LuauState.createAsync()
;[tick]=await state.loadstring(GAME_SOURCE,'Duel',true)()
$('start').disabled=false
$('start').textContent='Empezar práctica'
requestAnimationFrame(frame)
