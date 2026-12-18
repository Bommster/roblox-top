import fs from 'node:fs'
import {build} from 'esbuild'
const read = path => fs.readFileSync(path,'utf8')
const lua = 'local Motion=(function()\n'+read('src/Motion.luau')+'\nend)()\nlocal A=(function()\n'+read('src/Arena.luau')+'\nend)()\nlocal Sim=(function()\n'+read('src/Simulation.luau').replace(/local A\r?\nif game[^\n]+/,'')+'\nend)()\n'+'local I=(function()\n'+read('src/Inventory.luau')+'\nend)()\nlocal create=(function()\n'+read('src/Market.luau')+'\nend)()\n'+read('preview/economy.luau')+'\n'+read('preview/bridge.luau')
const bundle=await build({entryPoints:['preview/main.js'],platform:'browser',write:false,format:'esm',bundle:true,
  define:{GAME_SOURCE:JSON.stringify(lua)},minify:true,legalComments:'inline',external:['module','node:module']})
const credits=['three','luau-web'].map(pkg=>read('node_modules/'+pkg+'/LICENSE')).join('\n')
const page=read('preview/index.html').replace('<!--SCRIPT-->',()=>'<script type="module">'+
    bundle.outputFiles[0].text.replace(/<\/script/gi,'<\\/script')+'</script>\n<!--\n'+credits+'\n-->')
fs.writeFileSync('Practica.html',page)
console.log('Offline practice built')
