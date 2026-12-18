// Deterministic render test. Advance the animation clock, never game state.
// Set CAPTURE=1 to export the two sequences at 30 fps for a review reel.
const { chromium }=require('playwright')
const assert=require('node:assert/strict')
const {pathToFileURL}=require('node:url')
const path=require('node:path')
const fs=require('node:fs')
const capture=process.env.CAPTURE==='1'
const out=path.resolve('build/frames')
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
   await step(.05)
   const first=await step(.1,'t')
   assert(first[0].includes('En persecución'))
   for(let j=0;j<39;j++)await step(.16)
   const plan=gun?{7:'q',23:'e',39:'r',58:'f'}:{4:'f',16:'q',37:'e',68:'r'}
   const seen=new Set()
   const label=gun?'gun':'blade'
   for(let j=0;j<143;j++){
     const data=await step(1/30,plan[j])
     if(data[1])seen.add(data[1])
     if(plan[j])console.log(label,j,...data)
     if(j===23&&gun)assert(data[0].includes('Chain Shot → Powder Seal'))
     if(j===75){
       assert.equal(data[4],4)
       assert(parseInt(data[3],10)<(gun?150:100))
     }
     if(j===135&&!gun)assert.equal(parseInt(data[3],10),0)
     if(capture)await page.screenshot({path:path.join(out,String(frame++).padStart(4,'0')+'.jpg'),type:'jpeg',quality:92})
     if([11,22,30,43,51,63,72,79,92,112,136].includes(j))await page.screenshot({path:'build/'+label+j+'.png'})
   }
   const names=gun?['Chain Shot','Powder Seal','Deadeye','Fire Flask']:['Flurry','Mist Veil','Cross Rush','Gale Cut']
   assert.deepEqual([...seen],names)
   console.log('PASS',label,...seen)
   assert.deepEqual(errors,[])
   await page.close()
  }
 }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
