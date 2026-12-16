#!/usr/bin/python3
import sys,json,pathlib
root=pathlib.Path.cwd()
def emit(x): print(json.dumps(x),flush=True)
for line in sys.stdin:
 msg=json.loads(line)
 if 'id' not in msg:continue
 m=msg['method']
 r={}
 if m=='account/read':
  r={'account':None if (root/'out').exists() else {'type':'chatgpt','email':'unit@example.invalid','planType':'plus'}}
 elif m=='account/logout': (root/'out').touch()
 elif m=='account/rateLimits/read':
  with (root/'reads').open('a') as f:f.write('r')
  r={'rateLimits':{'primary':{'usedPercent':92,'windowDurationMins':10080,'resetsAt':2100000000}}}
 elif m=='account/usage/read':
  r={'summary':{'lifetimeTokens':456,'peakDailyTokens':100},'dailyUsageBuckets':[{'startDate':'2026-01-02','tokens':40}]}
 if (root/'offline').exists() and m.endswith('/read') and m!='account/read':
  emit({'id':msg['id'],'error':{'code':-1}})
 else:emit({'id':msg['id'],'result':r})
