import tempfile,subprocess as sp,os,json,select,time,pathlib,urllib.parse
import sys,shutil,hashlib
bundle=pathlib.Path(sys.argv[1]).resolve()
cli=bundle/'Contents/Helpers/codex'
assert not any(f.is_symlink() for f in bundle.rglob('*'))
assert hashlib.file_digest(cli.open('rb'),'sha256').hexdigest()=='0c74a23811249746933bfb63fa345d14486cd88f199701b600ea503466e27532'
with tempfile.TemporaryDirectory() as h:
 env={'HOME':str(pathlib.Path.home()),'CODEX_HOME':h,'PATH':'/usr/bin:/bin','TMPDIR':h}
 assert not shutil.which('codex',path=env['PATH'])
 print('No codex on child PATH')
 p=sp.Popen([cli,'app-server','--listen','stdio://','--enable','secret_auth_storage','-c','cli_auth_credentials_store="keyring"','-c','forced_login_method="chatgpt"'],cwd=h,env=env,stdin=sp.PIPE,stdout=sp.PIPE,stderr=sp.DEVNULL,bufsize=0)
 def send(method,id=None,params=None):
  x={'method':method}
  if id:x['id']=id
  if params!=None:x['params']=params
  p.stdin.write((json.dumps(x)+'\n').encode())
  if not id:return
  end=time.monotonic()+15
  while time.monotonic()<end:
   assert select.select([p.stdout],[],[],max(0,end-time.monotonic()))[0]
   line=p.stdout.readline()
   assert line
   o=json.loads(line)
   if o.get('id')!=id:continue
   print(method,'success' if 'result' in o else 'error')
   assert 'result' in o
   return o['result']
 try:
  send('initialize',1,{'clientInfo':{'name':'personalai_credit_monitor','version':'0.4.1'}})
  send('initialized')
  assert send('account/read',2,{'refreshToken':False})['account']==None
  print('clean profile confirmed')
  a=send('account/login/start',3,{'type':'chatgpt'})
  url=urllib.parse.urlsplit(a['authUrl'])
  ok=url.scheme=='https' and url.hostname in ('auth.openai.com','chatgpt.com','auth0.openai.com')
  print('official HTTPS origin',ok)
  r=send('account/login/cancel',4,{'loginId':a['loginId']})
  assert r.get('status')=='canceled'
  print('cancelled confirmed')
  assert send('account/read',5,{'refreshToken':False})['account']==None and ok
 finally:
  p.stdin.close();p.wait(timeout=10)
 assert p.returncode==0
print("PASS standalone clean account, callback initiation and cancellation")
