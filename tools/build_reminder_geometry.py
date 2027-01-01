"""Generate the geometric alpha masks and bevels for reminder effects. No source art required."""
import math
import struct
from pathlib import Path

MEDIA = Path(__file__).resolve().parents[1] / "addon/BuffTap/Media/Cards"


def save(name, size, sample):
    height = 64 if name.startswith("FxPanel") else size
    pixels = bytearray(struct.pack("<BBB9xHHBB", 0, 0, 2, size, height, 32, 40))
    for y in range(height):
        for x in range(size):
            r, g, b, alpha = sample((x+.5)/size, (y+.5)/height)
            pixels.extend((int(b), int(g), int(r), round(255*max(0, min(1, alpha)))))
    (MEDIA / (name+".tga")).write_bytes(pixels)


def circle(x, y):
    return math.hypot(x-.5, y-.5)-.4


def prism(x, y, sign):
    # The two masks move in opposite directions. Each cuts alternate slanted panes.
    cell = (x+.12*(y-.5))*10
    if int(math.floor(cell)) % 2 == (sign > 0):
        return 255, 255, 255, 1
    return 255, 255, 255, .5 + sign*(y-.5)*90


def edge(x, y):
    return .5-math.hypot(max(0, abs(x-.5)-.42), max(0, abs(y-.5)-.42))-.42


def panel(aspect, radius):
    def sample(x, y):
        dx = max(0, radius - min(x, 1-x)*aspect)
        dy = max(0, radius - min(y, 1-y))
        return 255, 255, 255, .5+(radius-math.hypot(dx,dy))*120
    return sample


if __name__ == "__main__":
    for shape, aspect in (("Tall", 3.6), ("Normal", 6.1), ("Wide", 9.5), ("Long", 14.5)):
        for suffix, radius in (("", .165), ("Round", .255)):
            save("FxPanel"+shape+suffix, 256, panel(aspect, radius))
    save("FxIris", 256, lambda x,y: (255,255,255,.5+circle(x,y)*160))
    save("FxWave", 256, lambda x,y: (255,255,255,math.exp(-abs(circle(x,y))*210)))
    save("FxPaneUp", 256, lambda x,y: prism(x,y,1))
    save("FxPaneDown", 256, lambda x,y: prism(x,y,-1))
    save("IconClock", 128, lambda x,y: (255,255,255,min(.043-edge(x,y),edge(x,y))*110))
