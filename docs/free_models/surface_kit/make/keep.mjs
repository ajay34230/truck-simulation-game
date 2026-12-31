// node small.mjs in.glb near.glb far.glb nearTris farTris : keeps bones, movements and photo pictures, smaller for a phone
import {NodeIO} from '@gltf-transform/core'; import {ALL_EXTENSIONS} from '@gltf-transform/extensions'; import {weld,simplify,prune,dedup,textureCompress,resample} from '@gltf-transform/functions'; import {MeshoptSimplifier as M} from 'meshoptimizer'; import sharp from 'sharp';
await M.ready; M.useExperimentalFeatures=true; const [,,i,a,b,nt,ft]=process.argv; const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const tris=d=>d.getRoot().listMeshes().flatMap(m=>m.listPrimitives()).reduce((s,p)=>s+(p.getIndices()?p.getIndices().getCount():p.getAttribute('POSITION').getCount())/3,0);
const compact=d=>{for(const p of d.getRoot().listMeshes().flatMap(m=>m.listPrimitives())){const I=p.getIndices().getArray(),mp=new Map(),s=[],J=new Uint32Array(I.length);I.forEach((v,i)=>{let k=mp.get(v);if(k===undefined){k=s.length;mp.set(v,k);s.push(v)}J[i]=k});for(const n of p.listSemantics()){const a=p.getAttribute(n),z=a.getElementSize(),A=a.getArray(),B=new A.constructor(s.length*z);s.forEach((v,i)=>{for(let k=0;k<z;k++)B[i*z+k]=A[v*z+k]});a.setArray(B)}p.getIndices().setArray(s.length<65536?Uint16Array.from(J):J)}};
const out=[];
for(const [o,t,sz,er] of [[a,+nt,512,.012],[b,+ft,128,.05]]){
  const d=await io.read(i); const T=tris(d); out[0]=T;
  await d.transform(weld(),resample());
  if(T>t) for(const p of d.getRoot().listMeshes().flatMap(m=>m.listPrimitives())){
    const P=p.getAttribute('POSITION').getArray(),N=p.getAttribute('NORMAL').getArray(),n=P.length/3,U=p.getAttribute('TEXCOORD_0')?p.getAttribute('TEXCOORD_0').getArray():new Float32Array(n*2),L=new Uint8Array(n),I=Uint32Array.from(p.getIndices().getArray()),A=new Float32Array(n*5);
    for(let k=0;k<n;k++){A[k*5]=N[k*3];A[k*5+1]=N[k*3+1];A[k*5+2]=N[k*3+2];A[k*5+3]=U[k*2];A[k*5+4]=U[k*2+1]}
    const g=new Map();for(let k=0;k<n;k++){const q=P[k*3]+'|'+P[k*3+1]+'|'+P[k*3+2],o=g.get(q);if(o===undefined)g.set(q,[k]);else o.push(k)}for(const o of g.values())if(o.some(k=>Math.abs(U[k*2]-U[o[0]*2])+Math.abs(U[k*2+1]-U[o[0]*2+1])>1e-4))for(const k of o)L[k]=2;
    const J=M.simplifyWithAttributes(I,Float32Array.from(P),3,A,5,[.2,.2,.2,2,2],L,Math.floor(I.length*t/T/3)*3,er,['Permissive','Prune'])[0]; p.getIndices().setArray(J);
  }
  await d.transform(textureCompress({encoder:sharp,targetFormat:'jpeg',resize:[sz,sz],quality:86,slots:/^(?!baseColor)/}),textureCompress({encoder:sharp,resize:[sz,sz],quality:88,slots:/baseColor/}),prune({keepAttributes:true}),dedup(),compact);
  await io.write(o,d); out.push(tris(d));
}
console.log(JSON.stringify(out));
