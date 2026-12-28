import base64,io
from PIL import Image
from playwright.sync_api import sync_playwright
JS=open('node_modules/@rive-app/canvas-single/rive.js').read()
def snaps(L):
    "L : (fichier, artboard, [(anim,t)], largeur, hauteur) -> images RGBA"
    R=[]
    with sync_playwright() as pw:
        b=pw.chromium.launch();pg=b.new_page();pg.set_content('<script>'+JS+'</script>')
        F={}
        for f,*_ in L:
            if f not in F: F[f]=base64.b64encode(open(''+f,'rb').read()).decode();pg.evaluate("([k,s])=>{window.B=window.B||{};B[k]=Uint8Array.from(atob(s),c=>c.charCodeAt(0)).buffer}",[f,F[f]])
        L=[L[0]]+list(L)
        for f,ab,an,w,h in L:
            u=pg.evaluate("""([f,ab,an,w,h])=>new Promise(res=>{const c=document.createElement('canvas');c.width=w;c.height=h;const r=new rive.Rive({buffer:B[f].slice(0),canvas:c,artboard:ab,animations:an.map(a=>a[0]),autoplay:false,onLoad:()=>{an.forEach(a=>r.scrub(a[0],a[1]));setTimeout(()=>{r.drawFrame();setTimeout(()=>{const d=c.toDataURL();r.cleanup();res(d)},40)},40)}})})""",[f,ab,[list(a) for a in an],w,h])
            R.append(Image.open(io.BytesIO(base64.b64decode(u.split(',')[1]))).convert('RGBA'))
        b.close()
    return R[1:]
