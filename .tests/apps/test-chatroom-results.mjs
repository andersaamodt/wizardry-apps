import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
const source=fs.readFileSync(process.argv[2]||new URL('../../apps/chatroom/index.html',import.meta.url),'utf8');
const scripts=Array.from(source.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/g));const script=scripts.at(-1)[1];new vm.Script(script);
const tick=()=>new Promise(resolve=>setImmediate(resolve));
const endpoint='http://localhost:1234/pages/chat.html';
function make(handler){
 const calls=[];const cx=vm.createContext({window:{wizardry:{exec:async argv=>{calls.push(argv);return handler(argv[1],argv.slice(2));}},addEventListener(){},setInterval(){},setTimeout(){}},document:{hidden:false},navigator:{}});
 vm.runInContext(script+'\nglobalThis.fixture={state,ui,setMode,setPref,persistChatUrl,hydratePrefs,refreshStatus,startServer,stopServer};',cx);
 const f=cx.fixture;
 for(const key of ['modeSummary','modeDescription','startServer','stopServer','serverStatus','railStatus','connectionUrl','copyUrl','chatFrame','emptyState'])f.ui[key]={textContent:'',disabled:false,style:{},src:'',classList:{add(){},remove(){},toggle(){}}};
 f.ui.modeInputs=[];Object.assign(f.state,{currentMode:'client',chatUrl:endpoint,serverPort:'1234',serverRunning:true,statusKnown:true});return {f,calls};
}
const success=(action,args)=>({exit_code:0,stdout:action==='get-chat-endpoint'?`port=1234\nchat_url=${endpoint}`:action==='check-chat'?`status=running\nchat_url=${endpoint}`:action==='set-ui-pref'?`key=${args[0]}\nvalue=${args[1]}`:''});
{
 let fail=true;const {f}=make((action,args)=>action==='set-ui-pref'&&fail?Promise.reject(Error('write denied')):success(action,args));
 assert.equal(await f.setMode('host'),false);assert.equal(f.state.currentMode,'client');assert.match(f.ui.modeDescription.textContent,/write denied/);
 fail=false;assert.equal(await f.setMode('host'),true);assert.equal(f.state.currentMode,'host');assert.equal(f.state.preferenceError,'');
 console.log('PASS failed mode save preserves mode and later save recovers visibly');
}
{
 let release;const {f,calls}=make((action,args)=>action==='set-ui-pref'&&args[1]==='first'?new Promise(resolve=>release=resolve):success(action,args));
 const first=f.setPref('mode','first').then(()=>true,()=>false);const second=f.setPref('mode','second');await tick();assert.equal(calls.length,1,'second durable write waits');release({exit_code:1,stderr:'first denied'});assert.equal(await first,false);await second;assert.equal(calls.length,2);
 console.log('PASS preference queue orders writes and survives rejection');
}
{
 const {f}=make(()=>({exit_code:0,stdout:''}));await assert.rejects(f.persistChatUrl('http://other/pages/chat.html'));assert.equal(f.state.chatUrl,endpoint,'unacknowledged save does not replace URL');
 console.log('PASS missing preference acknowledgment preserves URL');
}
{
 const {f}=make(()=>Promise.reject(Error('transport unavailable')));await f.refreshStatus();assert.equal(f.state.serverRunning,true,'unknown probe does not invent stopped');assert.equal(f.state.statusKnown,false);assert.match(f.ui.serverStatus.textContent,/unavailable/i);assert.equal(f.ui.startServer.disabled,true);
 await f.hydratePrefs();assert.equal(f.state.chatUrl,endpoint);assert.match(f.ui.modeDescription.textContent,/unavailable/);
 console.log('PASS failed status and preference reads retain known state and show unavailable');
}
{
 const pending=[];const {f}=make((action,args)=>action==='check-chat'?new Promise(resolve=>pending.push(resolve)):success(action,args));
 const old=f.refreshStatus();await tick();const latest=f.refreshStatus();await tick();pending[1]({exit_code:0,stdout:'status=stopped'});await latest;pending[0]({exit_code:0,stdout:`status=running\nchat_url=${endpoint}`});await old;assert.equal(f.state.serverRunning,false);
 console.log('PASS late status reply cannot replace newer observation');
}
{
 let probe,stop;const {f,calls}=make((action,args)=>action==='check-chat'?new Promise(resolve=>probe=resolve):action==='stop-server'?new Promise(resolve=>stop=resolve):success(action,args));
 const refresh=f.refreshStatus();await tick();const stopping=f.stopServer();await tick();await f.stopServer();assert.equal(calls.filter(x=>x[1]==='stop-server').length,1);stop({exit_code:0,stdout:'status=stopped'});await stopping;probe({exit_code:0,stdout:`status=running\nchat_url=${endpoint}`});await refresh;assert.equal(f.state.serverRunning,false);assert.equal(f.state.statusKnown,true);assert.equal(f.state.controlBusy,false);
 console.log('PASS stop invalidates pending probe and duplicate action is ignored');
}
for(const action of ['startServer','stopServer']){
 const {f}=make(()=>({exit_code:0,stdout:''}));await f[action]();assert.equal(f.state.statusKnown,false);assert.equal(f.state.controlBusy,false);assert.match(f.ui.serverStatus.textContent,/unavailable|failed/i);
 console.log('PASS '+action+' requires explicit outcome and releases busy state');
}

{
 const {f}=make(()=>({exit_code:0,stdout:''}));f.state.chatUrl='';await f.refreshStatus();assert.equal(f.state.statusKnown,false);assert.equal(f.state.serverRunning,true);assert.match(f.ui.serverStatus.textContent,/incomplete/);
 console.log('PASS empty endpoint response is unknown, not stopped');
}
{
 const {f}=make((action,args)=>action==='start-server'?{exit_code:0,stdout:`status=running\nchat_url=${endpoint}`}:action==='set-ui-pref'?{exit_code:1,stderr:'save failed'}:success(action,args));f.state.serverRunning=false;await f.startServer();assert.equal(f.state.statusKnown,false);assert.equal(f.state.controlBusy,false);assert.match(f.ui.serverStatus.textContent,/save failed/);
 console.log('PASS started backend with failed durable URL save is visibly unresolved');
}
{
 const {f}=make((action,args)=>action==='start-server'?{exit_code:0,stdout:`status=running\nchat_url=${endpoint}`}:success(action,args));f.state.serverRunning=false;await f.startServer();assert.equal(f.state.statusKnown,true);assert.equal(f.state.serverRunning,true);assert.equal(f.state.controlBusy,false);
 console.log('PASS acknowledged start saves URL and validates current endpoint');
}
