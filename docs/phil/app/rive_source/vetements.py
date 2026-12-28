import re,math
from phil import *
p=lambda d,k,e='':f'<path d="{d}" fill="{k}" {e}/>'
l=lambda d,k,w=1.6,e='':f'<path d="{d}" fill="none" stroke="{k}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {e}/>'
c=lambda x,y,r,k,e='':f'<circle cx="{x}" cy="{y}" r="{r}" fill="{k}" {e}/>'
e_=lambda x,y,a,b,k,e='':f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{k}" {e}/>'
r=lambda x,y,w,h,k,q=0,e='':f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{q}" fill="{k}" {e}/>'
g=lambda b,t='',e='':f'<g transform="{t}" {e}>{b}</g>'
sp=lambda d,k,w=13:p(d,k,f'stroke="{KS}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"')
S_=f'stroke="{KS}" stroke-width="11"'
src=open('tous.py').read()
for n in('PAS','CAR','CRA','SERVC','BONC','ECHC','CHAC','LUNC','CAPC','MASC','COU','LUNM'):
    m=re.search(r'(?:^|;)('+n+r'=.*)$',src,re.M);t=m.group(1)
    if n in('CAPC',): t=t.split(';NOEC')[0]
    if n=='CAR': t=t.split('\nCRA')[0]
    exec(t)
NOE=sp('M596 712L540 676Q520 712 540 752Z','#8a6fd1')+sp('M596 712L652 690Q668 716 650 752Z','#8a6fd1')+c(596,714,17,'#6f55b8',S_)
NUIT=sp('M238 470C230 300 420 250 560 330Q640 380 640 470Q600 420 556 452Q400 404 238 470Z','#6d62d6')+c(640,486,26,'#ffffff',f'stroke="{KS}" stroke-width="10"')+l('M238 470Q400 414 560 458',KS,48)+l('M238 470Q400 414 560 458','#ffffff',28)
BAND=l('M236 462Q392 400 566 456',KS,46)+l('M236 462Q392 400 566 456','#5fa8f0',26)+l('M330 428Q392 416 460 428','#cfe6ff',8)
SOL=sp('M322 486H434Q442 562 380 564Q320 562 322 486Z','#ffb63d')+l('M322 494L240 470',KS,13)+l('M434 494Q458 482 482 490',KS,13)+l('M346 506L368 538','#ffe08a',10)
COEURL=sp('M378 572C318 534 326 482 352 482C368 482 378 496 378 506C378 496 388 482 404 482C432 482 438 534 378 572Z','#ff6b8a')+l('M334 498L240 470',KS,13)+l('M424 498Q452 484 482 490',KS,13)+l('M350 500Q344 512 350 524','#ffc2d0',8)
BERET=sp('M226 470C214 380 330 312 470 336C590 356 640 420 602 452Q400 398 226 470Z','#e8564f')+l('M392 330Q396 306 414 298',KS,13)
FLEUR=''.join(g(sp('M0 0C-22 -14 -18 -46 0 -46C18 -46 22 -14 0 0Z','#ff9fc0',9),f'translate(318 420) rotate({a})') for a in range(0,360,72))+c(318,420,13,'#ffd45c',S_.replace('11','8'))
COURF=''.join(g(sp('M0 0C-16 -10 -14 -34 0 -34C14 -34 16 -10 0 0Z',k,8),f'translate({x} {y}) rotate({a})')  for x,y,k in((300,424,'#ff9fc0'),(382,398,'#ffd45c'),(470,404,'#a99bf2')) for a in range(0,360,72))+''.join(c(x,y,9,'#fff3d6',S_.replace('11','6')) for x,y in((300,424),(382,398),(470,404)))
FEU=g(sp('M0 0C-46 -14 -58 -58 -34 -92C6 -78 22 -36 0 0Z','#5cbd74',10)+l('M-4 -10Q-18 -46 -30 -76','#2f8a55',7),'translate(392 396) rotate(14)')
CASQ=l('M286 452Q300 330 420 350Q520 366 520 440',KS,40)+l('M286 452Q300 330 420 350Q520 366 520 440','#ff8d7a',20)+sp('M262 440Q236 446 240 490Q248 530 286 524Q312 516 306 474Q296 434 262 440Z','#ff8d7a')
SAC=sp('M120 760Q40 800 44 920Q46 1000 130 1000L250 960V740Z','#ff9b54')+sp('M52 900Q90 880 140 896V980Q90 1000 58 970Z','#ffb87f',10)
ECHC=ECHC.replace('M300 800L380 812L372 948L288 934Z','M196 744L280 772L262 918L178 896Z').replace('M296 900L374 912L372 940L290 928Z','M184 860L269 882L264 910L180 889Z')
CHAP={'bonnet':BONC,'paille':CHAC,'serviette':SERVC,'couronne':COU,'nuit':NUIT,'bandeau':BAND,'beret':BERET,'fleur':COURF,'feuille':FEU,'casque':CASQ}
LUN={'soleil':LUNC,'jaunes':SOL,'coeur':COEURL,'rondes':LUNM,'masque':MASC}
COUX={'echarpe':ECHC,'noeud':NOE}
DOS={'cape':CAPC,'sac':SAC}
# hauts : tissu découpé dans le corps
HEM='M60 948Q220 1010 380 1002T672 930V690L600 700Q520 800 380 786Q240 768 150 660L60 760Z'
def rayures(k,n=5,y0=770,pas=48,w=22): return [(f'M60 {y0+i*pas-30}Q220 {y0+i*pas+34} 380 {y0+i*pas+26}T672 {y0+i*pas-44}',k,w) for i in range(n)]
def etoiles(k): 
    L=[]
    for x,y in((190,800),(280,880),(150,900),(400,900),(500,860),(560,930),(240,960),(430,970),(600,800)): L.append((f'M{x-9} {y}H{x+9}M{x} {y-9}V{y+9}',k,8))
    return L
HAUTS={'raye':('#fff1d6',rayures('#f0525c'),'#fff1d6'),'mariniere':('#ffffff',rayures('#3f6fd8',5,770,48,16),'#ffffff'),'pyjama':('#7f8fdc',etoiles('#fff1b8'),'#7f8fdc'),'hoodie':('#5cbd74',[('M300 880H470V950H300Z','#4aa862',0)],'#5cbd74'),'tricot':('#ff9b54',rayures('#ffcf8f',3,800,74,14),'#ff9b54')}
def habille(A):
    for cat,D in(('chapeau',CHAP),('lunettes',LUN),('cou',COUX),('dos',DOS)):
        for n,s in D.items(): A.node(n,cat,opacity=0);frag(A,n,s)
    for n,(k,mot,_) in HAUTS.items():
        A.node('h_'+n,'haut',opacity=0);A.shape('hf_'+n,'h_'+n,HEM,k,skin=SKIN)
        for i,(d,kk,w) in enumerate(mot): A.shape(f'hm_{n}{i}','h_'+n,d,None if w else kk,kk if w else None,w or 1,skin=SKIN,cap=0)
        A.shape('hh_'+n,'h_'+n,['M60 948Q220 1010 380 1002T672 930','M150 660Q240 768 380 786Q520 800 602 700'],None,KS,12,skin=SKIN)
    A.clip('haut','corps_f')
    A.node('sangle','cou',opacity=0);A.shape('sangle1','sangle','M214 668Q196 790 236 930',None,KS,42,skin=SKIN);A.shape('sangle2','sangle','M214 668Q196 790 236 930',None,'#ff9b54',18,skin=SKIN)
def objets(A):
    A.node('pasteque','objet',opacity=0);frag(A,'pasteque',PAS)
    A.node('carnet','objet',opacity=0);frag(A,'carnet',CAR)
    A.node('crayon','devant',604,752,opacity=0);frag(A,'crayon',CRA.replace('translate(604 752)','translate(0 0)'))
CHIG2=c(350,352,54,'#a9b0c4',f'stroke="{KS}" stroke-width="13"')+l('M326 340Q350 356 376 336','#8f97ae',8)+sp('M236 470C262 366 470 350 560 440Q390 392 236 470Z','#a9b0c4')
