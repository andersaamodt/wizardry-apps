import assert from 'node:assert/strict';import fs from 'node:fs';import vm from 'node:vm';
const base=process.argv[2]||new URL('../../templates/forge/web/',import.meta.url).pathname;
for(const name of ['minimal','sidebar','topbar','dashboard','panel','studio'])for(const mode of ['success','failure','missing','pending']){
 const html=fs.readFileSync(base+'/'+name+'/index.html','utf8'),code=[...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]).join('\n');const handlers=[],calls=[];let release;
 const out={textContent:''};const node=(key)=>({addEventListener:(_,f)=>handlers.push([key,f]),getAttribute:()=>key,classList:{toggle(){}}});
 const cx=vm.createContext({document:{getElementById:id=>id==='out'?out:node(id),querySelectorAll:selector=>selector==='button[data-action]'?['status','build','publish','logs'].map(node):[]},window:{wizardry:{exec:async argv=>{calls.push(argv);if(mode==='pending')return new Promise(r=>release=r);if(mode==='missing')return {};return {exit_code:mode==='success'?0:7,stdout:'fixture successful output',stderr:mode==='failure'?'fixture failure':''};}}}});
 vm.runInContext(code,cx);
 for(const [key,fn] of handlers){const prior=calls.length;const work=fn();await new Promise(r=>setImmediate(r));assert.equal(calls.length,prior+1);assert.equal(calls.at(-1)[0],'__wizardry_host_app_action');if(mode==='pending'){assert.match(out.textContent,/running:/);release({exit_code:0,stdout:'fixture successful output'});}await work;await new Promise(r=>setImmediate(r));if(mode==='success'||mode==='pending')assert.equal(out.textContent,'fixture successful output');else assert(!out.textContent.includes('fixture successful output'));}
 console.log('PASS',name,mode,handlers.length,'actions');
}
