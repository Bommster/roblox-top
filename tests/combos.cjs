// Deterministic render test. Advance the animation clock, never game state.
// Set CAPTURE=1 to export the two sequences at 30 fps for a review reel.
const { chromium }=require('playwright')
const assert=require('node:assert/strict')
const {pathToFileURL}=require('node:url')
const path=require('node:path')
const fs=require('node:fs')
const capture=process.env.CAPTURE==='1'
const out=path.resolve('build/frames03')
fs.mkdirSync(out,{recursive:true})
let frame=0
async function run(){
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
 try{
  for(const gun of [false,true]){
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
   for(let j=0;j<33;j++)await step(.16)
   await floor(1000,325)
   for(let j=0;j<12;j++)await step(.155)
   const seen=new Set()
   const label=gun?'gun':'blade'
   const keys=gun?{0:'q',35:'e',69:'r',98:'f'}:{2:'f',12:'q',41:'e',65:'r'}
   const clicks=gun?[6,16,41,51,76,86,106,120,152]:[29,49,73]
   const retreat=gun?[20,55,91,125,157]:[]
   let hits=0,confirmed=0,stopped=0
   for(let j=0;j<177;j++){
     if(retreat.includes(j))await floor(258,j<90?349:470)
     if(clicks.includes(j))await target(true)
     if(clicks.some(i=>j>=i-5&&j<i))await target(false)
     const data=await step(1/30,keys[j])
     if(data[1])seen.add(data[1])
     if(clicks.includes(j)||retreat.includes(j)||keys[j]||j%30===0)console.log(label,j,...data)
     if(data[0].includes('¡Golpe!'))hits++
     if(gun&&retreat.includes(j)){
       assert(!data[0].includes('activos'))
       if(data[0].includes('sin ataque'))stopped++
     }
     if(gun&&[16,51,86,120,152].includes(j)&&/Golpe|activos/.test(data[0]))confirmed++
     if(gun&&j===6)assert.equal(parseInt(data[3]),180)
     if(gun&&j===14)assert.equal(parseInt(data[3]),180,'spell enabled unexpected basics')
     if(gun&&j===30)assert.equal(parseInt(data[3]),166,'floor click did not cancel')
     if(gun&&j===35)assert.equal(data[4],1,'arming should not spend cooldown')
     if(!gun&&j===27)assert(data[0].includes('Sigilo'))
     if(!gun&&j===29)assert(!data[0].includes('Sigilo'))
     if(capture&&(gun?j<160:j<119))await page.screenshot({path:path.join(out,String(frame++).padStart(4,'0')+'.jpg'),type:'jpeg',quality:92})
     if([0,14,27,44,54,66,77,96,104,112,123,143,158,170].includes(j))await page.screenshot({path:'build/'+label+j+'.png'})
   }
   assert(hits>0,'no basic hit visible')
   if(gun)assert(confirmed>=3&&stopped>=3,'failed shoot and move sequence')
   const names=gun?['Chain Shot','Powder Seal','Deadeye','Fire Flask']:['Flurry','Mist Veil','Cross Rush','Gale Cut']
   assert.deepEqual([...seen],names)
   console.log('PASS',label,...seen)
   assert.deepEqual(errors,[])
   await page.close()
  }
 }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
