"""rend des images d'un .riv avec le vrai lecteur Rive : voir.py fichier artboard sortie 'anim@t' ..."""
import sys,base64,json
from playwright.sync_api import sync_playwright
def rendre(riv,cas,sortie,cols=4,w=400,h=475,fond='#cfe0ff',sm=None):
    b=base64.b64encode(open(riv,'rb').read()).decode();js=open('node_modules/@rive-app/canvas-single/rive.js').read()
    H=f'''<body style="margin:0;background:{fond}"><div id=g style="display:grid;grid-template-columns:repeat({cols},{w}px)"></div><script>{js}</script><script>
const raw=Uint8Array.from(atob("{b}"),c=>c.charCodeAt(0)).buffer;window.err=[];
async function go(cas){{for(const [ab,an,t,lab] of cas){{const d=document.createElement('div');d.style.cssText='position:relative;font:14px sans-serif';const c=document.createElement('canvas');c.width={w*2};c.height={h*2};c.style.cssText='width:{w}px;height:{h}px;display:block';d.append(c);d.insertAdjacentHTML('beforeend','<b style="position:absolute;left:8px;top:6px">'+(lab||an+' '+t)+'</b>');g.append(d);
await new Promise(res=>{{const names=an?an.split('+'):undefined;const r=new rive.Rive({{buffer:raw.slice(0),canvas:c,artboard:ab,animations:names,autoplay:false,onLoad:()=>{{try{{if(names){{names.forEach((n,i)=>r.scrub(n,n=='zero'||(names.length>1&&i==0)?0:t))}}setTimeout(()=>{{r.drawFrame&&r.drawFrame();setTimeout(res,60)}},60)}}catch(e){{err.push(''+e);res()}}}},onLoadError:e=>{{err.push(ab+':'+JSON.stringify(e.data));res()}}}});}})}}}}
</script>'''
    open('/tmp/t/voir.html','w').write(H)
    with sync_playwright() as pw:
        br=pw.chromium.launch();rows=-(-len(cas)//cols);pg=br.new_page(viewport={'width':w*cols,'height':h*rows});L=[]
        pg.on('console',lambda m:L.append(m.text));pg.goto('file:///tmp/t/voir.html');pg.evaluate('c=>go(c)',cas);pg.wait_for_timeout(300);pg.screenshot(path=sortie);print(pg.evaluate('err'),L[:6]);br.close()
if __name__=='__main__':
    ab=sys.argv[2];cas=[[ab,a.split('@')[0],float(a.split('@')[1])] for a in sys.argv[4:]] or [[ab,'',0]];rendre(sys.argv[1],cas,sys.argv[3],cols=min(4,len(cas)))
