"""Build original notification-card art into WoW-compatible, straight-alpha TGAs.

Run from any directory: python tools/build_card_assets.py ASSET | --all | --verify
An approved PNG is never modified. No addon or release files other than Cards/*.tga
are written. Private previews and analysis stay in the cards/sheets folder.
"""
from __future__ import annotations
import argparse
import base64
import io
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import sys
from collections import deque

try:
    import numpy as np
    from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps
except ImportError:
    # Use the owner-installed temporary venv, never install packages implicitly.
    venv = Path.home() / "AppData/Local/Temp/BuffTapCardAssets-venv/Scripts/python.exe"
    if venv.is_file() and Path(sys.executable).resolve() != venv.resolve():
        sys.exit(subprocess.call([str(venv), str(Path(__file__).resolve()), *sys.argv[1:]]))
    raise SystemExit("Pillow and NumPy required. Install them in BuffTapCardAssets-venv or your Python environment.")

ROOT = Path(__file__).resolve().parents[1]
CARDS = ROOT / "_curseforge/assets/cards"
APPROVED = CARDS / "approved"
SHEETS = CARDS / "sheets"
OUT = ROOT / "addon/BuffTap/Media/Cards"
BRIEF = ROOT / "_briefs/062-notification-cards"
FRAMES = ("BuffTap", "Classic", "Forever", "Warrior", "Paladin", "Hunter",
          "Rogue", "Priest", "Shaman", "Mage", "Warlock", "Druid")
SCENES = tuple("Scene" + n for n in ("Buff", "Group", "Food", "Elixir", "Flask",
    "Weapon", "Poison", "Cleanse", "Revive", "Helper", "Place", "Camp", "Supply",
    "Nearby", "Thanks", "Wait"))
EFFECTS = {"FxShadowMain": (1024,256), "FxShadowRow": (512,128),
           "FxGlowMain": (1024,256), "FxGlowRow": (512,128), "FxInset": (512,128),
           "FxFade": (256,32), "FxSheen": (128,256), "FxTimer": (128,16),
           "FxIconMask": (128,128)}
ALL_ART = tuple(f + k for f in FRAMES for k in ("Main", "Row")) + SCENES
PILOT = tuple(f + k for f in ("BuffTap", "Forever", "Druid") for k in ("Main","Row")) + (
    "SceneBuff", "SceneFood", "SceneCleanse") + tuple(EFFECTS)
G = {
    "Main": {"size":(1024,256), "body":(96,36,928,220), "icon":(121,61,255,195),
        "text":(280,64,884,192), "slice":(340,680), "crest":790, "left":280,
        "radius":10, "tolerance":6, "overlap":14, "icon_overlap":22, "divider":12, "scale":1.5, "screen":68},
    "Row": {"size":(512,128), "body":(44,26,468,102), "icon":(54,36,110,92),
        "text":(120,38,452,90), "slice":(140,370), "crest":416, "left":120,
        "radius":5, "tolerance":3, "overlap":7, "icon_overlap":11, "divider":6, "scale":3, "screen":30},
}
# Frames with no violet in their design: any magenta tint left inside the art is
# contamination from the key colour, so it is removed everywhere, not only at edges.
NO_VIOLET = ("Hunter",)
R = Image.Resampling.LANCZOS

def geometry(name):
    return G["Main" if name.endswith("Main") else "Row"]

def expected_size(name):
    if name.endswith("Half"):
        w,h=expected_size(name[:-4]); return (w//2,h//2)
    if name in EFFECTS: return EFFECTS[name]
    if name in SCENES: return (512,128)
    return geometry(name)["size"]

def output(name, image):
    if image.mode != "RGBA" or image.size != expected_size(name):
        raise ValueError("unexpected output mode/size")
    OUT.mkdir(parents=True, exist_ok=True)
    # TGA 2, upper-left origin, 8 alpha bits, little-endian BGRA.
    w,h = image.size
    hdr = struct.pack("<BBBHHBHHHHBB", 0,0,2,0,0,0,0,0,w,h,32,0x28)
    tmp = OUT / (name + ".tga.tmp")
    tmp.write_bytes(hdr + image.tobytes("raw","BGRA"))
    tmp.replace(OUT / (name + ".tga"))

def rgba(rgb, alpha):
    a = np.asarray(np.clip(alpha,0,1)*255 + .5, dtype=np.uint8)
    data = np.empty((*a.shape,4),dtype=np.uint8)
    data[:,:,:3] = rgb
    data[:,:,3] = a
    return Image.fromarray(data,"RGBA")

def sdist(x,y,box,r=0):
    l,t,rgt,b = box
    qx = np.abs(x-(l+rgt)/2) - (rgt-l)/2 + r
    qy = np.abs(y-(t+b)/2) - (b-t)/2 + r
    return np.hypot(np.maximum(qx,0),np.maximum(qy,0)) + np.minimum(np.maximum(qx,qy),0)-r

def effect(name):
    w,h=EFFECTS[name]; y,x = np.mgrid[:h,:w].astype(float); x += .5; y += .5
    if name.startswith("FxShadow"):
        g=geometry(name); l,t,r,b=g["body"]
        d=sdist(x,y,(l,t+8,r,b+8),8 if name.endswith("Main") else 4)
        a=.45*np.exp(-.5*(np.maximum(d,0)/(10 if name.endswith("Main") else 5))**2)
        a[d > (35 if name.endswith("Main") else 18)] = 0
        return rgba(0,a)
    if name.startswith("FxGlow"):
        d=sdist(x,y,geometry(name)["body"],8 if name.endswith("Main") else 4)
        out=24 if name.endswith("Main") else 12
        a=np.where(d>=1.5,np.clip(1-(d-1.5)/out,0,1)**2,
            np.where(d<=-1.5,np.clip(1-(-d-1.5)/8,0,1)**2,1))
        return rgba(255,a)
    if name=="FxInset":
        # Black text-well inner shadow, asymmetrical top/left bias.
        a=np.maximum.reduce((.65*np.exp(-y/9),.48*np.exp(-x/12),
            .25*np.exp(-(h-y)/7),.21*np.exp(-(w-x)/9)))
        return rgba(0,a)
    if name=="FxFade":
        a=np.broadcast_to(np.interp(x[0]/w,[0,.15,.45,1],[.92,.92,.8,.15]),(h,w))
        return rgba(0,a)
    if name=="FxSheen":
        # 20 degrees from vertical; softened edges, fading tips.
        offset=x-w/2+(y-h/2)*np.tan(np.radians(20))
        a=.72*np.exp(-.5*(offset/10)**2) * np.sin(np.pi*y/h)**.75
        a[np.abs(offset)>32]=0
        return rgba(255,a)
    if name=="FxTimer":
        d=sdist(x,y,(4,5,124,11),3)
        a=np.where(d<=0,.72+.28*(x/w),.48*np.exp(-.5*(np.maximum(d,0)/1.9)**2))
        a=np.maximum(a,.92*np.exp(-.5*((x-120)/3)**2-.5*((y-8)/2)**2))
        return rgba(255,a)
    if name=="FxIconMask":
        return rgba(255,np.clip(.5-sdist(x,y,(2,2,126,126),9),0,1))
    raise ValueError(name)

def source(name, path=None):
    p=path or APPROVED/(name+".png")
    with Image.open(p) as im:
        w,h=im.size
        if w<1200 or abs(w/h-1.5)>.015:
            raise ValueError(f"{p.name}: needs a 3:2 canvas at least 1200 wide, found {im.size}")
        im=im.convert("RGB")
        return im if im.size==(1536,1024) else im.resize((1536,1024),R)

def chroma(im,everywhere=False):
    rgb=np.asarray(im,dtype=np.float32)
    dist=np.linalg.norm(rgb-np.array([255,0,255],dtype=np.float32),axis=2)
    # Pure/hard magenta removed; feather only the immediate transition to artwork.
    # Generated backgrounds carry faint texture, so start above that noise.
    a=np.clip((dist-60)/(170-60),0,1)
    key=np.array([255,0,255],dtype=np.float32)
    color=np.clip((rgb-(1-a[:,:,None])*key)/np.maximum(a[:,:,None],.001),0,255)
    # Despill: along the cut edge only, magenta tint (red and blue both above
    # green) is pulled out. Interior violet artwork is untouched.
    back=Image.fromarray(((a<.02)*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))
    near=np.asarray(back)>0
    spill=np.maximum(np.minimum(color[:,:,0],color[:,:,2])-color[:,:,1],0)*(near|everywhere)
    color[:,:,0]-=spill; color[:,:,2]-=spill
    return color,a

def band(im,g):
    """Crop the texture band. Ornaments above or below it are shortened to fit
    instead of being cut flat; the card body itself is never moved or scaled."""
    _,a=chroma(im)
    rows=np.flatnonzero(np.count_nonzero(a>.3,axis=1)>=3)
    if not len(rows): raise ValueError("no artwork found")
    out=im.crop((0,320,1536,704)); w=im.width
    body_t=round(320+g["body"][1]*g["scale"]); body_b=round(320+g["body"][3]*g["scale"])
    for over,edge,lo,hi in ((rows[0]<326,body_t,int(rows[0])-3,326),
                            (rows[-1]>698,body_b,int(rows[-1])+4,698)):
        if not over: continue
        ratio=abs(hi-edge)/abs(lo-edge)
        if ratio<.5: raise ValueError(f"ornament reaches y {lo}, too far outside the band to fit")
        if hi<edge:
            part=im.crop((0,lo,w,edge)).resize((w,edge-hi),R)
            out.paste((255,0,255),(0,0,w,hi-320)); out.paste(part,(0,hi-320))
        else:
            part=im.crop((0,edge,w,lo)).resize((w,hi-edge),R)
            out.paste((255,0,255),(0,hi-320,w,384)); out.paste(part,(0,edge-320))
        print(f"NOTE ornament shortened to {ratio:.0%} to fit")
    return out

def premul_resize(color,a,size):
    channels=[Image.fromarray((color[:,:,i]*a).astype(np.float32)).resize(size,R)
              for i in range(3)]
    alpha=np.clip(np.asarray(Image.fromarray(a.astype(np.float32)).resize(size,R)),0,1)
    rgb=np.stack([np.asarray(c) for c in channels],axis=2)
    rgb=np.clip(rgb/np.maximum(alpha[:,:,None],.001),0,255)
    return rgb,alpha

def opening_edges(alpha,g):
    # Work at final resolution. Sample flat midsections, away from rounded
    # corners; crest may interrupt the text well's right edge by design.
    solid=alpha>=.50
    errors=[]
    for key in ("icon","text"):
        l,t,r,b=g[key]; tol=g["tolerance"]
        far=min(r,g["crest"]-tol-1) if key=="text" else r
        def probe(x,y,dx,dy,edge,axis):
            # Start within opening; walk toward painted inner rail.
            while 0<=x<solid.shape[1] and 0<=y<solid.shape[0]:
                if solid[y,x]:
                    hit=x if axis==0 else y
                    # left/top solid sits immediately before opening.
                    boundary=hit+int(dx<0 or dy<0)
                    # Paint may overlap the icon or scene drawn underneath, but a
                    # border set too far out would leave a visible gap.
                    inward=(boundary-edge)*(1 if dx<0 or dy<0 else -1)
                    # The scene is drawn from under the icon divider, so the text
                    # opening may start further left without exposing a gap.
                    outer=g["divider"] if key=="text" and dx<0 else tol
                    if inward>g["icon_overlap" if key=="icon" else "overlap"] or inward<-outer: errors.append(f"{key} edge {edge}: {boundary}")
                    return
                x+=dx; y+=dy
            errors.append(f"{key} missing painted edge {edge}")
        for x in np.linspace(l+(far-l)*.18,far-(far-l)*.18,5,dtype=int):
            probe(x,(t+b)//2,0,-1,t,1); probe(x,(t+b)//2,0,1,b,1)
        for y in np.linspace(t+(b-t)*.25,b-(b-t)*.25,3,dtype=int):
            probe((l+far)//2,y,-1,0,l,0)
            if key=="icon": probe((l+far)//2,y,1,0,r,0)
    if errors: raise ValueError("painted opening edge exceeds tolerance: "+"; ".join(errors[:8]))

def hole_mask(g):
    w,h=g["size"]; yy,xx=np.mgrid[:h,:w].astype(float); xx+=.5; yy+=.5
    inside=np.zeros((h,w),bool)
    # Only the guaranteed-clear core. The magenta key cuts the painted edge itself.
    for (l,t,r,b),o in ((g["icon"],g["icon_overlap"]),(g["text"],g["overlap"])):
        inside |= sdist(xx,yy,(l+o,t+o,r-o,b-o),g["radius"]) <= 0
    # Crests may reach into the text well (beaks, wings, leaves), so past the
    # stretch zone only the key colour decides what is transparent.
    inside[:,g["slice"][1]:]=False
    return inside

def layout(im,g):
    """Measured icon opening (l,t,r,b) and the x where the crest enters the text well."""
    solid=np.asarray(im)[:,:,3]>=128
    il,it,ir,ib=g["icon"]; cx,cy=(il+ir)//2,(it+ib)//2
    l=cx-int(np.argmax(solid[cy,cx::-1]))+1; r=cx+int(np.argmax(solid[cy,cx:]))
    t=cy-int(np.argmax(solid[cy::-1,cx]))+1; b=cy+int(np.argmax(solid[cy:,cx]))
    x0,y0,x1,y1=g["text"]; o=g["overlap"]
    hits=np.flatnonzero(np.count_nonzero(solid[y0+o:y1-o,x0+o:x1],axis=0)>=2)
    return (l,t,r,b),(x0+o+int(hits[0]) if len(hits) else x1)

def extend_transparent(rgb,a):
    # Propagate actual edge colors into fully transparent pixels to avoid dark
    # seams under straight-alpha bilinear filtering. Nearest by Manhattan distance.
    pix=np.asarray(rgb,dtype=np.uint8).copy()
    valid=a>0
    h,w=valid.shape
    edge=valid.copy()
    interior=np.zeros_like(valid)
    interior[1:-1,1:-1]=valid[1:-1,1:-1]&valid[:-2,1:-1]&valid[2:,1:-1]&valid[1:-1,:-2]&valid[1:-1,2:]
    queue=deque(zip(*np.nonzero(edge&~interior)))
    while queue:
        y,x=queue.popleft()
        for yy,xx in ((y-1,x),(y+1,x),(y,x-1),(y,x+1)):
            if 0<=yy<h and 0<=xx<w and not valid[yy,xx]:
                pix[yy,xx]=pix[y,x]; valid[yy,xx]=True; queue.append((yy,xx))
    return pix

def frame(name,path=None):
    g=geometry(name)
    color,a=chroma(band(source(name,path),g),name.startswith(NO_VIOLET))
    rgb,alpha=premul_resize(color,a,g["size"])
    opening_edges(alpha,g)
    alpha[hole_mask(g)]=0
    # Keep a clear outer pixel so filtering never smears art along the texture edge.
    alpha[[0,-1]]=0; alpha[:,[0,-1]]=0
    # Discard invisible (<= 5%) resampling specks, whose colour is unreliable.
    a8=np.clip(np.rint(alpha*255),0,255).astype(np.uint8)
    a8[a8<=12]=0
    rgb=extend_transparent(rgb,a8)
    return Image.fromarray(np.dstack((rgb,a8)),"RGBA")

def half(im):
    """Half-size copy for cards drawn below 60% of the art's real size, where the
    client's own shrinking looks rough."""
    z=np.asarray(im).astype(np.float32); w,h=im.size
    rgb,a=premul_resize(z[:,:,:3],z[:,:,3]/255,(w//2,h//2))
    a8=np.rint(a*255).astype(np.uint8); a8[a8<=12]=0
    return Image.fromarray(np.dstack((extend_transparent(rgb,a8),a8)),"RGBA")

def scene(name,path=None):
    pict=source(name,path).crop((0,350,1536,673)).resize((512,108),R).convert("RGBA")
    canvas=Image.new("RGBA",(512,128))
    canvas.paste(pict,(0,0)); canvas.paste(pict.crop((0,107,512,108)).resize((512,20)),(0,108))
    return canvas

def stretch(im,g,width):
    a,b=g["slice"]; w,h=im.size
    middle=max(1,round((b-a)*width))
    canvas=Image.new("RGBA",(a+middle+w-b,h))
    canvas.paste(im.crop((0,0,a,h)),(0,0))
    canvas.paste(im.crop((a,0,b,h)).resize((middle,h),R),(a,0))
    canvas.paste(im.crop((b,0,w,h)),(a+middle,0))
    return canvas

def font(size,bold=False):
    f=Path(os.environ.get("WINDIR","C:/Windows"))/"Fonts"/("segoeuib.ttf" if bold else "segoeui.ttf")
    return ImageFont.truetype(str(f),size) if f.exists() else ImageFont.load_default(size=size)

def save_stretch(name,im):
    g=geometry(name); SHEETS.mkdir(parents=True,exist_ok=True)
    variants=[(str(round(n*100))+"% middle",stretch(im,g,n)) for n in (.9,1,1.4)]
    canvas=Image.new("RGB",(max(j.width for _,j in variants)+32, sum(j.height+34 for _,j in variants)+16),(37,38,40))
    d=ImageDraw.Draw(canvas); y=12
    for label,j in variants:
        d.text((16,y),label,font=font(16),fill="white"); y+=25
        canvas.paste(j,(16,y),j); y+=j.height+9
    canvas.save(SHEETS/(name+"-stretch.png"))

def content_checks(name,im,check_source=True):
    problems=[]; z=np.asarray(im); a=z[:,:,3]
    if im.size!=expected_size(name): return ["wrong pixel size"]
    if name in SCENES:
        if np.any(a!=255): problems.append("scene alpha not fully opaque")
        if not np.all(z[108:]==z[107:108]): problems.append("scene bottom rows not extended")
        lum=z[:108,:int(.45*512),:3].astype(float) @ np.array([.2126,.7152,.0722])
        if lum.mean()/255>=.16: problems.append(f"left 45% brightness {lum.mean()/255:.1%} >= 16%")
    elif name not in EFFECTS:
        g=geometry(name)
        if np.any(a[hole_mask(g)]): problems.append("opening is not fully transparent")
        if np.any(a[0]) or np.any(a[-1]) or np.any(a[:,0]) or np.any(a[:,-1]):
            problems.append("paint touches texture border")
        rgb=z[:,:,:3].astype(float)
        dist=np.linalg.norm(rgb-np.array([255,0,255]),axis=2)
        if np.any((a>8)&(dist<75)): problems.append("visible magenta fringe")
        if layout(im,g)[1]<g["slice"][1]: problems.append("crest reaches into the stretch zone")
        if name.endswith("Main"):
            # The crest must break at least one body boundary by 8 px, without
            # counting isolated low-alpha pixels. Left ornaments are optional.
            l,t,r,b=g["body"]; sl=a>96
            yy,xx=np.mgrid[:a.shape[0],:a.shape[1]]
            outside=(yy<=t-8)|(yy>=b+7)|(xx<=l-8)|(xx>=r+7)
            if np.count_nonzero(sl&outside&(xx>=g["crest"]))<8:
                problems.append("crest does not break outline >=8 px")
        if check_source:
            try:
                # Recheck source geometry, including raw pre-mask painted edges.
                c,aa=chroma(band(source(name),g))
                _,aa=premul_resize(c,aa,g["size"]); opening_edges(aa,g)
            except (OSError,ValueError) as e: problems.append(str(e))
        if not (SHEETS/(name+"-stretch.png")).is_file():
            problems.append("stretch test sheet missing")
    elif name in ("FxShadowMain","FxShadowRow"):
        if np.max(a)>115 or np.max(a)<113: problems.append("shadow opacity not 45%")
        if np.any(z[:,:,:3]): problems.append("shadow is not black")
    elif name in ("FxFade","FxInset"):
        if np.any(z[:,:,:3]): problems.append("effect must be black")
    elif np.any(z[:,:,:3]!=255):
        problems.append("effect is not white")
    return problems

def build(name):
    if name in EFFECTS: im=effect(name)
    elif name in SCENES: im=scene(name)
    else:
        im=frame(name); save_stretch(name,im)
    problems=content_checks(name,im,check_source=False)
    if problems: raise ValueError("; ".join(problems))
    output(name,im)
    if name in ALL_ART and name not in SCENES: output(name+"Half",half(im))

def scope():
    # Pilot files cannot disappear from verification. Later phases expand the
    # verified set only when their approved input exists; no phantom assets.
    return tuple(dict.fromkeys(PILOT+tuple(n for n in ALL_ART if (APPROVED/(n+".png")).is_file())))

def verify():
    names=scope(); fail=0
    print("Path | Pixel size | Bytes | Result")
    print("--- | --- | ---: | ---")
    for name in names:
        path=OUT/(name+".tga")
        dim="-"; count=0; problems=[]
        if not path.is_file(): problems=["missing game texture"]
        else:
            count=path.stat().st_size
            try:
                data=path.read_bytes(); hdr=struct.unpack("<BBBHHBHHHHBB",data[:18])
                w,h=hdr[8],hdr[9]; dim=f"{w} x {h}"
                if hdr[:3]!=(0,0,2) or hdr[10]!=32 or hdr[11]&15!=8: problems.append("not 32-bit uncompressed TGA type 2 with 8 alpha bits")
                if count!=18+w*h*4: problems.append("incorrect payload size")
                with Image.open(path) as im:
                    im=im.convert("RGBA"); problems+=content_checks(name,im)
                if name in ALL_ART and name not in SCENES:
                    small=OUT/(name+"Half.tga")
                    if not small.is_file(): problems.append("half-size copy missing")
                    else:
                        with Image.open(small) as sm:
                            if not np.array_equal(np.asarray(sm.convert("RGBA")),np.asarray(half(im))): problems.append("half-size copy is stale")
            except (OSError,ValueError,struct.error) as e: problems.append(str(e))
        fail+=bool(problems)
        print(f"{path.relative_to(ROOT).as_posix()} | {dim} | {count} | "+("FAIL: "+"; ".join(problems) if problems else "PASS"))
    print(f"{len(names)-fail} PASS / {fail} FAIL")
    return int(bool(fail))

def main():
    p=argparse.ArgumentParser(description=__doc__)
    g=p.add_mutually_exclusive_group(required=True)
    g.add_argument("asset",nargs="?",choices=ALL_ART+tuple(EFFECTS))
    g.add_argument("--all",action="store_true")
    g.add_argument("--verify",action="store_true")
    g.add_argument("--effects",action="store_true",help="build the nine deterministic shared effects only")
    opt=p.parse_args()
    if opt.verify: return verify()
    names=tuple(EFFECTS) if opt.effects else scope() if opt.all else (opt.asset,)
    fail=0
    for name in names:
        try: build(name); print(f"PASS {name}: {expected_size(name)}")
        except (OSError,ValueError) as e: print(f"FAIL {name}: {e}",file=sys.stderr); fail+=1
    return int(bool(fail))

if __name__=="__main__":
    raise SystemExit(main())
