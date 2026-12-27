import {mkdtempSync,writeFileSync,unlinkSync,rmdirSync,readdirSync,readFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import assert from "node:assert/strict";
import {spawnSync} from "node:child_process";

function run(args,status,input){
  const result=spawnSync(process.execPath,["tools/scan.mjs",...args],{input,encoding:"utf8"});
  assert.equal(result.status,status,result.stderr+result.stdout);
  return result.stdout;
}
const example=run(["--example"],0);
assert.equal(JSON.parse(run(["--manifest"],1,example)).work.total,"2");
run(["--manifest"],2,"{}");
run(["--manifest","--dir","."],2,example);
run(["--frames","1..5"],2);
const dir=mkdtempSync(join(tmpdir(),"reelspan-test-"));
const fixture={"灯光.0001.exr":"good","灯光.0003.exr":"","x.0002.exr":"ignore","灯光.0004.exr":"done"};
try{
  for(const [file,content] of Object.entries(fixture))writeFileSync(join(dir,file),content,{flag:"wx"});
  const args=["--dir",dir,"--pattern","灯光.####.exr","--frames","1..4"];
  const result=JSON.parse(run(args,1));
  assert.equal(result.audit.ignored,1);
  assert.equal(result.audit.missing.count,"1");
  assert.equal(result.audit.small.count,"1");
  assert.deepEqual(result.work.jobs,[{first:2,last:3,step:1}]);
  run([...args,"--limit","2000"],2);
  run([...args,"--offset","-1"],2);
  run(["--dir",dir,"--pattern","灯光.%04d.exr","--frames","1"],0);
  assert.deepEqual(readdirSync(dir).sort(),Object.keys(fixture).sort());
  for(const [file,content] of Object.entries(fixture))assert.equal(readFileSync(join(dir,file),"utf8"),content);
}finally{
  for(const file of Object.keys(fixture))unlinkSync(join(dir,file));
  rmdirSync(dir);
}
console.log("Read-only scan, Unicode filenames and process exit codes verified.");
