import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
const source=fs.readFileSync(process.argv[2]||new URL('../../apps/wizardry-desktop/index.html',import.meta.url),'utf8');
for(const script of source.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/g))new vm.Script(script[1]);
function fn(name){const start=source.indexOf('      function '+name+'(');assert(start>=0,name);const end=source.indexOf('\n      }',start);assert(end>start);return source.slice(start,end+8);}
const handlers=[];
for(const match of source.matchAll(/        document\.addEventListener\('keydown', function \(event\) \{/g)){
 const end=source.indexOf('\n        });',match.index);assert(end>match.index);handlers.push(source.slice(match.index,end+12));
}
{
 const listeners=[],cycles=[],choices=[],closed=[];let typeahead='';
 const picker={};const state={themeMenuOpen:true,composer:{open:false},themes:['adept','chrono','seer']};
 const context={state,els:{themePickerBtn:picker},document:{activeElement:null,addEventListener:(event,handler)=>listeners.push(handler)},cycleTheme:x=>cycles.push(x),applyTheme:x=>choices.push(x),handleThemeTypeahead:x=>{typeahead=x;return true;},closeThemeMenu:x=>{closed.push(x);state.themeMenuOpen=false;},setActivityOpen(){},openSettings(){},setComposerOpen(){},getNavPages:()=>[],setSelectedNavFromIndex(){},rowElementForPage(){},setActivePage(){}};
 const cx=vm.createContext(context);
 if(source.includes('function handleThemeKey('))vm.runInContext(fn('ensureThemes')+'\n'+fn('handleThemeKey'),cx);
 vm.runInContext(handlers.join('\n'),cx);
 function key(value){let prevented=0;const event={key:value,preventDefault(){prevented++;}};for(const handler of listeners)handler(event);return prevented;}
 key('ArrowDown');assert.deepEqual(cycles,[1],'one key dispatch causes exactly one theme step');
 key('ArrowUp');assert.deepEqual(cycles,[1,-1]);
 key('Home');key('End');assert.deepEqual(choices,['adept','seer']);
 key('c');assert.equal(typeahead,'c');
 key('Escape');assert.deepEqual(closed,[true]);assert.equal(state.themeMenuOpen,false);
 cycles.length=0;cx.document.activeElement=picker;key('ArrowDown');assert.deepEqual(cycles,[1],'closed focused picker supports one step');
 cx.document.activeElement={tagName:'TEXTAREA',closest(){return null;}};key('ArrowDown');assert.deepEqual(cycles,[1],'unfocused picker does not capture writing keys');
 console.log('PASS actual document handlers: one-step arrows, endpoints, typeahead, escape focus and closed-picker keyboard');
}
{
 const state={themes:[],activeTheme:'chrono'};const cx=vm.createContext({state});vm.runInContext(fn('ensureThemes'),cx);cx.ensureThemes();assert.deepEqual(Array.from(state.themes),['chrono'],'unavailable catalog preserves current theme without invented fallback options');
 console.log('PASS catalog-unavailable fallback preserves the current theme only');
}
for(const failed of [true,false]){
 const state={themes:['adept','chrono'],activeTheme:'adept'};const rendered=[],writes=[];
 const cx=vm.createContext({state,els:{},ensureThemes(){},setThemeStylesheet:x=>rendered.push(x),renderThemeMenu(){},themeLabel:x=>x,savePreference:async(k,v)=>{writes.push([k,v]);if(failed)throw Error('fixture save failed');}});vm.runInContext(fn('applyTheme'),cx);
 assert.equal(await cx.applyTheme('chrono'),!failed);assert.equal(state.activeTheme,failed?'adept':'chrono');assert.deepEqual(rendered,failed?[]:['chrono']);assert.equal(writes.length,1);
 await cx.applyTheme('adept',{persist:false});assert.equal(writes.length,1,'hydration does not write');
 console.log('PASS theme write',failed?'failure preserves prior applied theme':'acknowledged commit');
}

{
 const state={themes:['adept','chrono','seer'],activeTheme:'adept'},writes=[],release=[];
 const cx=vm.createContext({state,els:{},ensureThemes(){},setThemeStylesheet(){},renderThemeMenu(){},themeLabel:x=>x,savePreference:(key,value)=>{writes.push(value);return new Promise((resolve,reject)=>release.push({resolve,reject}));}});
 vm.runInContext(fn('applyTheme')+'\n'+fn('cycleTheme'),cx);
 cx.cycleTheme(1);cx.cycleTheme(1);assert.deepEqual(writes,['chrono','seer'],'rapid keys advance requested selection while writes are pending');assert.equal(state.activeTheme,'adept');
 release[0].resolve();await new Promise(resolve=>setImmediate(resolve));assert.equal(state.activeTheme,'chrono');
 release[1].reject(Error('second save failed'));await new Promise(resolve=>setImmediate(resolve));assert.equal(state.activeTheme,'chrono');assert(!state.requestedTheme);
 console.log('PASS rapid selection and later failure retain last acknowledged theme');
}
