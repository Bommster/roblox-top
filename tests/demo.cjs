// Export a real run and a duel at a fixed 24 fps. Only advance the animation
// clock. All commands go through the visible controls of Practica.html.
const { chromium }=require('playwright')
const { pathToFileURL }=require('node:url')
const path=require('node:path')
const fs=require('node:fs')
const assert=require('node:assert/strict')
const folder='build/reel06'
fs.mkdirSync(folder,{recursive:true})
const fps=24
let frame=0
async function main(){
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
  try{
    const ctx=await browser.newContext({viewport:{width:1100,height:700},offline:true})
    await ctx.addInitScript(()=>{
      let draw,clock=performance.now()
      window.requestAnimationFrame=fn=>{draw=fn;return 1}
      window.advanceFrame=async dt=>{await draw(clock+=dt*1000)}
    })
    const p=await ctx.newPage()
    const ready=page=>page.waitForFunction(()=>!document.getElementById('start')?.disabled,null,{polling:20})
    await p.goto(pathToFileURL(path.resolve('Practica.html')).href)
    await ready(p)
    const file=()=>path.join(folder,String(frame++).padStart(4,'0')+'.jpg')
    const still=async n=>{
      const pic=await p.screenshot({type:'jpeg',quality:94})
      for(let i=0;i<n;i++)fs.writeFileSync(file(),pic)
    }
    const click=(page,selector)=>page.locator(selector).dispatchEvent('click')
    const key=(page,k)=>page.keyboard.press(k)
    const target=async page=>{
      const b=await page.locator('#tag0').boundingBox()
      const {height}=await page.locator('body > canvas').boundingBox()
      await page.mouse.click(b.x+b.width/2,b.y+b.height/2+height*.045)
    }
    let q
    const step=async (dt=1/fps)=>{
      await p.evaluate(d=>window.advanceFrame(d),dt)
      if(q)await q.evaluate(d=>window.advanceFrame(d),dt)
    }
    const countdown=async()=>{
      for(let j=0;j<32;j++)await step(.16)
    }
    const show=async n=>{
      for(let j=0;j<n;j++){await step();await still(1)}
    }
    await click(p,'#classes button:nth-child(3)')
    await still(22)
    await click(p,'#start')
    await countdown()
    await p.mouse.move(555,380)
    await show(6)
    await key(p,'F1')
    await show(19)
    await click(p,'#portal')
    await show(72)
    assert((await p.innerText('#result')).includes('completa'))
    await still(17)
    await click(p,'#replay')
    await click(p,'#items button:nth-child(3)')
    await still(25)
    console.log('extraction',frame)
    const [popup]=await Promise.all([p.waitForEvent('popup'),click(p,'#versus')])
    q=popup
    await ready(q)
    await click(q,'#classes button:nth-child(4)')
    await click(q,'#start')
    await p.waitForFunction(()=>document.querySelector('#menu').hidden,null,{polling:20})
    await countdown()
    for(const [page,f] of [[p,.045],[q,.955]]){
      const {width,height}=await page.locator('body > canvas').boundingBox()
      await page.mouse.click(f*width,height*.5)
    }
    for(let i=0;i<10;i++)await step(.16)
    await show(25)
    await key(p,'e')
    await target(p)
    await show(5)
    await target(q)
    await show(8)
    assert(await p.isVisible('#castbar'))
    assert(parseInt(await p.innerText('#hp'))<144)
    await key(q,'x')
    await show(13)
    assert(parseInt(await q.innerText('#hp'))<181)
    await key(q,'q')
    await show(22)
    assert.equal(await q.innerText('#hp'),'181 / 181')
    await key(p,'q')
    await target(p)
    await show(18)
    await key(q,'w')
    await show(18)
    await key(p,'w')
    await target(p)
    await show(26)
    fs.writeFileSync('build/reel06-count.txt',String(frame))
    console.log('PASS filmed local duel and extraction',frame)
  }finally{await browser.close()}
}
main().catch(e=>{console.error(e);process.exitCode=1})
