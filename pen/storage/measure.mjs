// Measures the storage of one sample of the chat, with each coding and loss:
//   node storage/measure.mjs 3
// It writes pen/samples/storage/, which storage.html shows. It needs magick
// and ssimulacra2 (brew install imagemagick jpeg-xl). A trial, not the format.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';import {gunzipSync,deflateRawSync} from 'node:zlib';import {join} from 'node:path';import {execFileSync} from 'node:child_process'
import wenc,{init as wi} from '@jsquash/webp/encode.js';import wdec,{init as wdi} from '@jsquash/webp/decode.js'
globalThis.ImageData??=class{constructor(d,w,h){this.data=d;this.width=w;this.height=h}}
const J=join(import.meta.dirname,'../node_modules/@jsquash/'),mod=p=>new WebAssembly.Module(readFileSync(J+p))
await wi(mod('webp/codec/enc/webp_enc_simd.wasm'));await wdi(mod('webp/codec/dec/webp_dec.wasm'))
const n=+process.argv[2],dir=join(import.meta.dirname,`../samples/sample-${n}`),out=join(import.meta.dirname,`../samples/storage/sample-${n}`);mkdirSync(out,{recursive:true})
const b=gunzipSync(readFileSync(dir+'/drawing.gz')),l=b.readUInt32LE(0),h=JSON.parse(b.subarray(4,4+l));let at=4+l
const D=x=>deflateRawSync(x,{level:6})
// --- tiles
const lin2s=v=>v<=.0031308?12.92*v:1.055*v**(1/2.4)-.055
function lin(L,c,hh){const t=hh*Math.PI/180,a=c*Math.cos(t),B=c*Math.sin(t);const x=(L+.3963377774*a+.2158037573*B)**3,y=(L-.1055613458*a-.0638541728*B)**3,z=(L-.0894841775*a-1.291485548*B)**3
 return[4.0767416621*x-3.3077115913*y+.2309699292*z,-1.2684380046*x+2.6097574011*y-.3413193965*z,-.0041960863*x-.7034186147*y+1.707614701*z]}
const inG=v=>v.every(q=>q>-.0005&&q<1.0005)
function rgb(L,c,H){let v=lin(L,c,H);if(!inG(v)){let lo=0,hi=c;for(let i=0;i<12;i++){const m=(lo+hi)/2;if(inG(lin(L,m,H)))lo=m;else hi=m}v=lin(L,lo,H)}return v.map(q=>lin2s(Math.min(1,Math.max(0,q))))}
const tiles=h.tiles.map(([col,row,sc],i)=>{const cells=new Float32Array(b.buffer.slice(b.byteOffset+at,b.byteOffset+at+1048576));at+=1048576
 const take=k=>{const r=new Uint8Array(b.subarray(at,at+(256*k)**2*4));at+=r.length;return r};const pic=sc?take(sc):null,ds=h.dry?.[i]??0,dry=ds?take(ds):null
 let own=0,shown=0;const img=new Uint8Array(262144)
 for(let c=0;c<65536;c++){let on=false;if(pic){const x=(c&255)*sc,y=(c>>8)*sc,W=256*sc;for(let v=0;v<sc&&!on;v++)for(let u=0;u<sc*4;u++)if(pic[((y+v)*W+x)*4+u]){on=true;break}}
  const A=cells[c*4+3];if(on||!(A>0)){cells.fill(0,c*4,c*4+4);if(on)shown++;continue}own++
  const v=rgb(cells[c*4],cells[c*4+1],cells[c*4+2]);const a=Math.max(1,Math.round(A*255));img[c*4+3]=a;for(let k=0;k<3;k++)img[c*4+k]=Math.min(a,Math.round(v[k]*A*255))}
 return{col,row,sc,ds,cells:own?cells:null,img:own?img:null,pic:shown?pic:null,dry:dry&&dry.some(x=>x)?dry:null}})
const half=v=>{f32[0]=v;const x=u32[0],s=x>>>16&0x8000,e=(x>>>23&255)-112,m=x>>>13&1023;return e<=0?s:e>30?s|0x7bff:s|e<<10|m},f32=new Float32Array(1),u32=new Uint32Array(f32.buffer)
const halfs=c=>{const o=new Uint8Array(524288);for(let k=0;k<4;k++){let p=0;for(let i=0;i<65536;i++){const v=half(c[i*4+k]),d=(v-p)&65535;p=v;o[k*131072+i]=d>>8;o[k*131072+65536+i]=d&255}}return D(o).length}
const up=(p,w)=>{const o=new Uint8Array(p.length);o.set(p.subarray(0,w*4));for(let i=w*4;i<p.length;i++)o[i]=p[i]-p[i-w*4];return o}
const best=(p,w)=>Math.min(D(p).length,D(up(p,w)).length)
const straight=p=>{const o=new Uint8ClampedArray(p.length);for(let i=0;i<p.length;i+=4){const a=p[i+3];o[i+3]=a;if(a)for(let k=0;k<3;k++)o[i+k]=Math.round(p[i+k]*255/a)}return o}
const premul=(d,al)=>{const o=new Uint8Array(d.length);for(let i=0;i<d.length;i+=4){const a=al?al[i+3]:d[i+3];o[i+3]=a;for(let k=0;k<3;k++)o[i+k]=Math.round(d[i+k]*a/255)}return o}
const im=(d,w)=>({data:d instanceof Uint8ClampedArray?d:new Uint8ClampedArray(d.buffer,d.byteOffset,d.length),width:w,height:w})
const quant=s=>async(p,w)=>{const o=new Uint8Array(p.length),q=2*s+1;for(let i=0;i<p.length;i++){const v=p[i];if(v)o[i]=Math.max(i%4==3?1:0,Math.min(255,Math.round(v/q)*q))}for(let i=0;i<p.length;i+=4)for(let k=0;k<3;k++)o[i+k]=o[i+3]<q&&o[i+3]==1?0:Math.min(o[i+k],o[i+3]);return{bytes:best(o,w),px:o}}
const webp=(q,x={})=>async(p,w)=>{const e=await wenc(im(straight(p),w),{quality:q,use_sharp_yuv:1,...x});return{bytes:e.byteLength,px:premul((await wdec(e)).data)}}
const V={
 none:{exact:1,f:async(p,w)=>({bytes:best(p,w),px:p})},
 webpnone:{exact:1,f:async(p,w)=>{const e=await wenc(im(p,w),{lossless:1,exact:1,quality:75,method:4});return{bytes:e.byteLength,px:p}}},
 loss1:{f:quant(1)},
 ...Object.fromEntries([60].map(k=>['near'+k,{f:webp(75,{lossless:1,near_lossless:k}),gen:1}])),
 ...Object.fromEntries([1,2,4].map(k=>['webploss'+k,{f:async(p,w)=>{const x=(await quant(k)(p,w)).px,e=await wenc(im(x,w),{lossless:1,exact:1,quality:75,method:4});return{bytes:e.byteLength,px:x}}}])),
 webp95:{f:webp(95),gen:1},webp90:{f:webp(90),gen:1},webp80:{f:webp(80)},
 jpeg90:{f:async(p,w)=>{const a=new Uint8Array(w*w);for(let i=0;i<a.length;i++)a[i]=p[i*4+3];const c=new Uint8Array(w*w*3);for(let i=0;i<a.length;i++)for(let k=0;k<3;k++)c[i*3+k]=p[i*4+k]
  const e=execFileSync('magick',['-size',w+'x'+w,'-depth','8','rgb:-','-sampling-factor','2x2','-quality','90','jpg:-'],{input:c,maxBuffer:1e9}),d=execFileSync('magick',['jpg:-','-depth','8','rgb:-'],{input:e,maxBuffer:1e9})
  const o=new Uint8Array(p.length);for(let i=0;i<a.length;i++){o[i*4+3]=a[i];for(let k=0;k<3;k++)o[i*4+k]=Math.min(a[i],d[i*3+k])}
  let m=D(a).length;return{bytes:e.length+m,px:o}}},
}
// --- composite, 2 px a cell, over the paper
const xs=tiles.map(t=>t.col),ys=tiles.map(t=>t.row),x0=Math.min(...xs),y0=Math.min(...ys),TW=Math.max(...xs)-x0+1,TH=Math.max(...ys)-y0+1,S=512
const paper=[255,253,247]
function paint(t,L){ // a tile, 512², rgb
 const o=new Uint8Array(S*S*3);const pic=L.pic,img=L.img,dry=L.dry
 const crisp=new Uint8Array(65536);if(pic)for(let i=0;i<pic.length;i+=4)if(pic[i]|pic[i+1]|pic[i+2]|pic[i+3]){const px=i>>2;crisp[((px>>9)>>1)*256+((px&511)>>1)]=1}
 for(let y=0;y<S;y++)for(let x=0;x<S;x++){const c=(y>>1)*256+(x>>1),j=(y*S+x);const s=crisp[c]?pic:img,k=crisp[c]?j*4:c*4;for(let q=0;q<3;q++){let v=paper[q];if(s)v=s[k+q]+v*(1-s[k+3]/255);if(dry)v=dry[j*4+q]+v*(1-dry[j*4+3]/255);o[j*3+q]=Math.round(v)}}
 return o}
for(const t of tiles)if((t.sc&&t.sc!=2)||(t.ds&&t.ds!=2))throw Error('scale')
const orig=tiles.map(t=>paint(t,t))
// detail of each half tile, then the 3 busiest windows of 2x2 tiles
const det={};tiles.forEach((t,i)=>{for(let q=0;q<4;q++){let s=0;const ox=(q&1)*256,oy=(q>>1)*256;for(let y=1;y<256;y+=3)for(let x=1;x<256;x+=3){const j=((oy+y)*S+ox+x)*3;let d=0;for(let k=0;k<3;k++)d+=Math.abs(orig[i][j+k]-orig[i][j-3+k])+Math.abs(orig[i][j+k]-orig[i][j-S*3+k]);s+=Math.min(60,d)}det[[(t.col-x0)*2+(q&1),(t.row-y0)*2+(q>>1)]]=s}})
const crops=[];const used=new Set;for(let c=0;c<3;c++){let m=null;for(let y=0;y<=TH*2-4;y++)for(let x=0;x<=TW*2-4;x++){let s=0,bad=0;for(let v=0;v<4;v++)for(let u=0;u<4;u++){s+=det[[x+u,y+v]]??0;if(used.has(x+u+','+(y+v)))bad++}if(bad<=4&&s>(m?.s??0))m={x,y,s}}if(!m||(c&&m.s<crops[0].s*.15))break;crops.push(m);for(let v=0;v<4;v++)for(let u=0;u<4;u++)used.add(m.x+u+','+(m.y+v))}
const W=1024,cropOf=(painted,c)=>{const o=new Uint8Array(W*W*3);for(let i=0;i<o.length;i++)o[i]=paper[i%3];tiles.forEach((t,i)=>{if(!painted[i])return;const dx=(t.col-x0)*512-c.x*256,dy=(t.row-y0)*512-c.y*256;for(let y=Math.max(0,dy);y<Math.min(W,dy+S);y++){const a=Math.max(0,dx),e=Math.min(W,dx+S);if(e>a)o.set(painted[i].subarray(((y-dy)*S+a-dx)*3,((y-dy)*S+e-dx)*3),(y*W+a)*3)}});return o}
const near=tiles.map(t=>crops.some(c=>{const dx=(t.col-x0)*512-c.x*256,dy=(t.row-y0)*512-c.y*256;return dx>-S&&dx<W&&dy>-S&&dy<W}))
const png=(d,f)=>execFileSync('magick',['-size','1024x1024','-depth','8','rgb:-','-define','png:compression-level=1',f],{input:d})
const s2lin=Float64Array.from({length:256},(_,i)=>{const v=i/255;return v<=.04045?v/12.92:((v+.055)/1.055)**2.4})
const lab=(d,i)=>{const r=s2lin[d[i]],g=s2lin[d[i+1]],B=s2lin[d[i+2]],x=Math.cbrt(.4122214708*r+.5363325363*g+.0514459929*B),y=Math.cbrt(.2119034982*r+.6806995451*g+.1073969566*B),z=Math.cbrt(.0883024619*r+.2817188376*g+.6299787005*B);return[.2104542553*x+.793617785*y-.0040720468*z,1.9779984951*x-2.428592205*y+.4505937099*z,.0259040371*x+.7827717662*y-.808675766*z]}
const O=crops.map(c=>cropOf(orig,c));O.forEach((d,i)=>png(d,`${out}/c${i}-orig.png`))
const measure=(painted,name)=>crops.map((c,i)=>{const d=cropOf(painted,c);const f=`${out}/c${i}-${name}.png`;png(d,f);let max=0,vis=0,paintPx=0;const o=O[i];for(let j=0;j<d.length;j+=3){if(o[j]!=255||o[j+1]!=253||o[j+2]!=247)paintPx++;const e=Math.max(Math.abs(d[j]-o[j]),Math.abs(d[j+1]-o[j+1]),Math.abs(d[j+2]-o[j+2]));if(e>max)max=e;if(e>1){const A=lab(d,j),B=lab(o,j);if(Math.hypot(A[0]-B[0],A[1]-B[1],A[2]-B[2])>.02)vis++}}
 return{max,visible:vis/Math.max(1,paintPx),score:+execFileSync('ssimulacra2',[`${out}/c${i}-orig.png`,f]).toString().trim().split(/\s/).pop()}})
const res={n,name:JSON.parse(readFileSync(dir+'/sample.json')).name,tiles:tiles.length,filled:tiles.filter(t=>t.img||t.pic||t.dry).length,crops,v:{}}
for(const [name,v] of Object.entries(V)){
 let bytes=0,cb=0,pb=0,ms=0;const layers=[]
 for(const t of tiles){const L={...t};for(const k of['img','pic','dry'])if(t[k]){if(k=='img'&&v.exact){const s=halfs(t.cells);cb+=s;continue}const w=k=='img'?256:512,t0=performance.now(),r=await v.f(t[k],w);ms+=performance.now()-t0;if(k=='img')cb+=r.bytes;else pb+=r.bytes;L[k]=r.px}layers.push(L)}
 bytes=cb+pb
 const r={bytes,cells:cb,pictures:pb,ms:Math.round(ms)};if(!v.exact){r.crops=measure(tiles.map((t,i)=>near[i]?paint(t,layers[i]):null),name)
  if(v.gen){const g=layers.map((L,i)=>near[i]?L:null);for(let k=1;k<10;k++)for(const L of g)if(L)for(const q of['img','pic','dry'])if(L[q])L[q]=(await v.f(L[q],q=='img'?256:512)).px;r.ten=measure(tiles.map((t,i)=>near[i]?paint(t,g[i]):null),name+'-x10').map(x=>x.score)}}
 res.v[name]=r;console.log(n,name,Math.round(bytes/1024),'KiB',Math.round(cb/1024),'+',Math.round(pb/1024),r.ms+'ms',r.crops?.map(x=>`${x.score.toFixed(0)}/${x.max}/${(x.visible*100).toFixed(1)}%`).join(' ')??'exact',r.ten?.map(x=>x.toFixed(0)).join(',')??'')}
writeFileSync(`${out}/result.json`,JSON.stringify(res))
