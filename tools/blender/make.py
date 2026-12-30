"""blender -b --factory-startup --python tools/blender/make.py -- <concord|brood|choir|props> [names...]"""
import sys,os; H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); sys.dont_write_bytecode=True
import importlib,traceback; a=sys.argv[sys.argv.index('--')+1:]; mod=importlib.import_module(a[0]); out=os.path.join(H,'..','..','assets','models'); bad=0
for n,f in mod.ALL.items():
    if a[1:] and n not in a[1:]: continue
    try: f().build(n,os.path.abspath(out),ground=n not in mod.AIR)
    except Exception: bad=1; print('FAILED',n); traceback.print_exc()
sys.exit(bad)
