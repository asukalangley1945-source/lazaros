# Gera os retratos (80x80 pixels) usados na caixa de diálogo: spr_<id>_retrato.png
# Uso: python3 gerar_retratos.py [pasta_de_saida]   (padrão: ../retratos)
# No GameMaker, importe cada PNG como sprite com o mesmo nome do arquivo (sem .png).
import sys, os, math
from PIL import Image

N = 80
OUT = (34, 20, 16)
BAYER = [[0, 2], [3, 1]]

def clamp(v, a, b): return max(a, min(b, v))
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
def shade(c, f):
    if f < 1: return mix(tuple(int(x * f) for x in c), (44, 30, 78), (1 - f) * 0.35)
    return mix(tuple(clamp(int(x * f), 0, 255) for x in c), (255, 236, 196), (f - 1) * 0.4)
# contraste de cada retrato: a vizinha (o exemplo) fica com o ramp original
RAMP_FS = (0.52, 0.74, 1.0, 1.18, 1.36)
def ramp(c): return [shade(c, f) for f in RAMP_FS]

class Cv:
    def __init__(s): s.p = [[None] * N for _ in range(N)]
    def put(s, x, y, c):
        if 0 <= x < N and 0 <= y < N: s.p[y][x] = c
    def get(s, x, y): return s.p[y][x] if 0 <= x < N and 0 <= y < N else None

    def blob(s, cx, cy, rx, ry, col, rxf=None, keep=None, light=(-0.55, -0.62), lv=5, amp=0.32):
        R = ramp(col); lx, ly = light; lz = math.sqrt(max(0.01, 1 - lx * lx - ly * ly))
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                dy = (y + 0.5 - cy) / ry
                e = rx * (rxf(dy) if rxf else 1)
                dx = (x + 0.5 - cx) / e
                d2 = dx * dx + dy * dy
                if d2 > 1: continue
                if keep and not keep(x, y): continue
                I = dx * lx + dy * ly + math.sqrt(1 - d2) * lz
                t = (I + 0.2) / 1.2 * lv + (BAYER[y % 2][x % 2] / 4 - 0.375) * amp
                s.put(x, y, R[clamp(int(t), 0, lv - 1)])

    def poly(s, pts, col, lo=0.8, hi=1.12):
        ys = [p[1] for p in pts]; n = len(pts)
        for y in range(min(ys), max(ys) + 1):
            xs = []
            for i in range(n):
                (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
                if y0 == y1: continue
                if min(y0, y1) <= y + 0.5 < max(y0, y1):
                    xs.append(x0 + (y + 0.5 - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for k in range(0, len(xs) - 1, 2):
                a, b = int(math.floor(xs[k] + 0.5)), int(math.floor(xs[k + 1] - 0.5))
                for x in range(a, b + 1):
                    f = hi if x == a else (lo if x == b else 1.0)
                    s.put(x, y, shade(col, f))

    def rect(s, x0, y0, x1, y1, col):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): s.put(x, y, col)

    def line(s, x0, y0, x1, y1, col):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            s.put(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), col)

def jaw(dy): return 1 - 0.30 * max(0, dy) ** 2.2        # cabeça afina em direção ao queixo

def face(c, skin, eye=(70, 100, 60), brow=(60, 40, 30), age=0, lip=(176, 96, 92), smile=1, wide=0):
    # pescoço
    c.blob(40, 58, 8, 11, shade(skin, 0.86), light=(-0.3, -0.5))
    c.blob(40, 57, 8, 4, shade(skin, 0.72), light=(0, -1))          # sombra do queixo no pescoço
    # orelhas
    for sx in (-1, 1): c.blob(40 + sx * 16, 37, 3, 5, shade(skin, 0.95))
    # cabeça
    c.blob(40, 35, 16 + wide, 20, skin, rxf=jaw)
    for sx in (-1, 1): c.blob(40 + sx * 10, 44, 4, 2, mix(skin, (210, 110, 100), 0.35), light=(0, -1))   # bochechas
    # olhos
    for sx in (-1, 1):
        ex = 40 + sx * 8
        c.rect(ex - 3, 36, ex + 3, 38, (240, 234, 224))
        c.rect(ex - 1, 36, ex + 1, 38, eye)
        c.put(ex, 37, (22, 16, 16)); c.put(ex - 1, 36, mix(eye, (255, 255, 255), 0.8))
        c.rect(ex - 4, 35, ex + 3, 35, shade(skin, 0.42))             # pálpebra / cílios
        c.put(ex - 4 if sx < 0 else ex + 4, 36, shade(skin, 0.66))
        c.rect(ex - 3, 39, ex + 3, 39, shade(skin, 0.8))              # bolsa do olho
        c.rect(ex - 4, 32, ex + 3, 32, brow); c.rect(ex - 3, 31, ex + 2, 31, brow)
        c.put(ex + sx * 4, 33, brow)
    # nariz
    c.rect(41, 38, 41, 43, shade(skin, 0.82)); c.rect(38, 44, 42, 44, shade(skin, 0.68))
    c.put(39, 43, shade(skin, 1.2)); c.put(40, 42, shade(skin, 1.15))
    c.put(38, 45, shade(skin, 0.6)); c.put(42, 45, shade(skin, 0.6))
    # boca
    c.rect(36, 50, 44, 50, shade(lip, 0.55)); c.rect(37, 51, 43, 51, lip); c.rect(38, 52, 42, 52, shade(lip, 1.15))
    c.put(35, 50 - smile, shade(lip, 0.55)); c.put(45, 50 - smile, shade(lip, 0.55))
    c.put(35, 51 - smile, shade(skin, 0.75)); c.put(45, 51 - smile, shade(skin, 0.75))
    c.rect(38, 54, 42, 54, shade(skin, 0.86))                          # sombra do queixo
    if age:                                                            # rugas
        for ex in (33, 47):
            c.line(ex - 3, 41, ex - 2, 43, shade(skin, 0.72)); c.line(ex + 3, 41, ex + 2, 43, shade(skin, 0.72))
        c.rect(34, 27, 38, 27, shade(skin, 0.78)); c.rect(42, 27, 46, 27, shade(skin, 0.78))
        c.rect(36, 29, 44, 29, shade(skin, 0.84))
        c.line(34, 47, 35, 51, shade(skin, 0.74)); c.line(46, 47, 45, 51, shade(skin, 0.74))

def torso(c, col, y=63):
    c.blob(40, y + 30, 38, 30, col, light=(-0.4, -0.7))

def finish(c, bg1, bg2):
    sil = [[c.p[y][x] is not None for x in range(N)] for y in range(N)]
    out = Image.new('RGB', (N, N))
    for y in range(N):
        for x in range(N):
            t = y / (N - 1)
            base = mix(bg1, bg2, t)
            if (x + y) % 6 == 0 and (x // 6 + y // 6) % 2 == 0: base = shade(base, 1.08)   # textura leve
            vx = (x - 40) / 40; vy = (y - 40) / 40
            base = shade(base, 1.0 - 0.28 * min(1, vx * vx + vy * vy))                    # vinheta
            out.putpixel((x, y), base)
    for y in range(N):
        for x in range(N):
            if c.p[y][x] is not None: out.putpixel((x, y), c.p[y][x])
            else:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < N and 0 <= ny < N and sil[ny][nx]: out.putpixel((x, y), OUT); break
    return out

def hair_cap(c, col, line_y=21, extra=0):
    def keep(x, y): return y < line_y + 9 * (abs(x - 40) / 17.0) ** 2.0 + extra
    c.blob(40, 30, 19, 18, col, keep=keep)

# ------------------------------------------------------------------ personagens
def joao():
    c = Cv(); skin = (205, 152, 112)
    torso(c, (74, 112, 72))
    c.poly([(30, 63), (40, 76), (50, 63), (46, 62), (40, 68), (34, 62)], (238, 228, 200))             # camisa
    c.poly([(28, 64), (38, 79), (31, 79), (22, 70)], (60, 92, 58)); c.poly([(52, 64), (42, 79), (49, 79), (58, 70)], (60, 92, 58))
    face(c, skin, eye=(86, 120, 70), brow=(206, 204, 198), age=1, smile=0)
    c.blob(40, 47, 7, 3, (210, 208, 202))                                                               # bigode grisalho
    c.rect(36, 49, 44, 49, shade(skin, 0.6))
    for sx in (-1, 1): c.blob(40 + sx * 15, 30, 3, 9, (214, 212, 206))                                  # cabelo branco nas laterais
    c.blob(40, 19, 28, 6, (118, 76, 44), light=(-0.3, -0.9))                                            # aba do chapéu
    c.poly([(26, 18), (28, 6), (34, 3), (46, 3), (52, 6), (54, 18)], (122, 80, 46))                      # copa
    c.rect(27, 12, 53, 15, (52, 34, 26)); c.rect(27, 12, 53, 12, (84, 58, 40))                           # faixa
    c.blob(40, 20, 27, 3, (92, 58, 34), light=(0, 1))                                                    # sombra sob a aba
    return finish(c, (128, 165, 142), (78, 108, 98))

def policial():
    c = Cv(); skin = (214, 164, 124)
    torso(c, (38, 56, 102))
    c.poly([(31, 62), (40, 75), (49, 62), (45, 61), (40, 66), (35, 61)], (226, 230, 214))              # camisa
    c.poly([(38, 66), (42, 66), (43, 79), (37, 79)], (24, 28, 44))                                       # gravata
    c.blob(16, 70, 8, 4, (214, 178, 62)); c.blob(64, 70, 8, 4, (214, 178, 62))                           # dragonas
    c.blob(24, 74, 3, 3, (232, 198, 84))                                                                  # distintivo
    face(c, skin, eye=(60, 70, 96), brow=(54, 36, 26), smile=0)
    c.blob(40, 47, 8, 3, (64, 42, 30))                                                                    # bigode
    c.rect(36, 49, 44, 49, shade(skin, 0.6))
    for sx in (-1, 1): c.blob(40 + sx * 15, 31, 3, 7, (58, 40, 30))                                      # costeletas
    c.blob(40, 15, 21, 11, (30, 38, 74), light=(-0.45, -0.8))                                            # boné
    c.rect(22, 20, 58, 22, (20, 24, 44)); c.rect(22, 20, 58, 20, (46, 58, 108))                          # faixa
    c.blob(40, 25, 24, 3, (14, 14, 22), light=(-0.2, -1))                                                # aba
    c.blob(40, 15, 4, 4, (232, 198, 84)); c.put(40, 15, (255, 236, 150))                                 # distintivo do boné
    return finish(c, (142, 168, 205), (92, 112, 150))

def vizinha():
    c = Cv(); skin = (226, 180, 140)
    torso(c, (124, 84, 132))
    c.poly([(30, 62), (40, 74), (50, 62), (46, 61), (40, 66), (34, 61)], (240, 232, 214))
    c.poly([(30, 63), (38, 79), (34, 79), (24, 68)], (232, 222, 190)); c.poly([(50, 63), (42, 79), (46, 79), (56, 68)], (232, 222, 190))
    c.blob(32, 72, 2, 2, (200, 60, 70))                                                                   # broche
    face(c, skin, eye=(90, 120, 150), brow=(176, 176, 172), age=1, smile=1)
    hair_cap(c, (206, 206, 202), line_y=19, extra=1)
    for sx in (-1, 1): c.blob(40 + sx * 15, 34, 3, 9, (196, 196, 192))
    c.blob(40, 9, 8, 7, (210, 210, 206))                                                                  # coque
    c.rect(36, 12, 44, 12, shade((206, 206, 202), 0.6))
    for ex in (33, 47):                                                                                    # óculos
        for a in range(0, 360, 20):
            c.put(round(ex + 5 * math.cos(math.radians(a))), round(37 + 4 * math.sin(math.radians(a))), (214, 214, 206))
    c.rect(38, 36, 42, 36, (214, 214, 206))
    return finish(c, (156, 126, 176), (100, 80, 128))

def maria():
    c = Cv(); skin = (224, 172, 130)
    c.blob(40, 44, 22, 32, (58, 36, 30), light=(-0.4, -0.8))                                              # cabelo comprido (atrás)
    torso(c, (176, 52, 56))
    c.poly([(28, 64), (40, 78), (52, 64), (48, 62), (40, 70), (32, 62)], shade(skin, 0.97))              # decote
    c.line(31, 66, 40, 77, (232, 200, 90)); c.line(49, 66, 40, 77, (232, 200, 90)); c.put(40, 77, (255, 236, 150))
    c.blob(17, 70, 5, 10, (58, 36, 30)); c.blob(63, 70, 5, 10, (58, 36, 30))                              # mechas na frente dos ombros
    face(c, skin, eye=(70, 48, 36), brow=(40, 26, 22), smile=1, lip=(190, 70, 80))
    hair_cap(c, (60, 38, 32), line_y=22)
    for sx in (-1, 1): c.put(40 + sx * 16, 42, (232, 200, 90)); c.put(40 + sx * 16, 43, (255, 236, 150))  # brincos
    return finish(c, (158, 182, 205), (108, 132, 160))

def pedro():
    c = Cv(); skin = (192, 138, 102)
    torso(c, (70, 106, 136))
    c.poly([(30, 62), (40, 76), (50, 62), (46, 61), (40, 66), (34, 61)], (232, 222, 190))
    c.poly([(26, 64), (37, 79), (28, 79), (20, 70)], (90, 70, 48)); c.poly([(54, 64), (43, 79), (52, 79), (60, 70)], (90, 70, 48))
    face(c, skin, eye=(60, 44, 32), brow=(36, 26, 20), smile=1)
    c.blob(40, 47, 9, 3, (42, 30, 24))                                                                    # bigode grosso
    c.rect(37, 49, 43, 49, shade(skin, 0.6))
    for sx in (-1, 1): c.blob(40 + sx * 15, 31, 3, 7, (44, 32, 26))
    c.blob(40, 20, 29, 6, (222, 176, 60), light=(-0.3, -0.9))                                             # aba do chapéu
    c.poly([(27, 19), (29, 7), (35, 4), (45, 4), (51, 7), (53, 19)], (214, 168, 52))
    c.rect(28, 13, 52, 16, (150, 70, 40)); c.rect(28, 13, 52, 13, (186, 96, 56))
    c.blob(40, 21, 28, 3, (150, 108, 30), light=(0, 1))
    return finish(c, (122, 168, 160), (76, 116, 110))

CHARS = {'joao': joao, 'policial': policial, 'vizinha': vizinha, 'maria': maria, 'pedro': pedro}

if __name__ == '__main__':
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'retratos')
    os.makedirs(root, exist_ok=True)
    contraste = {
        'joao': (0.45, 0.68, 1.0, 1.25, 1.5),
        'policial': (0.45, 0.68, 1.0, 1.25, 1.5),
        'maria': (0.45, 0.68, 1.0, 1.25, 1.5),
        'pedro': (0.45, 0.68, 1.0, 1.25, 1.5)
    }
    for name, fn in CHARS.items():
        RAMP_FS = contraste.get(name, (0.52, 0.74, 1.0, 1.18, 1.36))
        fn().save(os.path.join(root, 'spr_%s_retrato.png' % name))
    print('ok:', ', '.join(CHARS))
