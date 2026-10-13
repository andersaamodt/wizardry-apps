import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../../apps/forge/index.html', import.meta.url), 'utf8');
const start = source.indexOf('      function backendWithTimeout(');
assert.notEqual(start, -1);
const end = source.indexOf('\n      }', start);
const timers = new Map();
let timerId = 0;
const context = vm.createContext({
  backend(cmd, args, options) {
    assert.equal(cmd, 'fixture');
    assert.equal(args[0], 'value');
    assert.equal(options.quiet, true);
    return Promise.resolve('ready');
  },
  setTimeout(callback, delay) { timers.set(++timerId, { callback, delay }); return timerId; },
  clearTimeout(id) { timers.delete(id); },
});
vm.runInContext(source.slice(start, end + 8), context);
assert.equal(await context.backendWithTimeout('fixture', ['value'], 1000), 'ready');
assert.equal(timers.size, 0, 'success must release the deadline timer');
context.backend = () => Promise.reject(new Error('backend failed'));
await assert.rejects(context.backendWithTimeout('fixture', []), /backend failed/);
assert.equal(timers.size, 0, 'failure must release the deadline timer');
let lateResolve;
context.backend = () => new Promise(resolve => { lateResolve = resolve; });
const waiting = context.backendWithTimeout('fixture', [], -1);
const rejected = assert.rejects(waiting, /Icon processing timed out/);
assert.equal(timers.size, 1);
const [id, timer] = timers.entries().next().value;
assert.equal(timer.delay, 30000, 'invalid timeout must retain the default');
timers.delete(id);
timer.callback();
await rejected;
lateResolve('late');
await Promise.resolve();
await Promise.resolve();
assert.equal(timers.size, 0);
await assert.rejects(waiting, /Icon processing timed out/);
context.backend = () => { throw new Error('synchronous failure'); };
assert.throws(() => context.backendWithTimeout('fixture', []), /synchronous failure/);
assert.equal(timers.size, 0);
console.log('PASS Forge backend deadline cleanup, rejection, timeout, and late settlement');
