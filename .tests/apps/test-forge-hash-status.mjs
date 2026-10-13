import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';

// Extract actual terminating helpers: never invoke Forge build/install commands.
const source = fs.readFileSync(process.env.FORGE_HASH_TEST_SOURCE || new URL('../../apps/forge/scripts/forge-backend.sh', import.meta.url), 'utf8');
function fn(name) {
  const start = source.indexOf(`\n${name}() {`);
  assert.notEqual(start, -1, name);
  const end = source.indexOf('\n}\n', start);
  return source.slice(start, end + 3);
}
const names = ['hash_stdin_sha256', 'hash_file_sha256', 'hash_path_sha256', 'desktop_build_input_hash'];
if (source.includes('\nhash_sha256_output() {')) names.unshift('hash_sha256_output');
const functions = names.map(fn).join('\n');
const scratch = process.env.WIZARDRY_APPS_TEST_SCRATCH_ROOT || path.join(os.tmpdir(), 'wizardry-apps-test-scratch');
const binRoot = path.join(scratch, 'forge-hash-status');
fs.mkdirSync(binRoot, {recursive:true});
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'forge-hash-data-'));
const dataFile = path.join(temp, 'literal file; $(not-run)');
const digest = 'a'.repeat(64);
fs.writeFileSync(dataFile, 'content\n');
const quote = s => `'${s.replaceAll("'", "'\\''")}'`;
const hash = s => createHash('sha256').update(s).digest('hex');
let cases = 0;
try {
  for (const producer of ['shasum', 'sha256sum', 'openssl']) {
    const bin = path.join(binRoot, producer);
    fs.mkdirSync(bin, {recursive:true});
    for (const tool of ['awk', 'cat', 'mktemp', 'find', 'sort', 'readlink', 'rm', 'mkdir']) {
      const location = spawnSync('/bin/sh', ['-c', `command -v ${tool}`], {encoding:'utf8'}).stdout.trim();
      try { fs.symlinkSync(location, path.join(bin, tool)); } catch(e) { if(e.code !== 'EEXIST') throw e; }
    }
    const fake = `#!/bin/sh\n[ "\${1-}" != '--fixture-cold-start' ] || exit 0\nif [ "\${HASH_MALFORMED:-0}" = 1 ]; then printf 'invalid\\n'; else\ncase ${producer} in openssl) printf 'SHA2-256(stdin)= %s\\n' '${digest}';; *) printf '%s  fixture\\n' '${digest}';; esac\nfi\nfor arg do if [ "\${HASH_FILE_ONLY:-0}" = 1 ] && [ -f "$arg" ]; then exit 7; fi; done\nexit "\${HASH_STATUS:-0}"\n`;
    fs.writeFileSync(path.join(bin, producer), fake, {mode:0o755});
    assert.equal(spawnSync(path.join(bin, producer), ['--fixture-cold-start'], {timeout:10000}).status, 0);
    function run(body, extra={}) {
      return spawnSync('/bin/sh', ['-c', `${functions}\n${body}`], {
        encoding:'utf8', timeout:3000,
        env:{...process.env, PATH:bin, TMPDIR:temp, ...extra},
      });
    }
    for (const body of [`printf input | hash_stdin_sha256`, `hash_file_sha256 ${quote(dataFile)}`, `hash_path_sha256 ${quote(dataFile)}`]) {
      const ok = run(body);
      assert.equal(ok.status, 0, ok.stderr); assert.equal(ok.stdout.trim(), digest); cases++;
      const failed = run(body, {HASH_STATUS:'7'});
      assert.notEqual(failed.status, 0, `${producer}: producer exit 7 must fail (${body})`);
      assert.equal(failed.stdout, '', 'failed producer must not emit a fingerprint'); cases++;
      const malformed = run(body, {HASH_MALFORMED:'1'});
      assert.notEqual(malformed.status, 0, 'malformed successful output must fail');
      assert.equal(malformed.stdout, ''); cases++;
    }
    const folder = path.join(temp, 'tree'); fs.mkdirSync(folder, {recursive:true});
    fs.writeFileSync(path.join(folder, 'child'), 'child');
    for (const target of [dataFile, folder]) {
      const childFailure = run(`hash_path_sha256 ${quote(target)}`, {HASH_FILE_ONLY:'1'});
      assert.notEqual(childFailure.status,0,'failed file digest must not be rehashed as valid content');
      assert.equal(childFailure.stdout,''); cases++;
    }
    const failedTree = run(`hash_path_sha256 ${quote(folder)}`, {HASH_STATUS:'7'});
    assert.notEqual(failedTree.status, 0); assert.equal(failedTree.stdout, ''); cases++;
    // Exercise the enclosing fingerprint assembly where printf previously hid failures.
    const assembly = run(`bundle_id_from_manifest() { printf bundle; }\napp_icon_override_path() { printf /missing; }\nSCRIPT_DIR=${quote(path.dirname(dataFile))}\ndesktop_build_input_hash ${quote(temp)} fixture ${quote(folder)} linux`, {HASH_FILE_ONLY:'1'});
    assert.notEqual(assembly.status, 0); assert.equal(assembly.stdout, ''); cases++;
  }
  // Each native/Godot record assembler must stop before hashing incomplete records.
  const assemblies = [...source.matchAll(/^ +fingerprint_backend=\$\(hash_path_sha256[^\n]*\n(?: +fingerprint_[^\n]*\n)* +expected_hash=\$\(\{\n(?: +printf [^\n]*\n)+ +} \| hash_stdin_sha256\) \|\| return \$\?/gm)];
  assert.equal(assemblies.length,3,'all three workspace cache assemblers are exercised');
  for (const [index,match] of assemblies.entries()) {
    const result = spawnSync('/bin/sh',['-c', `${functions}
      SCRIPT_DIR=${quote(temp)}; godot_app=${quote(dataFile)}; project_path=${quote(dataFile)}
      package_dir=${quote(dataFile)}; workspace_conf=${quote(dataFile)}; host_bin=${quote(dataFile)}; app_dir=${quote(dataFile)}
      fixture_assembly() {
${match[0]}
        printf '%s' "$expected_hash"
      }
      if fixture_assembly; then exit 0; else exit $?; fi`], {
        encoding:'utf8',timeout:3000,env:{...process.env,PATH:path.join(binRoot,'shasum'),TMPDIR:temp,HASH_FILE_ONLY:'1'},
      });
    assert.notEqual(result.status,0,`workspace cache assembler ${index} swallowed failure`);
    assert.equal(result.stdout,''); cases++;
  }
  // Byte compatibility with the original digest schema, using a real installed hash tool.
  function real(body) { return spawnSync('/bin/sh', ['-c', `${functions}\n${body}`], {encoding:'utf8', timeout:3000, env:{...process.env,TMPDIR:temp}}); }
  const fileResult = real(`hash_path_sha256 ${quote(dataFile)}`);
  assert.equal(fileResult.status,0,fileResult.stderr); assert.equal(fileResult.stdout.trim(),hash(`F ${hash('content\n')}\n`)); cases++;
  const folder = path.join(temp, 'tree');
  const dirResult = real(`hash_path_sha256 ${quote(folder)}`);
  assert.equal(dirResult.status,0,dirResult.stderr); assert.equal(dirResult.stdout.trim(),hash(`F child ${hash('child')}\n`)); cases++;
  const link = path.join(temp,'link'); fs.symlinkSync('literal target',link);
  assert.equal(real(`hash_path_sha256 ${quote(link)}`).stdout.trim(),hash('L literal target\n')); cases++;
  assert.equal(real(`hash_path_sha256 ${quote(path.join(temp,'missing'))}`).stdout.trim(),'missing'); cases++;
  assert.deepEqual(fs.readdirSync(temp).filter(name=>name.startsWith('forge-path-hash.')), [], 'temporary hash data must be cleaned'); cases++;
  console.log(`PASS Forge fingerprint producer failures, format validation, assembly propagation, schema parity and cleanup (${cases} cases)`);
} finally { fs.rmSync(temp,{recursive:true,force:true}); }
