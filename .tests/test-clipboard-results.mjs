import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
const scope = 'wizardry-apps';
const text = fs.readFileSync(process.argv[2] || new URL('../apps/wizardry-desktop/index.html', import.meta.url), 'utf8');
function slice(a,b){const start=text.indexOf(a),end=text.indexOf(b,start+a.length);assert(start>=0&&end>start, a);return text.slice(text.slice(start-6,start)==='async '?start-6:start,end);}
let code,call;
if(scope==='boycott'){code=slice('function copyShareInvite()', 'function queueShareInvite()');call='copyShareInvite()';}
if(scope==='hegelizer'){code=slice('async function copyText(text)', 'async function persistAssayPrefs()');call='copyText("sample")';}
if(scope==='fauxzilla'){code=slice('copy.addEventListener("click", async () => {','primary.appendChild(copy)');call='handlers[0]()';}
if(scope==='pieplate'){code=slice('function copyAccountNostrKey()', 'function renderLineage()');call='copyAccountNostrKey()';}
if(scope==='simplerchat'){code=slice('function copyText(', 'function boot()');call='copyText("sample", "Copied sample.")';}
if(scope==='wizardry-apps'){
 code=slice('function copyComposerCommand()', 'function renderComposer()');
 if(text.includes('function copyWithFeedback('))code+=slice('function copyWithFeedback(', 'function copyActivityLog()');
 code+=slice('function copyActivityLog()', 'function addSynonym(');
 call='copyComposerCommand()';
}
const calls=scope==='wizardry-apps'?['copyComposerCommand()','copyActivityLog()']:[call];
if(scope==='fauxzilla')calls.push('export');
let failures=0;
for(const route of calls)for(const mode of ['false','throw','true','reject','pending','unavailable']){
 let removed=0,appended=0,release;const messages=[],handlers=[];
 const input={style:{},setAttribute(){},focus(){},select(){},remove(){removed++;}};
 const document={createElement:()=>input,body:{appendChild(){appended++;},removeChild(){removed++;}},execCommand(){if(mode==='throw')throw Error('denied');return mode==='true';}};
 const navigator=['reject','pending'].includes(mode)?{clipboard:{writeText:()=>mode==='reject'?Promise.reject(Error('denied')):new Promise(r=>{release=r;})}}:{};
 const record=(...args)=>messages.push(args.join(' '));
 const host={document,navigator,state:{auth:{pubkey:'sample'}},els:{accountKeyCopy:{}},toast:record};
 const cx=vm.createContext({document,navigator,host:()=>host,showToast:record,logActivity:record,pushActivity:record,shareInviteMessage:()=> 'sample',handlers,copy:{addEventListener:(_,f)=>handlers.push(f)},fauxzillaNode:()=>Object.assign(input,{addEventListener:(_,f)=>handlers.push(f)}),fauxzillaSetFeedback:record,fauxzillaGeneratedExports:[{content:'sample'}],urlUnavailable:false,tabUrl:'sample',tabTitle:'title',composerDraftTokens:()=>['sample'],state:{activity:{casting:[{ts:1,kind:'app',text:'sample'}],app:[],output:[]}},timestampForRow:()=> 'now'});
 let result;
 try{
  const source=route==='export'?slice('fauxzillaNode("export-copy").addEventListener', 'fauxzillaNode("export-form").addEventListener'):code;
  vm.runInContext(source,cx);result=vm.runInContext(route==='export'?'handlers[0]()':route,cx);
  const settled=Promise.resolve(result).then(v=>v,e=>{messages.push('REJECT '+e.message);return false;});
  await new Promise(r=>setImmediate(r));
  if(mode==='pending'){assert.equal(messages.length,0,'premature message');assert.equal(typeof release,'function');release();}
  const value=await settled;await new Promise(r=>setImmediate(r));
  const ok=mode==='pending'||(mode==='true'&&!['simplerchat','wizardry-apps'].includes(scope));
  if(scope==='hegelizer')assert.equal(value,ok);
  else {assert(messages.length>0,'missing visible outcome');const success=messages.some(m=>/copied|copy.* ok/i.test(m)&&! /could not|failed|unavailable|REJECT/i.test(m));assert.equal(success,ok,JSON.stringify(messages));}
  assert.equal(removed,appended,'temporary textarea leaked');
  console.log('PASS',route,mode);
 }catch(e){failures++;console.error('FAIL',route,mode,e.message);}
}
if(scope==='simplerchat'){
 // Every existing event path must route its own success text through the promise helper.
 const paired=[...text.matchAll(/copyText\([^\n]+\);\n\s*logActivity\('Copied/g)];
 try{assert.equal(paired.length,0,'unacknowledged caller successes');assert.equal((text.match(/copyText\([^\n]+, 'Copied/g)||[]).length,6);console.log('PASS all six callers route acknowledged feedback');}catch(e){failures++;console.error('FAIL callers',e.message);}
}
process.exitCode=failures?1:0;
