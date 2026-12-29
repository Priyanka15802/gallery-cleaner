// Takes a picture of scene.html for each job, with nothing behind it.
import {createServer} from 'node:http';import fs from 'node:fs';import path from 'node:path';import {createRequire} from 'node:module';
const {chromium}=createRequire(import.meta.url)('playwright');
const types={'.html':'text/html','.js':'text/javascript','.png':'image/png'};
export async function shoot(jobs){
const srv=createServer((q,r)=>{try{const f='.'+new URL(q.url,'http://x').pathname;r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(fs.readFileSync(f))}catch{r.writeHead(404).end()}}).listen(0,'127.0.0.1');
await new Promise(k=>srv.once('listening',k));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
for(const [name,w,h,c] of jobs){const p=await b.newPage({viewport:{width:w,height:h}});p.on('console',m=>/error/i.test(m.type())&&console.log(m.text()));p.on('pageerror',e=>console.log('' +e));
await p.goto(`http://127.0.0.1:${srv.address().port}/scene.html?w=${w}&h=${h}&c=${encodeURIComponent(JSON.stringify(c))}`);
await p.waitForFunction("document.title==='done'",null,{timeout:200000});await p.screenshot({path:name,omitBackground:true});await p.close()}
await b.close();srv.close()}
