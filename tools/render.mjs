import fs from 'node:fs'
import zlib from 'node:zlib'
import {execFileSync} from 'node:child_process'
import {fileURLToPath} from 'node:url'
process.chdir(fileURLToPath(new URL('.',import.meta.url)))
const out='./'
for(const folder of ['Art','Walls']) fs.mkdirSync(folder,{recursive:true})
const colors=[["050704","209000","b4ff00","f7ff00"],["090504","bc1300","ff4300","ffb800"],["020807","008557","00ff87","00fff5"],["07030b","5300e9","bd13ff","ff28e2"],["090307","b30031","ff005d","ff338e"],["03060b","0035c9","008aff","00eaff"]];const scenes=["Orbit","Flare","Helix","Vortex","Quasar","Phase","Cable","Twin","Hollow","Atom","Sling","Halo","Crush","Grid","Vector","Spine","Ring","Circuit","Pulse","Drive","Storm","Fluxion","Signal","Axis","Neutron","Inferno","Rift","Warp","Doppler","Void"].map((name,i)=>[name,...colors[i%6]])
fs.writeFileSync(out+'Art/scenes.json',JSON.stringify(scenes,null,2))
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
function render(id,strip,t=0){
 const W=strip?720:1920,H=strip?84:1080,cw=strip?6:8,ch=strip?7:10,C=W/cw,R=H/ch
 const F=strip?6:1.7778,k=strip?1:.73
 const pp=scenes[id].slice(1).map(rgb),pix=Buffer.alloc(W*H*3)
 const colors=Array.from({length:256},(_,i)=>gradient(pp,Math.min(.999,i/210)))
 const light=new Float32Array(C*R),depth=new Float32Array(C*R).fill(-10),symbol=new Uint8Array(C*R)
 const cx=strip?.5:.588,cy=strip?.5:.472
 const xx=i=>(i+.5-C*cx)*F/C,yy=j=>(j+.5)/R-cy
 const band=(x,w)=>exp(-x*x/(w*w))
 const angle=.07*sin(t)
 for(let j=0;j<R;j++)for(let i=0;i<C;i++){
  const h=hash(i+87*id,j+73),idx=j*C+i
  if(h>(strip?.951:.983)){
   light[idx]=(.27+.6*hash(i+130,j))*(.78+.22*sin(t+7777*h))
   symbol[idx]=h>.998?5:1
  }
 }
 function paint(i,j,z,a,g=0){
  const n=j*C+i
  if(z>=depth[n]){depth[n]=z;light[n]=a;symbol[n]=g}
 }
 function sphere(x,y,r,z,s=1,plasma=0){
  const left=max(0,floor((cx+(x-r)/F)*C)),right=min(C,Math.ceil((cx+(x+r)/F)*C))
  for(let j=0;j<R;j++)for(let i=left;i<right;i++){
   let u=(xx(i)-x)/r,v=(yy(j)-y)/r,rr=u*u+v*v
   if(rr>1)continue
   let d=sqrt(1-rr),nx=u*cos(.31)-v*sin(.31),ny=v*cos(.31)+u*sin(.31)
   let a=clip(.426*d-.73*nx-.43*ny),cloud=sin(21*ny+.93*sin(8*nx+2*t)+1.4*cos(2*t+10*d)+3*n(4*u+cos(t),5*ny+sin(t)))
   let lit=.025+.86*a+.11*cloud*a+.44*(1-d)**4+.44*(clip(.85*d-.48*nx-.23*ny)**38)
   if(plasma)lit=.65+.165*cloud+.29*a+.09*sin(ny*96+d*22)
   paint(i,j,z+r*d,lit*s)
  }
 }
 function rings(x,y,r,a,e,seed=0,spin=1){
  for(let j=0;j<R;j++)for(let i=0;i<C;i++){
   const X=xx(i)-x,Y=yy(j)-y,dx=X*cos(a)+Y*sin(a),dy=Y*cos(a)-X*sin(a)
   const f=hypot(dx,dy/e)/r,theta=atan2(dy/e,dx)
   if(f<.50||f>1.02)continue
   const gap=(f>.69&&f<.735||f>.873&&f<.923)? .064:1
   const glint=band(sin(theta-t*spin+seed),.45)
   let lit=(.52+.22*sin(135*f+cos(theta*3+2*t))+.24*glint+.16*hash(i,j))*gap
   if(f<.556||f>1)lit*=.28
   paint(i,j,dy/e,lit)
  }
 }
 function mesh(shift,path,radius,radial=0){
  const len=strip?380:1000
  for(let m=0;m<len;m++){
   const q=T*m/len
   let [X,Y,Z]=path(q),r=radius*(1+radial*cos(6*q+t*2))
   let x=X*cos(shift)-Y*sin(shift),y=Y*cos(shift)+X*sin(shift)
   const lo=max(0,floor(C*(cx+(x-r)/F))),hi=min(C,Math.ceil(C*(cx+(x+r)/F)))
   for(let j=max(0,floor(R*(cy+y-r)));j<min(R,Math.ceil(R*(cy+y+r)));j++)for(let i=lo;i<hi;i++){
    const u=(xx(i)-x)/r,v=(yy(j)-y)/r,b=u*u+v*v
    if(b>1)continue
    let d=sqrt(1-b),z=Z+r*d
    if(z<depth[j*C+i])continue
    let spec=clip(.885*d-.33*u-.32*v)
    let lit=.092+.68*clip(.56*d-.43*u-.73*v)+.39*spec**24+.38*(1-d)**3+.08*cos(4*q-2*t)+.06*cos(q*19+t)
    paint(i,j,z,lit)
   }
  }
 }
 const mode=id%10,m=floor(id/10)
 const drift=strip?.18*sin(t):.014
 const hscale=strip?1.64:1
 if([10,17,28].includes(id)){
   const size=strip?1.39:1
   for(let j=0;j<R;j++)for(let i=0;i<C;i++){
    const u=xx(i)/size,v=yy(j),d=hypot(u,v),b=atan2(v,u),spiral=b+t+.6*sin(3*d+t)
    let e=0
    if(id===10){
      const shape=d*(.26+abs(sin(2*spiral))**.45)
      e=.89*band(shape-.15,.032)+.44*band(shape-.205,.019)
      if(shape<.15)e=.076+shape*2.7
      if(d<.047)e=1
    }else if(id===17){
      const p=sin(b*3+t*2+10*sqrt(d)+.39*sin(13*d+t))
      e=(.59+.47*p+.24*hash(i,j))*exp(-d*2.14)
      if(d<.102)e=.95
      if(d>.14&&p<.12)e*=.25
    }else{
      const k=frac(.117/(d+.071)+t/T+.19*cos(b*5+t+5*d))
      e=(k<.093?.92:.13)*clip((.68-d)*4)
      if(d<.103)e=0
    }
    if(e>light[j*C+i])paint(i,j,.4,e)
   }
 }else if(id===11||id===22){
   for(let f=0;f<3;f++){
    const w=2*PI*f/3+t
    sphere(.311*hscale*cos(w),.21*sin(w),(.113+.031*cos(w*2))*(strip?1.55:1),.23*cos(w))
    if(id===11)rings(.311*hscale*cos(w),.21*sin(w),.267*hscale,w*.0+angle-.42,.22,1)
    else for(let v=1;v<8;v++)sphere(.311*hscale*cos(w-.164*v),.21*sin(w-.164*v),.086*(1-v*.111),.23*cos(w-.164*v))
   }
 }else if([14,19,24,27].includes(id)){
   for(let i=0;i<C;i++){
    const x=xx(i),d=abs(x)/hscale,mask=clip(1.38-d*1.24)
    if(id===19||id===24){
      const z=mask*(.082+.33*n(floor(i/2)*.24+2*cos(t),1+sin(t)))*(.77+.21*cos(x*8+t*4))
      for(let j=0;j<R;j++){
       const w=yy(j),y=abs(w)
       if(y<z&&i%3!==0)paint(i,j,0,(.58+.47*y/z)*(j%4===0?.34:1),id===19?12:14)
       if(abs(y-z)<.013)paint(i,j,0,.98,3)
      }
    }else{
      for(let l=0;l<(strip?6:23);l++){
        const w=l/(strip?6:23)
        const y=.43*(w-.5)+mask*(.15*sin(8*x-w*3+t)+.083*cos(x*26+w*12-2*t))*(id===14?1:cos(t+w*.7))
        const j=floor(R*(cy+y))
        if(j>=0&&j<R)paint(i,j,l,.3+.68*(.5+.5*cos(w*7+x*3+t)),l%4?3:5)
      }
    }
   }
   if(id===14)sphere(-.24*hscale,-.188,.167,-1,.88,1)
   if(id===24)rings(0,0,.552*hscale,-.24+.18*cos(t),.51)
 }else if(id===18||id===12){
  for(let f of [-1,1]){
    mesh(f*.39, q=>[.353*hscale*cos(q)+f*.21*hscale,.225*sin(q)*cos(t+f*.42),.246*sin(q)*sin(t+f*.42)],.102,.15)
  }
  if(id===18)sphere(0,0,.151,.32)
 }else if(mode===0||mode===6&&m===1||id===23){
  const a=[-.19,.238,-.32][m]+.068*sin(t)
  const r=strip?.407:.277
  const rad=strip?1.21:.658
  sphere(drift,0,r,0)
  rings(drift,0,rad,a,.205+.055*cos(t),m)
  if(id!==0)rings(drift,0,rad*.96,-a,.125+.046*sin(t),1,-1)
  sphere(drift+.83*rad*cos(t+1.01),.31*sin(t+1.01),r*.158,cos(t)*.5)
  if(strip) sphere(-1.72+.21*cos(t),-.09+.18*sin(t),.129,-.7,.93)
 }else if(mode===1&&m!==1||mode===8&&m===0||id===29){
  const a=[-.067,.161,-.228][m]+.05*cos(t)
  const rad=strip?.305:.214
  for(let j=0;j<R;j++)for(let i=0;i<C;i++){
   const X=xx(i)-drift*.41,Y=yy(j)
   const u=(X*cos(a)+Y*sin(a))/(strip?1.22:1),v=Y*cos(a)-X*sin(a)
   const w=hypot(u,v),b=atan2(v,u),s=abs(u),p=hash(i,j)
   const bend=(v<0?1:.61)*rad*1.17*exp(-((s/(rad*1.33))**2))
   const sky=abs(v)-bend
   const dust=band(sky,.025+.038*p)*exp(-s*(strip?.85:1.87))
   const fil=sin(72*w+7*cos(2*b-t)+6*t)
   let glow=(.55+.28*p+.17*fil)*exp(-abs(w-rad)*14)
   glow+=dust*(.98+.23*fil)
   if(abs(w-rad)<(strip?.044:.011))glow=1.1
   if(w<rad*.945)glow=.03
   if(w<rad||glow>light[j*C+i])paint(i,j,.4,glow)
  }
  if(mode===1&&m===2)rings(0,0,.68*hscale,.37+angle,.23,1)
  if(id===8||id===29)for(let l=-1;l<=1;l+=2) sphere(l*.56*hscale,.15*l+.07*sin(t),.077*sin(t*.0+1),.6)
 }else if(mode===2||id===27||id===15){
  const loops=mode===2?2:3
  const span=strip?2.36:.68
  for(let b=0;b<loops;b++){
   mesh(strip?.049*sin(t):-.27+.124*sin(t),q=>{
    const f=q/T*2-1,w=(2+m*.5)*q+t+T*b/loops
    let u=sin(w)*(.21+.08*cos(q*2)),v=.236*cos(w)
    return [f*span,u,v]
   },strip?.112:.079,id===2?.11:.41)
  }
 }else if(mode===3||id===6||id===9||id===26){
  const p=id===9?3:2,z=id===6?5:3
  const rot=t+.35*id,scale=strip?.182:.139
  mesh(-.23+.46*sin(t),q=>{
   const a=(1.74+.85*cos(z*q))*cos(p*q+rot),b=(1.74+.85*cos(z*q))*sin(p*q+rot),c=1.18*sin(z*q)
   let twist=.76+.62*sin(t+1.1*m)
   return [scale*a*(strip?1.22:1),scale*(b*cos(twist)-c*sin(twist)),scale*(c*cos(twist)+b*sin(twist))]
  },strip?.147:.094,.17)
  if(strip)for(let d of [-1,1])mesh(.0,q=>[1.13*d+.255*cos(q),.24*sin(q)*cos(t+d),.25*sin(q)*sin(t+d)],.079)
 }else if(mode===4||mode===5||id===19){
  const sunR=strip?.36:.261
  for(let j=0;j<R;j++)for(let i=0;i<C;i++){
   let x=xx(i)/hscale,y=yy(j),d=hypot(x,y+.075),p=hash(i+81,j)
   const mountain=.089+.134*sin(6*x+t*.0)-.12*n(15*x+i*.014,7)+.031*sin(54*x)
   if(d<sunR&&(y<-.129||frac((y+.115)*13-t/T)>.34)) paint(i,j,0,.98-.81*(y+.17))
   if(id===5||m===1){
    const t1=y+.047-.043*cos(x*10+t*2)-.213*cos(x*24+t*2)*exp(-x*x*10)
    if(abs(t1)<(strip?.069:.022))paint(i,j,.2,.85,5)
    if(abs(y)<(strip?.12:.07)*n(131*x+cos(t),.4)&&abs(x)>.31&&i%2===0)paint(i,j,.31,.89,12)
   }else if(y>mountain&&id!==25){
    let curve=exp((mountain-y)*23)
    paint(i,j,.1,.049+curve*(.43+.32*p))
   }
   if(y>.143&&id!==5){
    const z=y-.14,line=abs(frac(1/(.246+z)+t/T)-.5)
    let grid=abs(frac(x*1.72/(z+.085))-.5)
    const value=(grid<.043||line<(strip?.16:.054))?.76:.072
    paint(i,j,.77,value-.28*z)
   }
  }
 }else if(mode===7||mode===8||id===11){
  const a=.27*sin(t)
  for(let d=-1;d<=1;d+=2){
    const x=(strip?.424:.254)*d+.066*cos(t),y=d*(.117+a*.34)
    sphere(x,y,d>0?(strip?.274:.18):(strip?.365:.228),.01,.98,d>0)
    if(id!==7||d<0)rings(x,y,(strip?.83:.389),a-.24*d,.22)
  }
 }else{
  sphere(drift,0,strip?.272:.162,0,.99,m===1)
  for(let j=0;j<3;j++){
   mesh(PI/3*j+t,q=>[cos(q)*.459*hscale,sin(q)*.18*cos(t+j),.39*sin(q)],strip?.053:.039)
  }
 }
 for(let j=0;j<R;j++)for(let i=0;i<C;i++){
  const idx=j*C+i,d=light[idx],u=(i+.5)/C
  const val=clip(d*(strip?1.18:1.3))
  const s=symbol[idx]||((val<.079)?0:min(15,1+floor(13.45*val+.99*hash(i+9,j))))
  const b=colors[floor(clip(.895*val+.09*hash(i+12,j))*255)]
  const base=pp[0],front=mix(base,b,clip(val*1.73+.39))
  const back=mix(base,pp[1],val*.065)
  for(let y=0;y<ch;y++)for(let x=0;x<cw;x++){
   let pixel=back
   const dy=y-(strip?0:1),dx=x-(strip?0:1)
   if(dx>=0&&dx<5&&dy>=0&&dy<7&&gl[s][dy]>>(4-dx)&1)pixel=front
   let ptr=((j*ch+y)*W+i*cw+x)*3
   pix[ptr]=pixel[0];pix[ptr+1]=pixel[1];pix[ptr+2]=pixel[2]
  }
 }
 return pix
}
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
const sheet=Buffer.alloc(1280*5400*3),preview=Buffer.alloc(720*84*30*3)
for(let id=0;id<30;id++){
 const name=scenes[id][0]
 const pic=render(id,false)
 png(out+'Walls/'+String(id+1).padStart(2,'0')+'.png',pic,1920,1080)
 for(let y=0;y<360;y++)for(let x=0;x<640;x++)for(let c=0;c<3;c++){
  let sum=0;for(let v=0;v<3;v++)for(let u=0;u<3;u++)sum+=pic[((3*y+v)*1920+3*x+u)*3+c]
  sheet[(((id>>1)*360+y)*1280+640*(id%2)+x)*3+c]=sum/9
 }
 const strip=render(id,true)
 strip.copy(preview,id*strip.length)
 png(out+'Art/'+name+'.png',strip,720,84)
 if(process.argv.includes('gif')){
  const frames=Array.from({length:32},(_,i)=>render(id,true,T*i/32))
  execFileSync('ffmpeg',['-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','720x84','-framerate','8','-i','pipe:0','-filter_complex','[0:v]split[p][v];[p]palettegen=max_colors=56[pal];[v][pal]paletteuse=dither=none','-loop','0',out+'Art/'+name+'.gif'],{input:Buffer.concat(frames),windowsHide:true})
 }
}
png(out+'Collection.png',sheet,1280,5400)
png(out+'Strips.png',preview,720,2520)
