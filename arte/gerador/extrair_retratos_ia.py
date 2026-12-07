# Extrai os 6 painéis (expressões) de cada folha de retratos gerada por IA e
# monta o sprite 239x241 (fundo transparente) usado na caixa de diálogo.
#
# Uso: python3 extrair_retratos_ia.py
# Entrada : arte/retratos_ia/folha_pixel_<id>.png  (grade 3x2)
#           arte/retratos_ia/ref_joao_folha.png    (folha do João enviada pelo jogador)
# Saída  : arte/retratos_ia/spr_<id>_retrato.png   (6 quadros lado a lado, 1434x241)
import collections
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


def margem_escura(cel, min_regiao=20):
    """Devolve (x0, y0, x1, y1) do miolo do painel, cortando a moldura escura.

    A moldura aparece como faixas longas e escuras.  O miolo comeca depois da
    primeira faixa escura que antecede uma regiao clara (o interior do painel)
    e termina antes da ultima faixa escura precedida por uma regiao clara.
    """
    w, h = cel.size
    px = cel.load()
    fl = [sum(1 for x in range(w) if sum(px[x, y]) / 3 < 120) / w for y in range(h)]
    fc = [sum(1 for y in range(h) if sum(px[x, y]) / 3 < 120) / h for x in range(w)]
    cy = _grupos([y for y in range(h) if fl[y] > 0.72])
    cx = _grupos([x for x in range(w) if fc[x] > 0.72])
    x0 = max(cx[0]) + 2 if cx else 0
    x1 = min(cx[-1]) - 2 if cx else w
    y0 = 0
    for g in cy:
        d = g[-1] + 1
        if d < h and all(fl[y] < 0.72 for y in range(d, min(h, d + min_regiao))):
            y0 = d
            break
    y1 = h
    for g in reversed(cy):
        a = g[0] - 1
        if a >= 0 and all(fl[y] < 0.72 for y in range(max(0, a - min_regiao + 1), a + 1)):
            y1 = g[0]
            break
    if x1 - x0 < w * 0.5 or y1 - y0 < h * 0.5:      # moldura nao detectada
        x0, y0, x1, y1 = int(w * 0.10), int(h * 0.10), int(w * 0.90), int(h * 0.90)
    return x0, y0, x1, y1


def fundo_transparente(cel, thresh=45):
    """Deixa o fundo (cor dos cantos) transparente.

    O flood fill parte dos quatro cantos e remove tudo que e contiguo a eles
    com cor parecida -- o fundo claro do painel e tambem a moldura e o rodape,
    que encostam nas bordas.  O personagem, cercado pelo proprio contorno,
    nao e atingido.
    """
    cel = cel.convert('RGB')
    tmp = cel.copy()
    w, h = tmp.size
    for c in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        ImageDraw.floodfill(tmp, c, FUNDO, thresh=thresh)
    rgba = cel.convert('RGBA')
    mask = tmp.load()
    px = rgba.load()
    for y in range(h):
        for x in range(w):
            if mask[x, y] == FUNDO:
                px[x, y] = (0, 0, 0, 0)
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


def fundo_cor(miolo, limiar=48):
    """Remove o fundo pela cor dominante do painel (a moda) e pelas cores das
    bordas laterais.

    O flood fill das bordas nao alcanca o fundo quando a moldura tem cor
    propria; por isso comparamos cada pixel com a cor mais frequente do
    painel.  Painéis com dois fundos (ex.: creme em cima e piso azul embaixo)
    tambem pedem as cores que aparecem com frequencia nas colunas das bordas.
    O personagem, cercado pelo contorno, permanece.
    """
    import numpy as np
    arr = np.asarray(miolo.convert('RGB')).astype(np.int32)
    h, w, _ = arr.shape
    q = (arr // 8 * 8).reshape(-1, 3)
    cont = collections.Counter(map(tuple, q))
    cores = [np.array(cont.most_common(1)[0][0], dtype=np.int32)]
    bordas = []
    for y in range(h):
        for x in list(range(0, 3)) + list(range(w - 3, w)):
            bordas.append(tuple((arr[y, x] // 8 * 8).tolist()))
    cb = collections.Counter(bordas)
    tot = sum(cb.values())
    for c, n in cb.items():
        if n / tot >= 0.02:
            v = np.array(c, dtype=np.int32)
            if all(np.abs(v - k).max() > 24 for k in cores):
                cores.append(v)
    # cores neutras (fundo creme/branco) pedem tolerancia curta; cores saturadas
    # (ex.: o piso azul do Pedro) tem sombra e gradiente, entao a tolerancia e
    # maior para nao sobrar a borda escura do fundo.
    toler = [(95 if int(c.max()) - int(c.min()) > 40 else limiar) for c in cores]
    rgba = miolo.convert('RGBA')
    px = rgba.load()
    for y in range(h):
        for x in range(w):
            for c, t in zip(cores, toler):
                if np.sqrt(((arr[y, x] - c) ** 2).sum()) < t:
                    px[x, y] = (0, 0, 0, 0)
                    break
    return rgba


def limpa_residuos(rgba, min_frac=0.02):
    """Remove pedacos soltos (restos de moldura/rodape) que sobraram do fundo.

    Mantem o maior componente e os que tiverem ao menos min_frac do seu tamanho.
    """
    from collections import deque
    w, h = rgba.size
    px = rgba.load()
    mask = [[px[x, y][3] > 40 for x in range(w)] for y in range(h)]
    rot = [[0] * w for _ in range(h)]
    comps = []
    for y in range(h):
        for x in range(w):
            if mask[y][x] and rot[y][x] == 0:
                n = len(comps) + 1
                q = deque([(y, x)])
                rot[y][x] = n
                pts = []
                while q:
                    cy, cx = q.popleft()
                    pts.append((cx, cy))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < h and 0 <= nx < w and mask[ny][nx] and rot[ny][nx] == 0:
                            rot[ny][nx] = n
                            q.append((ny, nx))
                comps.append(pts)
    if not comps:
        return rgba
    comps.sort(key=len, reverse=True)
    keep = set()
    for i, pts in enumerate(comps):
        if i == 0 or len(pts) >= min_frac * len(comps[0]):
            keep.update(pts)
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    op = out.load()
    for (x, y) in keep:
        op[x, y] = px[x, y]
    return out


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
            quadros.append(ajusta(apara_bordas(limpa_residuos(fundo_cor(miolo)))))
        folha_sprite = Image.new('RGBA', (SPR_W * nq, SPR_H), (0, 0, 0, 0))
        for i, q in enumerate(quadros):
            folha_sprite.paste(q, (i * SPR_W, 0))
        saida = os.path.join(IA, 'spr_%s_retrato.png' % _id)
        folha_sprite.save(saida)
        print('%-9s -> %s  (%dx%d, %d quadros)' % (_id, os.path.basename(saida),
              folha_sprite.width, folha_sprite.height, nq))


if __name__ == '__main__':
    main()
