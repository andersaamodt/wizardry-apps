import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {spawnSync} from 'node:child_process';
const root=path.resolve(new URL('../..',import.meta.url).pathname);
const source=fs.readFileSync(path.join(root,'apps/forge/scripts/forge-backend.sh'),'utf8');
const fn=name=>{const a=source.indexOf('\n'+name+'() {');assert(a>=0,name);return source.slice(a,source.indexOf('\n}\n',a)+3);};
const names=['hash_sha256_output','hash_stdin_sha256','hash_file_sha256','hash_path_sha256','desktop_build_input_hash','copy_tree_for_bundle'];
const scratch=fs.mkdtempSync(path.join(os.tmpdir(),'builtin-inputs-'));
const quote=s=>"'"+s.replaceAll("'","'\\''")+"'";
try{
 const tree=path.join(scratch,'source');fs.mkdirSync(tree);
 for(const n of ['apps/.host/macos','apps/.host/linux','apps/.host/shared','runtime/config','runtime/core/include','runtime/core/src','apps/forge/scripts','override'])fs.mkdirSync(path.join(tree,n),{recursive:true});
 for(const n of ['apps/.host/macos/main.m','apps/.host/linux/main.c','apps/.host/shared/app-action.h','apps/.host/shared/monitor-worker.h','runtime/config/apps.manifest.json','runtime/core/include/core.h','runtime/core/src/core.c','apps/forge/scripts/forge-backend.sh','override/icon.png'])fs.writeFileSync(path.join(tree,n),'fixture input\n');
 const helpers=names.map(fn).join('\n')+`\nbundle_id_from_manifest() { printf fixture; }\napp_icon_override_path() { printf '%s\\n' ${quote(path.join(tree,'override/icon.png'))}; }\nSCRIPT_DIR=${quote(path.join(tree,'apps/forge/scripts'))}\n`;
 const run=body=>{const p=spawnSync('/bin/sh',['-c','set -eu\n'+helpers+body],{encoding:'utf8',timeout:10000,env:{...process.env,HOME:scratch,TMPDIR:scratch}});assert.equal(p.status,0,p.stderr);return p.stdout.trim();};
 let comparisons=0,mutations=0;
 for(const slug of ['wizardry-desktop','chatroom']){
  const app=path.join(tree,'apps',slug);fs.mkdirSync(path.join(app,'scripts'),{recursive:true});
  for(const relative of ['index.html',`scripts/${slug}-backend.sh`])fs.copyFileSync(path.join(root,'apps',slug,relative),path.join(app,relative));
  const staged=path.join(scratch,'stage',slug);run(`copy_tree_for_bundle ${quote(path.join(root,'apps',slug))} ${quote(staged)}`);
  for(const relative of fs.readdirSync(path.join(root,'apps',slug),{recursive:true})){const original=path.join(root,'apps',slug,relative);if(fs.statSync(original).isFile()&&!relative.split(path.sep).some(n=>['.DS_Store','.git','node_modules','target'].includes(n))){assert.deepEqual(fs.readFileSync(original),fs.readFileSync(path.join(staged,relative)),relative);assert.equal(fs.statSync(original).mode&0o777,fs.statSync(path.join(staged,relative)).mode&0o777);comparisons++;}}
  for(const target of ['darwin','linux']){
   const hash=()=>run(`desktop_build_input_hash ${quote(tree)} ${quote(slug)} ${quote(app)} ${target}`);
   const before=hash();assert.equal(hash(),before);
   for(const relative of [`apps/.host/${target==='darwin'?'macos/main.m':'linux/main.c'}`,'apps/.host/shared/app-action.h','apps/.host/shared/monitor-worker.h','runtime/config/apps.manifest.json','runtime/core/include/core.h','runtime/core/src/core.c','apps/forge/scripts/forge-backend.sh','override/icon.png',`apps/${slug}/index.html`,`apps/${slug}/scripts/${slug}-backend.sh`]){
    const file=path.join(tree,relative),old=fs.readFileSync(file);fs.appendFileSync(file,'\nchanged fixture input\n');assert.notEqual(hash(),before,`${slug}/${target}: ${relative}`);fs.writeFileSync(file,old);mutations++;
   }
   // Nested shared CSS and catalog bytes belong to the app input tree.
   const css=path.join(app,'.themes');fs.mkdirSync(css,{recursive:true});const added=path.join(css,'audit-fixture.css');fs.writeFileSync(added,':root { --bg: #123; }');assert.notEqual(hash(),before);fs.unlinkSync(added);if(fs.readdirSync(css).length===0)fs.rmdirSync(css);mutations++;
  }
 }
 console.log(`PASS ${comparisons} actual built-in source/stage comparisons; ${mutations} target-specific cache input mutations; unchanged inputs reuse identity`);
}finally{fs.rmSync(scratch,{recursive:true,force:true});}
