// The two scenes for the store pictures: the camera, and the cards that fly into its lens.
// A card is [picture, x, y, z, size, turn x, turn y, turn z]; the lens is at 0, 0.
import {shoot} from './shoot.mjs';
// One arm of cards that goes round the lens and into it. Angles in turns, 0 = right, .25 = up.
function arm(n,{from,to,R0,R1=.2,flat=.8,z0=.6,z1=2.2,big=1.3,small=.3,pow=1,first=0,seed=5,flip=1,fall=1.6}){let q=seed;const R=()=>(q=q*16807%2147483647)/2147483647;const o=[];
 for(let i=0;i<n;i++){const t=n>1?i/(n-1):0,e=Math.pow(t,pow),a=(from+(to-from)*t)*6.2832,r=R1+(R0-R1)*Math.pow(1-e,1/fall);
 const S=small+(big-small)*Math.pow(1-e,.8);
 o.push([(first+i*3)%8,Math.cos(a)*r,Math.sin(a)*r*flat,z0+(z1-z0)*e,S,(R()-.5)*.45,flip*(.15+R()*.4)*Math.sign(-Math.cos(a)),(R()-.5)*.8])}return o}
const J={
 wide:['wide.png',2048,1000,{fov:27,pos:[-2.2,1.6,17.6],at:[0,-.12,0],shift:[.215,0],noShadow:1,cards:[...arm(10,{from:-.09,to:.64,R0:4.7,flat:.6,big:1.25,z1:2.3,fall:1.5}),[2,-3.55,1.75,.2,1.1,0,.2,.25]]}],
 first:['first.png',1620,1125,{fov:27,pos:[-2.2,1.6,17],at:[0,-.55,0],noShadow:1,cards:[...arm(9,{from:-.1,to:.64,R0:4.7,flat:.58,big:1.3,z1:2.3,fall:1.5}),[2,-3.7,1.55,.2,1.15,0,.2,.25],[5,-4.05,0,.4,1.2,0,.2,-.2],[6,-3.6,-1.6,.5,1.25,0,.2,.2]]}],
};
const pick=process.argv.slice(2);await shoot(Object.entries(J).filter(([k])=>!pick.length||pick.includes(k)).map(([,j])=>j));
