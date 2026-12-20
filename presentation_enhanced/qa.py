from playwright.sync_api import sync_playwright
from pathlib import Path
from PIL import Image
import io
with sync_playwright() as p:
 b=p.chromium.launch(channel="msedge")
 t=b.new_page(offline=True,viewport=dict(width=1280,height=720))
 t.on('pageerror',lambda e:print('ERROR',e))
 t.goto(Path('index.html').resolve().as_uri());t.evaluate('document.fonts.ready')
 m=Image.new('RGB',(1350,762))
 print(t.evaluate('[document.images.length,[...document.images].every(i=>i.naturalWidth>0)]'))
 for w,h in [(1280,720),(390,844)]:
  t.set_viewport_size(dict(width=w,height=h));t.keyboard.press('Home');t.wait_for_timeout(80)
  for i in range(9):
   if i:t.keyboard.press('ArrowRight')
   t.wait_for_timeout(950 if i==1 else 90)
   print(w,i+1,t.evaluate("""()=>{document.getAnimations().forEach(a=>{if(a.effect.getTiming().iterations!==Infinity)a.finish()});let s=document.querySelector('.active'),r=s.getBoundingClientRect();return [...s.querySelectorAll('.glass,.row,.layer,.list,.offer,figure,h2,p,center,.benefits,.fine,.end,article,aside,footer')].filter(e=>{let q=e.getBoundingClientRect();return q.left<r.left-1||q.right>r.right+1||q.top<r.top-1||q.bottom>r.bottom+1||(!e.closest(".p5")&&(e.scrollHeight>e.clientHeight+2||e.scrollWidth>e.clientWidth+2))||[...e.children].some(c=>c.getBoundingClientRect().bottom>q.bottom+2)}).map(e=>[e.className,e.scrollHeight-e.clientHeight])}"""))
   if i==1:assert t.locator(".compare text").all_text_contents()==["16","14","12","12","14","16"]
   assert t.evaluate("""()=>[...document.querySelectorAll(".active .glass")].every(e=>{let r=e.getBoundingClientRect(),range=document.createRange();range.selectNodeContents(e);return [...range.getClientRects()].every(b=>b.bottom<=r.bottom+1&&b.right<=r.right+1)})""")
   if w==1280:m.paste(Image.open(io.BytesIO(t.screenshot())).resize((450,254)),(450*(i%3),254*(i//3)))
 m.save('apercu.jpg',quality=93)
 t.keyboard.press('ArrowLeft');assert t.evaluate('index')==7
 t.keyboard.press('f');t.wait_for_timeout(300);print('fullscreen',t.evaluate('!!document.fullscreenElement'))
 t.keyboard.press('e');print('edit',t.evaluate('editing'));t.keyboard.press('Escape')
 b.close()


