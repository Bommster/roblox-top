import {locker} from './locker.js'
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
function pirate(name,id,weapon,rank){
  const g=new T.Group(),body=new T.Group(),moving=[],parts=[]
  g.add(body)
  for(const bit of geo.rigs[weapon]||geo.rigs[name]){
    const obj=new T.Mesh(unit[bit.shape],new T.MeshStandardMaterial({color:'#'+bit.color}))
    obj.castShadow=true
    obj.receiveShadow=true
    const base=basis(bit)
    if(rank>1&&['cee9f4','f8ba53','b18bff','64ffe4'].includes(bit.color.toLowerCase()))obj.material.color.set('#'+db.items.find(d=>d.kit&&d.rank===rank).hue)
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
  rigs[id]={g,body,moving,mark,name,weapon,parts,init:false,pose:[]}
}
const db=geo.arena,classes=db.classes,keys=db.keys
const arrow=$('arrow').getContext('2d')
db.cursor.rows.forEach((row,y)=>[...row].forEach((key,x)=>{
  if(key==='.'){return}
  arrow.fillStyle='#'+db.cursor.palette[key]
  arrow.fillRect(x*2,y*2,2,2)
}))
const skills=classes.map(c=>db[c].skills.map(s=>[s.name,s.label]))
const buttons=[...$('skills').children]
let selected=0,charm=1,active=false,now=0,phase='waiting',previous='',tick,screenData
let queued=[],zones=[],effects=[]
let armed=0,cursor=null,destination=null,hitUntil=-1,concealed=false,enemyKills=0
const canvas=renderer.domElement
let portal,loot=[],bag=[],rivalOut=false,lives=db.lives,rivalLives=db.lives
const guest=location.hash==='#duel'&&!!window.opener
const namesOf=list=>list.map(id=>db.items[id-1].name).join(' · ')
const numbers=list=>list?list.split(',').map(Number):[]
const inventory=locker(db,guest,refresh)
let profile=inventory.profile,fire=geo.flask,runLocal,pendingInvite=false
function save(){return inventory.save()}
const portrait=new T.WebGLRenderer({alpha:true,antialias:true})
portrait.setSize(255,245,false)
portrait.setPixelRatio(Math.min(1.5,devicePixelRatio))
$('model').append(portrait.domElement)
const port=new T.Scene(),lens=new T.PerspectiveCamera(32,255/245,.1,90)
const keyLight=new T.DirectionalLight(0xffebbb,2.35)
keyLight.position.set(3,7,-5)
port.add(new T.HemisphereLight(0xecffff,0xe2b8a5,1.85),keyLight)
let model,modelKey
function portraitOf(d){
  if(modelKey===d.name+d.rank)return
  modelKey=d.name+d.rank
  if(model){port.remove(model);model.traverse(o=>o.material?.dispose())}
  model=new T.Group()
  for(const bit of geo.rigs[d.name]){
    const tint=d.rank>1&&['cee9f4','f8ba53','b18bff','64ffe4'].includes(bit.color.toLowerCase())?d.hue:bit.color
    const part=new T.Mesh(unit[bit.shape],new T.MeshStandardMaterial({color:'#'+tint}))
    part.applyMatrix4(basis(bit));model.add(part)
  }
  port.add(model)
  lens.position.set(6.8,5.6,-11.8)
  lens.lookAt(0,3.4,0)
  portrait.render(port,lens)
}
$('save').textContent='Inventario local · 0.13'
function refresh(){
  profile=inventory.profile
  selected=classes.indexOf(profile.chosen);charm=profile.item
  const c=inventory.spec(),item=db.items[charm-1]
  const [weapon,hat,coat,gloves,boots]=inventory.outfit().map(id=>db.items[id-1])
  skills[selected]=c.skills.map(s=>[s.name,s.label])
  fire=selected===1?c.skills[3]:geo.flask
  portraitOf(weapon)
  inventory.paint()
  $('statsLine').textContent=(c.hp+item.hp+(hat.rank-1)*3)+' vida · '+Math.round(c.hit*(1+(weapon.rank-1)*.03))+' daño · '+(c.speed+item.speed+(boots.rank-1)*.2).toFixed(1)+' vel. · '+(coat.rank-1)+'% DEF · +'+c.recovery+' vida por baja'
  if(profile.last){
    const {won,items,kills,lost,eliminated}=profile.last
    const lead=document.createElement('b')
    lead.textContent=(won?'Última extracción · +'+(profile.last.gold||0)+' oro':eliminated?'Sin vidas':'Tiempo agotado')+'   ·   '+kills+' bajas'
    $('receipt').replaceChildren(lead,won?(namesOf(items)||'Volviste sin botín.'):eliminated?'Perdiste la última vida. Tu equipo sigue en el muelle.':'Botín sin extraer · '+lost)
  }
  $('description').replaceChildren(...c.skills.map((s,i)=>{
    const d=document.createElement('div')
    d.innerHTML='<kbd>'+keys[i]+'</kbd>'+s.name+'<em>'+s.wind.toFixed(2)+' s</em><small>'+s.detail+'</small>'
    return d
  }))
  for(const [name,idx] of [['classes',selected],['items',charm-1]]){
    ;[...$(name).children].forEach((el,i)=>{
      el.classList.toggle('on',i===idx)
      if(name==='items'){
        const item=db.items[i]
        el.disabled=!profile.owned.includes(i+1)
        el.querySelector('small').textContent=el.disabled?item.tier+' · sin extraer':item.bonus
      }
    })
  }
}
classes.forEach((name,i)=>{
  const b=document.createElement('button')
  b.innerHTML=name+'<small>'+db[name].weapon+'</small>'
  b.onclick=()=>inventory.switchClass(name)
  $('classes').append(b)
})
db.items.slice(0,6).forEach((item,i)=>{
  const b=document.createElement('button')
  b.innerHTML='<i style="--jewel:#'+(item.hue||'82F1D0')+'"></i><span>'+item.name+'<small></small></span>'
  b.onclick=()=>inventory.charm(i+1)
  $('items').append(b)
})
refresh()
function dispose(obj){
  scene.remove(obj)
  obj.traverse(o=>{if(o.material)o.material.dispose();if(o.geometry&&!Object.values(unit).includes(o.geometry))o.geometry.dispose()})
}
let noticeUntil=0,locked=false,queuedSkill=0,nextSkill=0,basicAt=0,noticeText='',zoom=61,damageLane=0
const triggered=[-1,-1,-1,-1]
let partner=guest?window.opener:null,paired=false,pairRunning=false,otherReady,remoteQueue=[]
const otherName=()=>paired?'Rival':'Rook'
function start(other,otherGear){
  if(!save()){refresh();return}
  paired=Boolean(other)
  pairRunning=paired
  $('opponent').textContent=paired?'Rival':'Rook · IA'
  portal=null;loot=[];bag=[];rivalOut=false
  armed=0;cursor=destination=null;hitUntil=-1;concealed=false;enemyKills=0
  noticeUntil=0;basicAt=0;locked=false
  triggered.fill(-1)
  for(const v of rigs){dispose(v.g);dispose(v.mark)}
  const weapon=db.items[inventory.outfit()[0]-1]
  const opponentWeapon=db.items[numbers(otherGear)[0]-1]
  pirate(classes[selected],1,weapon.name,weapon.rank)
  pirate(other||(selected===0?'Gunslinger':'Corsair'),0,opponentWeapon?.name,opponentWeapon?.rank)
  active=true;queued=guest?[]:[[classes[selected],charm]]
  $('menu').hidden=true
  $('hud').hidden=false
  $('skills').hidden=false
  $('labels').hidden=false
  $('finish').hidden=true
  previous='';screenData=null;phase="waiting";now=0
}
function send(type,data){partner?.postMessage({type,data},'*')}
function dock(){
  $('menu').hidden=false;$('finish').hidden=true
  $('start').disabled=pairRunning
  $('versus').disabled=pairRunning
  $('controls').textContent='Clic para moverte o atacar · QWER o 1–4 para habilidades · X para cancelar'
  if(pairRunning)$('controls').textContent='Esperando al otro jugador. Ya podés preparar tu próxima salida.'
  dockTitle()
  refresh()
}
function dockTitle(){
  $('mode').textContent=(guest?'◆  JUGADOR 2':'◆  MUELLE')+'  /  5 MIN  ·  '+db.lives+' VIDAS'
}
dockTitle()
if(guest)$('versus').hidden=true
$('start').onclick=()=>{
  if(guest){
    send('ready',[classes[selected],charm,inventory.outfit().join(',')])
    $('start').disabled=true
  }else{
    if(partner&&!partner.closed)partner.close()
    partner=null
    start()
  }
}
$('versus').onclick=()=>{
  if(partner&&!partner.closed){partner.focus();return}
  partner=window.open(location.href.split('#')[0]+'#duel','_blank','popup,width=980,height=710')
  $('controls').textContent=partner?'Esperando al jugador 2. Elegí clase en la otra ventana y pulsá «Listo para el duelo».':'Permití las ventanas emergentes para jugar el duelo local.'
  if(partner)$('versus').disabled=true
}
function endPair(){
  pairRunning=false
  if(!$('menu').hidden)dock()
  $('replay').disabled=false
  $('replay').textContent='Volver al muelle'
}
window.addEventListener('message',event=>{
  if(!partner||event.source!==partner)return
  const {type,data}=event.data||{}
  if(type==='present'&&pendingInvite&&!guest){pendingInvite=false;inventory.invite();return}
  if(type==='offers'||type==='change'){inventory.message(type,data);return}
  if(inventory.trading)return
  if(!guest&&type==='ready'&&!active&&!pairRunning){
    otherReady=data
    remoteQueue=[]
    send('begin',[classes[selected],inventory.outfit().join(',')])
    start(data[0],data[2])
  }else if(guest&&type==='begin'){
    start(...data)
  }else if(guest&&type==='state'&&active){
    renderState(data)
  }else if(!guest&&type==='command'&&pairRunning&&remoteQueue.length<6){
    remoteQueue.push(data)
  }else if(guest&&type==='end')endPair()
})
$('replay').onclick=()=>{
  dock()
}
$('portal').onclick=()=>{
  if(phase!=='fight'||!active||!screenData||screenData[0][4]<=0)return
  armed=0
  if(portal)command('go',...portal)
  else command('portal')
}
function command(name,x=0,z=0){
  if(guest&&active){send("command",[name,x,z]);return}
  if(active&&queued.length<6)queued.push([name,x,z])
}
function selectSkill(i,aid=false){
  if(!active||!screenData||screenData[0][4]<=0)return
  if(armed===i){armed=0;return}
  const p=screenData[0]
  const left=p[14+i]-now
  if(phase!=='fight')return
  const tolerance=selected===1&&i===4?0:.25
  if(left>tolerance||p[9]>now+tolerance||p[10]>now+tolerance){
    armed=0
    noticeText=left>tolerance?skills[selected][i-1][0]+' · recarga '+left.toFixed(1)+' s':p[9]>now?'Aturdido':'Silencio'
    noticeUntil=now+.83
    return
  }
  const sk=inventory.spec().skills[i-1]
  if(!sk.range&&!(aid&&sk.aid)){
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
  if(k==='F1'){e.preventDefault();$('portal').click();return}
  if(keys.includes(k))selectSkill(keys.indexOf(k)+1,e.shiftKey)
  if(/^[1-4]$/.test(k))selectSkill(Number(k))
  if(k==='X')stop()
  if(k==='ESCAPE')armed=0
}
window.onblur=()=>{armed=0;cursor=null}
const vec=(...p)=>new T.Vector3(...p)
const mouse=new T.Raycaster()
// Ground skill is resolved from the equipped weapon.
function groundAim(){return armed===4&&selected===1}
function floorPoint(pt){
  mouse.setFromCamera({x:pt.x/innerWidth*2-1,y:1-pt.y/innerHeight*2},camera)
  return mouse.ray.intersectPlane(new T.Plane(vec(0,1,0),-.5),vec())
}
function fireSpot(pt){
  const goal=floorPoint(pt)
  if(!goal)return {reason:'Elegí piso libre'}
  const {x,z}=goal,p=screenData[0]
  const distance=Math.hypot(p[0]-x,p[1]-z)
  const blocked=Math.abs(x)>geo.width||Math.abs(z)>geo.depth||
    geo.cover.some(([cx,cz,w,h])=>Math.abs(x-cx)<w/2&&Math.abs(z-cz)<h/2)
  return {goal,distance,reason:distance>fire.range?'Fuera de alcance':blocked?'Elegí piso libre':''}
}
function guideMesh(inner,outer,color,alpha,dashed=false){
  const geo=new T.RingGeometry(inner,outer,168)
  if(dashed){
    const ids=Array.from(geo.index.array).filter((_,i)=>Math.floor(i/6)%3!==2)
    geo.setIndex(ids)
  }
  const mat=new T.MeshBasicMaterial({color,side:T.DoubleSide,transparent:true,
    opacity:alpha,depthTest:false,depthWrite:false})
  const mesh=new T.Mesh(geo,mat)
  mesh.rotation.x=-Math.PI/2
  mesh.visible=false
  scene.add(mesh)
  return mesh
}
const castRange=guideMesh(fire.range-.19,fire.range+.03,0x80ffdf,.95,true)
const rangeEdge=guideMesh(fire.range-.31,fire.range+.15,0x143142,.81,true)
const targetFill=guideMesh(0,fire.radius,0xffad35,.25)
const targetRing=guideMesh(fire.radius-.23,fire.radius,0xffdb65,.98)
const targetEdge=guideMesh(fire.radius-.35,fire.radius+.11,0x172935,.8)
;[rangeEdge,castRange,targetFill,targetEdge,targetRing].forEach((m,i)=>m.renderOrder=10+i)
function drawGuide(active,pt){
  const aim=active&&pt?fireSpot(pt):null
  for(const m of [rangeEdge,castRange])m.scale.setScalar(fire.range/geo.flask.range)
  for(const m of [targetRing,targetFill,targetEdge])m.scale.setScalar(fire.radius/geo.flask.radius)
  rangeEdge.visible=castRange.visible=active
  targetFill.visible=targetRing.visible=targetEdge.visible=Boolean(aim?.goal)
  if(!active)return null
  const p=screenData[0]
  rangeEdge.position.set(p[0],.5,p[1]);castRange.position.copy(rangeEdge.position)
  if(aim?.goal){
    targetRing.position.copy(aim.goal)
    targetEdge.position.copy(aim.goal)
    targetFill.position.copy(aim.goal)
    targetRing.material.color.setHex(aim.reason?0xff6649:0xffe085)
    targetFill.material.color.setHex(aim.reason?0xf83a2a:0xffad35)
  }
  const tip=$('hint')
  tip.dataset.state=aim?.reason?'invalid':'ground'
  tip.textContent=aim?.reason?aim.reason+' · máximo '+fire.range+' studs':
    (fire.name==='Arrow Rain'?'Lluvia':'Fuego')+' · elegí el piso · alcance '+fire.range+' · radio '+fire.radius
  return aim
}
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
function overEnemy(pt,box,skill){
  if(!pt||!box)return false
  const pad=(pt.touch?12:0)+(skill?db.skillPad:0)
  return Math.abs(pt.x-box.x)<box.w+pad&&Math.abs(pt.y-box.y)<box.h+pad
}
function updatePointer(){
  const live=active&&phase==='fight'&&screenData&&screenData[0][4]>0
  const ground=Boolean(live&&groundAim())
  const spot=drawGuide(ground,cursor)
  const box=live&&!ground?enemyBounds():null
  const over=overEnemy(cursor,box,armed)
  const pointer=$('pointer'),reticle=$('reticle')
  const custom=live&&cursor&&!cursor.touch
  canvas.style.cursor=custom?'none':'default'
  pointer.hidden=!custom
  if(custom){
    pointer.style.left=cursor.x+'px';pointer.style.top=cursor.y+'px'
    pointer.dataset.mode=armed?'cast':over?'attack':'move'
    pointer.dataset.ground=ground?'yes':'no'
    pointer.dataset.valid=(ground?!spot?.reason:over)?'yes':'no'
    pointer.lastElementChild.textContent=ground&&spot?.distance!==undefined?Math.ceil(spot.distance)+' / '+fire.range+' studs':armed?skills[selected][armed-1][0]:locked?'Atacando':'Atacar'
  }
  const queuedTarget=queuedSkill&&inventory.spec().skills[queuedSkill-1].range
  reticle.hidden=!box||!(locked||over||queuedTarget)
  if(!reticle.hidden){
    reticle.dataset.mode=armed&&over||queuedTarget&&!locked?'cast':locked?'attack':'hover'
    reticle.style.left=box.x+'px';reticle.style.top=box.y+'px'
    const margin=armed?db.skillPad:0
    reticle.style.width=(box.w*2+margin*2+8)+'px';reticle.style.height=(box.h*2+margin*2+6)+'px'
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
  if(groundAim()){
    const {goal,reason}=fireSpot(cursor)
    if(reason){
      noticeText=reason;noticeUntil=now+.82;updatePointer()
      return
    }
    armed=0;noticeUntil=0
    command('flask',goal.x,goal.z)
    return
  }
  const selectedSkill=armed
  armed=0;noticeUntil=0
  if(overEnemy(cursor,enemyBounds(),selectedSkill)){
    destination=null
    if(selectedSkill)command('skill',selectedSkill,1)
    else command('attack')
    return
  }
  const goal=floorPoint(cursor)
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
    const desired=concealed||rivalOut?vec(p[0],1,p[1]):vec(p[0]+Math.max(-11,Math.min(11,(q[0]-p[0])*.28)),1,p[1]+(q[1]-p[1])*.23)
    focus.lerp(desired,1-Math.exp(-11*dt))
    const ideal=concealed||rivalOut?58:Math.max(47,Math.min(62,43+Math.hypot(q[0]-p[0],q[1]-p[1])*.62))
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
      const wind=a[19]?(db.variants[rig.weapon]||db[rig.name]).skills[a[19]-1].name:null
      tag.textContent=wind||(a[23]?'Extrayendo':condition)||(id?'Vos':(locked?'▼ ':'')+otherName())+(a[22]?'  +'+a[22]:'')
      const marked=!id&&selected===3&&a[4]<=a[5]*.35
      if(marked)tag.textContent='☀ '+tag.textContent
      tag.style.color=marked?'#ffcb55':id?'#98ffdb':'#fff1d1'
      place(tag,g.position.clone().add(vec(0,7,0)))
    }
    for(const [k,group] of Object.entries(covers)){
      const bounds=group[0].userData
      if(!bounds.box){
        bounds.box=new T.Box3()
        for(const o of group)bounds.box.expandByObject(o)
      }
      const b=bounds.box
      const dim=(concealed?[p]:[p,q]).some(a=>a[0]>b.min.x-1&&a[0]<b.max.x+1&&a[1]<b.min.z+1&&a[1]>b.min.z-9)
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
  for(const [x,z,item] of loot){
    chart.fillStyle='#'+db.items[item-1].hue
    chart.fillRect(x-3,z-3,6,6)
  }
  if(portal){
    chart.strokeStyle='#a4ffeb';chart.lineWidth=2
    chart.beginPath();chart.arc(...portal,6,0,Math.PI*2);chart.stroke()
  }
  $('cargoLabel').textContent='BOTÍN  /  '+bag.length
  $('cargoText').textContent=bag.length?db.items[bag.at(-1)-1].name:'Acercate a un cofre'
  $('cargoText').title=namesOf(bag)
  $('portal').disabled=phase!=='fight'||p[4]<=0
  $('skills').hidden=p[4]<=0
  $('hint').hidden=p[4]<=0||phase!=='fight'
  $('portal').textContent=portal?'Ir al portal':'F1 · Abrir portal'
  for(const [actor,color] of [[q,'#ff8877'],[p,'#76e8cb']]){
    if(actor[4]<=0)continue
    chart.fillStyle=color
    chart.beginPath()
    chart.arc(actor[0],actor[1],actor===q&&locked?6:4.5,0,Math.PI*2)
    chart.fill()
  }
  $('hp').textContent=p[4]+' / '+p[5]
  $('botHp').textContent=rivalLives===0?'Fuera':rivalOut?'En el muelle':concealed?'Sigilo':q[4]+' / '+q[5]
  $('life').style.width=p[4]/p[5]*100+'%'
  $('botLife').style.width=concealed?'0%':q[4]/q[5]*100+'%'
  $('me').textContent=rigs[1].name+' · '+p[6]+' bajas'
  $('bot').textContent=rigs[0].name+' · '+enemyKills+' bajas'
  for(const [name,count] of [['lives',lives],['rivalLives',rivalLives]]){
    const el=$(name)
    el.dataset.low=count===1?'yes':'no'
    el.textContent=count+'/'+db.lives+' vidas'
  }
  const sec=Math.max(0,Math.ceil(end-now))
  $('timer').textContent=[Math.floor(sec/60),sec%60].map(n=>String(n).padStart(2,'0')).join(':')
  if(p[4]<=0||phase!=='fight')armed=0
  const distance=Math.round(Math.hypot(p[0]-q[0],p[1]-q[1]))
  const hint=$('hint')
  const casting=p[19]||p[23]
  $('castbar').hidden=!casting
  if(casting){
    const length=p[19]?p[21]-p[20]:db.channel
    const percent=100*(1-((p[21]||p[23])-now)/length)
    $('castbar').firstElementChild.style.width=Math.max(0,Math.min(100,percent))+'%'
  }
  hint.dataset.state=armed?'aim':casting?'cast':locked?'attack':p[8]?'move':'idle'
  hint.textContent=armed?skills[selected][armed-1][0]+' · clic en el rival':
    casting||p[26]>now?status:p[24]>now?'Objetivo fuera de alcance o en cobertura':
    p[25]>now&&bag.length?'Recogiste '+db.items[bag.at(-1)-1].name:
    rivalLives===0?'Rival eliminado · salí por el portal':rivalOut?'Tu rival ya extrajo · buscá el portal':
    concealed?otherName()+' en sigilo'+(selected===1&&p[18]<=now?' · R y clic en el piso':''):
    q[4]<=0?otherName()+' reaparece en '+Math.max(1,Math.ceil(q[7]-now))+' s':
    (now<hitUntil&&locked?'¡Golpe!':status)+'   ·   '+distance+' studs'
  $('notice').hidden=now>noticeUntil||phase!=='fight'||p[4]<=0||(groundAim()&&!cursor?.touch&&noticeText==='Fuera de alcance')
  $('notice').textContent=noticeText
  const basicDelay=inventory.spec().delay/(1+(db.items[inventory.outfit()[3]-1].rank-1)*.01)*(p[11]>now ? inventory.spec().skills[3].cadence:1)
  $('cadence').hidden=(!locked&&now>basicAt+.28)||phase!=='fight'||p[4]<=0
  $('cadence').firstElementChild.style.width=Math.min(100,Math.max(0,(1-(basicAt-now)/basicDelay)*100))+'%'
  const banner=$('banner')
  banner.hidden=phase!=='ready'&&p[4]>0
  banner.textContent=phase==='ready'?'En guardia  ·  '+sec:(lives===1?'Última vida':lives+' vidas')+' · volvés en '+Math.max(1,Math.ceil(p[7]-now))+' s'
  for(let i=0;i<4;i++){
    const b=buttons[i],cd=p[15+i]-now
    const solar=selected===3&&i===2&&q[4]>0&&q[4]<=q[5]*.35&&cd<=0
    b.style.boxShadow=solar?'inset 0 0 14px #ffb11d99':''
    const html='<b>'+(nextSkill===i+1?'2°':queuedSkill===i+1?'…':cd>0?cd.toFixed(1):keys[i]+'<sup>'+(i+1)+'</sup>')+'</b>'+(solar?'☀ 44':skills[selected][i][1])
    if(b.innerHTML!==html)b.innerHTML=html
    b.classList.toggle('cool',cd>0||p[9]>now||p[10]>now)
    b.classList.toggle('armed',armed===i+1)
    b.classList.toggle('pending',queuedSkill===i+1||nextSkill===i+1)
    b.classList.toggle('used',now-triggered[i]<.47)
  }
}
async function step(dt){
  const [action,x,z]=queued.shift()||['',0,0]
  const [op,u,v]=remoteQueue.shift()||['',0,0]
  const args=await tick(dt,action,x||0,z||0,1,paired?otherReady[0]:'',paired?otherReady[1]:0,op,u||0,v||0,action===classes[selected]?inventory.outfit().join(','):'',paired?otherReady[2]:'')
  if(paired){
    const second=await tick(0,'',0,0,2)
    send('state',[second,op])
  }
  if(active)renderState([args,action])
  if(paired&&args[0]==='results'){
    send('end')
    endPair()
  }
}
function renderState([args,action]){
  const [stage,time,end,left,right,events,areas,status,result,mine,theirs,strokes,message,pending,lock,next,buffer,goalX,goalZ,hidden,kills,boxes,exit,carried,out,bank,lost,deaths,gone,myLives,theirLives]=args
  lives=myLives;rivalLives=theirLives
  loot=boxes?boxes.split('|').map(numbers):[]
  portal=exit?numbers(exit):null
  bag=numbers(carried)
  rivalOut=gone
  concealed=hidden;enemyKills=kills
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
      const [x,z,expiry,radius,bow]=area.split(',').map(Number)
      const rim=ring(bow?0x74fadd:0xff5311,radius);rim.position.set(x,.71,z);zones.push(rim)
      const disc=new T.Mesh(new T.CircleGeometry(radius,36),new T.MeshBasicMaterial({color:bow?0x34aecc:0xff6300,transparent:true,opacity:.35}))
      disc.rotation.x=-Math.PI/2;disc.position.set(x,.69,z);scene.add(disc);zones.push(disc)
    }
  }
  updateUI(p,q,end,status)
  if(out){
    const won=out==='won',items=numbers(bank)
    const gold=won?inventory.reward(items,p[6]):0
    const eliminated=out==='eliminated'
    profile.last={gold,won,items,kills:p[6],lost,deaths,eliminated}
    save()
    $('finish').hidden=false;$('hud').hidden=true;$('labels').hidden=true
    $('result').textContent=won?'¡Extracción completa!':eliminated?'Te quedaste sin vidas':'Tiempo agotado'
    $('score').textContent=(won?namesOf(items)||'Volviste sin botín':eliminated?'Fuera de la ronda':'Sin extraer · '+lost)+'  /  '+p[6]+' bajas · '+deaths+' caídas'
    $('replay').disabled=false
    $('replay').textContent='Volver al muelle'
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
  if(partner?.closed){
    inventory.message('disconnected')
    pendingInvite=false
    if(pairRunning){
      endPair()
      active=false
      $('hud').hidden=true;$('labels').hidden=true
      $('finish').hidden=false
      $('result').textContent='Duelo interrumpido'
      $('score').textContent='Se cerró la otra ventana.'
    }
    partner=null
    $('versus').disabled=false
    if(guest){$('controls').textContent='Volvé a abrir el duelo desde la primera ventana.';$('start').disabled=true}
  }
  if(!guest&&(active||pairRunning))await step(dt)
  draw(dt)
  requestAnimationFrame(frame)
}
draw(0)
const state=await LuauState.createAsync()
;[tick,runLocal]=await state.loadstring(GAME_SOURCE,'Duel',true)()
inventory.connect({runLocal,post:send,tradeable:()=>!active&&!pairRunning&&!$('menu').hidden,
  launch(){
    if(partner&&!partner.closed){inventory.invite();partner.focus()}
    else{pendingInvite=true;$('versus').click();if(!partner)pendingInvite=false}
  }})
if(guest)send('present')
$('start').disabled=false
$('start').textContent=guest?'Listo para el duelo':'Práctica contra Rook · IA'
$('versus').disabled=false
requestAnimationFrame(frame)
