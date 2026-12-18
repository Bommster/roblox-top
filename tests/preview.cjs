// Optional end-to-end test of the local HTML with Chrome and Playwright.
const {chromium}=require('playwright')
const {pathToFileURL}=require('node:url')
const path=require('node:path')
const assert=require('node:assert/strict')

async function verify(){
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
  try{
    for(const gun of [false,true]){
      const page=await browser.newPage({viewport:{width:1100,height:700},offline:true})
      const errors=[]
      page.on('pageerror',e=>errors.push(e.message))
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
      await page.keyboard.press('t')
      await page.waitForFunction(()=>document.querySelector('#hint').innerText.includes('Fuera de alcance'))
      if(!gun)await snap('after')
      await page.keyboard.down('d')
      await page.waitForFunction(()=>parseInt(document.querySelector('#hint').innerText.match(/\d+/)?.[0],10)<22)
      await page.keyboard.up('d')
      await page.keyboard.press('r')
      await page.waitForFunction(()=>document.querySelector('#skills button:nth-child(3)').classList.contains('cool'))
      const other=gun?190:160
      const hp=parseInt(await page.innerText('#botHp'),10)
      assert(hp<other)
      await snap(gun?'gun':'combat')
      assert.deepEqual(errors,[])
      console.log('PASS offline Chrome',gun?'Gunslinger':'Corsair','target, approach, hit, cooldown. Rook HP',hp)
      await page.close()
    }
  }finally{await browser.close()}
}
verify().catch(e=>{console.error(e);process.exitCode=1})
