import assert from 'node:assert/strict';import fs from 'node:fs';import vm from 'node:vm';
const text=fs.readFileSync(process.argv[2]||new URL('../../apps/wizardry-desktop/index.html',import.meta.url),'utf8');
const start=text.indexOf('function savePreference(key, value)'),end=text.indexOf('function loadRootHint()',start);assert(start>=0&&end>start);
for(const mode of ['reject','malformed','pending']){
 const messages=[],calls=[];let release;let first=true;
 const cx=vm.createContext({state:{},pushActivity:(...a)=>messages.push(a),parseKeyValueBlob:raw=>Object.fromEntries(raw.trim().split('\n').map(x=>x.split('='))),callBackend:(action,args)=>{calls.push(args);if(first){first=false;if(mode==='reject')return Promise.reject(Error('denied'));if(mode==='malformed')return Promise.resolve('');return new Promise(r=>release=()=>r('key=theme\nvalue=first\n'));}return Promise.resolve('key='+args[0]+'\nvalue='+args[1]+'\n');}});
 vm.runInContext(text.slice(start,end),cx);const a=cx.savePreference('theme','first').then(()=>true,()=>false),b=cx.savePreference('theme','second').then(()=>true,()=>false);await new Promise(r=>setImmediate(r));
 if(mode==='pending'){assert.equal(calls.length,1);assert.equal(messages.length,0);release();}
 assert.equal(await a,mode==='pending');assert.equal(await b,true);assert.equal(calls.length,2);assert.equal(messages.length,mode==='pending'?0:1);console.log('PASS',mode,'queue recovery and truthful result');
}
