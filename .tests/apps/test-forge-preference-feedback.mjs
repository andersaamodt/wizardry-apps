import assert from 'node:assert/strict';import fs from 'node:fs';import vm from 'node:vm';
const scope='forge',file=new URL('../../apps/forge/index.html',import.meta.url);const source=fs.readFileSync(file,'utf8');
function extract(name,indent){const re=new RegExp('(?:async )?function '+name+'\\(');const start=source.search(re);assert(start>=0,name+' exists');const end=source.indexOf('\n'+' '.repeat(indent)+'}',start);assert(end>start);return source.slice(start,end+indent+2);}
if(scope==='forge'){
 const notices=[];let reply={exit_code:1,stderr:'fixture failed'};
 const c=vm.createContext({Promise,state:{uiPrefPersistChain:Promise.resolve()},bridgeAvailable:()=>true,persistedPrefNameForStorageKey:()=> 'theme',backend:async()=>reply,setFooterStatus:(kind,msg)=>notices.push({kind,msg})});vm.runInContext(extract('persistStorageKeyToBackend',6),c);
 await assert.rejects(c.persistStorageKeyToBackend('theme','blue'),/fixture failed/);assert.equal(notices.at(-1).kind,'bad');
 reply={};await assert.rejects(c.persistStorageKeyToBackend('theme','red'));
 reply={exit_code:0};await c.persistStorageKeyToBackend('theme','green');
 c.bridgeAvailable=()=>false;assert.equal(await c.persistStorageKeyToBackend('theme','blue'),false);
 console.log('PASS Forge exit/malformed rejection, visible error and queue recovery');
}else{
 const notices=[];let failed=true;
 const c=vm.createContext({Promise,String,runtime:{bridgeReady:true},backendExec:async()=>{if(failed)throw new Error('fixture failed');return 'ack';},backend:async()=>{if(failed)throw new Error('fixture failed');return 'ack';},shortError:e=>e.message,setStatus:s=>notices.push(s),logActivity:s=>notices.push(s)});vm.runInContext(extract('persistUiPref',2),c);
 const p=c.persistUiPref('theme','blue');assert(p&&typeof p.then==='function','caller receives write result');await assert.rejects(p,/fixture failed/);assert(notices.at(-1).includes('not saved'));
 failed=false;assert.equal(await c.persistUiPref('theme','green'),'ack');
 c.runtime.bridgeReady=false;assert.equal(await c.persistUiPref('theme','blue'),false);
 console.log('PASS '+scope+' write rejection, failure visibility and recovery');
}
