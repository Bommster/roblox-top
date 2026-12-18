import * as T from 'three'
import {newTrails} from './trails.js'
import {LuauState} from 'luau-web'
import geo from '../build/geometry.json'
const $=id=>document.getElementById(id)
const scene=new T.Scene()
const trails=newTrails(scene)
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
  const g=new T.Group(),body=new T.Group(),moving=[],parts=[]
  g.add(body)
  for(const bit of geo.rigs[name]){
    const obj=new T.Mesh(unit[bit.shape],new T.MeshStandardMaterial({color:'#'+bit.color}))
    obj.castShadow=true
    obj.receiveShadow=true
    const base=basis(bit)
    if(bit.color==='53ffd8')obj.material.color.setHex(id?0x50ffdd:0xff6157)
    parts.push(obj.material)
    if(bit.joint){
      const leg=bit.joint.startsWith('leg'),s=bit.joint.includes('-')?-1:1
      const pivot=new T.Group()
      pivot.position.set(s*(leg ? .47 : 1.27),leg?1.82:3.61,0)
      base.premultiply(new T.Matrix4().makeTranslation(-pivot.position.x,-pivot.position.y,0))
      pivot.add(obj)
      if(leg)g.add(pivot);else body.add(pivot)
      moving.push({pivot,s,leg})
    }else body.add(obj)
    obj.applyMatrix4(base)
  }
  scene.add(g)
  const mark=ring(id?0x20ffce:0xff5839)
  rigs[id]={g,body,moving,mark,name,parts,init:false,pose:[]}
}
const skills=[
  [['Mist Veil','Sigilo'],['Cross Rush','Tajos'],['Gale Cut','Corte'],['Flurry','Furia']],
  [['Chain Shot','Frenar'],['Powder Seal','Silencio'],['Deadeye','Precisión'],['Fire Flask','Fuego']]
]
const classes=['Corsair','Gunslinger'],keys=['Q','E','R','F']
const buttons=[...$('skills').children]
let selected=0,charm=1,active=false,now=0,phase='waiting',previous='',tick,screenData
let queued=[],zones=[],effects=[]
let armed=0,cursor=null,destination=null,hitUntil=-1
const canvas=renderer.domElement
function refresh(){
  $('description').replaceChildren(...skills[selected].map(([s],i)=>{
    const d=document.createElement('div')
    d.innerHTML='<kbd>'+keys[i]+'</kbd>'+s+(selected===0&&(i===0||i===3)?' · propio':'')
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
let noticeUntil=0,locked=false,queuedSkill=0,nextSkill=0,basicAt=0,noticeText='',zoom=61,damageLane=0
const triggered=[-1,-1,-1,-1]
function start(){
  armed=0;cursor=destination=null;hitUntil=-1
  noticeUntil=0;basicAt=0;locked=false
  triggered.fill(-1)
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
function selectSkill(i){
  if(!active||!screenData||screenData[0][4]<=0)return
  if(armed===i){armed=0;return}
  const p=screenData[0]
  const left=p[14+i]-now
  if(phase!=='fight')return
  if(left>.25||p[9]>now+.25||p[10]>now+.25){
    armed=0
    noticeText=left>.25?skills[selected][i-1][0]+' · recarga '+left.toFixed(1)+' s':p[9]>now?'Aturdido':'Silencio'
    noticeUntil=now+.83
    return
  }
  if(selected===0&&(i===1||i===4)){
    armed=0;command('skill',i)
  }else{
    armed=i
    noticeUntil=0
  }
}
function stop(){
  armed=0;destination=null;noticeUntil=0
  command('release')
}
$('stop').onclick=stop
for(let i=0;i<4;i++)buttons[i].onclick=()=>selectSkill(i+1)
window.onkeydown=e=>{
  if(e.repeat||!active||e.altKey||e.ctrlKey||e.metaKey)return
  const k=e.key.toUpperCase()
  if(keys.includes(k))selectSkill(keys.indexOf(k)+1)
  if(/^[1-4]$/.test(k))selectSkill(Number(k))
  if(k==='X')stop()
  if(k==='ESCAPE')armed=0
}
window.onblur=()=>{armed=0;cursor=null}
const vec=(...p)=>new T.Vector3(...p)
const mouse=new T.Raycaster()
function enemyBounds(){
  if(!active||!screenData||!rigs[0].g.visible||screenData[1][4]<=0)return null
  const feet=rigs[0].g.position.clone()
  const head=project(feet.clone().add(vec(0,7,0)))
  const base=project(feet)
  const height=Math.abs(base.y-head.y)
  // The model leans away from the screen center in perspective. Include both
  // the foot ring and the nameplate, even at the left/right edge of the screen.
  const spanX=Math.abs(head.x-base.x)
  return {x:(head.x+base.x)/2,y:(head.y+base.y)/2,
    w:Math.max(23,height*.51)+spanX/2,h:height*.5+10}
}
function overEnemy(pt,box){
  if(!pt||!box)return false
  const pad=pt.touch?12:0
  return Math.abs(pt.x-box.x)<box.w+pad&&Math.abs(pt.y-box.y)<box.h+pad
}
function updatePointer(){
  const live=active&&phase==='fight'&&screenData&&screenData[0][4]>0
  const box=live?enemyBounds():null
  const over=overEnemy(cursor,box)
  const pointer=$('pointer'),reticle=$('reticle')
  const custom=live&&cursor&&!cursor.touch&&(armed||over)
  canvas.style.cursor=custom?'none':'default'
  pointer.hidden=!custom
  if(custom){
    pointer.style.left=cursor.x+'px';pointer.style.top=cursor.y+'px'
    pointer.dataset.mode=armed?'cast':'attack'
    pointer.dataset.valid=over?'yes':'no'
    pointer.lastElementChild.textContent=armed?skills[selected][armed-1][0]:locked?'Atacando':'Atacar'
  }
  const queuedTarget=queuedSkill&&(selected===1||queuedSkill===2||queuedSkill===3)
  reticle.hidden=!box||!(locked||over||queuedTarget)
  if(!reticle.hidden){
    reticle.dataset.mode=armed&&over||queuedTarget&&!locked?'cast':locked?'attack':'hover'
    reticle.style.left=box.x+'px';reticle.style.top=box.y+'px'
    reticle.style.width=(box.w*2+8)+'px';reticle.style.height=(box.h*2+6)+'px'
    reticle.style.opacity=locked||armed||queuedSkill?'1':'.62'
  }
  const ping=$('ping')
  ping.hidden=!destination||!live||now-destination.at>.62
  if(!ping.hidden){
    const f=(now-destination.at)/.62
    place(ping,destination.pos.clone())
    ping.style.opacity=String(1-f*f)
    ping.style.transform='translate(-50%,-50%) scale('+(1.27-.63*f)+')'
  }
}
function position(e){return {x:e.clientX,y:e.clientY,touch:e.pointerType==='touch'}}
canvas.onpointermove=e=>{cursor=position(e);updatePointer()}
canvas.onpointerleave=()=>{cursor=null;updatePointer()}
canvas.oncontextmenu=e=>e.preventDefault()
canvas.onpointerdown=e=>{
  if(!active||!screenData||phase!=='fight'||screenData[0][4]<=0)return
  if(e.button===2){armed=0;updatePointer();return}
  if(e.button!==0)return
  cursor=position(e)
  const selectedSkill=armed
  armed=0;noticeUntil=0
  if(overEnemy(cursor,enemyBounds())){
    destination=null
    if(selectedSkill)command('skill',selectedSkill,1)
    else command('attack')
    return
  }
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
  const [kind,a,b,n,x,z,u,v,lag]=event.split(',')
  if(kind==='swing'&&+a===1)hitUntil=now+.22
  if(kind==='hit'){
    const el=document.createElement('div')
    el.className='damage'
    el.textContent='−'+n
    el.style.color=+a===1?(+n>=20?'#ffcd54':'#fff7cb'):'#ff9781'
    el.style.fontSize=(+n>=20?32:23)+'px'
    $('labels').append(el)
    const anchor=screenData[+b===1?1:0]
    const sign=+u>=anchor[0]?1:-1
    const dx=sign*[1.6,3.65,2.45][damageLane++%3]
    effects.push({end:vec(+u+dx,5.1,+v-1.05),el,dx,start:now+Number(lag)})
  }else if(kind==='skill'&&+a===1)triggered[n-1]=now
}
const focus=vec()
const rad=Math.PI/180
function pose(rig,a,dt){
  const [twist,step,bob,rx,ry,rz,lx,ly,lz,hit]=rig.pose
  const stride=a[8]?Math.sin(now*15):0
  const g=rig.g
  const y=Math.atan2(-a[2],-a[3])
  const delta=y-g.rotation.y
  if(Math.abs(a[2])+Math.abs(a[3])>.001)g.rotation.y+=Math.atan2(Math.sin(delta),Math.cos(delta))*(rig.init?1-Math.exp(-30*dt):1)
  const goal=vec(a[0],0,a[1])
  if(!rig.init||rig.base.distanceTo(goal)>6)rig.base=goal
  else rig.base.lerp(goal,1-Math.exp(-36*dt))
  rig.init=true
  g.position.copy(rig.base)
  g.position.y=bob+Math.abs(stride)*.19
  g.translateZ(-step)
  rig.body.rotation.y=twist*rad
  for(const {pivot,s,leg} of rig.moving){
    if(leg)pivot.rotation.x=stride*s*.6
    else if(s>0)pivot.rotation.set((rx-stride*8)*rad,ry*rad,rz*rad)
    else pivot.rotation.set((lx+stride*8)*rad,ly*rad,lz*rad)
  }
  const alpha=a[12]>now ? .34:a[13]>now ? .68:1
  for(const mat of rig.parts){
    mat.emissive.setRGB(hit*.97,hit*.58,hit*.3)
    mat.transparent=alpha<1
    mat.opacity=alpha
  }
}
function draw(dt){
  let dist=95
  if(active&&screenData){
    const [p,q]=screenData
    const desired=vec(p[0]+Math.max(-11,Math.min(11,(q[0]-p[0])*.28)),1,p[1]+(q[1]-p[1])*.23)
    focus.lerp(desired,1-Math.exp(-11*dt))
    const ideal=Math.max(47,Math.min(62,43+Math.hypot(q[0]-p[0],q[1]-p[1])*.62))
    zoom+=(ideal-zoom)*(1-Math.exp(-5*dt))
    dist=zoom*Math.max(1,Math.min(1.7,1/camera.aspect))
    camera.position.copy(focus).add(vec(0,.85,.527).multiplyScalar(dist))
    camera.lookAt(focus)
    camera.updateMatrixWorld()
    for(const [id,a] of [[1,p],[0,q]]){
      const rig=rigs[id],g=rig.g
      const tag=$('tag'+id)
      g.visible=rig.mark.visible=a[4]>0
      tag.hidden=!g.visible
      if(!g.visible){rig.init=false;continue}
      pose(rig,a,dt)
      rig.mark.position.set(rig.base.x,.64,rig.base.z)
      const condition=a[12]>now?'Sigilo':['Aturdido','Silencio','Furia','Sigilo','Protección','Lento'].find((_,i)=>a[i+9]>now)
      tag.textContent=condition||(id?'Vos':(locked?'▼ Rook':'Rook'))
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
      const k=Math.max(0,age/.8)
      place(e.el,e.end.clone().add(vec(k*e.dx*.57,7.4*(1-(1-k)**2),-k*1.1)))
      e.el.style.opacity=age<0?0:Math.min(1,(1-k)*3)
      e.el.style.transform='translate(-50%,-50%) scale('+(1+.38*Math.sin(Math.PI*Math.min(1,k*4)))+')'
      if(age>.8){
        e.el.remove()
        effects.splice(effects.indexOf(e),1)
      }
    }
  }else{
    camera.position.set(48,75,53); camera.lookAt(-5,0,-3)
  }
  updatePointer()
  renderer.render(scene,camera)
}
const chart=$('chart').getContext('2d')
chart.setTransform(2,0,0,2,136,96)
$('chart').onpointerdown=e=>e.stopPropagation()
function updateUI(p,q,end,status){
  chart.clearRect(-68,-48,136,96)
  chart.fillStyle='#68818a'
  for(const [x,z,w,h] of geo.cover)chart.fillRect(x-w/2,z-h/2,w,h)
  for(const [actor,color] of [[q,'#ff8877'],[p,'#76e8cb']]){
    if(actor[4]<=0)continue
    chart.fillStyle=color
    chart.beginPath()
    chart.arc(actor[0],actor[1],actor===q&&locked?6:4.5,0,Math.PI*2)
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
  if(p[4]<=0||phase!=='fight')armed=0
  const distance=Math.round(Math.hypot(p[0]-q[0],p[1]-q[1]))
  const hint=$('hint')
  hint.dataset.state=armed?'aim':locked?'attack':p[8]?'move':'idle'
  hint.textContent=armed?skills[selected][armed-1][0]+' · clic en el rival':
    q[4]<=0?'Rook reaparece en '+Math.max(1,Math.ceil(q[7]-now))+' s':
    (now<hitUntil&&locked?'¡Golpe!':status)+'   ·   '+distance+' studs'
  $('notice').hidden=now>noticeUntil||phase!=='fight'||p[4]<=0
  $('notice').textContent=noticeText
  const basicDelay=(selected===0 ? .48:.82)*(p[11]>now ? .58:1)
  $('cadence').hidden=(!locked&&now>basicAt+.28)||phase!=='fight'||p[4]<=0
  $('cadence').firstElementChild.style.width=Math.min(100,Math.max(0,(1-(basicAt-now)/basicDelay)*100))+'%'
  const banner=$('banner')
  banner.hidden=phase!=='ready'&&p[4]>0
  banner.textContent=phase==='ready'?'En guardia  ·  '+sec:'Volvés en '+Math.max(1,Math.ceil(p[7]-now))+' s'
  for(let i=0;i<4;i++){
    const b=buttons[i],cd=p[15+i]-now
    const html='<b>'+(nextSkill===i+1?'2°':queuedSkill===i+1?'…':cd>0?cd.toFixed(1):keys[i])+'</b>'+skills[selected][i][1]
    if(b.innerHTML!==html)b.innerHTML=html
    b.classList.toggle('cool',cd>0||p[9]>now||p[10]>now)
    b.classList.toggle('armed',armed===i+1)
    b.classList.toggle('pending',queuedSkill===i+1||nextSkill===i+1)
    b.classList.toggle('used',now-triggered[i]<.47)
  }
}
async function step(dt){
  const [action,x,z]=queued.shift()||['',0,0]
  const args=await tick(dt,action,x||0,z||0)
  const [stage,time,end,left,right,events,areas,status,result,mine,theirs,strokes,message,pending,lock,next,buffer,goalX,goalZ]=args
  locked=lock;queuedSkill=pending;basicAt=next;nextSkill=buffer
  if(message){noticeUntil=time+.83;noticeText=message}
  rigs[0].pose=theirs.split(',').map(Number)
  rigs[1].pose=mine.split(',').map(Number)
  trails(strokes)
  const p=left.split(',').map(Number),q=right.split(',').map(Number)
  now=time;phase=stage
  if(action==="go")destination={at:time,pos:vec(goalX,.65,goalZ)}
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
    for(const e of effects)e.el.remove()
    effects=[];zones.forEach(dispose);zones=[];trails("")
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
