import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import {fileURLToPath} from 'node:url';
import {spawnSync} from 'node:child_process';
const [host,work]=process.argv.slice(2);
assert.ok(host&&work);
const root=fileURLToPath(new URL('../../',import.meta.url));
const forge=fs.readFileSync(path.join(root,'apps/forge/scripts/forge-backend.sh'),'utf8');
const shellFunction=name=>{const start=forge.indexOf(name+'() {');assert.ok(start>=0);const end=forge.indexOf('\n}',start);return forge.slice(start,end+2);};
const shellHelpers=['escape_sed_replacement','render_app_template_file','write_web_starter_template','copy_tree_for_bundle'].map(shellFunction).join('\n');
fs.mkdirSync(path.join(work,'home'));
const env={...process.env,HOME:path.join(work,'home'),XDG_CONFIG_HOME:path.join(work,'config'),XDG_STATE_HOME:path.join(work,'state'),TMPDIR:work};
const runShell=(script,args)=>{const r=spawnSync('/bin/sh',['-c','set -eu\n'+shellHelpers+'\n'+script,'fixture',...args],{env,encoding:'utf8',timeout:5000});assert.equal(r.status,0,r.stderr);};
const definitions=[
 {name:'forge',file:'apps/forge/index.html',fn:'backend',indent:'      ',extra:['rootArgv','execArgv']},
 {name:'wizardry-desktop',file:'apps/wizardry-desktop/index.html',fn:'callBackend',indent:'      ',extra:['execArgv']},
 {name:'chatroom',file:'apps/chatroom/index.html',fn:'backendExec',indent:'    ',extra:[]},
 ...['reference-app','theurgy-reference-app'].map(name=>({name,file:'templates/forge/web/'+name+'/script.js',fn:'backendExec',indent:'  ',extra:['bridgeExec'],template:true})),
];
for(const def of definitions){
 const app=path.join(work,def.name);const slug=def.template?'audit-reference':def.name;
 let source=fs.readFileSync(path.join(root,def.file),'utf8');
 if(def.template){
  const emitted=path.join(work,'emitted-'+def.name);
  runShell('write_web_starter_template "$1" "$2" "$3" "Audit reference" audit-reference\ncopy_tree_for_bundle "$3" "$4"',[root,def.name,emitted,app]);
  source=fs.readFileSync(path.join(app,'script.js'),'utf8');
  assert.ok(!source.includes('__APP_SLUG__'));
 }else runShell('copy_tree_for_bundle "$1" "$2"',[path.join(root,'apps',def.name),app]);
 const handler=path.join(app,'scripts/app-actions.sh');assert.ok(fs.existsSync(handler));
 const backend=path.join(app,'scripts',slug+'-backend.sh');assert.ok(fs.existsSync(backend));
 const direct=spawnSync('/bin/sh',[backend,'--help'],{env,encoding:'utf8',timeout:3000});
 const throughHost=spawnSync(host,[app,'--help'],{env,encoding:'utf8',timeout:3000});
 assert.equal(direct.status,0,direct.stderr);assert.equal(throughHost.status,0,JSON.stringify(throughHost));assert.equal(throughHost.stdout,direct.stdout,'packaged real backend help parity');
 // The remaining tests execute the real staged adapter with a fixture backend.
 fs.writeFileSync(backend,`#!/bin/sh\nif [ "$1" = fixture-fail ]; then printf 'fixture failure' >&2; exit 7; fi\nprintf '%s\\n' "$#" "$@"\n`);
 let replyOverride=false;let reply;const calls=[];
 const context=vm.createContext({
  state:{rootHint:'/chosen workspace'},bridgeAvailable:()=>true,hasBridge:()=>true,appendLog:()=>{},summarizeExecFailure:(err,out,code)=>err||out||String(code),
  window:{get location(){throw new Error('frontend must not infer executable paths');},wizardry:{exec:async argv=>{
   calls.push(Array.from(argv));assert.equal(argv[0],'__wizardry_host_app_action');
   if(replyOverride)return reply;
   const r=spawnSync(host,[app,...Array.from(argv.slice(1))],{env,encoding:'utf8',timeout:3000});if(r.error)throw r.error;
   return {stdout:r.stdout,stderr:r.stderr,exit_code:r.status};
  }}},
 });
 for(const name of [...def.extra,def.fn]){
  const re=new RegExp(def.indent+'(?:async )?function '+name+'\\(');const match=re.exec(source);assert.ok(match,name);
  const start=match.index,end=source.indexOf('\n'+def.indent+'}',start);assert.ok(end>start);
  vm.runInContext(source.slice(start,end+def.indent.length+2),context);
 }
 const literal="quo'te;$(not-a-command)\nnext";
 const result=await context[def.fn]('fixture',[literal],{quiet:true});
 const args=def.name==='forge'?['fixture','/chosen workspace',literal]:['fixture',literal];
 assert.deepEqual(calls[0],['__wizardry_host_app_action',...args]);
 assert.equal(typeof result==='string'?result:result.stdout,[String(args.length),...args,''].join('\n'));
 await assert.rejects(context[def.fn]('fixture-fail',[],{quiet:true}),/fixture failure/);
 replyOverride=true;
 for(const bad of [undefined,null,{}, {stdout:'unacknowledged'}]){reply=bad;await assert.rejects(context[def.fn]('fixture',[],{quiet:true}));}
 context.window.wizardry.exec=async()=>{throw new Error('unsupported host');};
 const count=calls.length;await assert.rejects(context[def.fn]('fixture',[],{quiet:true}),/unsupported host/);assert.equal(calls.length,count);
 assert.doesNotMatch(source,/detectBackendScriptCandidates|inferBackendCandidates|function backendScript\(|syncRootHintFromBackendPath/);
 fs.rmSync(app,{recursive:true,force:true});
 console.log('PASS '+def.name+': production staging/generation, real help parity, literal argv, explicit failures and no executable-path fallback');
}
