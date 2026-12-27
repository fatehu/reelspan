// Thin filesystem adapter. Frame arithmetic and policy live in MoonBit.
import {readdirSync, lstatSync, readFileSync} from "node:fs";
import {join} from "node:path";
import {parseArgs} from "node:util";
import {scan,example} from "../_build/js/release/build/bridge/bridge.js";

const usage = [
  "node tools/scan.mjs --example",
  "node tools/scan.mjs --manifest < listing.json",
  "node tools/scan.mjs --dir PATH --pattern 'pass.####.exr' --frames '1..500x2'",
  "                    [--min-bytes 1] [--job-size 8] [--offset 0] [--limit 50]"
].join("\n");
const options = {
  "dir":{type:"string"}, "pattern":{type:"string"}, "frames":{type:"string"},
  "min-bytes":{type:"string"},"job-size":{type:"string"},
  "offset":{type:"string"},"limit":{type:"string"},
  "help":{type:"boolean"},"example":{type:"boolean"},"manifest":{type:"boolean"}
};
function request(v){
  if(v.manifest){
    if(Object.keys(v).length!==1)throw Error("--manifest reads one request from stdin and accepts no overrides");
    return readFileSync(0,"utf8");
  }
  if(!v.dir || !v.pattern || !v.frames) throw Error(usage);
  for(const key of ["min-bytes","job-size","offset","limit"]) {
    if(v[key]!==undefined && !/^(0|[1-9][0-9]*)$/.test(v[key])) throw Error("Expected unsigned decimal --"+key);
  }
  const files=[];
  for(const path of readdirSync(v.dir).sort()){
    const stat=lstatSync(join(v.dir,path),{bigint:true});
    if(stat.isFile())files.push({path,bytes:String(stat.size)});
  }
  return JSON.stringify({pattern:v.pattern,frames:v.frames,files,
    min_bytes:v["min-bytes"]??"1",job_size:Number(v["job-size"]??8),
    offset:v.offset??"0",limit:Number(v.limit??50)});
}
function run(){
  const {values:v}=parseArgs({options,strict:true});
  if(v.help){console.log(usage);return 0}
  if(v.example){
    if(Object.keys(v).length!==1)throw Error("--example takes no overrides");
    console.log(example());return 0;
  }
  const result=JSON.parse(scan(request(v)));
  if("error" in result) throw Error(result.error);
  console.log(JSON.stringify(result,null,2));
  return result.ready?0:1;
}
try { process.exitCode=run() }
catch(e) { console.error(e.message);process.exitCode=2 }
