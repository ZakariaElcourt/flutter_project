from pathlib import Path as P
import json,base64,re,html
def read(f):return P(f).read_text(encoding='utf-8-sig')
data=json.loads(read('original/extracted-slides.json'))
cover=read('.frontend-slides/slide-previews/style-a.html')
head=cover.split('</style>')[0]
slides=[]
for n,d in enumerate(data,1):
 t=[html.escape(a['content'].replace('- - -  ','')).replace('\n','<br>') for a in d['content'] if a['content']]
 def icon(i):
  src=base64.b64encode((P('original')/d['images'][i]['path']).read_bytes()).decode()
  return f'<img alt="" class="icon" src="data:image/png;base64,{src}">'
 def row(i,h,p,k=None):
  return f'<div class="row enter" style="--i:{i}">{icon(i if k is None else k)}<div><b>{h}</b>{p}</div></div>'
 if n==1:
  s=cover.split('<main class="deck-stage">')[1].split('</main>')[0]
 else:
  mode='night' if 4<=n<=6 else 'day'
  s=f'<section class="slide page {mode} p{n}"><div class="brand">AI Learning Dashboard <em>0{n} / 09</em></div><h2>{t[0]}</h2>'
  if n!=9:s+=f'<p>{t[1]}</p>'
  if n==2:
   s+='<div class="duo">'
   for i,vals in enumerate([[16,14,12],[12,14,16]]):
    y=[115-(v-12)*22 for v in vals]
    plot=f'<svg viewBox="0 0 294 146"><line x1="0" x2="294" y1="71" y2="71" stroke="#7886a2" stroke-width="3" stroke-dasharray="8 7"/><path pathLength="1" d="M30 {y[0]} L147 71 L264 {y[2]}" stroke="currentColor" stroke-width="6" fill="none"/>'
    for j,v in enumerate(vals):
     x=30+117*j
     plot+=f'<circle cx="{x}" cy="{y[j]}" r="25" fill="currentColor"/><text x="{x}" y="{y[j]+9}" text-anchor="middle" fill="white">{v}</text>'
    a=2+i*3
    s+=f'<div class="glass compare enter" style="--i:{i}"><div>{plot}</svg>{t[a+1]}</div><div><b>{t[a]}</b>{t[a+2]}</div></div>'
   s+=f'</div><center><b>{t[8]}</b>{t[9]}</center><div class="benefits">'+''.join(row(i,t[10+i*2],t[11+i*2]) for i in range(3))+f'</div><div class="fine">{t[16]}</div>'
  if n==3:
   s+='<div class="list">'+''.join(row(i,t[2+i*2],t[3+i*2],i+1) for i in range(5))+'</div><figure>'+icon(0).replace('class="icon" alt=""','').replace('alt="" class="icon"','alt="Tableau de bord"')+'</figure>'
  if n==4:
   s+='<div class="architecture">'
   for i,a in enumerate([2,8]):
    if i:s+=f'<div class="wire">{t[14]}<div></div><div></div>{t[15]}</div>'
    s+=f'<div class="glass"><h3>{icon(i)}{t[a]}</h3>'+''.join(f'<div class="layer enter" style="--i:{j+3*i}"><b>{t[a+j+1].replace("<br>","</b>")}</div>' for j in range(5))+'</div>'
   s+='</div>'
  if n in (5,7,9):
   s+='<div class="grid">'
   for i in range(3 if n==9 else 6):
    a=3+3*i if n==5 else 1+2*i if n==9 else 2+2*i
    number=f'<em>0{i+1}</em>' if n==5 else ''
    s+=f'<div class="glass enter" style="--i:{i}">{number}{icon(i)}<b>{t[a]}</b>{t[a+1]}</div>'
   s+='</div>'
   if n==9:s+=f'<div class="end enter" style="--i:4">{t[7]}<b>{t[8]}</b></div>'
  if n==6:
   s+='<div class="duo"><div class="glass"><h3>'+t[2]+'</h3>'+''.join(row(i,t[i+3],'') for i in range(3))+f'<div class="lib">{t[6]}</div></div><div class="glass"><h3>{icon(3)}{t[7]}</h3>'
   for i in range(3):s+=f'<div class="layer enter" style="--i:{3+i}"><b>{t[8+i*2]}</b>{t[9+i*2]}</div>'
   s+='</div></div>'
  if n==8:
   s+='<div class="road"><div>'+''.join(f'<div class="row enter" style="--i:{i}"><strong>0{i+1}</strong><div><b>{t[3+i*3]}</b>{t[4+i*3]}</div></div>' for i in range(5))+f'</div><div class="offer enter" style="--i:5"><h3>{t[17]}</h3>'
   for a in [18,21,24]:s+=f'<div class="layer"><strong>{t[a+1]}</strong><b>{t[a]}</b>{t[a+2]}</div>'
   s+='</div></div>'
  s+='</section>'
 slides.append('<!-- '+d['notes']+' -->'+s)
P('index.html').write_text(head+read('design.css')+'</style><body><div class="deck-viewport"><main class="deck-stage">'+''.join(slides)+'</main></div>'+read('controls.html')+'</body></html>',encoding='utf8')
