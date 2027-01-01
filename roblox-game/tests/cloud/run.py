# run.py <script.luau> [version]: runs a script on Roblox's servers and prints logs
import json,os,subprocess,sys,time
B='https://apis.roblox.com/cloud/v2/'
def api(path,body=None):
    a=['curl','-sS',B+path]
    if body is not None: a+=['-X','POST','-H','Content-Type: application/json','--data-binary','@-']
    r=subprocess.run(a,input=json.dumps(body) if body is not None else None,capture_output=True,text=True)
    try: return json.loads(r.stdout)
    except Exception: return {'raw':r.stdout+r.stderr}
src=open(sys.argv[1]).read()
if src.startswith('-- with bots'): src=open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[1])),'bots.luau')).read()+src
v=f'/versions/{sys.argv[2]}' if len(sys.argv)>2 else ''
def start(): return api(f'universes/10797853981/places/114699859029861{v}/luau-execution-session-tasks',{'script':src,'timeout':os.environ.get('SECONDS_ALLOWED','120')+'s'})
t=start()
for wait in (5,10,20,20): # Roblox runs only a few at once: wait for a free place
    if 'path' in t: break
    time.sleep(wait); t=start()
if 'path' not in t: sys.exit(json.dumps(t))
p=t['path']
while t.get('state') not in('COMPLETE','FAILED','CANCELLED'):
    time.sleep(3); t=api(p)
    if 'state' not in t: print(t); break
print(t.get('state'),json.dumps(t.get('error') or t.get('output')))
for l in api(p+'/logs').get('luauExecutionSessionTaskLogs',[]): print('\n'.join(l.get('messages',[])))
