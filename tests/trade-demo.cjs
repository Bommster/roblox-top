// Capture actual game controls with a narration strip above the lobby.
const {chromium}=require('playwright')
const {pathToFileURL}=require('node:url')
const assert=require('node:assert/strict')
const path=require('node:path')
const fs=require('node:fs')
async function demo(){
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
 const folder='build/commerce'
 fs.mkdirSync(folder,{recursive:true})
 try{
   const ctx=await browser.newContext({viewport:{width:1280,height:840},offline:true})
   ctx.setDefaultTimeout(12000)
   const p=await ctx.newPage()
   await p.goto(pathToFileURL(path.resolve('Practica.html')).href)
   await p.waitForSelector('#start:enabled')
   let frame=0
   async function show(page,caption){
     await page.evaluate(([player,caption])=>{
       let bar=document.querySelector('#demobar')
       if(!bar){
         bar=document.createElement('aside');bar.id='demobar'
         bar.style.cssText='position:fixed;z-index:100;top:0;width:100%;height:77px;display:flex;gap:24px;align-items:center;padding:0 8%;background:#061827;color:#fff1d1;font:600 23px Segoe UI'
         document.body.append(bar)
       }
       const b=document.createElement('b')
       b.textContent=player;b.style.cssText='font-size:16px;letter-spacing:1px;color:#7beac9'
       bar.replaceChildren(b,caption)
     },[page===p?'JUGADOR 1':'JUGADOR 2',caption])
     await page.screenshot({path:folder+'/'+String(frame++).padStart(2,'0')+'.png'})
   }
   await show(p,'Cada jugador empieza con 120 de oro.')
   await p.click('#shop')
   await p.locator('#goods button').first().click()
   await p.click('#purchase')
   await show(p,'Compro Twin Sabers de rareza poco común por 100 de oro.')
   await p.click('#purchase')
   await p.click('#trade')
   await show(p,'Invito al segundo jugador sin salir del muelle.')
   const [q]=await Promise.all([p.waitForEvent('popup'),p.click('#invite')])
   await q.setViewportSize({width:1280,height:840})
   await q.waitForSelector('#accept')
   await show(q,'El otro jugador acepta la invitación.')
   await q.click('#accept')
   await p.click('#spares .entry')
   await p.waitForSelector('.offer:text("Twin Sabers")')
   await show(p,'Ofrezco la pieza. El equipo en uso está protegido.')
   for(let i=1;i<=10;i++){
     await q.click('#goldMore')
     await q.waitForSelector('.offer:text("'+(5*i)+' oro")')
   }
   await show(q,'El segundo jugador ofrece 50 de oro.')
   await p.click('#lock')
   await q.click('#lock')
   await q.waitForSelector('#confirm')
   await show(q,'Los dos marcan «Listo» y revisan el intercambio.')
   await q.click('#confirm')
   await p.waitForSelector('.offer:has-text("confirmado")')
   await show(p,'Falta mi confirmación. Si cambio la oferta, volvemos a revisarla.')
   await p.click('#confirm')
   await p.waitForSelector('#feedback:text("completado")')
   assert.match(await p.innerText('#coins'),/70 oro/)
   await show(p,'El primer jugador recibe el oro. Ahora tiene 70.')
   await q.click('#inventory')
   await q.click('[data-uid="1.1"]')
   await show(q,'El segundo jugador recibe las espadas y conserva 70 de oro.')
   await q.click('#wear')
   await show(q,'La pieza ya se puede equipar en la próxima partida.')
   await q.reload()
   await q.waitForSelector('#start:enabled')
   assert.match(await q.innerText('[data-uid="1.1"]'),/En uso/)
   await show(q,'Al recargar, el inventario y la selección siguen guardados.')
   console.log('PASS demo',frame,'frames')
 }finally{await browser.close()}
}
demo().catch(e=>{console.error(e);process.exitCode=1})
