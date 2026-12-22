import base64,os,sys
from playwright.sync_api import sync_playwright
H=os.path.dirname(os.path.abspath(__file__))+'/'
def u(p): return 'file://'+H+p
SKY={'day':['#5BB4FF','#87CCFF','#B5E2FF'],'dusk':['#5A4A9C','#E36F8A','#FFB26B'],'night':['#141A3A','#1E2A5E','#2C3A78'],'grey':['#7D8A9E','#98A3B5','#B3BCCB'],'lilac':['#6E5BD6','#8F7DF0','#B4A6FF']}
GRASS={'day':('#7FDB6A','#4CB050','#3C9140'),'dusk':('#6CC25E','#43994A','#347D3B'),'night':('#2F6B44','#245238','#1B4030'),'grey':('#7FDB6A','#4CB050','#3C9140'),'lilac':('#7FDB6A','#4CB050','#3C9140')}
CSS='''
@font-face{font-family:P;src:url(FONT/jersey-10-latin-400-normal.woff2)}
*{box-sizing:border-box;margin:0;font-variant-ligatures:none;font-feature-settings:'liga' 0,'clig' 0}body{width:1320px;height:2868px;position:relative;overflow:hidden;font-family:P,sans-serif;color:#fff}
.b{position:absolute;left:0;width:100%}
h1{position:absolute;left:30px;right:30px;top:130px;white-space:nowrap;text-align:center;font-size:176px;line-height:.9;letter-spacing:4px;font-weight:400;text-shadow:0 7px 0 rgba(27,27,42,.85),7px 0 0 rgba(27,27,42,.85),-7px 0 0 rgba(27,27,42,.85),0 -7px 0 rgba(27,27,42,.85),7px 7px 0 rgba(27,27,42,.85),-7px 7px 0 rgba(27,27,42,.85),-7px -7px 0 rgba(27,27,42,.85),7px -7px 0 rgba(27,27,42,.85)}
.phone{position:absolute;left:50%;transform:translateX(-50%);background:#15151d;border-radius:150px;padding:26px;box-shadow:0 0 0 5px #3b3b4c,0 40px 70px rgba(10,10,30,.35)}
.phone img{display:block;width:100%;border-radius:126px}
.t{position:absolute;image-rendering:pixelated;border-radius:var(--r);box-shadow:0 0 0 10px #1B1B2A,0 26px 0 rgba(27,27,42,.28)}
.l{position:absolute;text-align:center;font-size:80px;letter-spacing:2px;font-weight:400;line-height:1;background:#1B1B2A;padding:6px 26px 12px;white-space:nowrap;transform:translateX(-50%)}
.badge{position:absolute;left:50%;transform:translateX(-50%);background:#FFA52B;color:#1B1B2A;font-size:72px;letter-spacing:2px;line-height:1;padding:20px 36px 26px;text-align:center;box-shadow:0 0 0 10px #1B1B2A;white-space:nowrap}
'''.replace('FONT',u('font'))
def bg(k):
    s=SKY[k];g=GRASS[k];h=''.join(f'<div class=b style="top:{i*860}px;height:870px;background:{c}"></div>' for i,c in enumerate(s))
    import random;random.seed(4)
    y=2580;P=40
    h+=f'<div class=b style="top:{y}px;height:300px;background:{g[1]}"></div>'
    for x in range(0,1320,P):
        if random.random()<.55:h+=f'<div class=b style="left:{x}px;top:{y-P}px;width:{P}px;height:{P}px;background:{g[0]}"></div>'
        h+=f'<div class=b style="left:{x}px;top:{y}px;width:{P}px;height:{P}px;background:{g[0]}"></div>'
        for j in range(2,7):
            if random.random()<.13:h+=f'<div class=b style="left:{x}px;top:{y+j*P}px;width:{P}px;height:{P}px;background:{g[2]}"></div>'
    if k=='night':
        for _ in range(26):h+=f'<div class=b style="left:{random.randrange(33)*40}px;top:{random.randrange(15,60)*40}px;width:20px;height:20px;background:#fff;opacity:.8"></div>'
    return h
def phone(img,top,w=1010): return f'<div class=phone style="top:{top}px;width:{w}px"><img src="{u(img)}"></div>'
def tile(img,x,y,w,label=None,kind='l'):
    ratio={'l':34/32,'s':1,'m':32/68}[kind]; h=w*ratio
    o=f'<img class=t style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;--r:{w*22/344:.0f}px" src="{u("art/"+img+"-"+kind+".png")}">'
    if label:o+=f'<div class=l style="left:{x+w/2}px;top:{y+h-34}px">{label}</div>'
    return o
def grid(items,top=640):
    o='';w=560
    for i,(img,l) in enumerate(items): o+=tile(img,70+(i%2)*(w+60),top+(i//2)*(w*34/32+62),w,l)
    return o
T={
'en':dict(home='A pixel chicken for<br>your Home Screen',clock='Up with the sun,<br>asleep at night',weather='She feels your<br>real weather',days='She dresses up<br>for the holidays',app='Give her a name<br>and some seeds',lock='On your<br>Lock Screen too',own='Add your own<br>special days',o=['Your birthday','Mum’s birthday','The cat’s big day'],badge='With the Coop Pass, a one-off purchase',
  c=['Day','Dusk','Night'],w=['Sun','Rain','Snow','Heatwave','Wind','Storm'],
  d=[('day.clear.pancakeDay','Pancake Day'),('day.clear.easter','Easter'),('dusk.clear.halloween','Halloween'),('day.clear.valentine','Valentine’s'),('day.snow.christmas','Christmas'),('night.clear.newYear','New Year')]),
'fr':dict(home='Une poule en pixels<br>sur votre écran',clock='Debout le jour,<br>au lit la nuit',weather='Elle vit au rythme<br>de votre météo',days='Elle se déguise<br>pour les fêtes',app='Donnez-lui un nom<br>et des graines',lock='Aussi sur<br>l’écran verrouillé',own='Ajoutez vos<br>jours spéciaux',o=['Votre anniversaire','La fête de maman','Le jour du chat'],badge='Avec le Pass Poulailler, achat unique',
  c=['Le jour','Le soir','La nuit'],w=['Soleil','Pluie','Neige','Canicule','Vent','Orage'],
  d=[('fr-galette','Galette des rois'),('fr-chandeleur','Chandeleur'),('fr-poisson','1er avril'),('day.clear.easter','Pâques'),('dusk.clear.halloween','Halloween'),('day.snow.christmas','Noël')])}
def panels(L):
    t=T[L];s=lambda n:next(p for p in (f'shots/{L}-{n}.png',f'shots/draft-{n}-{L}.png',f'shots/draft-{n}-en.png',f'shots/draft-{n}-fr.png') if os.path.exists(H+p))
    w=['day.clear.none','day.rain.none','day.snow.none','day.hot.none','day.windy.none','day.thunder.none']
    yield '1-home','day',t['home'],phone(s('home'),560)
    c=''.join(tile(a,70,600+i*635,1180,l,'m') for i,(a,l) in enumerate(zip(['day.clear.none','dusk.clear.none','night.clear.none'],t['c'])))
    yield '2-clock','dusk',t['clock'],c
    yield '3-weather','grey',t['weather'],grid(zip(w,t['w']))
    yield '4-holidays','lilac',t['days'],grid(t['d'])
    yield '5-app','day',t['app'],phone(s('app'),560)
    o=t['o']
    yield '7-special','dusk',t['own'],tile('day.clear.yourBirthday',285,590,750,o[0])+tile('day.clear.special-cake',70,1490,560,o[1])+tile('day.clear.special-salmon',690,1490,560,o[2])+f'<div class=badge style="top:2330px">{t["badge"]}</div>'
    if os.path.exists(H+f'shots/{L}-lock.png'):
        zoom=f'<img style="position:absolute;left:60px;top:1500px;width:1200px;border-radius:44px;box-shadow:0 0 0 10px #1B1B2A,0 26px 0 rgba(27,27,42,.28)" src="{u(f"shots/{L}-strip.png")}">'
        yield '6-lock','night',t['lock'],phone(s('lock'),560)+zoom+f'<div class=badge style="top:2660px">{t["badge"]}</div>'
with sync_playwright() as p:
    b=p.chromium.launch();pg=b.new_page(viewport={'width':1320,'height':2868})
    for L in sys.argv[1:] or ['en','fr']:
        for n,k,h,c in panels(L):
            open(H+'p.html','w').write(f'<!doctype html><meta charset=utf-8><style>{CSS}</style><body>{bg(k)}<h1>{h}</h1>{c}')
            pg.goto(u('p.html'));pg.evaluate('document.fonts.ready');pg.wait_for_timeout(150)
            pg.screenshot(path=H+f'pictures/{L}-{n}.png')
