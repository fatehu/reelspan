// Independent, deliberately expanded reference for small datasets.
// This compares individual frame memberships and the complete job stream.
import assert from "node:assert/strict";
import {scan,example} from "../_build/js/release/build/bridge/bridge.js";
import "./filesystem.mjs";

const invalid=JSON.parse(example());
invalid.files[0].bytes=null;
assert.match(JSON.parse(scan(JSON.stringify(invalid))).error,/bytes/);
let seed=90341;
const choose=n=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed%n};
const expand=runs=>runs.flatMap(({first,last,step})=>{
  const frames=[];
  assert.ok(first<=last && step>0);
  for(let n=first;n<=last;n+=step)frames.push(n);
  return frames;
});
let total=0;
for(let c=0;c<256;c++){
  const first=choose(61)-52, step=1+choose(5),last=first+choose(160);
  const width=1+choose(8), pad=f=>(f<0?"-":"")+String(Math.abs(f)).padStart(width-(f<0?1:0),"0");
  const expected={good:[],small:[],missing:[],held:[],retry:[]};
  const files=[],job_size=1+choose(9), min_bytes=choose(4);
  for(let f=first;f<=last;f+=step){
    total++;
    const path="shot.v02."+pad(f)+".exr";
    const kind=choose(6);
    // 0 missing, 1 too short for some thresholds, 2 unknown, 3 duplicate.
    let state;
    if(kind===0)state="missing";
    else{
      const bytes=kind===2?undefined:kind===1?"0":"40";
      files.push({path,bytes});
      if(kind===3)files.push({path,bytes:"40"});
      if(kind===3 || (kind===2 && min_bytes>0))state="held";
      else if(kind===1 && min_bytes>0)state="small";
      else state="good";
    }
    expected[state].push(f);
    if(state==="missing" || state==="small")expected.retry.push(f);
  }
  files.push({path:"skip.jpg",bytes:"300"});
  for(let i=files.length-1;i>0;i--){
    const j=choose(i+1);[files[i],files[j]]=[files[j],files[i]];
  }
  const request={pattern:"shot.v02."+"#".repeat(width)+".exr",frames:first+".."+last+"x"+step,
    min_bytes:String(min_bytes),job_size,files,offset:"0",limit:3};
  const result=JSON.parse(scan(JSON.stringify(request)));
  assert.ok(!result.error,result.error);
  for(const [key,truth] of Object.entries(expected)){
    assert.deepEqual(expand(result.audit[key].runs),truth);
    assert.equal(Number(result.audit[key].count),truth.length);
  }
  let work=result.work;
  const jobs=[];
  for(;;){
    assert.equal(Number(work.offset),jobs.length);
    jobs.push(...work.jobs);
    if(work.next==null)break;
    assert.ok(Number(work.next)>Number(work.offset));
    work=JSON.parse(scan(JSON.stringify({...request,offset:work.next}))).work;
  }
  assert.equal(Number(work.total),jobs.length);
  assert.deepEqual(expand(jobs),expected.retry);
  for(const r of jobs)assert.ok(expand([r]).length<=job_size);
}
console.log("Verified 256 manifests and",total,"frame classifications against an expanded reference.");
