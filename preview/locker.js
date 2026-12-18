// Local preview. One storage write commits both sides of a trade.
export function locker(db,guest,render) {
 const $=id=>document.getElementById(id), D=id=>db.items[id-1], index=guest?1:0
 const ledger='harbor.ledger.v2',old='harbor.profile.v1.'
 const names=['Jugador 1','Jugador 2']
 let cache=[],rev=0,tab='inventory',slot='',choice=null,selling=false,approving=false,timer
 function normalize(saved,i){
   const p={gold:120,seq:0,rev:0,sets:{},pack:[],chosen:'Corsair',item:1,owned:[1,2],...saved}
   if(!saved?.pack){
     for(const id of p.owned)if(id>2&&id<=6)p.pack.push({uid:(i+1)+'.'+(++p.seq),def:id})
     p.sets[p.chosen]={Accessory:p.item<=2?'@'+p.item:p.pack.find(v=>v.def===p.item)?.uid}
   }
   return p
 }
 function read(){
   try{
     const raw=JSON.parse(localStorage.getItem(ledger))
     cache=[0,1].map(i=>normalize(raw?.[i]||JSON.parse(localStorage.getItem(old+(i+1))),i))
   }catch{if(!cache.length)cache=[normalize(null,0),normalize(null,1)]}
   return cache
 }
 let p=read()[index]
 function commit(data){
   cache=data
   try{localStorage.setItem(ledger,JSON.stringify(data));$('save').textContent='Guardado en este navegador'}
   catch{$('save').textContent='Solo esta sesión'}
 }
 function update(){
   p.owned=[...new Set([1,2,...p.pack.filter(v=>v.def<=6).map(v=>v.def)])]
   p.item=def(ref('Accessory'))
 }
 function save(){
   const data=read()
   if(data[index].rev!==p.rev){
     p=data[index]
     feedback('Se actualizó el inventario en otra ventana. Revisá el equipo.')
     return false
   }
   update();p.rev++;data[index]=p;commit(data)
   return true
 }
 function feedback(s){clearTimeout(timer);$('feedback').textContent=s;timer=setTimeout(()=>$('feedback').textContent='',4800)}
 const def=uid=>uid?.startsWith('@')?Number(uid.slice(1)):p.pack.find(v=>v.uid===uid)?.def
 const ref=k=>p.sets[p.chosen]?.[k]||'@'+db.defaults[k==='Weapon'?p.chosen:k]
 const outfit=()=>db.slots.map(k=>def(ref(k)))
 const worn=(uid,owner=p)=>Object.values(owner.sets).some(v=>Object.values(v).includes(uid))
 const price=id=>db.prices[D(id).rank-1]
 const sell=id=>Math.floor(price(id)*.4)
 const spec=()=>db.variants[D(outfit()[0]).name]||db[p.chosen]
 function equip(uid){
   const d=D(def(uid))
   if(!d||d.class&&d.class!==p.chosen)return
   ;(p.sets[p.chosen]??={})[d.slot]=uid
   save();render()
 }
 function reward(items,kills){
   const coins=20+Math.min(kills,10)*5+items.length*8
   p.gold+=coins
   let total=coins
   for(const id of items){
     if(p.pack.length>=80){p.gold+=sell(id);total+=sell(id)}
     else p.pack.push({uid:(index+1)+'.'+(++p.seq),def:id})
   }
   return total
 }
 function button(el,label,fn,cls=''){
   const b=document.createElement('button')
   b.innerHTML=label;b.onclick=fn;b.className=cls;el.append(b)
   return b
 }
 const paths={Weapon:'M4 20L17 7M8 19l-3-3m0-3 6 6M9 12l8-9 4-1-1 5-8 8',Helmet:'M3 13v-2a9 9 0 0118 0v7l-5 3v-8H8v8l-5-3zM12 3v6',Armor:'M3 5l5-3 4 5 4-5 5 3-2 8v6l-7 3-7-3v-6zM6 12l6 4 6-4',Gloves:'M4 12V7h3v3-6h3v6-8h3v8-6h3v9l3-4 2 2-6 10H8z',Boots:'M7 3h10l-2 10 6 4v4H5l1-7zM7 7h10M6 17h14',Accessory:'M12 2l8 9-8 11-8-11zM4 11h16'}
 function entry(el,uid,id,caption,fn){
   const d=D(id)
   const b=button(el,'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.65"><path d="'+paths[d.slot]+'"/></svg><span>'+d.name+'<small>'+caption+'</small></span>',fn,'entry'+(choice===uid?' active':''))
   b.style.setProperty('--tier','#'+d.hue);b.dataset.uid=uid
   b.title=d.tier+' · '+d.bonus
 }
 function switchTab(name){tab=name;choice=null;slot='';approving=false;paint()}
 $('inventory').onclick=()=>switchTab('inventory')
 $('shop').onclick=()=>switchTab('shop')
 $('trade').onclick=()=>switchTab('trade')
 $('reset').onclick=()=>switchTab('inventory')
 $('sales').onclick=()=>{selling=!selling;switchTab('shop')}
 function select(uid){choice=uid;approving=false;paint()}
 function paint(){
   const tr=!!deal
   if(tr)tab='trade'
   for(const [k,id] of [['inventory','equipment'],['shop','market'],['trade','exchange']]){
     $(id).hidden=tab!==k;$(k).classList.toggle('on',tab===k);$(k).disabled=tr
   }
   $('coins').textContent=p.gold+' oro'
   $('slots').replaceChildren()
   for(const k of db.slots){
     const d=D(def(ref(k)))
     const b=button($('slots'),'<small>'+db.labels[k]+'</small>'+d.name,()=>{slot=k;tab='inventory';choice=ref(k);paint()})
     b.style.setProperty('--tier','#'+d.hue);b.disabled=tr;b.title=d.tier+' · '+d.bonus
   }
   for(const b of document.querySelectorAll('#classes button'))b.disabled=tr
   const details=$('details')
   details.replaceChildren()
   if(tab==='trade'){tradePanel();return}
   const shop=tab==='shop',panel=$(shop?'goods':'backpack')
   panel.replaceChildren()
   $('section').textContent=slot?db.labels[slot].toUpperCase():'ARMAS Y ARMADURA'
   $('sales').textContent=selling?'Volver a comprar':'Vender mis piezas'
   let rows=[]
   if(shop&&!selling){
     db.items.forEach((d,i)=>{if(d.slot!=='Accessory'&&d.rank>=2&&d.rank<=3)rows.push({uid:i+1,def:i+1})})
   }else{
     rows=[...p.pack]
     if(!shop)rows.push(...db.starters.filter(id=>id>6).map(id=>({uid:'@'+id,def:id})))
   }
   let current
   for(const {uid,def:id} of rows){
     const d=D(id)
     if(shop&&selling){if(worn(uid))continue}
     else if(d.class&&d.class!==p.chosen||slot&&d.slot!==slot||!slot&&d.slot==='Accessory')continue
     const inUse=ref(d.slot)===uid
     if(choice===uid)current={uid,d,id,inUse}
     const tag=shop?(selling?'+'+sell(id):price(id))+' oro':inUse?'En uso':d.bonus
     entry(panel,uid,id,d.tier+' · '+tag,()=>select(uid))
   }
   if(!current){
     details.innerHTML=shop?(selling?'Solo se venden piezas libres. Desequipalas de todas las clases.':'Elegí una pieza para comparar sus atributos y su precio.'):'<span>Elegí una pieza para comparar y equipar.<small>'+p.pack.length+' de 80 espacios ocupados · El equipo inicial está protegido.</small></span>'
     return
   }
   const {d,uid,id,inUse}=current
   const prev=D(def(ref(d.slot)))
   details.innerHTML='<span>'+d.name+' · '+d.bonus+'<small>'+ (d.tip||'Actual · '+prev.name+' · '+prev.bonus)+'</small></span>'
   if(shop){
     const cost=selling?sell(id):price(id)
     button(details,(approving?'Confirmar':selling?'Vender':'Comprar')+' · '+cost,()=>{
       if(!approving){approving=true;paint();return}
       if(selling){
         if(!p.pack.some(v=>v.uid===uid)||worn(uid))return
         p.pack=p.pack.filter(v=>v.uid!==uid);p.gold+=cost
       }else{
         if(p.gold<cost){feedback('Te falta oro. Extraé botín o vendé una pieza.');return}
         if(p.pack.length>=80){feedback('Inventario lleno');return}
         p.gold-=cost;p.pack.push({uid:(index+1)+'.'+(++p.seq),def:id})
       }
       if(save())feedback((selling?'Venta':'Compra')+' · '+d.name+' · '+(selling?'+':'−')+cost+' oro')
       choice=null;approving=false;render()
     }).id='purchase'
   }else if(!inUse)button(details,'Equipar',()=>equip(uid)).id='wear'
 }
 let deal=null,session,peer,runLocal,post,launch,tradeable,watch,choiceUID='',busy=Promise.resolve()
 function encoded(owner){
   return owner.gold+';'+owner.pack.map(v=>v.uid+':'+v.def+':'+Number(worn(v.uid,owner))).join(',')
 }
 function display(msg){
   deal=msg.views
   if(!deal){
     p=msg.updated||read()[index]
     feedback(msg.message);choiceUID='';choice=null
   }
   $('controls').textContent=deal?'Comercio en curso · El equipo se desbloquea al terminar.':'Clic para moverte o atacar · QWER o 1–4 para habilidades · X para cancelar'
   $('start').disabled=!!deal
   $('versus').disabled=!!deal||guest
   render()
 }
 function host(id,op,version=0,uid='',gold=0){
   busy=busy.then(async()=>{
     if(guest||!tradeable())return
     if(op==='init'){
       if(deal)return
       session=read()
     }else if(!deal)return
     const [a,b,note,first,second]=await runLocal(id,op,version,uid,gold,Date.now()/1000,encoded(session[0]),encoded(session[1]))
     const msg={views:a?[a.split(',').map(Number),b.split(',').map(Number)]:null,message:note}
     if(!a&&note==='Intercambio completado'){
       const current=read()
       if(session.some((v,i)=>v.rev!==current[i].rev))msg.message='Inventario modificado. Operación anulada.'
       else{
         for(const [i,str] of [first,second].entries()){
           const [amount,items]=str.split(';'),v=current[i]
           v.gold=Number(amount);v.rev++
           v.pack=items?items.split(',').map(row=>{const [uid,id]=row.split(':');return {uid,def:Number(id)}}):[]
           v.owned=[...new Set([1,2,...v.pack.map(o=>o.def).filter(d=>d<=6)])]
         }
         commit(current)
       }
     }
     post('offers',{...msg,updated:!msg.views?cache[1]:null});display(msg)
   }).catch(e=>{console.error(e);display({views:null,message:'Error local. Revisá el inventario.'})})
 }
 function act(op,uid='',gold=0){
   const data=[op,deal[index][0],uid,gold]
   if(guest)post('change',data);else host(1,...data)
 }
 function tradePanel(){
   const el=$('exchange');el.replaceChildren()
   const details=$('details')
   if(!deal){
     el.innerHTML='<h2>Comercio en el muelle</h2><p>Podés intercambiar una pieza y oro con otro jugador. Las dos ofertas se revisan antes de confirmar.</p>'
     if(!guest){
       button(el,'Invitar al jugador 2',()=>{if(!tradeable())return;launch()},'primary').id='invite'
       details.textContent='Se abre una segunda ventana con otro inventario. Podés manejar a los dos jugadores.'
     }else details.textContent='Pedile una invitación al jugador 1 desde la otra ventana.'
     return
   }
   const mine=deal[index],other=deal[1-index],opened=mine[1],locked=mine[4]&&other[4]
   el.innerHTML='<h2>'+names[index]+' · '+(opened?'Tu oferta':'Invitación')+'</h2>'
   const actions=document.createElement('div');actions.className='actions'
   if(!opened){
     details.textContent=guest?'El jugador 1 te invitó a comerciar.':'Esperando al jugador 2. Aceptá la invitación en la otra ventana.'
     if(guest)button(actions,'Aceptar invitación',()=>act('accept'),'primary').id='accept'
   }else{
     for(const [i,v] of [mine,other].entries()){
       const d=D(v[2])
       const label=v[5]?' · confirmado':v[4]?' · listo':''
       el.insertAdjacentHTML('beforeend','<div class="offer"><b>'+(i?'Recibís':'Entregás')+label+'</b>'+(d?d.name+' · '+d.tier:'Sin pieza')+' + '+v[3]+' oro</div>')
     }
     const list=document.createElement('div');list.id='spares'
     el.append(list)
     for(const v of p.pack.filter(v=>!worn(v.uid)))entry(list,v.uid,v.def,D(v.def).tier,()=>{choiceUID=v.uid;act('offer',v.uid,mine[3])})
     if(!list.children.length)list.innerHTML='<small>Sin piezas libres. Podés ofrecer oro o comprar en el mercado.</small>'
     button(actions,'−5 oro',()=>act('offer',choiceUID,Math.max(0,mine[3]-5)))
     button(actions,'+5 oro',()=>act('offer',choiceUID,Math.min(p.gold,mine[3]+5))).id='goldMore'
     button(actions,'Quitar pieza',()=>{choiceUID='';act('offer','',mine[3])})
     const has=mine[2]+other[2]+mine[3]+other[3]>0
     const btn=button(actions,locked?(mine[5]?'Esperando…':'Confirmar'):mine[4]?'Esperando…':'Listo',()=>act(locked?'confirm':'lock'),'primary')
     btn.id=locked?'confirm':'lock'
     btn.disabled=!has||!!(locked?mine[5]:mine[4])
     details.textContent=locked?'Verificá las dos ofertas. Si ambos confirman, el cambio es definitivo.':'Cambiar cualquier cantidad reinicia la revisión de los dos jugadores.'
   }
   button(actions,'Cancelar',()=>act('cancel')).id='cancelTrade'
   el.append(actions)
 }
 function connect(config){
   ;({runLocal,post,launch,tradeable}=config)
   if(!guest)watch=setInterval(()=>{if(deal&&Date.now()/1000>=deal[0][6])host(1,'cancel')},1000)
 }
 function message(type,data){
   if(type==='change'&&!guest&&Array.isArray(data)&&['cancel','accept','offer','lock','confirm'].includes(data[0]))host(2,...data)
   if(type==='offers'&&guest&&tradeable())display(data)
   if(type==='disconnected'&&deal)display({views:null,message:'Se desconectó el otro jugador.'})
 }
 return {connect,message,invite(){host(1,"init")},get trading(){return !!deal},get profile(){return p},spec,outfit,paint,save,reward,equip,feedback,
   switchClass(c){p.chosen=c;choice=null;slot='';save();render()},
   charm(id){equip(id<=2?'@'+id:p.pack.find(v=>v.def===id)?.uid)}}
}
