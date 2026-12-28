"""Petit compilateur : dessin vectoriel + squelette + animations -> fichier .riv (format 7.0)."""
import struct,math,re
from svgelements import Path as SP, Move,Line,CubicBezier,QuadraticBezier,Arc,Close,Matrix
def vu(n):
    n=int(n);o=bytearray()
    while True:
        b=n&127;n>>=7
        if n: o.append(b|128)
        else: o.append(b);return bytes(o)
U,S,D,C,B='u','s','d','c','b'
KEYS=dict(name=(4,S),parentId=(5,U),width=(7,D),height=(8,D),x=(13,D),y=(14,D),rotation=(15,D),scaleX=(16,D),scaleY=(17,D),opacity=(18,D),
 aname=(55,S),fps=(56,U),duration=(57,U),speed=(58,D),loop=(59,U),objectId=(51,U),propertyKey=(53,U),frame=(67,U),interp=(68,U),interpId=(69,U),val=(70,D),cval=(88,C),
 x1=(63,D),y1=(64,D),x2=(65,D),y2=(66,D),color=(37,C),thickness=(47,D),cap=(48,U),join=(49,U),fillRule=(40,U),tstart=(114,D),tend=(115,D),toffset=(116,D),tmode=(117,U),
 vx=(24,D),vy=(25,D),radius=(26,D),inRot=(84,D),inDist=(85,D),outRot=(86,D),outDist=(87,D),isClosed=(32,B),pw=(20,D),ph=(21,D),
 sourceId=(92,U),rbx=(90,D),rby=(91,D),blen=(89,D),sxx=(104,D),syx=(105,D),sxy=(106,D),syy=(107,D),stx=(108,D),sty=(109,D),
 boneId=(95,U),txx=(96,D),tyx=(97,D),txy=(98,D),tyy=(99,D),ttx=(100,D),tty=(101,D),wv=(102,U),wi=(103,U),iv=(110,U),ii=(111,U),ov=(112,U),oi=(113,U),
 animationId=(149,U),stateToId=(151,U),flags=(152,U),tdur=(158,U),exitTime=(160,U),inputId=(155,U),op=(156,U),cnum=(157,D),nval=(140,D),bval=(141,B),smname=(138,S),
 bInput=(167,U),bAnim=(165,U),bVal=(166,D),ease=(405,U),ampl=(406,D),period=(407,D),clipA=(196,B),defSM=(236,U),tit=(349,U),tii=(350,U))
FT={U:0,B:0,S:1,D:2,C:3}
class O:
    def __init__(s,t,**k): s.t=t;s.k=k;s.ch=[];s.par=None;s.id=None
    def add(s,*c):
        for x in c: x.par=s;s.ch.append(x)
        return s
def col(h,a=1.):
    h=h.lstrip('#');h=''.join(c*2 for c in h) if len(h)==3 else h
    return (int(round(a*255))<<24)|int(h,16)
class Fic:
    def __init__(s): s.out=bytearray();s.used={}
    def obj(s,t,**k):
        s.out+=vu(t)
        for n,v in k.items():
            if v is None: continue
            key,ty=KEYS[n];s.used[key]=ty;s.out+=vu(key)
            if ty==U: s.out+=vu(v)
            elif ty==B: s.out+=b'\1' if v else b'\0'
            elif ty==D: s.out+=struct.pack('<f',float(v))
            elif ty==C: s.out+=struct.pack('<I',v&0xffffffff)
            else: b=v.encode();s.out+=vu(len(b))+b
        s.out+=b'\0'
    def bytes(s,fid=1):
        h=bytearray(b'RIVE')+vu(7)+vu(0)+vu(fid);ks=sorted(s.used)
        for k in ks: h+=vu(k)
        h+=vu(0);cur=0;bit=0
        for i,k in enumerate(ks):
            cur|=FT[s.used[k]]<<bit;bit+=2
            if bit==8: h+=struct.pack('<I',cur);cur=0;bit=0
        if bit: h+=struct.pack('<I',cur)
        return bytes(h)+bytes(s.out)
def verts(d,m=None):
    """chemin SVG -> [(liste de (x,y,(hin),(hout)),ferme)]"""
    P=SP(d)
    if m is not None: P=P*Matrix(m) if isinstance(m,str) else P*m; P.reify()
    subs=[];cur=None
    def pt(q): return (q.x,q.y)
    for s in P:
        if isinstance(s,Move): cur=[[pt(s.end),None,None]];subs.append([cur,False]);continue
        if isinstance(s,Close):
            subs[-1][1]=True;v=subs[-1][0]
            if len(v)>1 and math.dist(v[0][0],v[-1][0])<.05: v[0][1]=v[-1][1];v.pop()
            cur=[[v[0][0],None,None]];continue
        if len(cur)==1 and (not subs or subs[-1][0] is not cur): subs.append([cur,False])
        if isinstance(s,Line): cur.append([pt(s.end),None,None]);continue
        L=[s] if isinstance(s,CubicBezier) else None
        if isinstance(s,QuadraticBezier):
            a,q,b=s.start,s.control,s.end;L=[CubicBezier(a,a+(q-a)*(2/3),b+(q-b)*(2/3),b)]
        if isinstance(s,Arc): L=list(s.as_cubic_curves())
        for c in L: cur[-1][2]=pt(c.control1);cur.append([pt(c.end),pt(c.control2),None])
    return subs
TRAIT='#2a1410';FIN=.70
def fin(k,w):
    "épaisseur du contour foncé : un seul réglage pour toute la mascotte"
    if k!=TRAIT: return w
    return w*FIN if w<24 else w-2*(1-FIN)*10
class Art:
    def __init__(s,name,w,h): s.name,s.w,s.h=name,w,h;s.root=O(2,name='scene');s.n={'scene':s.root};s.anims=[];s.sm=None;s.pos={}
    # --- structure
    def node(s,name,parent='scene',x=0,y=0,**k):
        o=O(2,name=name,x=x,y=y,**k);s.n[parent].add(o);s.n[name]=o;return o
    def bone(s,name,parent,x,y):
        "os aligné sur les axes ; x,y dans le repère du parent"
        o=O(41,name=name,rbx=x,rby=y,blen=40);s.n[parent].add(o);s.n[name]=o;return o
    def world(s,o):
        "matrice de repos [a,b,c,d,x,y]"
        M=(1,0,0,1,0,0);L=[]
        while o is not None: L.append(o);o=o.par
        for o in reversed(L):
            k=o.k;x=k.get('rbx',k.get('x',0)) or 0;y=k.get('rby',k.get('y',0)) or 0;r=k.get('rotation',0) or 0;sx=k.get('scaleX',1);sy=k.get('scaleY',1)
            if o.t==1: continue
            a,b,c,d=math.cos(r)*sx,math.sin(r)*sx,-math.sin(r)*sy,math.cos(r)*sy;A,B,C,D,X,Y=M
            M=(A*a+C*b,B*a+D*b,A*c+C*d,B*c+D*d,A*x+C*y+X,B*x+D*y+Y)
        return M
    def shape(s,name,parent,ds,fill=None,stroke=None,w=13,skin=None,off=(0,0),fa=1.,sa=1.,trim=None,x=0,y=0,cap=1,rule=0,m=None,**k):
        """ds : chemin(s) SVG. skin=(liste d'os, fonction poids(x,y)->[..]) ; off : décalage appliqué aux points"""
        o=O(3,name=name,x=x,y=y,**k);s.n[parent].add(o);s.n[name]=o
        for d in ([ds] if isinstance(ds,str) else ds):
            for v,ferme in verts(d,m):
                pa=O(16,isClosed=ferme);o.add(pa)
                if skin:
                    bs,fw=skin[:2];sk=O(43,stx=0,sty=0,sxx=1,syy=1,sxy=0,syx=0);pa.add(sk);sk.ref=s.n[skin[2]]
                    for b in bs: t=O(44,boneId=s.n[b],txx=1,tyy=1,txy=0,tyx=0);t.bind=s.n[b];sk.add(t)
                def W(q):
                    ws=fw(*q);tot=sum(ws);iw=[int(round(255*a/tot)) for a in ws];iw[iw.index(max(iw))]+=255-sum(iw)
                    return sum(a<<(8*i) for i,a in enumerate(iw)),sum((i+1)<<(8*i) for i in range(len(iw)))
                for p,hi,ho in v:
                    q=lambda a:(a[0]+off[0],a[1]+off[1])
                    dr=lambda a:(math.atan2(a[1]-p[1],a[0]-p[0]),math.dist(a,p)) if a else (0,0)
                    ir,idd=dr(hi);or_,od=dr(ho)
                    V=O(6,vx=q(p)[0],vy=q(p)[1],inRot=ir,inDist=idd,outRot=or_,outDist=od);pa.add(V)
                    if skin:
                        a,b=W(p);c,d_=W(hi or p);e,f=W(ho or p);V.add(O(46,wv=a,wi=b,iv=c,ii=d_,ov=e,oi=f))
        # peintures : la première écrite est dessinée en premier
        if fill: 
            f=O(20,fillRule=rule or None);f.add(O(18,color=col(fill,fa)));o.add(f);s.n[name+'.fill']=f.ch[0]
        if stroke:
            t=O(24,thickness=fin(stroke,w),cap=cap,join=1);t.add(O(18,color=col(stroke,sa)));o.add(t);s.n[name+'.stroke']=t;s.n[name+'.scol']=t.ch[0]
            if trim is not None: q=O(47,tstart=trim[0],tend=trim[1],toffset=trim[2] if len(trim)>2 else 0,tmode=1);t.add(q);s.n[name+'.trim']=q
        return o
    def ell(s,name,parent,x,y,rx,ry,fill=None,stroke=None,w=13,fa=1.,**k):
        o=O(3,name=name,x=x,y=y,**k);s.n[parent].add(o);s.n[name]=o;o.add(O(4,pw=rx*2,ph=ry*2))
        if fill: f=O(20);f.add(O(18,color=col(fill,fa)));o.add(f);s.n[name+'.fill']=f.ch[0]
        if stroke: t=O(24,thickness=fin(stroke,w),cap=1,join=1);t.add(O(18,color=col(stroke)));o.add(t);s.n[name+'.stroke']=t
        return o
    def clip(s,node,src): s.n[node].ch.insert(0,O(42,sourceId=s.n[src]));s.n[node].ch[0].par=s.n[node]
    # --- animation : pistes {(noeud,prop):[(t,valeur[,ease])]}
    def anim(s,name,dur,tr,loop=0,speed=1.): s.anims.append((name,dur,tr,loop,speed));return len(s.anims)-1
EASE={'lin':None,'hold':'hold','io':(.45,0,.55,1),'o':(.16,1,.3,1),'os':(.33,1,.68,1),'i':(.55,0,1,.45),'back':(.34,1.56,.64,1),'sine':(.37,0,.63,1),'grav_h':(.33,0,.67,.33),'grav_b':(.33,.67,.67,1)}
PROP=dict(x=13,y=14,r=15,sx=16,sy=17,o=18,w=47,t0=114,t1=115,bx=90,by=91,c=37)
def compile_(arts,sort):
    F=Fic();F.obj(23)
    for A in arts:
        L=[];art=O(1,name=A.name,width=A.w,height=A.h,clipA=False,defSM=0 if A.sm else None);art.id=0;L.append(art);art.add(A.root)
        def walk(o,par):
            o.id=len(L);L.append(o)
            ch=o.ch
            # les dessins du haut de pile d'abord dans le fichier
            dr=[c for c in ch if c.t in(2,3,41)];au=[c for c in ch if c.t not in(2,3,41)]
            for c in au: walk(c,o)
            for c in reversed(dr): walk(c,o)
        for c in art.ch: walk(c,art)
        # interpolateurs
        IP={}
        for n,du,tr,lo,sp in A.anims:
            for ks in tr.values():
                for k in ks:
                    e=k[2] if len(k)>2 else 'io'
                    v=EASE.get(e,e) if isinstance(e,str) else e
                    if v is None or v=='hold' or v in IP: continue
                    q=O(28,x1=v[0],y1=v[1],x2=v[2],y2=v[3]);q.id=len(L);q.par=None;L.append(q);IP[v]=q.id
        for o in L:
            k=dict(o.k)
            if o.t==43: k.update(zip(('sxx','sxy','syx','syy','stx','sty'),A.world(o.ref)))
            if o.t==44: k.update(zip(('txx','txy','tyx','tyy','ttx','tty'),A.world(o.bind)))
            for a,b in list(k.items()):
                if isinstance(b,O): k[a]=b.id
            if o.par is not None: k['parentId']=o.par.id
            F.obj(o.t,**k)
        for n,du,tr,lo,sp in A.anims:
            F.obj(31,aname=n,fps=60,duration=max(1,round(du*60)),speed=sp,loop=lo)
            byo={}
            for (nd,pr),ks in tr.items(): byo.setdefault(nd,[]).append((pr,ks))
            for nd,ps in byo.items():
                o=A.n[nd];F.obj(25,objectId=o.id)
                for pr,ks in ps:
                    if o.t==41 and pr in('x','y'): pr='b'+pr
                    F.obj(26,propertyKey=PROP[pr])
                    for k in ks:
                        e=k[2] if len(k)>2 else 'io';v=EASE.get(e,e) if isinstance(e,str) else e
                        it=1 if v is None else 0 if v=='hold' else 2
                        fr=min(round(k[0]*60),round(du*60))
                        if pr=='c': F.obj(37,frame=fr,interp=it,interpId=IP[v] if it==2 else None,cval=col(*k[1]) if isinstance(k[1],tuple) else col(k[1]))
                        else: F.obj(30,frame=fr,interp=it,interpId=IP[v] if it==2 else None,val=math.radians(k[1]) if pr=='r' else k[1])
        if A.sm: A.sm(F,{n:i for i,(n,*_) in enumerate(A.anims)})
    open(sort,'wb').write(F.bytes());return len(F.bytes())
class SM:
    """machine à états. couches : liste de dict(nom, etats=[anim|None|('mix',entrée,[(v,anim)])], trans=[(de,vers,conds,duree_ms[,fin])]) ; de='*' = n'importe quand"""
    def __init__(s,nom,entrees,couches): s.nom,s.e,s.c=nom,entrees,couches
    def __call__(s,F,A):
        F.obj(53,aname=s.nom);I={}
        for i,(n,t,v) in enumerate(s.e):
            I[n]=(i,t)
            if t=='trigger': F.obj(58,smname=n)
            elif t=='nombre': F.obj(56,smname=n,nval=v)
            else: F.obj(59,smname=n,bval=v)
        for c in s.c:
            F.obj(57,smname=c['nom']);E=c['etats'];idx={e['n']:i+3 for i,e in enumerate(E)}
            def tr(vers,conds,du,fin=None):
                fl=0
                if fin is not None: fl|=4|8
                F.obj(65,stateToId=idx[vers],flags=fl,tdur=du,exitTime=fin if fin is not None else None,tit=1 if du else None)
                for n,*q in conds:
                    i,t=I[n]
                    if t=='trigger': F.obj(68,inputId=i)
                    elif t=='nombre': F.obj(70,inputId=i,op=q[0],cnum=q[1])
                    else: F.obj(71,inputId=i,op=0 if q[0] else 1)
            F.obj(63);tr(c['debut'],[],0)
            F.obj(62)
            for d,v,co,du,*f in c['trans']:
                if d=='*': tr(v,co,du,*(f or []))
            F.obj(64)
            for e in E:
                if e.get('mix'):
                    F.obj(76,bInput=I[e['mix'][0]][0])
                    for v,a in e['mix'][1]: F.obj(75,bAnim=A[a],bVal=v)
                else: F.obj(61,animationId=A[e['a']] if e.get('a') else None)
                for d,v,co,du,*f in c['trans']:
                    if d==e['n']: tr(v,co,du,*(f or []))
