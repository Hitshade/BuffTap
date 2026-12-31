"""Draw the light, particles and dissolve pattern of the cast animation on cards.

python tools/build_card_magic.py [OUTPUT_FOLDER]   default: addon/BuffTap/Media/Cards
Everything is computed from a fixed seed, so the result is always the same.
All textures are white with alpha and get their color in the game.
"""
from pathlib import Path
import struct, sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
rng = np.random.default_rng(1372)
smooth = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))

def noise(w, h, cx, cy, octaves=4, gain=.5):
    """Soft cloud noise between -1 and 1, cx by cy cells."""
    out = np.zeros((h, w)); amp = 1; total = 0
    for o in range(octaves):
        gx, gy = int(np.ceil(cx*2**o))+3, int(np.ceil(cy*2**o))+3
        g = Image.fromarray(rng.uniform(-1, 1, (gy, gx)).astype(np.float32))
        box = (1, 1, 1+cx*2**o, 1+cy*2**o)
        out += amp*np.asarray(g.resize((w, h), Image.Resampling.BICUBIC, box=box)); total += amp; amp *= gain
    return out/np.abs(out).max()

def blur(a, size):
    r = int(size*3); k = np.exp(-.5*(np.arange(-r, r+1)/size)**2); k /= k.sum()
    for axis in (0, 1): a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r), k, "valid"), axis, a)
    return a

def sample(a, x, y):
    h, w = a.shape; x = np.clip(x, 0, w-1.001); y = np.clip(y, 0, h-1.001)
    i, j = x.astype(int), y.astype(int); fx, fy = x-i, y-j
    return (a[j, i]*(1-fx)+a[j, i+1]*fx)*(1-fy)+(a[j+1, i]*(1-fx)+a[j+1, i+1]*fx)*fy

# ---- The dissolve. Two burn edges that drift against each other; the card is only there where both
# still leave it. The glow is cut from the same field as its edge, so the two always match. ----
# q runs from -1.5 to 1.5 across the moving zone. Above 0 the card is still there.
FW, FH = 1536, 768
yy, xx = np.mgrid[:FH, :FW].astype(float)
q = (xx+.5)/FW*3-1.5
def burn(seed, cells, bite, rows=.45, fine=.09, detail=5):
    global rng
    rng = np.random.default_rng(seed)
    warp, lift = noise(FW, FH, 7, 4, 2), noise(FW, FH, 7, 4, 2)
    swirl = sample(noise(FW, FH, cells, cells*rows, detail, .55), xx+warp*70, yy+lift*60)
    # The unevenness fades out towards both sides, so nothing is cut off there.
    return q + (bite*swirl + fine*noise(FW, FH, 60, 30, 2))*smooth(1.42, .80, np.abs(q))
HEIGHT = ((yy+.5)/FH-.5)*1.6*2  # -1 to 1 is the card's own height
def comet(seed, bow):
    # The middle runs ahead and the sides sweep back, with fine streaks along the way.
    global rng
    rng = np.random.default_rng(seed)
    f = q + bow*np.minimum(HEIGHT**2, 1.35) - .22
    return f + (.13*noise(FW, FH, 4, 9, 2)+.035*noise(FW, FH, 14, 40, 2))*smooth(1.42, .80, np.abs(q))

def fire(seed):
    global rng
    f = burn(seed, 13, .55, .55, .10)
    holes = sample(noise(FW, FH, 15, 8, 4), xx+60*noise(FW, FH, 11, 6, 3), yy+30*noise(FW, FH, 11, 6, 3))
    return f-1.9*np.clip(holes-.22, 0, .8)*smooth(-.4, .1, q)*smooth(.95, .35, q)

# A and B: the vortex. C and D: wildfire, which also opens holes ahead of itself. E and F: the comet, a rounded head with a fine tail.
FIELD = {"A": burn(1372, 16, .70), "B": burn(77, 21, .62),
         "C": fire(5), "D": fire(31),
         "E": comet(8, .80), "F": comet(19, .62)}

def dissolve(which):
    # The zone is ZONE of the texture; left of it all gone, right of it all there.
    w, h, zone = 1024, 256, .205
    u = ((np.arange(w)+.5)/w-.5)/zone*2
    y, x = np.mgrid[:h, :w].astype(float)
    f = np.where(np.abs(u)[None] < 1.49, sample(FIELD[which], (u[None]+1.5)/3*FW-.5+0*x, (y+.5)*FH/h-.5), np.sign(u)[None]*9)
    return smooth(-.05, .05, f)

def rim(which, core):
    f = FIELD[which]
    if core: a = np.exp(-(f/.036)**2)+.30*np.exp(-(f/.10)**2)
    else: a = .75*np.exp(-np.where(f < 0, -f/.17, f/.09))+.25*np.exp(-(f/.07)**2)
    if which in "CD":
        # A glowing coal line with a short warm glow. The flames themselves are FxFire.
        if core: a = (np.exp(-(f/.040)**2)+.40*np.exp(-np.where(f > 0, f/.09, -f/.03)))*(.45+.75*np.clip(.5+noise(FW, FH, 22, 12, 3), 0, 1))*smooth(.95, .25, q)
        else: a = np.exp(-np.where(f < 0, -f/.16, f/.16))
    if which in "EF":
        # The head glows brightest in the middle; hair-thin streaks stream back and close in on the centre.
        back = np.clip(-f, 0, 2); hair = noise(FW, FH, 3, 44, 3); hair = np.clip(.25+1.15*hair, 0, 1)**1.6
        lane = np.exp(-(HEIGHT/(1.05-.45*np.minimum(back, 1)))**2)
        head = np.exp(-(HEIGHT/.75)**2)
        if core: a = np.exp(-(f/.045)**2)*(.35+.65*head)+.75*hair*lane*np.exp(-back/.20)*(f < 0)
        else: a = np.exp(-np.where(f < 0, back/.12, f/.07))*(.40+.60*head)+hair*lane*np.exp(-back/.48)*(f < 0)
    a = a*(.78+.32*noise(FW, FH, 40, 20, 2))*smooth(1.45, .70, np.abs(q))
    return np.asarray(Image.fromarray(np.clip(a, 0, 1).astype(np.float32)).resize((512, 256), Image.Resampling.LANCZOS))

def streak():
    # A tiny comet: bright head on the right, tail thinning out to the left.
    w, h = 128, 32; y, x = np.mgrid[:h, :w].astype(float); u, v = (x+.5)/w, ((y+.5)/h-.5)*2
    tail = np.clip(u/.86, 0, 1); wide = .10+.34*tail**1.5
    a = tail**2.2*np.exp(-(v/wide)**2)*smooth(.97, .84, u)
    return np.clip(a+.9*np.exp(-(((u-.86)/.045)**2+(v/.26)**2)), 0, 1)*smooth(1, .8, np.abs(v))

def around(field, turns, out):
    # Reads a seamless picture around a circle.
    n = field.shape[0]; x, y = (turns*n) % n, (out*n) % n; x0, y0 = x.astype(int) % n, y.astype(int) % n; fx, fy = x-np.floor(x), y-np.floor(y)
    x1, y1 = (x0+1) % n, (y0+1) % n
    return (field[y0, x0]*(1-fx)+field[y0, x1]*fx)*(1-fy)+(field[y1, x0]*(1-fx)+field[y1, x1]*fx)*fy

def whirl(part):
    # The maelstrom, seen from above. Three pieces that spin at their own speeds in the game:
    # "arms" wide outer arms, "eye" the fast bright middle, "maw" the mask that shreds the card.
    # The mask is much larger than the hole in it, so it always covers the whole card.
    n = 512 if part == "maw" else 256
    y, x = (np.mgrid[:n, :n]+.5)/n*2-1
    if part == "maw": x, y = x/.184, y/.184
    d = np.hypot(x, y)+1e-6; a = np.arctan2(y, x); l = np.log(d+.05)
    grain, cloud = loop_noise(21, 256, 5, 16), loop_noise(22, 256, 4, 4)
    wind = {"arms": 2.1, "eye": 1.5, "maw": 1.9}[part]; turn = (a+wind*l)/(2*np.pi)
    fine = around(grain, turn*2, d*.9); soft_ = around(cloud, turn, d*.5)
    if part == "arms":
        arms = (.5+.5*np.cos(3*2*np.pi*turn+.9*soft_))**2.6
        out = (arms*(.42+.50*np.clip(fine, -.8, 2))+.16*np.clip(fine-.9, 0, 2))*smooth(.98, .50, d)*smooth(.10, .38, d)
        return np.clip(out*1.25, 0, 1)
    if part == "eye":
        arms = (.5+.5*np.cos(2*2*np.pi*turn+.7*soft_))**1.7
        ring = np.exp(-((d-.30)/.13)**2)
        out = (arms*(.60+.40*np.clip(fine, -1, 2))*smooth(.95, .30, d)+.55*ring*(.7+.3*fine))*smooth(.07, .24, d)
        return np.clip(out*1.15, 0, 1)
    arms = .5+.5*np.cos(3*2*np.pi*turn+.8*soft_)
    hole = smooth(.42, .30, d+.03*fine)
    bite = smooth(.42, .62, arms*(1.30-.95*d)+.05*fine)*smooth(.92, .70, d)
    return 1-np.clip(np.maximum(hole, bite), 0, 1)

def arc(seed):
    # A forked lightning bolt from left to right. The game swaps between three of them while it flickers.
    w, h, up = 256, 64, 2; r = np.random.default_rng(seed); y, x = np.mgrid[:h*up, :w*up].astype(float)/up; out = np.zeros((h*up, w*up))
    def path(a, b, rough, depth):
        pts = [np.array(a, float), np.array(b, float)]
        for _ in range(depth):
            new = [pts[0]]
            for s, e in zip(pts, pts[1:]):
                mid = (s+e)/2+np.array([r.uniform(-.3, .3)*rough*.5, r.uniform(-1, 1)*rough]); mid[1] = np.clip(mid[1], 8, h-8); new += [mid, e]
            pts = new; rough *= .56
        return pts
    def paint(pts, wide, power):
        nonlocal out
        for k, (s, e) in enumerate(zip(pts, pts[1:])):
            g = k/len(pts); size = wide*(1-.65*g); v = e-s; u = np.clip(((x-s[0])*v[0]+(y-s[1])*v[1])/max(v@v, 1e-6), 0, 1)
            d = np.hypot(x-s[0]-u*v[0], y-s[1]-u*v[1])
            out = np.maximum(out, power*(1-.45*g)*np.clip(np.exp(-(d/size)**2)+.30*np.exp(-d/(size*3)), 0, 1))
    main = path((5, h/2), (w-6, h/2+r.uniform(-8, 8)), 17, 6); paint(main, 1.35, 1)
    for _ in range(4):
        k = int(r.integers(8, len(main)-14)); s = main[k]; paint(path(s, (min(s[0]+r.uniform(30, 70), w-6), np.clip(s[1]+r.choice([-1, 1])*r.uniform(12, 24), 8, h-8)), 7, 4), .85, .62)
    out = out.reshape(h, up, w, up).mean((1, 3)); y = np.arange(h)[:, None]
    x = np.arange(w)[None, :]; return np.clip(out, 0, 1)*smooth(0, 5, y)*smooth(h-1, h-6, y)*smooth(0, 16, x)*smooth(w-1, w-9, x)  # no straight cut at any side

def char(which):
    # The part of the card next to the burn turns black, unevenly.
    f = FIELD[which]; a = np.exp(-(np.clip(f-.02, 0, 9)/.24)**1.5)*(.86+.30*noise(FW, FH, 46, 24, 3))*(f > -.2)*smooth(1.5, 1.2, np.abs(q))
    return np.asarray(Image.fromarray(np.clip(a, 0, 1).astype(np.float32)).resize((512, 256), Image.Resampling.LANCZOS))

def loop_noise(seed, size, cx, cy):
    # Repeats without a seam in both directions, so the flames can loop.
    r = np.random.default_rng(seed); fy = np.fft.fftfreq(size)[:, None]*size; fx = np.fft.fftfreq(size)[None]*size
    n = np.fft.ifft2(np.fft.fft2(r.standard_normal((size, size)))*np.exp(-(fx/cx)**2-(fy/cy)**2)).real
    return n/n.std()

def fire_frames():
    # Sixteen frames of one flame that loops, four by four. The base is at the bottom.
    n, k = 128, 16; sheet = np.zeros((n*4, n*4)); a, b, c = loop_noise(3, n, 3, 3), loop_noise(4, n, 6, 5), loop_noise(6, n, 12, 7)
    y, x = np.mgrid[:n, :n].astype(float); u = ((x+.5)/n-.5)*2; v = 1-(y+.5)/n
    for i in range(k):
        up = lambda m, times: np.roll(m, -int(round(n*times*i/k)), 0)
        s1, s2, s3 = up(a, 1), up(b, 2), up(c, 2)
        bend = (.13*s1+.09*s2)*v**.8
        wide = .66*np.clip(1-v*1.06, 0, 1)**.72*smooth(-.04, .16, v)+.02
        d = np.abs(u+bend+.42*v)/wide  # leaning back, away from where the fire is going
        body = 1.05-d+(.25*s2+.19*s3)*(.15+v)-.45*np.clip(v-.5, 0, 1)
        out = smooth(0, .55, body)*(.55+.45*smooth(.2, 1.1, body))*smooth(0, .10, v)*smooth(1, .90, v)*smooth(1, .85, np.abs(u))
        sheet[(i//4)*n:(i//4+1)*n, (i % 4)*n:(i % 4+1)*n] = out
    return np.clip(sheet, 0, 1)

def soft():
    # Keeps the glow inside the card without a visible straight cut.
    y, x = np.mgrid[:64, :64].astype(float); e = np.minimum(np.minimum(x, 63-x)*2, np.minimum(y, 63-y))/63
    return smooth(0, .11, e)

def wisps(strands, thick, seed):
    # Silky strands for the trail. Whole waves only, so the picture repeats without a seam. Every strand
    # swells and thins out along its way. Three pictures, because each part of the trail lives longer.
    r = np.random.default_rng(seed); w, h = 1024, 256; y, x = np.mgrid[:h, :w].astype(float); u, v = (x+.5)/w, (y+.5)/h; a = np.zeros((h, w))
    wave = lambda n, p: np.sin(2*np.pi*(n*u+p))
    flow = .10*wave(1, .10)+.045*wave(2, .35)
    for k in range(strands):
        s = (k+.5)/strands-.5
        d = v-(.5+flow+s*.50*(.55+.45*wave(1, r.uniform()))+.05*wave(2, r.uniform())+.018*wave(3, r.uniform()))
        swell = (.5+.5*wave(int(r.integers(1, 3)), r.uniform()))**1.3; size = thick*(.45+.75*swell)
        a += (.12+.88*swell)*(np.exp(-(d/size)**2)+.20*np.exp(-np.where(d*(1 if k % 2 else -1) > 0, np.abs(d)/.06, np.abs(d)/.012)))
    return np.clip(a, 0, 1)*smooth(0, .12, v)*smooth(1, .88, v)

# ---- Particles ----
N = 128
def grid(): y, x = np.mgrid[:N, :N].astype(float); return (x+.5)/N*2-1, (y+.5)/N*2-1
def fade(a): x, y = grid(); return np.clip(a, 0, 1)*smooth(1, .86, np.maximum(np.abs(x), np.abs(y)))
def halo(a, *layers):
    a = np.clip(a, 0, 1); out = a+0
    for size, k in layers: out = out+k*blur(a, size)
    return fade(out)
def mote():
    x, y = grid(); r = np.hypot(x, y); return fade(np.exp(-(r/.13)**2)+.42*np.exp(-(r/.30)**2)+.12*np.exp(-(r/.52)**2))
def glint():
    x, y = grid(); r = np.hypot(x, y); s = lambda a, b, L: np.exp(-np.abs(a)/.018)*np.clip(1-np.abs(b)/L, 0, 1)**1.8
    d = (x+y)/2**.5, (x-y)/2**.5
    return fade(np.exp(-(r/.085)**2)+s(x, y, .92)+s(y, x, .92)+.45*(s(d[0], d[1], .42)+s(d[1], d[0], .42))+.2*np.exp(-(r/.28)**2))
def ember():
    x, y = grid(); w = .10+.10*np.clip((y+.7)/1.4, 0, 1)
    a = np.exp(-(x/w)**2)*smooth(-.8, -.1, y)*smooth(.62, .30, y); return halo(a, (7, .55))
def draw(fn, k=6):
    im = Image.new("L", (N*k, N*k)); fn(ImageDraw.Draw(im), lambda p: [((a+1)/2*N*k, (b+1)/2*N*k) for a, b in p])
    return np.asarray(im.resize((N, N), Image.Resampling.LANCZOS), dtype=np.float32)/255
def shard():
    def f(d, P):
        top, bot, l, r, m = (.04, -.80), (-.05, .74), (-.27, -.12), (.30, -.22), (.03, -.02)
        for poly, v in (((top, l, m), 215), ((top, m, r), 120), ((l, bot, m), 95), ((m, bot, r), 165)): d.polygon(P(poly), fill=v)
        d.line(P((top, r, bot, l, top)), fill=255, width=13, joint="curve"); d.line(P((top, m, bot)), fill=235, width=9)
    return halo(draw(f), (5, .45))
def blade(width, bend, power=1.0, n=80):
    t = np.linspace(0, 1, n); cy = .80-1.60*t; cx = bend*np.sin(t*np.pi*.9)-bend*.4
    return t, cx, cy, width*np.sin(np.pi*t**power)
def leaf():
    t, cx, cy, w = blade(.36, .16, .82)
    def f(d, P):
        d.polygon(P(list(zip(cx-w, cy))+list(zip((cx+w)[::-1], cy[::-1]))), fill=112)
        d.line(P(list(zip(cx-w, cy))), fill=235, width=12); d.line(P(list(zip(cx+w, cy))), fill=205, width=9); d.line(P(list(zip(cx, cy))+[(cx[-1], cy[-1]-.05)]), fill=255, width=13)
        for i in range(14, 66, 10):
            for s in (-1, 1): d.line(P(((cx[i], cy[i]), (cx[min(79, i+9)]+s*w[min(79, i+9)]*.86, cy[min(79, i+9)]-.03))), fill=205, width=6)
    return halo(draw(f), (5, .40))
def feather():
    t, cx, cy, w = blade(.23, .20, .74)
    def f(d, P):
        d.polygon(P(list(zip(cx-w, cy))+list(zip((cx+w*.75)[::-1], cy[::-1]))), fill=70)
        for i in range(10, 78, 2):
            for s, k in ((-1, 1), (1, .75)): j = min(79, i+7); d.line(P(((cx[i], cy[i]), (cx[j]+s*w[j]*k, cy[j]-.02))), fill=185 if i % 6 else 60, width=6)
        d.line(P(list(zip(cx, cy))), fill=255, width=11)
    return halo(draw(f), (5, .45))
def flame():
    # A curling tongue: wide and bright below, a hooked tip above.
    t = np.linspace(0, 1, 90); cy = .66-1.42*t; cx = .20*np.sin(t*4.4)*(.25+t); w = .30*np.sin(np.pi*np.clip(t*.93+.07, 0, 1))**.8*(1-t)**.75
    def f(d, P):
        for k, v in ((1, 80), (.72, 135), (.42, 215), (.18, 255)):
            u = t*(1-.30*(1-k)); y = .66-.10*(1-k)-1.42*u; d.polygon(P(list(zip(cx-w*k*1.35, y))+list(zip((cx+w*k*1.35)[::-1], y[::-1]))), fill=v)
    a = blur(draw(f), 1.6); return halo(a, (8, .55))
def bolt():
    p = ((-.10, -.84), (.13, -.42), (-.13, -.22), (.17, .16), (-.06, .30), (.09, .82)); q2 = ((.17, .16), (.40, .34), (.34, .56)); q3 = ((-.13, -.22), (-.38, -.06))
    def f(d, P): d.line(P(p), fill=255, width=26, joint="curve"); d.line(P(q2), fill=190, width=14, joint="curve"); d.line(P(q3), fill=170, width=12, joint="curve")
    x, y = grid(); return halo(draw(f)*smooth(.95, .45, np.abs(y)), (3, .7), (9, .8))
def mist():
    x, y = grid(); r = np.hypot(x, y); n = noise(N, N, 3, 3, 4); a = np.arctan2(y, x)
    s = .5+.5*np.sin(a*2+r*7+n*3.2); return fade(np.exp(-(r/.48)**2)*(.25+.75*s)*(.75+.35*n))

TEXTURES = {**{name+k: (lambda k=k, make=make: make(k)) for k in "ABCDEF" for name, make in
               (("FxBurn", dissolve), ("FxHalo", lambda k: rim(k, False)), ("FxCore", lambda k: rim(k, True)))},
            "FxCharC": lambda: char("C"), "FxCharD": lambda: char("D"), "FxFire": fire_frames, "FxSoft": soft, "FxStreak": streak, "FxArcA": lambda: arc(3), "FxArcB": lambda: arc(12), "FxArcC": lambda: arc(27), "FxArms": lambda: whirl("arms"), "FxEye": lambda: whirl("eye"), "FxMaw": lambda: whirl("maw"),
            "FxTrailLong": lambda: wisps(5, .0060, 11), "FxTrailMid": lambda: wisps(4, .0085, 12), "FxTrailShort": lambda: wisps(5, .0110, 13),
            "FxMote": mote, "FxGlint": glint, "FxEmber": ember, "FxShard": shard, "FxLeaf": leaf, "FxFeather": feather,
            "FxFlame": flame, "FxBolt": bolt, "FxMist": mist}

MASKS = ("FxBurn", "FxMaw", "FxSoft")

def main():
    """build_card_magic.py [--png FOLDER] [name ...]: without names, everything is drawn."""
    args = sys.argv[1:]; png = None
    if args[:1] == ["--png"]: png, args = Path(args[1]), args[2:]
    out = png or ROOT/"addon/BuffTap/Media/Cards"; out.mkdir(parents=True, exist_ok=True)
    for name in args or TEXTURES:
        a = np.rint(np.clip(TEXTURES[name](), 0, 1)*255).astype(np.uint8); h, w = a.shape
        # White with transparency. Masks carry the same picture in every channel.
        c = a if name.startswith(MASKS) else np.full_like(a, 255)
        z = np.dstack([c, c, c, a])
        if png: Image.fromarray(z, "RGBA").save(out/(name+".png"))
        else: (out/(name+".tga")).write_bytes(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 0x28)+z.tobytes())
        print(name, (w, h))

if __name__ == "__main__":
    main()
