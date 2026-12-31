# run.py <script.luau> [version]: runs a script on Roblox's servers and prints logs
import json,subprocess,sys,time
B='https://apis.roblox.com/cloud/v2/'
def api(path,body=None):
    a=['curl','-sS',B+path]
    if body is not None: a+=['-X','POST','-H','Content-Type: application/json','--data-binary','@-']
    r=subprocess.run(a,input=json.dumps(body) if body is not None else None,capture_output=True,text=True)
    try: return json.loads(r.stdout)
    except Exception: return {'raw':r.stdout+r.stderr}
v=f'/versions/{sys.argv[2]}' if len(sys.argv)>2 else ''
t=api(f'universes/10797853981/places/114699859029861{v}/luau-execution-session-tasks',{'script':open(sys.argv[1]).read(),'timeout':'120s'})
if 'path' not in t: sys.exit(json.dumps(t))
p=t['path']
while t.get('state') not in('COMPLETE','FAILED','CANCELLED'):
    time.sleep(3); t=api(p)
    if 'state' not in t: print(t); break
print(t.get('state'),json.dumps(t.get('error') or t.get('output')))
for l in api(p+'/logs').get('luauExecutionSessionTaskLogs',[]): print('\n'.join(l.get('messages',[])))
