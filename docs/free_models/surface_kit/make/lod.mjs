// node lod.mjs in.glb near.glb far.glb nearTris farTris
import fs from 'fs'; import {MeshoptSimplifier as S} from 'meshoptimizer';
await S.ready; S.useExperimentalFeatures = true;
const [,,inp,near,far,nt,ft]=process.argv; const d=fs.readFileSync(inp); const jl=d.readUInt32LE(12); const J=JSON.parse(d.subarray(20,20+jl)); const B=d.subarray(28+jl);
const N={SCALAR:1,VEC2:2,VEC3:3,VEC4:4};
const acc=i=>{const a=J.accessors[i],v=J.bufferViews[a.bufferView],T={5126:Float32Array,5125:Uint32Array,5121:Uint8Array}[a.componentType];const n=a.count*N[a.type];const o=B.byteOffset+v.byteOffset;return new T(B.buffer.slice(o,o+n*T.BYTES_PER_ELEMENT))};
const prims=[];J.meshes.forEach((m,mi)=>m.primitives.forEach((p,pi)=>{const a=p.attributes;prims.push({p,mi,pos:acc(a.POSITION),nor:acc(a.NORMAL),t0:acc(a.TEXCOORD_0),t1:acc(a.TEXCOORD_1),col:acc(a.COLOR_0),idx:acc(p.indices)})}));
const total=prims.reduce((s,q)=>s+q.idx.length/3,0);
function make(out,target,err){
  const K=JSON.parse(JSON.stringify(J)); K.accessors=[];K.bufferViews=[];const parts=[];let off=0,tri=0;
  const add=(arr,type,ct,tg,ex={})=>{const b=Buffer.from(arr.buffer,arr.byteOffset,arr.byteLength);const pad=(4-off%4)%4;if(pad){parts.push(Buffer.alloc(pad));off+=pad}K.bufferViews.push({buffer:0,byteOffset:off,byteLength:b.length,target:tg});parts.push(b);off+=b.length;K.accessors.push({bufferView:K.bufferViews.length-1,componentType:ct,count:arr.length/N[type],type,...ex});return K.accessors.length-1};
  let gx=[1e9,1e9,1e9],hx=[-1e9,-1e9,-1e9];for(const q of prims)for(let i=0;i<q.pos.length;i++){const k=i%3;gx[k]=Math.min(gx[k],q.pos[i]);hx[k]=Math.max(hx[k],q.pos[i])}
  const ext=Math.max(...hx.map((h,k)=>h-gx[k]));
  K.meshes.forEach(m=>m.primitives=[]);
  for(const q of prims){
    const nv=q.pos.length/3;let I=q.idx;const want=Math.max(12,Math.floor(I.length/3*Math.min(1,target/total)))*3;
    if(want<I.length){
      const A=new Float32Array(nv*6);for(let i=0;i<nv;i++){for(let k=0;k<3;k++){A[i*6+k]=q.nor[i*3+k];A[i*6+3+k]=q.col[i*4+k]/255}}
      const sc=S.getScale(q.pos,3); const e=Math.min(1,err*ext/sc);
      I=S.simplifyWithAttributes(I,q.pos,3,A,6,[.3,.3,.3,.5,.5,.5],null,want,e,['Prune','Permissive'])[0];
    }
    if(!I.length) continue;
    const map=new Int32Array(nv).fill(-1);let c=0;const J2=new Uint32Array(I.length);const src=[];for(let i=0;i<I.length;i++){const v=I[i];if(map[v]<0){map[v]=c++;src.push(v)}J2[i]=map[v]}
    const g=(a,n,T)=>{const o=new T(c*n);src.forEach((v,i)=>{for(let k=0;k<n;k++)o[i*n+k]=a[v*n+k]});return o};
    const P=g(q.pos,3,Float32Array);const mn=[1e9,1e9,1e9],mx=[-1e9,-1e9,-1e9];for(let i=0;i<P.length;i++){mn[i%3]=Math.min(mn[i%3],P[i]);mx[i%3]=Math.max(mx[i%3],P[i])}
    const np={...q.p,attributes:{POSITION:add(P,'VEC3',5126,34962,{min:mn,max:mx}),NORMAL:add(g(q.nor,3,Float32Array),'VEC3',5126,34962),TEXCOORD_0:add(g(q.t0,2,Float32Array),'VEC2',5126,34962),TEXCOORD_1:add(g(q.t1,2,Float32Array),'VEC2',5126,34962),COLOR_0:add(g(q.col,4,Uint8Array),'VEC4',5121,34962,{normalized:true})},indices:add(c<65536?Uint16Array.from(J2):J2,'SCALAR',c<65536?5123:5125,34963)};
    K.meshes[q.mi].primitives.push(np);tri+=I.length/3;
  }
  K.nodes.forEach(n=>{if(n.mesh!==undefined&&!K.meshes[n.mesh].primitives.length)delete n.mesh});
  const keep=[];const rm={};K.meshes.forEach((m,i)=>{if(m.primitives.length){rm[i]=keep.length;keep.push(m)}});K.meshes=keep;K.nodes.forEach(n=>{if(n.mesh!==undefined)n.mesh=rm[n.mesh]});
  if(off%4){parts.push(Buffer.alloc(4-off%4));off+=4-off%4} K.buffers=[{byteLength:off}];
  let s=Buffer.from(JSON.stringify(K));s=Buffer.concat([s,Buffer.alloc((4-s.length%4)%4,32)]);const h=Buffer.alloc(20);h.writeUInt32LE(0x46546C67,0);h.writeUInt32LE(2,4);h.writeUInt32LE(28+s.length+off,8);h.writeUInt32LE(s.length,12);h.writeUInt32LE(0x4E4F534A,16);const h2=Buffer.alloc(8);h2.writeUInt32LE(off,0);h2.writeUInt32LE(0x4E4942,4);
  fs.writeFileSync(out,Buffer.concat([h,s,h2,...parts]));return tri}
const a=make(near,+nt,+(process.argv[7]||.004)),b=make(far,+ft,+(process.argv[8]||.05));console.log(JSON.stringify([total,a,b]));
