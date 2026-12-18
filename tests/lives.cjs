// Advance only the animation clock. All damage comes from playing against Rook.
const {chromium}=require('playwright')
const {pathToFileURL}=require('node:url')
const path=require('node:path')
const assert=require('node:assert/strict')
async function main(){
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
  try{
    const page=await browser.newPage({viewport:{width:1080,height:660},offline:true})
    const errors=[]
    page.on('pageerror',e=>errors.push(e.message))
    await page.addInitScript(()=>{
      let render,clock=performance.now()
      window.requestAnimationFrame=fn=>{render=fn;return 1}
      window.nextFrame=async dt=>{await render(clock+=dt*1000)}
    })
    await page.goto(pathToFileURL(path.resolve('Practica.html')).href)
    await page.waitForFunction(()=>!document.getElementById('start').disabled,null,{polling:20})
    const snap=name=>page.screenshot({path:'build/'+name+'.png'})
    async function step(dt=.165){
      return page.evaluate(async d=>{
        await window.nextFrame(d)
        const get=id=>document.getElementById(id)
        return [get('lives').textContent,get('rivalLives').textContent,get('hint').textContent,
          get('pointer').dataset.mode,get('botHp').textContent,!get('finish').hidden,get('banner').textContent]
      },dt)
    }
    const click=id=>page.locator(id).dispatchEvent('click')
    await click('#start')
    for(let i=0;i<34;i++)await step()
    await page.mouse.move(640,405)
    let data=await step()
    assert.equal(data[0],'5/5 vidas')
    assert.equal(data[1],'5/5 vidas')
    assert.equal(data[3],'move')
    assert(await page.locator('#arrow').isVisible())
    await snap('compass')
    // Wait for Rook to stand still in range. Determine the limit from the basic reticle.
    for(let i=0;i<50;i++){
      data=await step()
      if(parseInt(data[2].split('·').at(-1))<=23)break
    }
    const tag=await page.locator('#tag0').boundingBox()
    await page.mouse.move(tag.x+tag.width/2,tag.y+tag.height/2+31)
    await step(0)
    assert.equal(await page.getAttribute('#pointer','data-mode'),'attack')
    const box=await page.locator('#reticle').boundingBox()
    const x=box.x+box.width+6,y=box.y+box.height/2
    await page.mouse.move(x,y)
    assert.equal((await step(0))[3],'move')
    await page.keyboard.press('e')
    data=await step(0)
    assert.equal(data[3],'cast')
    assert.equal(await page.getAttribute('#pointer','data-valid'),'yes')
    await snap('larger')
    await page.mouse.click(x,y)
    for(let n=0;n<9;n++)await step(.12)
    assert.equal(await page.innerText('#botHp'),'132 / 160')
    console.log('PASS ground cursor, sword and extended skill margin on the same target')
    const lives=[5]
    for(let n=0;n<1400;n++){
      data=await step(.18)
      const count=parseInt(data[0])
      if(count!==lives.at(-1)){
        lives.push(count)
        if(count===1)await snap('lastlife')
      }
      if(data[5])break
    }
    assert.deepEqual(lives,[5,4,3,2,1,0])
    assert.equal(await page.innerText('#result'),'Te quedaste sin vidas')
    await snap('eliminated')
    await click('#replay')
    assert((await page.innerText('#receipt')).includes('Sin vidas'))
    await click('#start')
    data=await step()
    assert.equal(data[0],'5/5 vidas')
    assert.equal(data[1],'5/5 vidas')
    assert.deepEqual(errors,[])
    console.log('PASS five real Rook knockouts, no sixth life, elimination receipt, five fresh lives')
  }finally{await browser.close()}
}
main().catch(e=>{console.error(e);process.exitCode=1})
