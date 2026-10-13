from pathlib import Path
import subprocess,sys
root=Path(__file__).resolve().parents[2]
backend=Path(sys.argv[1]) if len(sys.argv)>1 else root/'apps/forge/scripts/forge-backend.sh'
installer=Path(sys.argv[2]) if len(sys.argv)>2 else root/'tools/forge/install-forge.sh'
lines=backend.read_text().splitlines();count=0
for n,line in enumerate(lines):
 if not line.lstrip().startswith('install_macos_bundle '):continue
 end=next((x for x in range(n+1,min(n+9,len(lines))) if "printf 'status=ok" in lines[x]),None)
 if end is None:continue
 snippet='\n'.join(lines[n:end+1]);script='install_macos_bundle() { return 73; }\nrun() {\n'+snippet+'\n}\nif run;then exit 97;fi\n'
 result=subprocess.run(['sh','-c',script],text=True,capture_output=True,timeout=3)
 assert result.returncode==0 and 'status=ok' not in result.stdout,(n+1,result.returncode,result.stdout)
 count+=1
assert count==5,count
s=installer.read_text();a=s.index('    if ! installed_app=$(install_macos_bundle "$target_app"); then');z=s.index('\n    printf \'%s\\n\' "installed_command=',a)
script='install_macos_bundle() { printf "called\\n" >&2;return 73; }\n'+s[a:z]+'\n'
r=subprocess.run(['sh','-c',script],text=True,capture_output=True,timeout=3)
assert r.returncode!=0 and r.stderr.count('called\n')==1,r
print('PASS five real install caller branches reject failure under conditional invocation; standalone caller does not hide recovery failure with fallback')
