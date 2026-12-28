import math,re,xml.etree.ElementTree as ET
from rivlib import *
KS,BRN,TN,OMB,MU='#2a1410','#885a4b','#d9aa7f','#c98f63','#a2725f'
def cr(P,closed=False,k=.5,coins=()):
    "courbe lisse passant par les points ; coins = indices à angle vif"
    n=len(P);T=[]
    for i in range(n):
        a=P[(i-1)%n] if closed or i>0 else P[i];b=P[(i+1)%n] if closed or i<n-1 else P[i]
        if i in coins: T.append(None);continue
        T.append((b[0]-a[0],b[1]-a[1]))
    d=f'M{P[0][0]} {P[0][1]}'
    for i in range(n if closed else n-1):
        a,b=P[i],P[(i+1)%n];ta,tb=T[i],T[(i+1)%n];L=math.dist(a,b)
        def h(q,t,s):
            if t is None: return q
            m=math.hypot(*t) or 1;return (q[0]+s*t[0]/m*L*k*.68,q[1]+s*t[1]/m*L*k*.68)
        c1,c2=h(a,ta,1),h(b,tb,-1);d+=f'C{c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {b[0]} {b[1]}'
    return d+('Z' if closed else '')
BODY=[(306,416),(333,403),(362,394),(400,390),(440,393),(482,402),(518,419),(548,441),(571,466),(592,489),(613,516),(627,545),(635,580),(638,612),(635,642),(626,670),(612,692),(596,711),(601,745),(609,790),(620,828),(634,856),(648,888),(657,922),(660,955),(652,992),(636,1022),(612,1044),(575,1060),(530,1069),(470,1076),(420,1080),(340,1085),(250,1083),(196,1071),(150,1047),(115,1013),(97,980),(86,935),(84,900),(92,845),(109,789),(132,733),(157,672),(170,630),(184,585),(201,551),(216,523),(232,495),(256,464)]
iC,iT=BODY.index((596,711)),BODY.index((157,672));iB=BODY.index((184,585))
sm=lambda t:max(0,min(1,t))**2*(3-2*max(0,min(1,t)))
def poids(x,y):
    h=sm((745-y)/140);b=sm((y-850)/170);return [b,max(0,1-h-b),h]
SKIN=(['corps','buste','tete'],poids,'saut')
OX,OY=77,-30
MUZ=[(545,507),(590,516),(613,547),(623,592),(619,642),(602,682),(570,698),(530,703),(495,690),(475,650),(471,600),(478,555),(502,521)]
ARM=[(-24,0),(-16,-34),(12,-50),(60,-40),(90,-32),(115,-17),(132,6),(132,21),(122,20),(110,14),(117,25),(115,36),(98,41),(50,47),(15,51),(-16,36)]
PAW=[(51,-41),(90,-32),(115,-17),(132,6),(132,21),(122,20),(110,14),(117,25),(115,36),(98,41),(38,48),(48,5)]
F1=[(303,1078),(318,1060),(337,1050),(362,1044),(392,1050),(411,1066),(421,1084),(412,1097),(398,1099),(387,1092),(382,1082),(385,1095),(376,1102),(355,1100),(322,1090)]
F2=[(534,1063),(552,1048),(567,1038),(588,1028),(612,1026),(633,1036),(645,1055),(643,1069),(631,1074),(617,1068),(611,1058),(614,1072),(606,1080),(585,1079),(555,1071)]
def longueur(d,n=400):
    q=SP(d);return q.length(error=1e-3)
def frag(A,node,s,pre=''):
    "ajoute un morceau SVG (chemins, cercles, groupes) sous un noeud, dans son ordre"
    root=ET.fromstring('<svg>'+s+'</svg>');k=[0];CL={}
    def go(e,m,node=node):
        for c in e:
            t=c.tag;a=c.attrib;M=Matrix(a['transform'])*m if a.get('transform') else m
            if t=='clipPath': CL[a['id']]=c[0].attrib['d'];continue
            if t=='g':
                q=re.search(r'#(\w+)',a.get('clip-path',''))
                if q:
                    k[0]+=1;n=f'{node}{pre}_c{k[0]}';A.node(n,node);A.shape(n+'s',node,CL[q[1]],None,None,m=M);A.clip(n,n+'s');go(c,M,n)
                else: go(c,M,node)
                continue
            if t=='path': d=a['d']
            elif t in('circle','ellipse'):
                x,y=float(a.get('cx',0)),float(a.get('cy',0));rx=float(a.get('r',a.get('rx',0)));ry=float(a.get('r',a.get('ry',0)));K=.5523
                d=f'M{x+rx} {y}C{x+rx} {y+ry*K} {x+rx*K} {y+ry} {x} {y+ry}C{x-rx*K} {y+ry} {x-rx} {y+ry*K} {x-rx} {y}C{x-rx} {y-ry*K} {x-rx*K} {y-ry} {x} {y-ry}C{x+rx*K} {y-ry} {x+rx} {y-ry*K} {x+rx} {y}Z'
            elif t=='rect':
                x,y,w,h=[float(a.get(q,0)) for q in('x','y','width','height')];r=min(float(a.get('rx',0) or 0),w/2,h/2)
                d=f'M{x+r} {y}H{x+w-r}Q{x+w} {y} {x+w} {y+r}V{y+h-r}Q{x+w} {y+h} {x+w-r} {y+h}H{x+r}Q{x} {y+h} {x} {y+h-r}V{y+r}Q{x} {y} {x+r} {y}Z'
            else: continue
            fi=a.get('fill');fi=None if fi in(None,'none') else fi;st=a.get('stroke');st=None if st in(None,'none') else st
            op=float(a.get('opacity',1));sw=float(a.get('stroke-width',1))*math.sqrt(abs(M.a*M.d-M.b*M.c));k[0]+=1
            A.shape(f'{node}{pre}_{k[0]}',node,d,fi,st,sw,m=M,fa=op,sa=op,cap=1)
    go(root,Matrix())
from svgelements import Path as _P
def ligne(P,**k): return cr(P,False,**k)
def face_(A,W):
    # --- visage
    A.node('visage','tete',*W(0,0))
    A.shape('museau','visage',cr(MUZ,True),MU)
    A.node('nez','visage',560,567);A.ell('n1','nez',-24,2,13,7.5,KS,rotation=.35);A.ell('n2','nez',24,-2,12,7.5,KS,rotation=-.45)
    A.ell('joue','visage',332,562,34,17,'#ef8f78',fa=.6)
    A.node('bouche','visage',558,632)
    M=lambda n,o=0:A.node(n,'bouche',0,0,opacity=o)
    M('b_neutre',0);A.shape('bn','b_neutre','M3 -42L0 20M-24 42L0 20L14 37',None,KS,12)
    M('b_sourire',1);A.shape('bs','b_sourire','M3 -42L0 0M-46 -2Q-26 34 0 2Q24 34 44 -2',None,KS,12)
    M('b_rire');A.shape('br0','b_rire','M3 -42L1 -14',None,KS,12);A.shape('br1','b_rire','M-46 -14H46C46 30 24 52 0 52C-24 52 -46 30 -46 -14Z','#8c2a34',KS,12);A.shape('br2','b_rire','M-24 36Q0 10 24 36Q14 46 0 46Q-14 46 -24 36Z','#fa8c8c')
    M('b_triste');A.shape('bt','b_triste','M3 -42L0 6M-34 36Q0 4 34 36',None,KS,12)
    M('b_ronchon');A.shape('bg','b_ronchon','M3 -42L0 8M-36 30Q-20 12 -4 24T34 24',None,KS,12)
    M('b_oh');A.shape('bo0','b_oh','M3 -42L1 -18',None,KS,12);A.ell('bo1','b_oh',0,14,17,22,'#8c2a34',KS,12)
    M('b_souffle');A.shape('bw0','b_souffle','M3 -42L1 -14',None,KS,12);A.ell('bw1','b_souffle',4,10,11,11,'#8c2a34',KS,11)
    M('b_baille');A.shape('bb0','b_baille','M3 -42L1 -22',None,KS,12);A.ell('bb1','b_baille',0,20,30,36,'#8c2a34',KS,12);A.shape('bb2','b_baille','M-20 40Q0 20 20 40Q10 50 0 50Q-10 50 -20 40Z','#fa8c8c')
    M('b_mache');A.shape('bm','b_mache','M3 -42L0 4M-26 8Q0 26 26 8',None,KS,12)
    # yeux
    A.node('oeil','visage',370,519)
    E=lambda n,o=0:A.node(n,'oeil',0,0,opacity=o)
    E('o_ouvert',1);A.node('pupille','o_ouvert');A.ell('pu','pupille',0,0,19,24,KS);A.node('reflets','pupille');A.ell('r1','reflets',7,-9,7.5,7.5,'#ffffff');A.ell('r2','reflets',-7,9,3.6,3.6,'#ffffff')
    E('o_grand');A.node('gpu','o_grand');A.ell('g0','gpu',0,0,25,31,KS);A.ell('g1','gpu',9,-12,10,10,'#ffffff');A.ell('g2','gpu',-9,10,5,5,'#ffffff');A.ell('g3','gpu',9,14,3,3,'#ffffff')
    E('o_etoile');A.node('etp','o_etoile');A.ell('e0','etp',0,0,28,34,KS);A.shape('e1','etp','M4 -24Q7 -9 21 -6Q7 -3 4 12Q1 -3 -13 -6Q1 -9 4 -24Z','#ffffff');A.ell('e2','etp',-10,17,4.5,4.5,'#ffffff')
    E('o_ferme');A.shape('of','o_ferme','M-23 -2L21 1',None,KS,14)
    E('o_doux');A.shape('od','o_doux','M-24 -6Q0 20 24 -6',None,KS,13)
    E('o_rire');A.shape('or','o_rire','M-27 10C-20 -20 20 -20 27 10',None,KS,13)
    E('o_serre');A.shape('os','o_serre','M-20 -16L14 0L-20 16',None,KS,13)
    E('o_triste');A.node('tpu','o_triste');A.ell('t0','tpu',0,2,21,26,KS);A.ell('t1','tpu',7,-8,9,9,'#ffffff');A.ell('t2','tpu',-7,12,5,5,'#ffffff');A.shape('t3','o_triste','M-23 14Q0 34 23 14L20 32H-20Z','#7cc4f4',fa=0.)
    E('o_ronchon');A.node('rpu','o_ronchon');A.ell('q0','rpu',2,6,19,20,KS);A.ell('q1','rpu',9,8,5.5,5.5,'#ffffff');A.shape('q2','o_ronchon','M-34 -34H38V6L-32 -16Z',TN);A.shape('q3','o_ronchon','M-30 -16L30 2',None,KS,13)
    E('o_endormi');A.ell('s0','o_endormi',0,5,19,19,KS);A.ell('s1','o_endormi',7,9,5,5,'#ffffff');A.shape('s2','o_endormi','M-34 -34H36V3H-34Z',TN);A.shape('s3','o_endormi','M-25 3H25',None,KS,13)
    A.node('sourcil','visage',366,470,opacity=0);A.shape('sc','sourcil','M-26 4Q0 -10 26 4',None,KS,11)
    A.shape('larme','visage','M0 -16C10 0 14 8 14 16A14 14 0 0 1 -14 16C-14 8 -10 0 0 -16Z','#7cc4f4',KS,8,x=352,y=556,opacity=0)
    # oreille proche
    A.node('oreilleG','tete',*W(284,444))
    A.shape('oreilleG_f','oreilleG','M-26 22C-58 14 -64 -20 -48 -40C-28 -62 6 -56 22 -26C20 -18 -6 12 -26 22Z',BRN);A.shape('oreilleG_b','oreilleG','M-18 24L28 -22L14 -14L-22 16Z',BRN)
    A.shape('oreilleG_t','oreilleG','M-28 21C-58 14 -66 -18 -48 -40C-28 -62 6 -56 22 -27',None,KS,14);A.shape('oreilleG_l','oreilleG','M-20 -14L0 0',None,KS,10)
    for n in('cou','lunettes','chapeau'): A.node(n,'tete',*W(0,0))

def base(A):
    """squelette, corps, tête, bras, pattes : le modèle de référence (assis, de trois quarts)"""
    A.ell('ombre','scene',373+OX,1092+OY,262,24,'#1d2b2a',fa=.20)
    A.node('saut','scene',OX,OY)
    A.bone('corps','saut',373,1092)
    # jambes debout (cachées quand il est assis)
    for n,x in(('jambeG',286),('jambeD',456)):
        A.node(n,'corps',x-373,-92,opacity=0)
        A.shape(n+'_t',n,'M-50 -40H50V70H-50Z',TN);A.shape(n+'_c',n,'M-50 -30V58M50 -30V48',None,KS,13)
        pi='M-62 96C-66 60 -44 38 -8 38H26C62 38 92 58 94 82C95 98 84 104 70 104H-44C-56 104 -62 102 -62 96Z'
        A.shape(n+'_p',n,pi,BRN,KS,13);A.shape(n+'_o',n,'M46 102V84M68 102V88',None,KS,9)
    A.bone('buste','corps',0,-192)
    A.node('dos','buste',-373,-900)     # cape, sac : derrière le corps (repère de l'image)
    A.bone('tete','buste',17,-200)
    W=lambda x,y:(x-390,y-700)           # repère tête
    A.node('oreilleD','tete',*W(478,416));A.shape('oreilleD_f','oreilleD','M-42 6C-42 -24 -24 -44 -4 -44C22 -44 36 -24 33 14Z',BRN,KS,14)
    A.shape('corps_f','tete',cr(BODY,True,coins=(iC,)),TN,skin=SKIN)
    low=[(112,985),(150,1016),(210,1040),(280,1052),(340,1054),(420,1052),(500,1044),(560,1032),(612,1008),(655,962)]
    seg=BODY[BODY.index((660,955)):BODY.index((97,980))+1]
    A.shape('ventre','tete',cr(low)+'L'+cr(seg)[1:]+'Z',OMB,fa=.62,skin=SKIN)
    A.shape('poils','tete',['M229 648L232 660','M190 707L184 725','M288 704L286 716','M304 704L305 716','M155 870V886','M525 911V925','M566 943V957','M513 1001L503 1016'],None,OMB,10,skin=SKIN)
    A.node('haut','tete',*W(0,0));A.shape('haut_m','tete',cr(BODY,True,coins=(iC,)),'#ffffff',skin=SKIN,opacity=0)
    A.shape('corps_t1','tete',cr(BODY[:iT+1],coins=(iC,)),None,KS,14,skin=SKIN)
    A.shape('corps_t2','tete',cr(BODY[iB:]),None,KS,14,skin=SKIN)
    A.shape('touffes','tete',['M188 598Q180 612 166 620','M176 634Q170 644 159 649','M185 588L178 591','M158 670L151 672','M566 470L580 474'],None,KS,13,skin=SKIN)
    A.shape('houppe','tete',['M344 398L336 396','M364 392L355 389','M384 389L375 387'],None,KS,9,skin=SKIN)
    face_(A,W)
    A.node('objet','buste',-373,-900)
    # --- bras : même forme, deux os
    for n,x,y,sx,sy,tr in(('brasD',618,772,-.80,.92,(0,1)),('brasG',350,797,1,1,(.115,.888))):
        A.bone(n,'buste',x-373,y-900);A.n[n].k.update(scaleX=sx,scaleY=sy)
        A.bone(n+'2',n,60,0)
        sk=([n,n+'2'],lambda X,Y:[1-sm((X-36)/50),sm((X-36)/50)],n)
        d=cr(ARM,True,coins=(9,));A.shape(n+'_f',n,d,TN,skin=sk);A.node(n+'_mm',n);A.shape(n+'_m',n+'_mm','M-34 -70H54Q64 0 50 70H-34Z','#ffffff',None,10,opacity=0);A.shape(n+'_mb',n+'_mm','M56 -60Q66 0 50 60',None,KS,11,opacity=0);A.clip(n+'_mm',n+'_f')
        A.shape(n+'_p',n,cr(PAW,True,coins=(0,6,10)),BRN,skin=sk);A.shape(n+'_t',n,d,None,KS,14/((abs(sx)+sy)/2),skin=sk,trim=tr)
        A.node(n+'_tient',n+'2',50,0)
    A.node('devant','buste',-373,-900)
    # pattes assises
    A.node('piedD','corps',560-373,1064-1092);A.shape('piedD_f','piedD',cr(F2,True,coins=(9,10)),BRN,m='translate(-560 -1064)');A.shape('piedD_t','piedD',cr(F2[2:]+[F2[0]],coins=(7,8)),None,KS,14,m='translate(-560 -1064)')
    A.node('piedG','corps',318-373,1086-1092);A.shape('piedG_f','piedG',cr(F1,True,coins=(9,10)),BRN,m='translate(-318 -1086)');A.shape('piedG_t','piedG',cr(F1[2:]+[F1[0]],coins=(7,8)),None,KS,14,m='translate(-318 -1086)')
