// Optional end-to-end test of the local HTML with Chrome and Playwright.
const {chromium}=require('playwright')
const {pathToFileURL}=require('node:url')
const path=require('node:path')
const assert=require('node:assert/strict')

async function verify(){
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
  try{
    for(const gun of [false,true]){
      const page=await browser.newPage({viewport:gun?{width:844,height:390}:{width:1100,height:700},offline:true,hasTouch:gun})
      const errors=[]
      page.on('pageerror',e=>errors.push(e.message))
      page.setDefaultTimeout(8000)
      const state=async()=>console.log((await page.locator('body').innerText()).slice(-200),errors)
      const snap=name=>page.screenshot({path:'build/'+name+'.png'})
      await page.goto(pathToFileURL(path.resolve('Practica.html')).href)
      await page.waitForSelector('#start:enabled')
      if(gun){
        await page.locator('#classes button').nth(1).click()
        await page.locator('#items button').nth(1).click()
      } else await snap('welcome')
      await page.click('#start')
      await page.waitForFunction(()=>document.querySelector('#hp').innerText.includes('/'))
      const max=gun?135:190
      assert.equal(await page.innerText('#hp'),max+' / '+max)
      await page.waitForFunction(()=>document.querySelector('#banner').hidden)
      await page.keyboard.press('t')
      await page.keyboard.down('d')
      const r=page.locator('#skills button').nth(2)
      if(gun)await r.tap()
      else await r.click()
      await page.waitForSelector('#skills .armed')
      assert((await page.innerText('#hint')).includes('Deadeye')|| (await page.innerText('#hint')).includes('Gale Cut'))
      if(!gun){
        await page.mouse.move(340,340)
        await page.waitForSelector('#pointer[data-mode=cast]:visible')
        await snap('after')
        await page.mouse.click(340,340,{button:'right'})
        await page.waitForSelector('#skills .armed',{state:'detached'})
        await page.keyboard.press('r')
      }else{
        await snap('touch')
        await page.locator('#stop').tap()
        await page.waitForSelector('#skills .armed',{state:'detached'})
        await r.tap()
      }
      await page.waitForTimeout(530)
      await page.keyboard.up('d')
      assert.equal(await page.locator('#skills .cool').count(),0)
      assert.equal(await page.locator('#skills .armed').count(),1)
      assert.equal(parseInt(await page.innerText('#botHp'),10),gun?190:160)
      await page.waitForFunction(()=> {
        const rect=document.querySelector('#tag0').getBoundingClientRect()
        return rect.left<innerWidth*.83 && rect.left>0
      },null,{timeout:12000})
      const box=await page.locator('#tag0').boundingBox()
      const point=[box.x+box.width/2,box.y+box.height/2+(gun?17:31)]
      if(gun)await page.touchscreen.tap(...point)
      else await page.mouse.click(...point)
      await page.waitForFunction(()=>document.querySelector('#skills button:nth-child(3)').classList.contains('cool'),null,{timeout:3000}).catch(async err=>{await snap('miss');await state();throw err})
      const other=gun?190:160
      const hp=parseInt(await page.innerText('#botHp'),10)
      assert.equal(hp,other-(gun?29:28))
      assert.equal(await page.locator('#skills .armed').count(),0)
      assert.notEqual(await page.getAttribute('#hint','data-state'),'attack')
      await snap(gun?'gun':'combat')
      assert.deepEqual(errors,[])
      console.log('PASS offline Chrome',gun?'Gunslinger':'Corsair',gun?'touch':'mouse','arm, cancel, click, single hit. Rook HP',hp)
      await page.close()
    }
  }finally{await browser.close()}
}
verify().catch(e=>{console.error(e);process.exitCode=1})
