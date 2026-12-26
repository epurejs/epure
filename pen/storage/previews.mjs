// Draws each sample whole with the pen itself, then frames its preview with
// each rule of frames.mjs, for storage.html:
//   CHROMIUM=<path of a headless chromium> node storage/previews.mjs
// It reads the dev server on 8080. A trial, not the format.
import {createRequire} from 'node:module';import fs from 'node:fs';import {join} from 'node:path';import {execFileSync as run} from 'node:child_process'
import {mapOf,frameOf,rules,LONG,NARROW} from './frames.mjs'
const {chromium}=createRequire(join(import.meta.dirname,'../../editor/package.json'))('@playwright/test')
const samples=join(import.meta.dirname,'../samples'),dir=join(samples,'storage/whole')
const ids=fs.readdirSync(samples).map(x=>+x.match(/^sample-(\d+)$/)?.[1]).filter(Boolean).sort((a,b)=>a-b),groups=[];for(let i=0;i<ids.length;i+=3)groups.push(ids.slice(i,i+3));
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROMIUM,args:['--use-angle=metal']})
const one=async n=>{const c=await b.newContext({viewport:{width:1376,height:900},deviceScaleFactor:2});const p=await c.newPage();p.on('pageerror',e=>console.error(n,'ERR',e.message))
await p.goto('http://127.0.0.1:8080/chat.html');await p.waitForSelector('.chat__messages figure')
const r=await p.evaluate(async n=>{const src=async u=>{const t=await(await fetch(u)).text();const f=k=>t.match(new RegExp('from "([^"]*'+k+'[^"]*)"'))?.[1];return f}
 const f=await src('/src/playground/ChatMain.mjs');const S=await import(f('Sample.mjs')),V=await import(f('ScribbleView')),R=await import(f('react.js')),D=await import(f('client'))
 const React=R.default??R,Dom=D.default??D
 const blob=await(await fetch('/__samples/sample-'+n+'/drawing.gz')).blob();const s=await S.read(blob);const pad=S.shows(s,{width:1376,height:900})
 const div=document.createElement('div');div.style.cssText='position:fixed;inset:0;z-index:999';document.body.append(div);Dom.createRoot(div).render(React.createElement(V.make,{pad,tray:null}))
 await new Promise(r=>setTimeout(r,1500))
 let x0=1e9,y0=1e9,x1=-1e9,y1=-1e9;s.header.tiles.forEach(([c,r,sc],i)=>{const t=s.tiles[i];let any=t.crisp?.pixels.some(v=>v)||t.dry?.pixels.some(v=>v);if(!any)for(let k=3;k<t.cells.length;k+=4)if(t.cells[k]>0){any=true;break}if(any){x0=Math.min(x0,c*256);y0=Math.min(y0,r*256);x1=Math.max(x1,c*256+256);y1=Math.max(y1,r*256+256)}})
 for(const k of s.header.strokes)for(const q of k.raw){const w=(k.width??8);x0=Math.min(x0,q.x-w);y0=Math.min(y0,q.y-w);x1=Math.max(x1,q.x+w);y1=Math.max(y1,q.y+w)}
 x0=Math.floor(x0);y0=Math.floor(y0);const w=Math.ceil(x1)-x0,h=Math.ceil(y1)-y0,scale=Math.min(2,4096/Math.max(w,h))
 return{box:{x:x0,y:y0,w,h,scale},view:s.header.view,png:await pad.snapshot(x0,y0,w,h,scale)}},n)
fs.mkdirSync(dir,{recursive:true});if(!r.png)return console.log(n,'no png',r.box);fs.writeFileSync(join(dir,n+'.png'),Buffer.from(r.png,'base64'));fs.writeFileSync(join(dir,n+'.json'),JSON.stringify({...r,png:undefined}));console.log(n,r.box);await c.close()}
for(const g of groups)await Promise.all(g.map(n=>one(n).catch(e=>console.log(n,e.message.slice(0,500)))))
await b.close()
const PAPER='#fffdf7',flat=f=>['(',f,'-background',PAPER,'-flatten',')'],jpeg=['-sampling-factor','2x2','-strip','-quality','80']
const all=ids.map(n=>{const f=join(dir,n+'.png'),j=JSON.parse(fs.readFileSync(f.replace('png','json'))),W=Math.round(j.box.w*j.box.scale),H=Math.round(j.box.h*j.box.scale)
 const k=.25,w=Math.round(W*k),h=Math.round(H*k),d=run('magick',[...flat(f),'-resize',`${w}x${h}!`,'-depth','8','rgba:-'],{maxBuffer:1e9})
 const t=performance.now(),map=mapOf(d,w,h,Math.max(w,h)/LONG,[255,253,247]),frames={}
 for(const r of Object.keys(rules))frames[r]=frameOf(map,r,NARROW*j.box.scale*k/map.per)
 const ms=performance.now()-t
 for(const r in frames){const q=frames[r],z=v=>Math.round(v/k),o=join(dir,`${n}-${r}.jpg`),at=v=>(v<0?'+':'-')+Math.abs(z(v))
  run('magick',['-size',`${z(q.w)}x${z(q.h)}`,'xc:'+PAPER,...flat(f),'-geometry',at(q.x)+at(q.y),'-composite','-resize','780x',...jpeg,o])
  frames[r]={x:q.x/w,y:q.y/h,w:q.w/w,h:q.h/h,kept:q.kept,full:q.full,island:q.island,bytes:fs.statSync(o).size}}
 run('magick',[...flat(f),'-resize','780x',...jpeg,join(dir,n+'-all.jpg')])
 const now=join(dir,n+'-now.jpg');run('magick',[join(samples,`sample-${n}/image.png`),'-resize','780x',...jpeg,now])
 console.log(n,ms.toFixed(0)+' ms',Object.entries(frames).map(([r,q])=>`${r} ${q.kept.toFixed(2)}/${q.full.toFixed(2)} ${(q.bytes/1024).toFixed(0)}K`).join('  '))
 return{n,name:JSON.parse(fs.readFileSync(join(samples,`sample-${n}/sample.json`))).name,wide:w/h,now:fs.statSync(now).size,frames}})
fs.writeFileSync(join(dir,'../previews.json'),JSON.stringify(all))
const measured=ids.map(n=>join(dir,`../sample-${n}/result.json`)).filter(fs.existsSync);fs.writeFileSync(join(dir,'../results.json'),'['+measured.map(f=>fs.readFileSync(f,'utf8')).join(',')+']')
})()
