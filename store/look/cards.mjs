// Draws the greeting cards, with the website's drawings (cards.css).
import {createRequire} from 'node:module';import fs from 'node:fs';
const {chromium}=createRequire(import.meta.url)('playwright');
const css=fs.readFileSync('cards.css','utf8');
const rules=css.split('\n').filter(l=>/^\.(k|i)-|^\.card\.glitter/.test(l)).join('\n');
const font=f=>`url(data:font/ttf;base64,${fs.readFileSync(f).toString('base64')})`;
const K=[["k-sun","i-sun","Good Morning"],["k-night","i-moon","Good Night"],["k-flower","i-flower","सुप्रभात"],["k-tea","i-tea","Good Morning"],["k-rose glitter","i-rose","Have a nice day"],["k-ny glitter","i-fire","Happy New Year"],["k-gold glitter","i-flower","शुभ प्रभात"],["k-copy","i-tea","Good Morning"]];
const b=await chromium.launch();const p=await b.newPage({viewport:{width:480,height:600}});
for(const [i,k] of K.entries()){
await p.setContent(`<style>@font-face{font-family:A;src:${font('../../packages/ui_kit/fonts/Anek-Devanagari-Latin.ttf')};font-weight:100 900}@font-face{font-family:D;src:${font('../../packages/ui_kit/fonts/Anek-Devanagari-Latin.ttf')};font-weight:100 900}
*{box-sizing:border-box}body{margin:0;font-family:A,D}
.card{position:relative;width:480px;height:600px;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;gap:16px;padding:40px 24px 48px;text-align:center;font-weight:800;line-height:1.02;font-size:92px;color:#3a2400}
.card i{flex:1;width:80%;background-repeat:no-repeat;background-position:center;background-size:contain}
${rules}
.card.glitter::after{border-radius:0!important;background-size:60px 60px,88px 88px!important;background-image:radial-gradient(#fff 4px,transparent 6px),radial-gradient(#fff6b0 4px,transparent 6px)!important}</style><div class="card ${k[0]}"><i class="${k[1]}"></i><span>${k[2]}</span></div>`);
await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:`card${i}.png`});}
await b.close();
