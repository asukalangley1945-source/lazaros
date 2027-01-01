# Retratos pixel art (80x80) -> spr_<id>_retrato.png.
# Uso: python3 gerar_retratos.py [pasta_de_saida]
# A arte oficial passa a ser gerada aqui e montada por montar_sprites_port.py.
#
# As expressoes 0-5 preservam a ordem do jogo. Personagens centrais recebem
# tres quadros opcionais adicionais: desconfiada, preocupada e irritada.
import sys, os, math
from PIL import Image

N = 80
COLS = 3
OUT = (34, 20, 16)
BAYER = [[0, 2], [3, 1]]

def clamp(v, a, b): return max(a, min(b, v))
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
FUNDO_AMBAR = ((43, 31, 25), (67, 46, 32))
def shade(c, f):
    if f < 1: return mix(tuple(int(x * f) for x in c), (38, 25, 19), (1 - f) * 0.30)
    return mix(tuple(clamp(int(x * f), 0, 255) for x in c), (255, 236, 196), (f - 1) * 0.4)
# Rampa compartilhada, com sombras marrons e luz de tungstênio.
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
    """Expressoes 0-5 legadas; 6 desconfiada, 7 preocupada, 8 irritada."""
    # pescoço
    c.blob(40, 58, 8, 11, shade(skin, 0.86), light=(-0.3, -0.5))
    c.blob(40, 57, 8, 4, shade(skin, 0.72), light=(0, -1))          # sombra do queixo no pescoço
    # orelhas
    for sx in (-1, 1): c.blob(40 + sx * 16, 37, 3, 5, shade(skin, 0.95))
    # cabeça
    c.blob(40, 35, 16 + largura, 20, skin, rxf=jaw)
    for sx in (-1, 1): c.blob(40 + sx * 10, 44, 4, 2, mix(skin, (210, 110, 100), 0.35), light=(0, -1))   # bochechas

    y_baixo = [36, 35, 34, 36, 32, 37, 36, 35, 37][exp]
    y_alto  = [39, 40, 41, 40, 41, 39, 39, 40, 39][exp]
    brow_outer = [32, 31, 29, 33, 28, 30, 28, 33, 30][exp]
    brow_inner = [32, 31, 29, 29, 28, 34, 31, 29, 35][exp]
    # olhos
    for sx in (-1, 1):
        ex = 40 + sx * 7
        sclera = mix(skin, (228, 208, 181), 0.22)
        c.rect(ex - 2, y_baixo, ex + 2, y_alto, sclera)
        olhar = 1 if exp == 6 and sx > 0 else 0
        c.rect(ex - 1 + olhar, y_baixo, ex + olhar, y_alto, eye)
        c.put(ex + olhar, 37, (22, 16, 16))
        c.put(ex - 1 + olhar, y_baixo, mix(eye, skin, 0.18))
        c.rect(ex - 3, y_baixo - 1, ex + 2, y_baixo - 1, shade(skin, 0.42))
        c.put(ex - 3 if sx < 0 else ex + 3, y_baixo + 1, shade(skin, 0.66))
        c.rect(ex - 2, y_alto + 1, ex + 2, y_alto + 1, shade(skin, 0.8))
        outer_x = ex - 3 if sx < 0 else ex + 3
        inner_x = ex + 3 if sx < 0 else ex - 3
        outer_y = brow_outer
        inner_y = brow_inner
        if exp == 6 and sx > 0:
            outer_y = inner_y = 32
        c.line(outer_x, outer_y, inner_x, inner_y, brow)
    # nariz
    c.rect(41, 38, 41, 43, shade(skin, 0.82)); c.rect(38, 44, 42, 44, shade(skin, 0.68))
    c.put(39, 43, shade(skin, 1.2)); c.put(40, 42, shade(skin, 1.15))
    c.put(38, 45, shade(skin, 0.6)); c.put(42, 45, shade(skin, 0.6))

    # boca: o sorriso cresce na felicidade, cai na tristeza; "o" no surpreso
    if exp == 4:
        c.rect(37, 49, 43, 51, shade(lip, 0.5))
        c.blob(40, 50, 3, 2, shade(lip, 0.85))
        c.rect(37, 48, 43, 48, shade(lip, 0.7))
    elif exp == 2:
        c.rect(38, 49, 42, 52, shade(lip, 0.5))
        c.rect(39, 49, 41, 51, shade(lip, 0.85))
    elif exp == 1:
        c.line(36, 49, 40, 52, lip); c.line(40, 52, 44, 49, lip)
        c.line(37, 50, 39, 51, shade(lip, 0.7)); c.line(41, 51, 43, 50, shade(lip, 0.7))
    elif exp in (3, 7):
        c.line(36, 52, 40, 49, lip); c.line(40, 49, 44, 52, lip)
        c.line(37, 52, 43, 52, shade(lip, 0.7))
    elif exp in (5, 8):
        c.line(36, 51, 44, 51, shade(lip, 0.55))
        c.line(38, 52, 42, 52, lip)
    elif exp == 6:
        c.line(37, 50, 44, 51, lip); c.line(38, 51, 42, 51, shade(lip, 0.7))
    else:
        c.rect(37, 50, 43, 50, shade(lip, 0.55))
        c.rect(38, 51, 42, 51, lip)
    c.rect(38, 54, 42, 54, shade(skin, 0.86))                          # sombra do queixo
    if idade:                                                         # rugas
        for ex in (33, 47):
            c.line(ex - 3, 41, ex - 2, 43, shade(skin, 0.72)); c.line(ex + 3, 41, ex + 2, 43, shade(skin, 0.72))
        c.rect(34, 27, 38, 27, shade(skin, 0.78)); c.rect(42, 27, 46, 27, shade(skin, 0.78))
        c.rect(36, 29, 44, 29, shade(skin, 0.84))
        c.line(34, 47, 35, 51, shade(skin, 0.74)); c.line(46, 47, 45, 51, shade(skin, 0.74))

def torso(c, col, y=63):
    c.blob(40, y + 30, 38, 30, col, light=(-0.4, -0.7))
    # Costuras e desgaste discreto, com luz vinda do mesmo lado em todos.
    c.line(14, y + 8, 21, y + 4, shade(col, 0.72))
    c.line(59, y + 10, 66, y + 15, shade(col, 0.78))
    c.put(24, y + 14, shade(col, 1.12))

def finish(c, bg1, bg2):
    sil = [[c.p[y][x] is not None for x in range(N)] for y in range(N)]
    out = Image.new('RGB', (N, N))
    for y in range(N):
        for x in range(N):
            t = y / (N - 1)
            base = mix(bg1, bg2, t)
            if (x + 2 * y) % 11 == 0 and (x // 5 + y // 7) % 2 == 0:
                base = shade(base, 1.06)
            vx = (x - 40) / 40; vy = (y - 40) / 40
            lateral = 1.0 + max(0, 1 - x / 80) * max(0, 1 - y / 78) * 0.12
            base = shade(base, (1.0 - 0.26 * min(1, vx * vx + vy * vy)) * lateral)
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
def folha(pinta, fundo, quadros=6):
    """pinta(c, exp) desenha um retrato; as folhas podem ter 6 ou 9 quadros."""
    linhas = (quadros + COLS - 1) // COLS
    out = Image.new('RGB', (N * COLS, N * linhas))
    for exp in range(quadros):
        c = Cv(); pinta(c, exp)
        out.paste(finish(c, fundo[0], fundo[1]), ((exp % COLS) * N, (exp // COLS) * N))
    return out

def joao(exp=0):
    def pinta(c, e):
        skin = (205, 152, 112)
        torso(c, (68, 82, 54))
        c.poly([(30, 63), (40, 76), (50, 63), (46, 62), (40, 68), (34, 62)], (218, 205, 176))             # camisa
        c.poly([(28, 64), (38, 79), (31, 79), (22, 70)], (52, 70, 48)); c.poly([(52, 64), (42, 79), (49, 79), (58, 70)], (52, 70, 48))
        cara(c, skin, eye=(65, 73, 55), brow=(164, 160, 146), idade=1, exp=e)
        c.blob(40, 47, 7, 3, (186, 181, 166))                                                               # bigode grisalho
        c.rect(36, 49, 44, 49, shade(skin, 0.6))
        for sx in (-1, 1): c.blob(40 + sx * 15, 30, 3, 9, (192, 190, 178))                                  # cabelo branco nas laterais
        c.blob(40, 19, 28, 6, (94, 66, 43), light=(-0.3, -0.9))                                             # aba do chapéu
        c.poly([(26, 18), (28, 6), (34, 3), (46, 3), (52, 6), (54, 18)], (112, 77, 49))                      # copa
        c.rect(27, 12, 53, 15, (65, 43, 31)); c.rect(27, 12, 53, 12, (127, 84, 45))                          # faixa
        c.blob(40, 20, 27, 3, (78, 52, 34), light=(0, 1))                                                    # sombra sob a aba
    return folha(pinta, FUNDO_AMBAR, 9)

def policial(exp=0):
    def pinta(c, e):
        skin = (214, 164, 124)
        torso(c, (42, 48, 63))
        c.poly([(31, 62), (40, 75), (49, 62), (45, 61), (40, 66), (35, 61)], (211, 202, 180))              # camisa
        c.poly([(38, 66), (42, 66), (43, 79), (37, 79)], (28, 28, 32))                                        # gravata
        c.blob(16, 70, 8, 4, (184, 143, 68)); c.blob(64, 70, 8, 4, (184, 143, 68))                            # dragonas
        cara(c, skin, eye=(51, 61, 66), brow=(32, 34, 36), lip=(156, 96, 84), exp=e)
        # boné azul-marinho
        c.blob(40, 21, 20, 7, (34, 42, 58), light=(-0.3, -0.9))
        c.blob(40, 24, 25, 3, (26, 31, 41), light=(0, 1))
        c.rect(38, 21, 42, 21, (184, 143, 68))                                                               # distintivo
        c.blob(40, 18, 12, 4, (43, 51, 66), light=(-0.4, -0.8))
    return folha(pinta, FUNDO_AMBAR, 9)

def vizinha(exp=0):
    def pinta(c, e):
        skin = (226, 180, 140)
        torso(c, (98, 67, 103))
        c.poly([(34, 63), (40, 72), (46, 63), (43, 62), (40, 66), (37, 62)], (178, 155, 178))             # gola
        cara(c, skin, eye=(75, 61, 49), brow=(142, 132, 119), lip=(171, 90, 87), exp=e)
        # coque grisalho
        c.blob(40, 15, 9, 7, (188, 186, 175), light=(-0.4, -0.8))
        c.blob(40, 19, 18, 5, (174, 174, 164), light=(-0.4, -0.9))
        # óculos
        for sx in (-1, 1):
            c.rect(40 + sx * 8 - 5, 34, 40 + sx * 8 + 5, 34, (60, 48, 40))
            c.rect(40 + sx * 8 - 5, 39, 40 + sx * 8 + 5, 39, (60, 48, 40))
            c.rect(40 + sx * 8 - 5, 34, 40 + sx * 8 - 5, 39, (60, 48, 40))
            c.rect(40 + sx * 8 + 5, 34, 40 + sx * 8 + 5, 39, (60, 48, 40))
        c.rect(36, 36, 44, 36, (60, 48, 40))
        c.blob(40, 60, 3, 2, (184, 143, 68))                                                                 # broche
    return folha(pinta, FUNDO_AMBAR)

def maria(exp=0):
    def pinta(c, e):
        skin = (222, 168, 128)
        torso(c, (126, 55, 50))
        c.poly([(33, 62), (40, 71), (47, 62), (44, 61), (40, 65), (36, 61)], (213, 193, 166))             # decote
        cara(c, skin, eye=(65, 47, 38), brow=(40, 29, 25), lip=(174, 78, 77), exp=e)
        # cabelo escuro comprido
        c.blob(40, 20, 19, 12, (40, 28, 24), light=(-0.4, -0.8))
        for sx in (-1, 1): c.blob(40 + sx * 18, 34, 4, 14, (40, 28, 24), light=(-0.5, -0.6))
        c.blob(22, 40, 3, 8, (184, 143, 68)); c.blob(58, 40, 3, 8, (184, 143, 68))                           # brincos
    return folha(pinta, FUNDO_AMBAR, 9)

def pedro(exp=0):
    def pinta(c, e):
        skin = (216, 160, 116)
        torso(c, (81, 61, 42))
        c.poly([(32, 62), (40, 74), (48, 62), (44, 61), (40, 66), (36, 61)], (207, 188, 154))              # camisa
        c.poly([(30, 62), (36, 79), (34, 79), (24, 70)], (64, 50, 34)); c.poly([(50, 62), (44, 79), (46, 79), (56, 70)], (64, 50, 34))  # colete
        cara(c, skin, eye=(79, 62, 46), brow=(81, 59, 41), lip=(164, 105, 87), exp=e)
        c.blob(40, 47, 9, 3, (68, 48, 32))                                                                   # bigode grosso
        c.rect(37, 50, 43, 50, shade(skin, 0.6))
        # chapéu amarelo
        c.blob(40, 20, 26, 5, (180, 139, 58), light=(-0.3, -0.9))
        c.poly([(28, 19), (30, 8), (36, 5), (44, 5), (50, 8), (52, 19)], (196, 155, 67))
        c.rect(29, 13, 51, 16, (103, 74, 36))
        c.blob(40, 21, 25, 2, (140, 105, 42), light=(0, 1))
    return folha(pinta, FUNDO_AMBAR, 9)

def seuze(exp=0):
    def pinta(c, e):
        skin = (215, 163, 122)
        torso(c, (88, 67, 47))
        c.poly([(32, 63), (40, 73), (48, 63), (44, 62), (40, 66), (36, 62)], (192, 169, 135))
        cara(c, skin, eye=(68, 59, 47), brow=(136, 124, 108), idade=1, exp=e)
        c.blob(40, 19, 18, 9, (173, 171, 158), light=(-0.5, -0.8))
        c.blob(23, 31, 4, 10, (166, 164, 151))
        c.blob(57, 31, 4, 10, (151, 151, 141))
        c.blob(40, 47, 8, 3, (117, 107, 94))
        c.line(35, 48, 44, 48, (78, 68, 59))
        c.rect(38, 65, 41, 76, (50, 43, 37))
    return folha(pinta, FUNDO_AMBAR)


def nina(exp=0):
    def pinta(c, e):
        skin = (222, 178, 137)
        torso(c, (153, 119, 57))
        c.poly([(34, 63), (40, 72), (46, 63), (43, 62), (40, 66), (37, 62)], (198, 168, 121))
        cara(c, skin, eye=(68, 57, 44), brow=(105, 76, 48), idade=0, largura=-3, exp=e)
        c.blob(40, 17, 15, 9, (112, 73, 43), light=(-0.4, -0.8))
        c.blob(27, 30, 4, 11, (105, 68, 42))
        c.blob(53, 30, 4, 11, (91, 61, 39))
        c.blob(25, 38, 4, 4, (157, 84, 65))
        c.blob(55, 38, 4, 4, (157, 84, 65))
        c.poly([(30, 62), (35, 69), (40, 64), (45, 69), (50, 62)], (164, 67, 60))
    return folha(pinta, FUNDO_AMBAR)


def cosme(exp=0):
    def pinta(c, e):
        skin = (190, 140, 104)
        torso(c, (67, 83, 99))
        c.poly([(32, 63), (40, 72), (48, 63), (44, 62), (40, 66), (36, 62)], (190, 175, 149))
        cara(c, skin, eye=(52, 56, 57), brow=(48, 37, 30), lip=(151, 91, 78), exp=e)
        c.blob(40, 19, 18, 10, (45, 39, 34), light=(-0.5, -0.8))
        c.blob(23, 30, 4, 10, (40, 36, 32))
        c.blob(57, 30, 4, 10, (36, 32, 29))
        c.blob(40, 19, 21, 5, (43, 58, 73), light=(-0.4, -0.8))
        c.poly([(22, 20), (34, 14), (48, 15), (59, 20), (58, 23), (24, 23)], (61, 77, 91))
        c.rect(39, 19, 41, 21, (175, 133, 67))
        c.line(54, 66, 62, 79, (41, 45, 48))
        c.line(25, 69, 27, 76, shade(skin, 0.72))
    return folha(pinta, FUNDO_AMBAR)


def ritinha(exp=0):
    def pinta(c, e):
        skin = (218, 169, 127)
        torso(c, (77, 95, 61))
        c.poly([(33, 63), (40, 73), (47, 63), (44, 62), (40, 66), (36, 62)], (176, 154, 119))
        cara(c, skin, eye=(66, 62, 48), brow=(145, 136, 120), idade=1, exp=e)
        c.blob(40, 15, 9, 7, (184, 181, 169), light=(-0.4, -0.8))
        c.blob(40, 20, 18, 6, (174, 172, 160), light=(-0.4, -0.9))
        # Oculos discretos e chapeu de palha, marcas ja estabelecidas no sprite.
        for sx in (-1, 1):
            ex = 40 + sx * 7
            c.line(ex - 3, 35, ex + 2, 35, (56, 48, 38))
            c.line(ex - 3, 39, ex + 2, 39, (56, 48, 38))
            c.line(ex - 3, 35, ex - 3, 39, (56, 48, 38))
            c.line(ex + 2, 35, ex + 2, 39, (56, 48, 38))
        c.line(37, 37, 43, 37, (56, 48, 38))
        c.blob(40, 19, 25, 5, (167, 137, 82), light=(-0.4, -0.8))
        c.poly([(28, 19), (30, 8), (36, 5), (44, 5), (50, 8), (52, 19)], (183, 151, 91))
        c.rect(29, 13, 51, 15, (91, 72, 45))
        c.blob(40, 21, 25, 2, (121, 96, 56), light=(0, 1))
        c.blob(40, 61, 3, 2, (174, 132, 65))
    return folha(pinta, FUNDO_AMBAR, 9)


def lazaros(exp=0):
    def pinta(c, e):
        skin = (193, 141, 105)
        torso(c, (44, 42, 39))
        c.poly([(32, 62), (40, 73), (48, 62), (44, 61), (40, 67), (36, 61)], (199, 185, 157))
        c.poly([(28, 62), (37, 79), (32, 79), (22, 69)], (38, 37, 35))
        c.poly([(52, 62), (43, 79), (48, 79), (58, 69)], (33, 32, 31))
        c.poly([(38, 65), (42, 65), (43, 79), (37, 79)], (101, 71, 47))
        cara(c, skin, eye=(45, 36, 31), brow=(64, 42, 31), lip=(146, 85, 75), largura=-1, exp=e)
        # Cabelo cobre, repartido de lado e irregular; sem chapéu ou silhueta noir genérica.
        c.poly([(23, 28), (24, 20), (30, 15), (38, 14), (48, 17), (55, 22),
                (56, 27), (49, 25), (44, 27), (39, 24), (33, 29), (28, 27)],
               (153, 68, 35))
        c.poly([(25, 21), (31, 16), (40, 16), (34, 19), (28, 25)], (185, 91, 45))
        c.line(51, 24, 55, 28, (122, 52, 30))
        c.put(18, 71, (122, 91, 63))
        c.put(60, 74, (104, 78, 56))
        c.line(28, 72, 31, 75, (29, 28, 27))
        c.line(51, 69, 54, 73, (29, 28, 27))
    return folha(pinta, FUNDO_AMBAR, 9)


CHARS = {
    'joao': joao, 'policial': policial, 'vizinha': vizinha, 'maria': maria,
    'pedro': pedro, 'seuze': seuze, 'nina': nina, 'cosme': cosme,
    'ritinha': ritinha, 'lazaros': lazaros,
}

if __name__ == '__main__':
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'retratos')
    os.makedirs(root, exist_ok=True)
    contraste = {
        'joao': (0.48, 0.68, 1.0, 1.16, 1.34),
        'policial': (0.48, 0.68, 1.0, 1.16, 1.34),
        'maria': (0.48, 0.68, 1.0, 1.16, 1.34),
        'pedro': (0.48, 0.68, 1.0, 1.16, 1.34),
        'ritinha': (0.48, 0.68, 1.0, 1.16, 1.34),
        'lazaros': (0.48, 0.68, 1.0, 1.16, 1.34),
    }
    for name, fn in CHARS.items():
        RAMP_FS = contraste.get(name, (0.48, 0.68, 1.0, 1.16, 1.34))
        fn().save(os.path.join(root, 'spr_%s_retrato.png' % name))
    print('ok:', ', '.join(CHARS), '-> folhas de 6 ou 9 quadros em', root)
