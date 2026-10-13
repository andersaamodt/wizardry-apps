import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
const path=process.argv[2]||new URL('../../templates/forge/web/theurgy-reference-app/script.js',import.meta.url);
const source=fs.readFileSync(path,'utf8'),a=source.indexOf("els.pathChip.addEventListener('click'"),b=source.indexOf("els.railWidth.addEventListener('input'",a);assert(a>=0&&b>a);let failures=0;
for(const mode of ['unavailable','rejected','pending','success']){
 let click,release;const logs=[];const navigator=mode==='unavailable'?{}:{clipboard:{writeText:()=>mode==='rejected'?Promise.reject(Error('denied')):mode==='pending'?new Promise(r=>{release=r;}):Promise.resolve()}};
 const cx=vm.createContext({navigator,els:{pathChip:{addEventListener:(_,f)=>{click=f;}}},APP_PATH_LABEL:'/fixture',appendLog:x=>logs.push(x)});
 vm.runInContext(source.slice(a,b),cx);
 // Baseline's unhandled rejected promise is captured without executing a real API.
 let rejected=false;const onUnhandled=()=>{rejected=true;};process.on('unhandledRejection',onUnhandled);
 const task=Promise.resolve(click());
 try{
  if(mode==='pending'){assert.equal(logs.length,0);release();}
  await task;await new Promise(r=>setImmediate(r));
  assert.equal(rejected,false);assert.equal(logs.filter(x=>x.startsWith('Copied')).length,['pending','success'].includes(mode)?1:0);
  if(['unavailable','rejected'].includes(mode))assert(logs.some(x=>/unavailable|failed/i.test(x)));
  console.log('PASS',mode);
 }catch(e){if(release)release();await task;await new Promise(r=>setImmediate(r));console.log('FAIL',mode,e.message);failures++;}
 finally{process.off('unhandledRejection',onUnhandled);}
}
process.exitCode=failures?1:0;
