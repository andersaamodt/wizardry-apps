import assert from 'node:assert/strict';
import fs from 'node:fs';
import {spawnSync} from 'node:child_process';
const source=fs.readFileSync(process.argv[2]||new URL('../../apps/chatroom/scripts/chatroom-backend.sh',import.meta.url),'utf8');
const branch=source.slice(source.indexOf('  check-chat)')+'  check-chat)'.length,source.indexOf('  start-server)')).replace(/;;\s*$/,'');
for(const [name,port,probe,expected] of [['running','1234','0','running'],['failed probe','1234','1','unreachable'],['no endpoint','','1','stopped']]){
 const script=`set -eu\nread_demo_port() { if [ -n "$FIXTURE_PORT" ];then printf '%s' "$FIXTURE_PORT";else return 1;fi; }\nprobe_url() { return "$FIXTURE_PROBE"; }\nis_http_url() { return 1; }\n`+branch;
 const result=spawnSync('sh',['-c',script],{encoding:'utf8',timeout:3000,env:{...process.env,FIXTURE_PORT:port,FIXTURE_PROBE:probe}});assert.equal(result.status,0,result.stderr);assert.match(result.stdout,new RegExp('^status='+expected+'$','m'));
 console.log('PASS actual backend check-chat branch '+name+' => '+expected);
}
