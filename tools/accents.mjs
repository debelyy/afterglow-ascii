import fs from 'node:fs'
import zlib from 'node:zlib'
import {execFileSync} from 'node:child_process'
import {fileURLToPath} from 'node:url'
process.chdir(fileURLToPath(new URL('.',import.meta.url)))
const out='./'
const scenes=JSON.parse(fs.readFileSync('Art/scenes.json','utf8'))
const {sin,cos,hypot,sqrt,exp,abs,max,min,pow,floor,atan2,PI}=Math,T=2*PI
const clip=x=>min(1,max(0,x)), frac=x=>x-floor(x),smooth=x=>x*x*(3-2*x)
function hash(x,y=0){let a=(Math.imul(x+114,1597334677)^Math.imul(y+71,3812015801));a=Math.imul(a^(a>>>16),0x7feb352d);a=Math.imul(a^(a>>>15),0x846ca68b);return ((a^(a>>>16))>>>0)/4294967296}
function n(x,y=0){
 const i=floor(x),j=floor(y),u=smooth(x-i),v=smooth(y-j)
 return (hash(i,j)*(1-u)+hash(i+1,j)*u)*(1-v)+(hash(i,j+1)*(1-u)+hash(i+1,j+1)*u)*v
}
const masks=['0000000','0000004','0040040','000e000','00e0e00','004e400','1248g00','0ha4ah0','0ehhhe0','04lel40','0hafah0','h248g0h','0ava va0'.replace(' ',''),'4fk e5u4'.replace(' ',''),'ehnlnge','avavava']
const gl=masks.map(s=>[...s].map(x=>parseInt(x,32)))
function rgb(s){return [0,2,4].map(i=>parseInt(s.slice(i,i+2),16))}
function mix(a,b,u){return a.map((v,i)=>Math.round(v+(b[i]-v)*clip(u)))}
function gradient(p,v){v=clip(v)*2.9999;return mix(p[floor(v)],p[floor(v)+1],frac(v))}
const crc=Array.from({length:256},(_,c)=>{for(let k=0;k<8;k++) c=c&1?0xedb88320^(c>>>1):c>>>1;return c>>>0})
function chunk(name,data){
 const b=Buffer.alloc(data.length+12);b.writeUInt32BE(data.length);b.write(name,4);data.copy(b,8)
 let val=0xffffffff;for(let i=4;i<b.length-4;i++)val=crc[(val^b[i])&255]^(val>>>8)
 b.writeUInt32BE((val^0xffffffff)>>>0,b.length-4);return b
}
function png(path,pix,w,h){
 const raw=Buffer.alloc((3*w+1)*h),hdr=Buffer.alloc(13)
 for(let y=0;y<h;y++)pix.copy(raw,(3*w+1)*y+1,w*3*y,w*3*(y+1))
 hdr.writeUInt32BE(w);hdr.writeUInt32BE(h,4);hdr[8]=8;hdr[9]=2
 fs.writeFileSync(path,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',hdr),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
}

function draw(id,type,width,height,f){
 let p=scenes[id].slice(1).map(rgb),pix=Buffer.alloc(width*height*3)
 const t=T*f/16
 for(let y=0;y<height;y++)for(let x=0;x<width;x++){
  const u=x/width,v=y/height,bright=sin(PI*u)**2
  let c=mix(p[0],[19,19,29],.43)
  c=mix(c,p[1],type===0?.146*(1-v)+.04:.065*(1-bright)+.02)
  let a=(x+width*y)*3
  pix[a]=c[0];pix[a+1]=c[1];pix[a+2]=c[2]
 }
 function mark(x,y,g,bright=1,col=.8,scale=1){
  const rgb=gradient(p,col)
  for(let dy=0;dy<7;dy++)for(let dx=0;dx<5;dx++){
   const ix=floor(x)+dx,iy=floor(y)+dy
   if(ix<0||ix>=width||iy<0||iy>=height||!(gl[g][dy]>>(4-dx)&1))continue
   let i=3*(ix+iy*width)
   for(let j=0;j<3;j++)pix[i+j]=Math.round(pix[i+j]*(1-bright)+bright*rgb[j])
  }
 }
 if(type===0){
   for(let j=0;j<125;j++){
    const u=hash(j,57),v=hash(j,83),e=abs(v-.5)
    let k=e<.367?.098:.7
    mark(width*u,height*v,j%17===0?5:1,k*(.71+.28*sin(j+t*2)),.89)
   }
   for(let k=0;k<2;k++){
    const s=frac(f/16+.48*k),x=width*(1.13-1.26*s),y=k===1?height-31+14*s:4+12*s
    for(let i=0;i<11;i++)mark(x+i*6,y-i*.3,i?3:5,.9-i*.08,1-i*.064)
   }
   for(let i=0;i<124;i++){
    const a=hash(i,8)*T,r=5+hash(i,21)*41,tilt=sin(t)*.05
    let x=width*.84+r*cos(a),y=12+r*.145*sin(a)+r*cos(a)*(-.14+tilt)
    mark(x,y,i%4?1:3,.32+.62*hash(i,0),.37+.55*hash(i,2))
   }
 }else if(type===1){
  for(let i=0;i<width/5;i++){
   let x=i*5,y=height-11+2.7*sin(x*.13+t*2)+1.4*cos(x*.21-t)
   const z=.5+.5*cos(t-x*.036)
   mark(x,y,z>.75?5:z>.35?3:1,.45+.37*z,.46+.45*z)
   if(i%2===0)mark(x,0,1,.29,.71)
  }
 }else{
  for(let i=0;i<height/9;i++){
   for(let k=0;k<2;k++){
    let val=frac(i/17-f/16+k*.5)
    const b=hash(i+floor(f/2),k)
    mark(k?width-9:4,i*9+2,[4,5,6,7,9,10,11,12,14][floor(b*9)],.28+.69*exp(-val*9),.61+.28*b)
   }
  }
  for(let x=15;x<width-15;x+=7)mark(x,1,1,.46,.88)
 }
 return pix
}
for(let id=0;id<6;id++){
 for(const [k,name,w,h] of [[0,'Comet',448,192],[1,'Wave',264,64],[2,'Code',240,162]]){
  const frames=Array.from({length:16},(_,i)=>draw(id,k,w,h,i))
  const path='Art/'+scenes[id][0]+'-'+name
  png(path+'.png',frames[5],w,h)
  execFileSync('ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',w+'x'+h,'-framerate','8','-i','pipe:0','-filter_complex','[0:v]split[p][v];[p]palettegen=max_colors=48[pal];[v][pal]paletteuse=dither=none','-loop','1',path+'.gif'],{input:Buffer.concat(frames),windowsHide:true})
 }
}
