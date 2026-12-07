# Extrai os 6 painéis (expressões) de cada folha de retratos gerada por IA e
# monta o sprite 239x241 (fundo transparente) usado na caixa de diálogo.
#
# Uso: python3 extrair_retratos_ia.py
# Entrada : arte/retratos_ia/folha_pixel_<id>.png  (grade 3x2)
#           arte/retratos_ia/ref_joao_folha.png    (folha do João enviada pelo jogador)
# Saída  : arte/retratos_ia/spr_<id>_retrato.png   (6 quadros lado a lado, 1434x241)
import os
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IA = os.path.join(RAIZ, 'retratos_ia')

# id -> (arquivo da folha, numero de quadros)
FOLHAS = {
    'joao':     ('ref_joao_folha.png', 6),
    'policial': ('folha_pixel_policial.png', 6),
    'vizinha':  ('folha_pixel_vizinha.png', 6),
    'maria':    ('folha_pixel_maria.png', 6),
    'pedro':    ('folha_pixel_pedro.png', 6),
}

SPR_W, SPR_H = 239, 241          # tamanho do sprite no projeto
FUNDO = (255, 0, 255)            # cor sentinela usada no flood fill


def _grupos(lst):
    """Separa indices consecutivos (folga de ate 3 px) em grupos."""
    g = []
    for v in lst:
        if g and v - g[-1][-1] <= 3:
            g[-1].append(v)
        else:
            g.append([v])
    return g


def margem_escura(cel):
    """Devolve (x0, y0, x1, y1) do miolo do painel, cortando a moldura escura.

    A moldura aparece como linhas longas e escuras.  O miolo comeca depois do
    primeiro grupo de linhas escuras e termina antes do ultimo grupo.
    """
    w, h = cel.size
    px = cel.load()
    fl = [sum(1 for x in range(w) if sum(px[x, y]) / 3 < 120) / w for y in range(h)]
    fc = [sum(1 for y in range(h) if sum(px[x, y]) / 3 < 120) / h for x in range(w)]
    cy = _grupos([y for y in range(h) if fl[y] > 0.72])
    cx = _grupos([x for x in range(w) if fc[x] > 0.72])
    x0 = max(cx[0]) + 2 if cx else 0
    x1 = min(cx[-1]) - 2 if cx else w
    y0 = max(cy[0]) + 2 if cy else 0
    y1 = min(cy[-1]) - 2 if cy else h
    if x1 - x0 < w * 0.5 or y1 - y0 < h * 0.5:      # moldura nao detectada
        x0, y0, x1, y1 = int(w * 0.10), int(h * 0.10), int(w * 0.90), int(h * 0.90)
    return x0, y0, x1, y1


def fundo_transparente(cel):
    """Deixa o fundo (cor dos cantos) transparente."""
    cel = cel.convert('RGB')
    tmp = cel.copy()
    w, h = tmp.size
    for c in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        ImageDraw.floodfill(tmp, c, FUNDO, thresh=38)
    rgba = cel.convert('RGBA')
    mask = tmp.load()
    al = rgba.getchannel('A').load()
    for y in range(h):
        for x in range(w):
            if mask[x, y] == FUNDO:
                al[x, y] = 0
    return rgba


def apara_bordas(rgba, limiar=0.85, max_cortes=8):
    """Corta as bordas do miolo que ficaram quase inteiramente escuras (resto de moldura)."""
    for _ in range(max_cortes):
        w, h = rgba.size
        if w < 20 or h < 20:
            break
        px = rgba.load()

        def escuridao(x0, y0, x1, y1):
            n = t = 0
            for y in range(y0, y1):
                for x in range(x0, x1):
                    t += 1
                    r, g, b, a = px[x, y]
                    if a > 40 and (r + g + b) / 3 < 120:
                        n += 1
            return n / max(1, t)

        if escuridao(0, 0, w, 1) > limiar:
            rgba = rgba.crop((0, 1, w, h)); continue
        if escuridao(0, h - 1, w, h) > limiar:
            rgba = rgba.crop((0, 0, w, h - 1)); continue
        if escuridao(0, 0, 1, h) > limiar:
            rgba = rgba.crop((1, 0, w, h)); continue
        if escuridao(w - 1, 0, w, h) > limiar:
            rgba = rgba.crop((0, 0, w - 1, h)); continue
        break
    return rgba


def ajusta(rgba):
    """Redimensiona para caber em SPR_W x SPR_H (mantendo proporcao) e centraliza."""
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    w, h = rgba.size
    esc = min(SPR_W / w, SPR_H / h)
    rgba = rgba.resize((max(1, round(w * esc)), max(1, round(h * esc))), Image.LANCZOS)
    tela = Image.new('RGBA', (SPR_W, SPR_H), (0, 0, 0, 0))
    tela.paste(rgba, ((SPR_W - rgba.width) // 2, (SPR_H - rgba.height) // 2), rgba)
    return tela


def main():
    os.makedirs(IA, exist_ok=True)
    for _id, (arq, nq) in FOLHAS.items():
        folha = Image.open(os.path.join(IA, arq)).convert('RGB')
        W, H = folha.size
        pw, ph = W // 3, H // 2
        quadros = []
        for i in range(nq):
            r, c = divmod(i, 3)
            painel = folha.crop((c * pw, r * ph, (c + 1) * pw, (r + 1) * ph))
            x0, y0, x1, y1 = margem_escura(painel)
            miolo = painel.crop((x0, y0, x1, y1))
            quadros.append(ajusta(apara_bordas(fundo_transparente(miolo))))
        folha_sprite = Image.new('RGBA', (SPR_W * nq, SPR_H), (0, 0, 0, 0))
        for i, q in enumerate(quadros):
            folha_sprite.paste(q, (i * SPR_W, 0))
        saida = os.path.join(IA, 'spr_%s_retrato.png' % _id)
        folha_sprite.save(saida)
        print('%-9s -> %s  (%dx%d, %d quadros)' % (_id, os.path.basename(saida),
              folha_sprite.width, folha_sprite.height, nq))


if __name__ == '__main__':
    main()
