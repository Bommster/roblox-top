// Deterministic render test. Advance the animation clock, never game state.
// CAPTURE=1 exports the blind reveal. KITE=1 CAPTURE=1 exports the full first kill.
const { chromium }=require('playwright')
const assert=require('node:assert/strict')
const {pathToFileURL}=require('node:url')
const path=require('node:path')
const fs=require('node:fs')
const capture=process.env.CAPTURE==='1'
const kite=process.env.KITE==='1'
const out=path.resolve(kite?'build/kite07':'build/frames04')
fs.mkdirSync(out,{recursive:true})
let frame=0
async function run(){
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
 try{
  for(const mode of kite?['kite']:['blade','gun','fire','kite']){
   const gun=mode!=='blade'
   const page=await browser.newPage({offline:true,viewport:{width:1080,height:660}})
   const errors=[]
   page.on('pageerror',e=>{console.log(e.message);errors.push(e.message)})
   await page.addInitScript(()=>{
     let render,time=performance.now()
     window.requestAnimationFrame=callback=>{render=callback;return 1}
     window.drawTestFrame=async(dt,key)=>{
       if(key)window.dispatchEvent(new KeyboardEvent('keydown',{key}))
       await render(time+=1000*dt)
       if(key)window.dispatchEvent(new KeyboardEvent('keyup',{key}))
     }
   })
   await page.goto(pathToFileURL(path.resolve('Practica.html')).href)
   await page.waitForFunction(()=>!document.querySelector('#start').disabled,null,{polling:20})
   if(gun)await page.locator('#classes button').nth(1).dispatchEvent('click')
   await page.locator('#start').dispatchEvent('click')
   async function step(dt,k){
     return page.evaluate(async ([dt,key])=>{
       await window.drawTestFrame(dt,key)
       const el=id=>document.querySelector('#'+id)
       return [el('hint').textContent,el('notice').hidden?'':el('notice').textContent,el('hp').innerText,el('botHp').innerText,
        [...document.querySelectorAll('#skills .cool')].length,el('timer').textContent]
     },[dt,k])
   }
   const floor=async(x,y)=>page.mouse.click(x,y)
   async function target(click){
     const p=await page.locator('#tag0').boundingBox()
     assert(p,'Missing Rook')
     const x=p.x+p.width/2,y=p.y+p.height/2+28
     assert(x>0&&x<1080,'Enemy off screen at '+x)
     await page.mouse.move(x,y)
     if(click)await page.mouse.click(x,y)
   }
   await step(.05)
   if(mode==='fire'){
     // Wait in place, let Rook approach, aim blind near our own feet.
     for(let i=0;i<54;i++)await step(.16)
     for(let j=0;j<186;j++){
       if(j===5)await page.mouse.move(730,330)
       if(j>=12&&j<24)await page.mouse.move(730+(j-11)*18,330)
       if(j===24)await floor(946,330)
       if(j>=39&&j<58)await page.mouse.move(946-(j-38)*13,330)
       if(j>=62&&j<79)await page.mouse.move(699-(j-61)*6.5,330)
       if(j===84)await floor(588,330)
       if(j===88)await page.mouse.move(840,460)
       const data=await step(1/30,j===5?'r':undefined)
       if([5,24,59,75,83,84,97,165].includes(j))console.log('flask',j,...data)
       if(j===24){
         assert(data[0].includes('Fuera de alcance'))
         assert.equal(data[4],0)
       }
       if(j===83){
         assert.equal(data[3],'Sigilo')
         assert.equal(await page.locator('#tag0').isVisible(),false)
         assert.equal(data[4],0)
       }
       if(j===84){assert(data[0].includes("preparando"));assert.equal(data[3],"Sigilo");assert.equal(data[4],0)}
       if(j===98){
         assert.equal(data[1],'¡Sigilo revelado!')
         assert.equal(data[3],'182 / 190')
         assert.equal(data[4],1)
         assert.equal(await page.locator('#tag0').isVisible(),true)
       }
       if([24,79,92,104].includes(j))await page.screenshot({path:'build/fire'+j+'.png'})
       if(capture&&j<143)await page.screenshot({path:path.join(out,String(frame++).padStart(4,'0')+'.jpg'),type:'jpeg',quality:92})
     }
     assert.deepEqual(errors,[])
     console.log('PASS invalid click, hidden Rook, blind cast and reveal on release')
     await page.close()
     continue
   }
   for(let j=0;j<33;j++)await step(.16)
   await floor(1000,325)
   for(let j=0;j<12;j++)await step(.155)
   if(mode==='kite'){
     // Ordinary clicks only. Weave shots while backing up, throw at the last
     // approach, then turn down the dock instead of getting pinned by the sea.
     const keys={0:'q',35:'w',133:'r',265:'q'}
     const attack=[6,23,41,59,87,115,160,188,216,244,268,287,315,342,368]
     const move={27:[258,349],63:[180,335],91:[70,332],119:[90,498],164:[571,514],192:[575,505],220:[810,488],248:[925,373],291:[940,330]}
     let hits=0,retreats=0,revealed=false
     for(let j=0;j<390;j++){
       if(j===132)await page.mouse.move(590,284)
       if(j===141)await floor(590,284)
       if(move[j])await floor(...move[j])
       const visible=await page.locator('#tag0').isVisible()
       if(visible&&attack.includes(j))await target(true)
       if(visible&&attack.some(i=>j>=i-4&&j<i))await target(false)
       const data=await step(1/30,keys[j])
       if(attack.includes(j)&&data[0].includes('¡Golpe!'))hits++
       if(move[j]&&data[0].includes('sin ataque'))retreats++
       if(j===141)assert.equal(data[3],'Sigilo')
       if(data[1]==='¡Sigilo revelado!')revealed=true
       if([0,115,155,244,315].includes(j))console.log('kite',j,...data)
       if(kite&&capture)await page.screenshot({path:path.join(out,String(frame++).padStart(4,'0')+'.jpg'),type:'jpeg',quality:92})
     }
     assert.equal(await page.innerText('#lives'),'5/5 vidas')
     assert.equal(await page.innerText('#rivalLives'),'4/5 vidas')
     assert(revealed&&hits>=8&&retreats>=7,'expected a blind reveal and repeated hit-and-run cycles')
     assert.deepEqual(errors,[])
     console.log('PASS kite and kill Rook',hits,'basic hit prompts,',retreats,'retreats')
     await page.close()
     continue
   }
   const seen=new Set()
   const label=gun?'gun':'blade'
   const keys=gun?{0:'q',35:'w',69:'3',108:'4'}:{2:'r',12:'1',49:'2',78:'e'}
   const clicks=gun?[6,23,41,59,76,104]:[29,58,86]
   const retreat=gun?[27,63,106]:[]
   let hits=0,confirmed=0,stopped=0
   for(let j=0;j<(gun?248:177);j++){
     if(retreat.includes(j))await floor(258,j<90?349:470)
     if(gun&&j===109)await page.mouse.move(1010,330)
     if(gun&&j===110)await floor(1010,330)
     if(gun&&j===112)await page.mouse.move(650,300)
     // With Corsair at 18 studs/s Rook cloaks before Cross Rush. Cast just
     // after he reappears to test the same interruption and refund.
     if(gun&&j===202)await floor(650,300)
     if(clicks.includes(j))await target(true)
     if(clicks.some(i=>j>=i-5&&j<i))await target(false)
     const data=await step(1/30,keys[j])
     if(data[1]==='¡Sigilo revelado!')seen.add('Fire Flask')
     else if(data[1]&&!['Rook entró en sigilo','Fuera de alcance'].includes(data[1]))seen.add(data[1])
     if(gun&&j===110)assert(data[0].includes('Fuera de alcance')&&data[4]===3)
     if(gun&&j===202)assert(data[0].includes('preparando')&&data[4]===3)
     if(gun&&j===217)assert(data[0].includes('interrumpido'))
     if(gun&&j===242)assert.equal(data[4],3,'interrupted flask consumed cooldown')
     if(clicks.includes(j)||retreat.includes(j)||keys[j]||j%30===0)console.log(label,j,...data)
     if(data[0].includes('¡Golpe!'))hits++
     if(gun&&retreat.includes(j)){
       assert(!data[0].includes('activos'))
       if(data[0].includes('sin ataque'))stopped++
     }
     if(gun&&[23,59,104].includes(j)&&/Golpe|activos/.test(data[0]))confirmed++
     if(gun&&j===6)assert.equal(parseInt(data[3]),190)
     if(gun&&j===21)assert.equal(parseInt(data[3]),180,'spell enabled unexpected basics')
     if(gun&&j===30)assert.equal(parseInt(data[3]),166,'floor click did not cancel')
     if(gun&&j===35)assert.equal(data[4],1,'arming should not spend cooldown')
     if(!gun&&j===27)assert(data[0].includes('Sigilo'))
     if(!gun&&j===29)assert(!data[0].includes('Sigilo'))
     if([0,14,27,44,54,66,77,96,100,104,108,112,123,143,158,170].includes(j))await page.screenshot({path:'build/'+label+j+'.png'})
   }
   assert(hits>0,'no basic hit visible')
   if(gun)assert(confirmed>=3&&stopped>=3,'failed shoot and move sequence')
   const names=gun?['Chain Shot','Powder Seal','Deadeye']:['Flurry','Mist Veil','Cross Rush','Gale Cut']
   assert.deepEqual([...seen],names)
   console.log('PASS',label,...seen)
   assert.deepEqual(errors,[])
   await page.close()
  }
 }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
