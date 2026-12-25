// Node.js, no dependencies. Generate a fixed workload and model its issue schedule.
const fs=require('node:fs'), assert=require('node:assert/strict')
const addi=(d,s,i)=>(i<<20)|(s<<15)|(d<<7)|19
const add=(d,s,t)=>(t<<20)|(s<<15)|(d<<7)|51
function bne(s,t,i){
 return ((i&4096)<<19)|((i&2016)<<20)|(t<<20)|(s<<15)|4096|
        ((i&30)<<7)|((i&2048)>>4)|99
}
const code=[addi(5,0,100),addi(1,1,1),addi(2,2,2),addi(3,3,3),
 addi(4,4,4),addi(5,5,-1),bne(5,0,-20),add(6,1,2),add(7,3,4),
 add(8,6,7),0x00802023,0x00002483,add(10,10,9),0x00100073]
fs.writeFileSync('demo.hex',code.map(x=>(x>>>0).toString(16).padStart(8,'0')).join('\n')+'\n')
function decode(w){
 return {op:w&127,d:w>>>7&31,s:w>>>15&31,t:w>>>20&31,i:w>>20}
}
for(let id=0;id<8;id++){
 let r=new Int32Array(32),pc=0,cycles=0,retired=0,m
 r[10]=id
 while(++cycles<1000){
   if(code[pc]===0x100073) break
   const a=decode(code[pc]),b=decode(code[pc+1])
   const arithmetic=x=>[19,51].includes(x.op)
   const pair=id<4 && arithmetic(a)&&arithmetic(b)&&
     ![b.s,b.d,b.op===51?b.t:0].includes(a.d)
   for(const x of pair?[a,b]:[a]){
     let w=code[pc++];retired++
     switch(x.op){
       case 19:r[x.d]=r[x.s]+x.i;break
       case 51:r[x.d]=r[x.s]+r[x.t];break
       case 99:if(r[x.s]!==r[x.t]){
         let offset=((w>>31)<<12)|((w>>7&1)<<11)|((w>>25&63)<<5)|(w>>7&30)
         pc+=offset/4-1
       }break
       case 35:assert.equal(w,0x802023);m=r[x.t];break
       case 3:assert.equal(w,0x2483);r[x.d]=m;break
       default:throw Error('unexpected opcode')
     }
     r[0]=0
   }
 }
 assert.deepEqual([r[10],retired,cycles],[1000+id,607,id<4?406:608])
 console.log({id,result:r[10],retired,cycles})
}
