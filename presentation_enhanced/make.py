from pathlib import Path as P
from base64 import b64encode
out=P('.frontend-slides/slide-previews');out.mkdir(parents=True,exist_ok=True)
def enc(f):return b64encode(P(f).read_bytes()).decode()
css=P('frontend-slides/viewport-base.css').read_text(encoding='utf8')
for f in ['manrope','newsreader','dm-mono']:
 css+='@font-face{font-family:'+f+';src:url(data:font/woff2;base64,'+enc(f+'.font')+');font-weight:100 900}'
css+="""
/* === Composition et mouvement === */
*{box-sizing:border-box}
.slide{font:500 34px manrope;color:#081e47;background:#f6faff}
header,footer,article,figure,aside{position:absolute;margin:0}
header,footer{left:110px;right:110px;display:flex;justify-content:space-between;align-items:center;font:26px dm-mono;letter-spacing:1px}
header{top:62px}footer{bottom:56px;font-size:24px}
article{left:110px;top:208px}
h1{font:800 148px/.99 manrope;letter-spacing:-9px;margin:0 0 38px}
h1 span{display:block;color:#0564f9}
p{margin:0;font-size:32px}
aside{left:110px;top:750px;line-height:1.55}
small{display:block;font:24px dm-mono;letter-spacing:4px;margin-bottom:18px}
figure{left:1230px;top:140px;padding:12px;border-radius:70px;background:linear-gradient(125deg,#f4ffff,#414d66 29%,#09101f 47%,#93a8bc 80%,#222d46);box-shadow:0 2px 3px #fff inset,0 14px 24px #001c5230,0 54px 85px -20px #00134188;transform:perspective(2000px) rotateY(-13deg) rotateZ(5deg)}
img{display:block;width:391px;border-radius:58px;outline:6px solid #050811}
figure:after{content:'';position:absolute;top:23px;left:157px;background:#01040b;border-radius:32px;width:100px;height:22px}
header,h1,span,p,aside,figure,footer{animation:arrive .88s cubic-bezier(.15,.8,.25,1) backwards}
h1{animation-delay:.12s}span{animation-delay:.24s}p{animation-delay:.42s}aside{animation-delay:.56s}footer{animation-delay:.7s}figure{animation-delay:.28s;transition:transform .65s}
figure:hover{transform:scale(1.035)}
@keyframes arrive{from{opacity:0;translate:0 48px;filter:blur(7px)}}
@keyframes draw{from{stroke-dashoffset:1}}
svg{position:absolute;inset:0;width:100%;height:100%}
path{stroke-dasharray:1;animation:draw 1.65s ease-out backwards}
/* === A — verre et lumière === */
.a{background:radial-gradient(ellipse at 87% 74%,#12cef0,transparent 35%),linear-gradient(180deg,#fff,#dceeff 64%,#0767fc 64%,#0538d4)}
.a aside,.a footer{color:white}
.a:before{content:'';position:absolute;left:1120px;top:190px;width:620px;height:689px;border:2px solid #ffffffb0;background:linear-gradient(130deg,#ffffffad,#64eaff38);border-radius:80px;transform:rotate(-9deg);box-shadow:0 40px 80px #004bc143,inset 2px 3px 8px #fff;backdrop-filter:blur(30px)}
/* === B — tracé cobalt === */
.b{color:#1f2be0;background-color:#f0ebde;background-image:linear-gradient(#1f2be00c 1px,transparent 1px),linear-gradient(90deg,#1f2be00c 1px,transparent 1px);background-size:40px 40px}
.b header,.b footer{padding:22px 0;border-block:2px solid;top:40px}
.b footer{top:auto;bottom:40px}
.b h1{font:500 178px/.9 newsreader;letter-spacing:-8px;margin-bottom:30px}
.b span{color:inherit;font-style:italic}
.b aside{top:680px;border-top:2px solid;padding-top:38px;width:960px}
.b figure{transform:none;top:143px;left:1210px;box-shadow:24px 24px #1f2be0}
.b:before{content:'';position:absolute;right:0;top:156px;width:310px;height:750px;background:repeating-linear-gradient(90deg,#1f2be0 0 4px,transparent 4px 10px);clip-path:polygon(80% 0,100% 0,100% 100%,0 100%,0 70%,30% 70%,30% 44%,55% 44%,55% 20%,80% 20%)}
/* === C — courbes de progression === */
.c{background:radial-gradient(ellipse at 75% 50%,#07499a,#061833 40%,#020918 76%);color:#f5fbff}
.c h1 span{background:linear-gradient(92deg,#378bff,#56f9ff);color:transparent;background-clip:text}
.c header,.c small{color:#6beaff}
.c aside{top:702px;padding:32px 42px;border:1px solid #91e8ff55;border-radius:28px;background:linear-gradient(110deg,#8fbaff21,#60ceff05);box-shadow:inset 0 1px 2px #def4ff29,0 20px 56px #0003;backdrop-filter:blur(20px)}
.c figure{transform:perspective(1800px) rotateY(16deg) rotateZ(-6deg);box-shadow:0 0 6px #79faff,0 35px 92px #000b,0 0 140px #00beff66}
.c svg{filter:drop-shadow(0 0 12px #01cdff)}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
"""
for s in 'abc':
 waves=''
 if s!='b':
  waves='<svg aria-hidden="true" fill="none" viewBox="0 0 1920 1080">'+''.join(f'<path pathLength="1" stroke="#83faff" opacity="{.95 if i==0 else .24}" stroke-width="{4 if i==0 else 1}" d="M 680 {1090+i*10} C 1250 {640+i*18} 1000 {380+i*14} 1460 {570+i*7} S 1770 {190+i*14} 2020 {280+i*10}"/>' for i in range(21))+'</svg>'
 page=f"""<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>AI Learning Dashboard · ENIAD</title><style>{css}</style>
<div class="deck-viewport"><main class="deck-stage"><section class="slide active {s}">{waves}
<header>ENIAD BERKANE • FILIÈRE IA<div>Année universitaire 2026–2027</div></header>
<article><h1>AI Learning <span>Dashboard</span></h1><p>Mini-projet 10 · Développement mobile multiplateforme</p></article>
<aside><small>RÉALISÉ PAR</small>ELCOURT Zakaria　·　LAMINE SADIKI Fadwa<br>HADDANE Khaoula</aside>
<figure><img alt="Tableau de bord de l’application" src="data:image/png;base64,{enc('hero.png')}"></figure>
<footer>Encadré par : BOUDCHICHE Mohamed</footer></section></main></div>
<script>
/* === Échelle fixe, plein écran et reprise des animations === */
const stage=document.querySelector('main');
function fit(){{let k=Math.min(innerWidth/1920,innerHeight/1080);stage.style.transform='translate('+(innerWidth-1920*k)/2+'px,'+(innerHeight-1080*k)/2+'px) scale('+k+')'}}
onresize=fit;fit();
function full(){{document.fullscreenElement?document.exitFullscreen():document.documentElement.requestFullscreen()}}
ondblclick=full;onkeydown=e=>{{if(e.key.toLowerCase()==='f')full();if([' ','ArrowRight','ArrowLeft','r'].includes(e.key))document.getAnimations().forEach(a=>a.currentTime=0)}}
</script></html>"""
 (out/f'style-{s}.html').write_text(page.replace('animation:arrive .88s cubic-bezier(.15,.8,.25,1) backwards','animation:arrive .88s cubic-bezier(.15,.8,.25,1) both').replace('1.65s ease-out backwards','1.65s ease-out both'),encoding='utf8')
