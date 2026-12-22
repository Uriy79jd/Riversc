import base64,sys,os
from playwright.sync_api import sync_playwright
here=os.path.dirname(os.path.abspath(__file__))
with sync_playwright() as p:
    b=p.chromium.launch(args=["--allow-file-access-from-files"]); pg=b.new_page(); pg.on("pageerror",lambda e:print("ERR",str(e.stack)[:900])); pg.on("console",lambda m:print("LOG",m.text[:400]))
    pg.goto("file://"+here+"/bake.html"); r=pg.evaluate("bake()"); print(r); n=r["bytes"]; o=open(here+"/../data/rivers.pak","wb")
    for i in range(0,n,3<<20): o.write(base64.b64decode(pg.evaluate(f"b64({i},{i+(3<<20)})")))
    o.close(); b.close()
