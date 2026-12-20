from playwright.sync_api import sync_playwright
from pathlib import Path
from PIL import Image
with sync_playwright() as p:
 b=p.chromium.launch(channel='msedge')
 m=Image.new('RGB',(480,810))
 for i,f in enumerate(sorted(Path('.frontend-slides/slide-previews').glob('*.html'))):
  t=b.new_page(offline=True,viewport=dict(width=1280,height=720))
  t.goto(f.resolve().as_uri());t.evaluate('document.fonts.ready');t.wait_for_timeout(1800)
  t.screenshot(path=f.stem+'.png');m.paste(Image.open(f.stem+'.png').resize((480,270)),(0,270*i))
  for w,h in [(1280,720),(390,844)]:
   t.set_viewport_size(dict(width=w,height=h));t.wait_for_timeout(100)
   print(f.stem,w,t.evaluate("""()=>[...document.querySelectorAll('article,header,aside,footer,figure')].map(e=>e.getBoundingClientRect()).filter(r=>r.left<0||r.top<0||r.right>innerWidth||r.bottom>innerHeight).length"""))
  t.keyboard.press('Space');print(t.evaluate('document.getAnimations().length'))
 m.save('compare.jpg',quality=92);b.close()
