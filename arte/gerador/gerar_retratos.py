# FALLBACK PROCEDURAL dos retratos (80x80) -> spr_<id>_retrato.png
# Uso: python3 gerar_retratos.py [pasta_de_saida]   (padrao: ../retratos_procedural)
#
# So e usado para personagem que ainda nao tem folha da IA (hoje: a vizinha).
# A arte oficial vem de extrair_retratos_rotulados.py, que le as folhas rotuladas
# e grava em arte/retratos/.  Nao rode isto por cima de arte/retratos/.
#
# Cada PNG e a FOLHA 3x2 das 6 expressoes (0 neutro, 1 feliz, 2 assustado,
# 3 triste, 4 surpreso, 5 raiva).  Quem fatia em 6 quadros e escreve o .yy do
# GameMaker e o montar_sprites_port.py (sprites/spr_port_<id>/).
# A cara e desenhada por codigo (Cv), entao a arte fica mais simples que a da IA.
import sys, os, math
from PIL import Image

N = 80
COLS, LINHAS = 3, 2          # folha 3x2 = 6 expressoes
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
        n = int(max(abs(x1 - x0), abs(y1 - y0))) or 1
        for i in range(n + 1):
            t = i / n
            s.put(int(x0 + (x1 - x0) * t), int(y0 + (y1 - y0) * t), col)

# =========================================================================
# cara base + as 6 expressoes
# =========================================================================
def jaw(dy): return 1 - 0.30 * max(0, dy) ** 2.2        # cabeça afina em direção ao queixo

def cara(c, skin, eye=(70, 100, 60), brow=(60, 40, 30), lip=(176, 96, 92),
         idade=0, largura=0, exp=0):
    """exp: 0 neutro, 1 feliz, 2 serio, 3 triste, 4 surpreso, 5 pensativo."""
    # pescoço
    c.blob(40, 58, 8, 11, shade(skin, 0.86), light=(-0.3, -0.5))
    c.blob(40, 57, 8, 4, shade(skin, 0.72), light=(0, -1))          # sombra do queixo no pescoço
    # orelhas
    for sx in (-1, 1): c.blob(40 + sx * 16, 37, 3, 5, shade(skin, 0.95))
    # cabeça
    c.blob(40, 35, 16 + largura, 20, skin, rxf=jaw)
    for sx in (-1, 1): c.blob(40 + sx * 10, 44, 4, 2, mix(skin, (210, 110, 100), 0.35), light=(0, -1))   # bochechas

    y_baixo = [36, 35, 37, 36, 34, 36][exp]      # pálpebra inferior
    y_alto  = [39, 40, 39, 39, 38, 39][exp]      # pálpebra superior
    # olhos
    for sx in (-1, 1):
        ex = 40 + sx * 8
        c.rect(ex - 3, y_baixo, ex + 3, y_alto, (240, 234, 224))
        c.rect(ex - 1, y_baixo, ex + 1, y_alto, eye)
        c.put(ex, 37, (22, 16, 16)); c.put(ex - 1, y_baixo, mix(eye, (255, 255, 255), 0.8))
        c.rect(ex - 4, y_baixo - 1, ex + 3, y_baixo - 1, shade(skin, 0.42))   # pálpebra / cílios
        c.put(ex - 4 if sx < 0 else ex + 4, y_baixo + 1, shade(skin, 0.66))
        c.rect(ex - 3, y_alto + 1, ex + 3, y_alto + 1, shade(skin, 0.8))      # bolsa do olho
        # sobrancelha: baixa quando sério/triste, levantada quando surpreso
        if exp in (2, 3):
            c.line(ex - 5 if sx < 0 else ex + 5, 32, ex + 1 if sx < 0 else ex - 1, 33, brow)
        elif exp == 4:
            c.line(ex - 4, 30, ex + 4, 30, brow)
        else:
            c.line(ex - 4, 32, ex + 3, 32, brow); c.line(ex - 3, 31, ex + 2, 31, brow)
            c.put(ex + sx * 4, 33, brow)
    # nariz
    c.rect(41, 38, 41, 43, shade(skin, 0.82)); c.rect(38, 44, 42, 44, shade(skin, 0.68))
    c.put(39, 43, shade(skin, 1.2)); c.put(40, 42, shade(skin, 1.15))
    c.put(38, 45, shade(skin, 0.6)); c.put(42, 45, shade(skin, 0.6))

    # boca: o sorriso cresce na felicidade, cai na tristeza; "o" no surpreso
    if exp == 4:
        c.rect(37, 49, 43, 51, shade(lip, 0.5))
        c.blob(40, 50, 4, 3, shade(lip, 0.85))
        c.rect(37, 48, 43, 48, shade(lip, 0.7))
    else:
        s = [0, 3, -1, -3, 2, 0][exp]
        c.rect(36, 50, 44, 50, shade(lip, 0.55))
        c.rect(37, 51, 43, 51, lip); c.rect(38, 52, 42, 52, shade(lip, 1.15))
        c.put(35, 50 - s, shade(lip, 0.55)); c.put(45, 50 - s, shade(lip, 0.55))
        c.put(35, 51 - s, shade(skin, 0.75)); c.put(45, 51 - s, shade(skin, 0.75))
    c.rect(38, 54, 42, 54, shade(skin, 0.86))                          # sombra do queixo
    if idade:                                                         # rugas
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

# =========================================================================
# personagens: cada funcao monta a FOLHA 3x2 (6 expressoes)
# =========================================================================
def folha(pinta, fundo):
    """pinta(c, exp) desenha um unico retrato; aqui eles viram 6 na folha 3x2."""
    out = Image.new('RGB', (N * COLS, N * LINHAS))
    for exp in range(COLS * LINHAS):
        c = Cv(); pinta(c, exp)
        out.paste(finish(c, fundo, fundo), ((exp % COLS) * N, (exp // COLS) * N))
    return out

def joao(exp=0):
    def pinta(c, e):
        skin = (205, 152, 112)
        torso(c, (74, 112, 72))
        c.poly([(30, 63), (40, 76), (50, 63), (46, 62), (40, 68), (34, 62)], (238, 228, 200))             # camisa
        c.poly([(28, 64), (38, 79), (31, 79), (22, 70)], (60, 92, 58)); c.poly([(52, 64), (42, 79), (49, 79), (58, 70)], (60, 92, 58))
        cara(c, skin, eye=(86, 120, 70), brow=(206, 204, 198), idade=1, exp=e)
        c.blob(40, 47, 7, 3, (210, 208, 202))                                                               # bigode grisalho
        c.rect(36, 49, 44, 49, shade(skin, 0.6))
        for sx in (-1, 1): c.blob(40 + sx * 15, 30, 3, 9, (214, 212, 206))                                  # cabelo branco nas laterais
        c.blob(40, 19, 28, 6, (118, 76, 44), light=(-0.3, -0.9))                                            # aba do chapéu
        c.poly([(26, 18), (28, 6), (34, 3), (46, 3), (52, 6), (54, 18)], (122, 80, 46))                      # copa
        c.rect(27, 12, 53, 15, (52, 34, 26)); c.rect(27, 12, 53, 12, (84, 58, 40))                           # faixa
        c.blob(40, 20, 27, 3, (92, 58, 34), light=(0, 1))                                                    # sombra sob a aba
    return folha(pinta, (110, 132, 116))

def policial(exp=0):
    def pinta(c, e):
        skin = (214, 164, 124)
        torso(c, (38, 56, 102))
        c.poly([(31, 62), (40, 75), (49, 62), (45, 61), (40, 66), (35, 61)], (226, 230, 214))              # camisa
        c.poly([(38, 66), (42, 66), (43, 79), (37, 79)], (24, 28, 44))                                       # gravata
        c.blob(16, 70, 8, 4, (214, 178, 62)); c.blob(64, 70, 8, 4, (214, 178, 62))                           # dragonas
        cara(c, skin, eye=(50, 66, 84), brow=(30, 34, 44), lip=(170, 110, 104), exp=e)
        # boné azul-marinho
        c.blob(40, 21, 20, 7, (28, 40, 74), light=(-0.3, -0.9))
        c.blob(40, 24, 25, 3, (22, 30, 56), light=(0, 1))
        c.rect(38, 21, 42, 21, (214, 178, 62))                                                               # distintivo
        c.blob(40, 18, 12, 4, (36, 48, 90), light=(-0.4, -0.8))
    return folha(pinta, (112, 118, 134))

def vizinha(exp=0):
    def pinta(c, e):
        skin = (226, 180, 140)
        torso(c, (120, 78, 140))
        c.poly([(34, 63), (40, 72), (46, 63), (43, 62), (40, 66), (37, 62)], (196, 168, 208))              # gola
        cara(c, skin, eye=(90, 74, 56), brow=(150, 140, 128), lip=(188, 92, 96), exp=e)
        # coque grisalho
        c.blob(40, 15, 9, 7, (200, 198, 192), light=(-0.4, -0.8))
        c.blob(40, 19, 18, 5, (196, 194, 188), light=(-0.4, -0.9))
        # óculos
        for sx in (-1, 1):
            c.rect(40 + sx * 8 - 5, 34, 40 + sx * 8 + 5, 34, (60, 48, 40))
            c.rect(40 + sx * 8 - 5, 39, 40 + sx * 8 + 5, 39, (60, 48, 40))
            c.rect(40 + sx * 8 - 5, 34, 40 + sx * 8 - 5, 39, (60, 48, 40))
            c.rect(40 + sx * 8 + 5, 34, 40 + sx * 8 + 5, 39, (60, 48, 40))
        c.rect(36, 36, 44, 36, (60, 48, 40))
        c.blob(40, 60, 3, 2, (214, 178, 62))                                                                 # broche
    return folha(pinta, (132, 104, 146))

def maria(exp=0):
    def pinta(c, e):
        skin = (222, 168, 128)
        torso(c, (150, 44, 48))
        c.poly([(33, 62), (40, 71), (47, 62), (44, 61), (40, 65), (36, 61)], (232, 208, 176))              # decote
        cara(c, skin, eye=(70, 48, 36), brow=(40, 26, 22), lip=(190, 70, 80), exp=e)
        # cabelo escuro comprido
        c.blob(40, 20, 19, 12, (40, 28, 24), light=(-0.4, -0.8))
        for sx in (-1, 1): c.blob(40 + sx * 18, 34, 4, 14, (40, 28, 24), light=(-0.5, -0.6))
        c.blob(22, 40, 3, 8, (214, 178, 62)); c.blob(58, 40, 3, 8, (214, 178, 62))                          # brincos
    return folha(pinta, (148, 108, 116))

def pedro(exp=0):
    def pinta(c, e):
        skin = (216, 160, 116)
        torso(c, (96, 72, 44))
        c.poly([(32, 62), (40, 74), (48, 62), (44, 61), (40, 66), (36, 61)], (226, 200, 150))              # camisa
        c.poly([(30, 62), (36, 79), (34, 79), (24, 70)], (74, 56, 32)); c.poly([(50, 62), (44, 79), (46, 79), (56, 70)], (74, 56, 32))  # colete
        cara(c, skin, eye=(92, 70, 48), brow=(96, 64, 36), lip=(180, 116, 100), exp=e)
        c.blob(40, 47, 9, 3, (78, 52, 28))                                                                   # bigode grosso
        c.rect(37, 50, 43, 50, shade(skin, 0.6))
        # chapéu amarelo
        c.blob(40, 20, 26, 5, (214, 178, 62), light=(-0.3, -0.9))
        c.poly([(28, 19), (30, 8), (36, 5), (44, 5), (50, 8), (52, 19)], (226, 192, 78))
        c.rect(29, 13, 51, 16, (120, 84, 32))
        c.blob(40, 21, 25, 2, (160, 122, 44), light=(0, 1))
    return folha(pinta, (160, 150, 116))

CHARS = {'joao': joao, 'policial': policial, 'vizinha': vizinha, 'maria': maria, 'pedro': pedro}

if __name__ == '__main__':
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'retratos_procedural')
    os.makedirs(root, exist_ok=True)
    contraste = {
        'joao': (0.40, 0.62, 1.0, 1.32, 1.62),
        'policial': (0.40, 0.62, 1.0, 1.32, 1.62),
        'maria': (0.40, 0.62, 1.0, 1.32, 1.62),
        'pedro': (0.40, 0.62, 1.0, 1.32, 1.62)
    }
    for name, fn in CHARS.items():
        RAMP_FS = contraste.get(name, (0.52, 0.74, 1.0, 1.18, 1.36))
        fn().save(os.path.join(root, 'spr_%s_retrato.png' % name))
    print('ok:', ', '.join(CHARS), '-> folhas 3x2 (6 expressoes) em', root)
