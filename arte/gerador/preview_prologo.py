#!/usr/bin/env python3
"""Previews do prólogo (menu, acordou, quarto, banheiro, cozinha, painel) em PIL.

ATENÇÃO: são PREVIEWS por reprodução das primitivas, NÃO são capturas de runtime
do GameMaker. O sandbox não tem a IDE. Cada cômodo reproduz as mesmas chamadas
de draw_rectangle do scr_casa.gml; a versão "antes" usa os valores do HEAD da
base (38cc828) e a "depois" os valores atuais do código. Se o código mudar, este
script precisa acompanhar — ele não lê o GML.

Uso:  python3 arte/gerador/preview_prologo.py
Saída: arte/gerador/previews_prologo/<checkpoint>_<antes|depois>.png
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(RAIZ, "arte", "gerador", "previews_prologo")
FONTE_SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
FONTE_PIX = os.path.join(RAIZ, "arte", "fontes", "Silkscreen-Regular.ttf")
FONTE_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

CS_W, CS_H, CS_Z = 426, 240, 3
TELA_W, TELA_H = 1278, 720

# paleta do scr_casa.gml (casa_paletas)
TETO = (60, 58, 50)
PAREDE = (104, 98, 76)
PAREDE2 = (86, 82, 64)
CHAO = (98, 78, 54)
CHAO2 = (76, 60, 40)
MAD = (122, 96, 62)
MAD2 = (92, 70, 44)
TEC = (150, 140, 120)
TEC2 = (190, 182, 158)
PAPEL = (216, 210, 186)
PAPEL2 = (186, 178, 150)
METAL = (170, 162, 140)
TINTA = (26, 28, 25)
PALE = (217, 227, 184)
ORANGE = (217, 119, 47)


def fonte(caminho, tam):
    try:
        return ImageFont.truetype(caminho, tam)
    except OSError:
        return ImageFont.load_default()


class Cena:
    """Superfície 426x240 ampliada 3x, como a casa."""

    def __init__(self, fundo=(0, 0, 0)):
        self.img = Image.new("RGB", (CS_W * CS_Z, CS_H * CS_Z), fundo)
        self.d = ImageDraw.Draw(self.img)

    def r(self, x0, y0, x1, y1, c):
        if x1 < x0 or y1 < y0:
            return
        self.d.rectangle([x0 * CS_Z, y0 * CS_Z, (x1 + 1) * CS_Z - 1, (y1 + 1) * CS_Z - 1], fill=c)

    def relevo(self, x0, y0, x1, y1):
        """casa_relevo: faixa clara no topo (+22%) e sombra de 2px na base (-30%)."""
        self.r(x0, y0, x1, y0, blend(self.cor_em(x0, y0), TEC2, 0.22))
        self.r(x0, y1 - 1, x1, y1, blend(self.cor_em(x0, y1 - 1), (0, 0, 0), 0.3))

    def cor_em(self, x, y):
        return self.img.getpixel((min(x, CS_W - 1) * CS_Z + 1, min(y, CS_H - 1) * CS_Z + 1))

    def escurece(self, a):
        if a > 0.01:
            self.img = Image.blend(self.img, Image.new("RGB", self.img.size, (0, 0, 0)), a)
            self.d = ImageDraw.Draw(self.img)

    def vinheta(self):
        arr = np.array(self.img, dtype=float)
        h, w = arr.shape[:2]
        mascara = np.ones((h, w))
        for v in range(7):
            a = 0.45 * (1 - v / 7)
            x0 = v * 4 * CS_Z
            mascara[:, x0:x0 + 3 * CS_Z] *= (1 - a)
            mascara[:, w - x0 - 3 * CS_Z:w - x0] *= (1 - a)
        self.img = Image.fromarray((arr * mascara[:, :, None]).astype(np.uint8))
        self.d = ImageDraw.Draw(self.img)

    def texto(self, x, y, s, f, c):
        self.d.text((x, y), s, font=f, fill=c)


def blend(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3))


def parede_e_chao(cena, parede):
    cena.r(0, 0, 425, 25, TETO)
    cena.r(0, 26, 425, 191, parede)
    for wx in range(0, 426, 32):
        cena.r(wx + 6, 150, wx + 8, 152, PAREDE2)
        cena.r(wx + 6, 158, wx + 8, 160, PAREDE2)
    cena.r(0, 188, 425, 193, PAREDE2)
    cena.r(0, 194, 425, 239, CHAO)
    for tx in range(0, 426, 32):
        cena.r(tx, 194, tx, 239, CHAO2)
    cena.r(0, 194, 425, 196, MAD)


def janela_fechada(cena, wx=294, wy=56, ww=44, wh=58):
    cena.r(wx - 4, wy - 4, wx + ww + 3, wy + wh + 3, MAD2)
    cena.r(wx, wy, wx + ww - 1, wy + wh - 1, (150, 152, 146))   # céu
    cena.r(wx - 9, wy - 9, wx + ww + 8, wy - 6, TEC)             # varão
    cena.r(wx - 9, wy - 5, wx + ww + 8, wy + wh - 1, MAD2)       # cortina fechada


def quarto(versao):
    c = Cena()
    parede_e_chao(c, PAREDE)
    janela_fechada(c)
    # cama
    bx, by = 58, 178
    c.r(bx - 3, by - 6, bx + 81, by + 1, MAD2)
    c.r(bx, by + 2, bx + 87, by + 19, MAD)
    c.r(bx, by + 20, bx + 87, 193, CHAO2)
    c.r(bx + 4, by - 4, bx + 27, by + 7, TEC)
    c.r(bx + 2, by + 6, bx + 85, by + 19, TEC2)
    c.r(bx + 2, by + 6, bx + 41, by + 13, TEC)
    if versao == "depois":
        c.relevo(bx - 3, by - 6, bx + 81, by + 1)
        c.relevo(bx, by + 2, bx + 87, by + 19)
    # criado-mudo e guarda-roupa
    c.r(152, 160, 189, 193, MAD)
    c.r(155, 164, 186, 177, MAD2)
    c.r(274, 126, 296, 194, MAD2)
    c.r(277, 129, 293, 191, MAD)
    c.r(284, 129, 286, 191, MAD2)
    if versao == "depois":
        c.relevo(274, 126, 296, 194)
        c.relevo(152, 152, 190, 194)
    # porta
    c.r(392, 144, 411, 193, MAD)
    c.r(395, 148, 408, 191, MAD2)
    c.escurece(0.66 if versao == "antes" else 0.5)   # luz 0: cortina fechada
    c.vinheta()
    return c


def banheiro(versao):
    c = Cena()
    parede = (112, 120, 110) if versao == "antes" else (118, 110, 88)
    linha = (156, 162, 146) if versao == "antes" else (146, 136, 112)
    c.r(0, 0, 425, 25, TETO)
    c.r(0, 26, 425, 191, parede)
    c.r(0, 188, 425, 193, PAREDE2)
    c.r(0, 194, 425, 239, CHAO)
    for tx in range(0, 426, 32):
        c.r(tx, 194, tx, 239, CHAO2)
    # azulejos
    for col in range(0, CS_W, 22):
        c.r(col, 34, col, 188, linha)
        c.r(0, 34 + (col % 5) * 18, 425, 34 + (col % 5) * 18, linha)
    # espelho
    c.r(98, 56, 160, 112, MAD2)
    c.r(103, 61, 155, 107, (156, 178, 170))
    # pia
    if versao == "antes":
        c.r(170, 132, 252, 144, METAL)
        c.r(176, 128, 246, 139, TEC2)       # <- forma bege atrás da cabeça
        c.r(204, 119, 208, 130, METAL)
    else:
        c.r(166, 160, 228, 168, MAD2)
        c.r(166, 168, 228, 194, MAD)
        c.r(186, 154, 208, 160, TINTA)
        c.r(196, 144, 198, 154, METAL)
        c.r(196, 144, 202, 146, METAL)
    # banheira
    if versao == "antes":
        c.r(286, 154, 376, 180, (255, 255, 255))   # branco chapado
        c.r(278, 177, 384, 191, (130, 144, 136))
    else:
        x, y = 258, 146
        c.r(x - 2, y - 2, x + 94, y + 34, (40, 38, 34))
        c.r(x, y, x + 92, y + 4, (206, 200, 184))
        c.r(x, y + 5, x + 92, y + 7, (160, 154, 140))
        c.r(x + 2, y + 8, x + 90, y + 32, (128, 124, 114))
        c.r(x + 4, y + 10, x + 88, y + 14, (98, 112, 108))
        c.r(x + 2, y + 26, x + 90, y + 32, (70, 66, 60))
        c.r(x + 78, y + 4, x + 82, y + 10, METAL)
        c.r(x + 6, y + 34, x + 10, y + 38, TINTA)
        c.r(x + 82, y + 34, x + 86, y + 38, TINTA)
    # toalha na parede e porta
    c.r(318, 88, 350, 112, TEC)
    c.r(321, 91, 347, 109, PALE)
    c.r(355, 126, 395, 188, MAD2)
    c.r(358, 129, 392, 186, MAD)
    c.escurece(0 if versao == "depois" else 0)   # banheiro sem cortina: sem escuro extra
    c.vinheta()
    return c


def cozinha(versao):
    c = Cena()
    parede = (126, 112, 82)
    parede_e_chao(c, parede)
    # janela fechada, no mesmo lugar do quarto
    janela_fechada(c, wx=298, wy=56, ww=44, wh=58)
    # armários, bancada e fogão
    c.r(48, 74, 120, 134, MAD2)
    c.r(132, 74, 202, 134, MAD2)
    c.r(216, 112, 278, 138, (74, 74, 68))
    c.r(226, 104, 252, 116, METAL)
    c.r(40, 136, 298, 156, MAD2)
    c.r(42, 140, 294, 148, MAD)
    c.r(312, 126, 360, 194, (166, 164, 142))
    c.r(348, 140, 352, 162, METAL)
    c.r(116, 164, 220, 172, MAD2)
    c.r(122, 172, 128, 194, MAD2)
    c.r(208, 172, 214, 194, MAD2)
    if versao == "depois":
        c.relevo(48, 74, 120, 134)
        c.relevo(132, 74, 202, 134)
        c.relevo(40, 136, 298, 156)
        c.relevo(216, 112, 278, 138)
        c.relevo(312, 126, 360, 194)
    c.escurece(0.66 if versao == "antes" else 0.5)
    c.vinheta()
    return c


def acordou(versao):
    """Fase 1 (sentar): o que o Lazaros vê ao abrir os olhos, na cama."""
    c = quarto(versao)
    px, feet = 120, 206
    c.r(px - 27, feet - 52, px + 27, feet + 12, TEC2) if versao == "antes" else None
    return c


def menu(versao):
    """Só o subtítulo (o resto da capa não mudou)."""
    img = Image.new("RGB", (CS_W * 3, 200), (20, 18, 14))
    d = ImageDraw.Draw(img)
    f = fonte(FONTE_SERIF, 22)
    txt = "sei lá" if versao == "antes" else "Um detetive. Uma praça. Um loop."
    d.text((30, 60), txt, font=f, fill=(216, 201, 168))
    return img


def painel(versao):
    """Faixa inferior da casa: o texto em fonte maior, com o painel proporcional."""
    img = Image.new("RGB", (TELA_W, TELA_H), (8, 10, 11))
    d = ImageDraw.Draw(img)
    f_peq = fonte(FONTE_BOLD, 10 * 2)
    f_txt = fonte(FONTE_SERIF, 22 * 2 // 2)
    linha = ("Explore a casa no seu ritmo. A porta da sala leva à rua.")
    if versao == "antes":
        y0 = 570
        d.rectangle([0, y0, TELA_W, TELA_H], fill=(26, 28, 25))
        d.text((24, 588), "Quarto    06:12", font=f_peq, fill=ORANGE)
        d.text((24, 618), "A / D ou setas: andar    E: examinar / passar    F9: salvar",
               font=f_peq, fill=PALE)
        d.text((24, 648), linha, font=f_txt, fill=PALE)
    else:
        y0 = 720 - (18 + 18 + 8 + 30 + 18 + 26)
        d.rectangle([0, y0, TELA_W, TELA_H], fill=(26, 28, 25))
        d.text((24, y0 + 14), "Quarto    06:12", font=f_peq, fill=ORANGE)
        d.text((24, y0 + 40), linha, font=f_txt, fill=PALE)
        d.text((24, TELA_H - 26), "A / D ou setas: andar    E: examinar / passar",
               font=f_peq, fill=(150, 158, 148))
    return img



# ---------- delegacia (station_draw, scr_station.gml) ----------
# Reproduz a geometria do station_draw (chase_r usa x1/y1 exclusivos; aqui o
# helper rr() faz o mesmo). Não reproduz o tom de noite (noir_tom_estacao), a
# luz das lâmpadas nem os personagens: o objetivo é comparar a sombra de contato
# padrão (0,35) antes/depois, e a geometria do cenário.
ST_FEET = 206
ST_DOOR = 56
ST_POL = 300
SOMBRA_PADRAO = 0.35   # station_char: parâmetro _sombra padrão (HEAD: fixo em 0,35)


def rr(c, x0, y0, x1, y1, col):
    """chase_r: retângulo com x1/y1 exclusivos"""
    c.r(x0, y0, x1 - 1, y1 - 1, col)


def sombra_contato(c, x, pes, sombra):
    """station_char: elipse 36x6 sob os pés, com a intensidade de _sombra"""
    ov = Image.new("RGBA", c.img.size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(ov)
    x0 = (x - 18) * CS_Z
    y0 = (pes - 3) * CS_Z
    dd.ellipse([x0, y0, (x + 18) * CS_Z, (pes + 3) * CS_Z], fill=(0, 0, 0, int(255 * sombra)))
    c.img = Image.alpha_composite(c.img.convert("RGBA"), ov).convert("RGB")
    c.d = ImageDraw.Draw(c.img)


def delegacia(versao):
    # versao só escolhe o valor de _sombra: "antes" = HEAD (fixo 0,35), "depois" = atual (padrão 0,35)
    sombra = SOMBRA_PADRAO
    c = Cena()
    rr(c, 0, 0, 426, 240, (76, 92, 106))
    for wx in range(0, 426, 28):
        rr(c, wx, 0, wx + 2, 194, (88, 104, 118))
    rr(c, 0, 150, 426, 194, (60, 86, 84))
    rr(c, 0, 150, 426, 153, (104, 128, 120))
    for tx in range(0, 426, 18):
        rr(c, tx, 153, tx + 1, 194, (50, 74, 72))
    rr(c, 0, 194, 426, 240, (54, 50, 56))
    for fx in range(0, 426, 32):
        rr(c, fx, 194, fx + 1, 240, (70, 66, 72))
    rr(c, 0, 194, 426, 197, (112, 84, 60))
    # porta da rua (fechada) e placa de saída
    rr(c, ST_DOOR - 31, 87, ST_DOOR + 31, 194, (172, 162, 142))
    rr(c, ST_DOOR - 25, 93, ST_DOOR + 25, 194, (96, 56, 24))
    rr(c, ST_DOOR - 18, 68, ST_DOOR + 18, 80, (30, 120, 70))
    rr(c, ST_DOOR - 12, 73, ST_DOOR + 6, 75, (226, 240, 220))
    rr(c, ST_DOOR + 2, 71, ST_DOOR + 6, 77, (226, 240, 220))
    # quadro de pistas
    paper = (228, 220, 190)
    rr(c, 96, 64, 196, 134, (96, 64, 38))
    rr(c, 99, 67, 193, 131, (150, 108, 66))
    rr(c, 106, 74, 126, 94, paper)
    rr(c, 134, 72, 152, 86, paper)
    rr(c, 160, 76, 184, 98, (70, 100, 170))
    rr(c, 162, 78, 182, 96, (226, 240, 250))
    rr(c, 108, 104, 130, 124, paper)
    rr(c, 142, 100, 162, 122, paper)
    rr(c, 168, 108, 186, 124, paper)
    for (x, y) in [(114, 82), (141, 77), (170, 85), (150, 109)]:
        rr(c, x, y, x + 4, y + 4, (200, 40, 48))
    # arquivos
    for ai in range(3):
        ay = 118 + ai * 26
        rr(c, 208, ay, 246, ay + 24, (104, 110, 116))
        rr(c, 208, ay, 246, ay + 2, (140, 146, 150))
        rr(c, 220, ay + 9, 234, ay + 12, (40, 44, 48))
        rr(c, 222, ay + 4, 232, ay + 7, (226, 220, 190))
    # planta
    rr(c, 386, 176, 402, 194, (150, 82, 56))
    rr(c, 384, 174, 404, 178, (176, 100, 66))
    rr(c, 378, 150, 388, 176, (54, 110, 66))
    rr(c, 392, 140, 400, 176, (70, 130, 78))
    rr(c, 402, 156, 412, 176, (54, 110, 66))
    # lâmpadas (só o corpo; o brilho não é reproduzido)
    for lx in (120, 330):
        rr(c, lx - 6, 102, lx + 6, 117, (128, 96, 36))
        rr(c, lx - 2, 93, lx + 2, 114, (212, 166, 50))
        rr(c, lx - 6, 78, lx + 6, 84, (246, 226, 124))
    # mesa do policial (parte que o Lazaros não cobre)
    rr(c, 262, 166, 352, 206, (92, 58, 34))
    rr(c, 258, 162, 356, 168, (136, 92, 52))
    rr(c, 266, 172, 348, 202, (78, 48, 28))
    rr(c, 304, 172, 306, 202, (60, 36, 22))
    rr(c, 284, 182, 296, 186, (200, 160, 70))
    rr(c, 316, 182, 328, 186, (200, 160, 70))
    rr(c, 268, 156, 288, 162, paper)
    rr(c, 336, 152, 344, 162, (204, 204, 200))
    rr(c, 296, 162, 312, 166, (226, 190, 80))
    # Lazaros: só a sombra de contato (o corpo é o sprite já testado na casa)
    sombra_contato(c, 150, ST_FEET, sombra)
    c.escurece(0)   # sem tom de noite neste preview
    return c


def salva(img, nome, versao):
    os.makedirs(SAIDA, exist_ok=True)
    out = os.path.join(SAIDA, "%s_%s.png" % (nome, versao))
    img.save(out)
    return out


def etiqueta(img, rotulo):
    """Rótulo fixo no topo: deixa claro que é preview PIL, não runtime."""
    img = img.convert("RGB")
    d = ImageDraw.Draw(img)
    f = fonte(FONTE_BOLD, 14)
    d.rectangle([0, 0, img.width, 22], fill=(0, 0, 0))
    d.text((8, 4), rotulo, font=f, fill=(255, 220, 120))
    return img


def main():
    cenas = {
        "menu": menu,
        "acordou": acordou,
        "quarto": quarto,
        "banheiro": banheiro,
        "cozinha": cozinha,
        "painel": painel,
        "delegacia": delegacia,
    }
    for nome, fn in cenas.items():
        for versao in ("antes", "depois"):
            img = fn(versao)
            if isinstance(img, Cena):
                img = img.img
            img = etiqueta(img, "PREVIEW PIL (nao e runtime) | %s | %s" % (nome, versao))
            print(os.path.relpath(salva(img, nome, versao), RAIZ))

    # prova de igualdade: a delegacia não pode ter mudado
    a = np.array(delegacia("antes").img)
    b = np.array(delegacia("depois").img)
    print("  delegacia antes x depois: %s" % ("IDÊNTICAS (pixel a pixel)" if np.array_equal(a, b) else "DIFERENTES"))

    # medição: luminância mediana e se há contraste entre móvel e parede
    for nome in ("quarto", "cozinha", "banheiro", "delegacia"):
        for versao in ("antes", "depois"):
            arr = np.array(cenas[nome](versao).img.convert("L"), dtype=float) if isinstance(
                cenas[nome](versao), Cena) else None
            if arr is not None:
                print("  %-9s %-7s mediana %5.1f   escuro(<60) %4.1f%%" % (
                    nome, versao, np.median(arr), 100 * (arr < 60).mean()))


if __name__ == "__main__":
    main()
