# Extrai os retratos das folhas ROTULADAS (geradas por IA) e monta a folha 3x2
# de quadros 80x80 na ordem das expressões do jogo.
#
# Entradas (em arte/retratos_ia/):
#   ref_policial_folha.png  policial, grade 3 col x 2 lin
#   ref_maria_folha.png     maria, grade 3 col x 2 lin
#   ref_pedro_folha.png     pedro, grade 3 col x 2 lin
#   ref_joao_folha.png      joao, grade 3 col x 2 lin
#   ref_vizinha_folha.png   vizinha, grade 3 col x 2 lin (gerada; fundo claro e
#                           liso, sem moldura escura -> paineis_gerada)
#
# (a folha antiga ref_folha_novos.png tinha maria, pedro e policial juntos,
#  2 col x 3 lin por personagem; foi trocada pelas tres folhas de cima)
#
# Rótulos de cada painel (leitura da esquerda para a direita, de cima para baixo):
#   FELIZ, TRISTE, ASSUSTADO, NEUTRO, SURPRESO, COM RAIVA
#
# Ordem do jogo (scr_dialog): 0 neutro, 1 feliz, 2 assustado, 3 triste,
# 4 surpreso, 5 raiva.  Por isso os quadros são reordenados aqui.
#
# Saída: arte/retratos/spr_<id>_retrato.png  (240x160 = folha 3x2 de 80x80)
#
# Uso: python3 extrair_retratos_rotulados.py
#      (depois: python3 montar_sprites_port.py)
#      (este script fica em arte/gerador/ e escreve em arte/retratos/)
import collections
import os

import numpy as np
from PIL import Image

from extrair_retratos_ia import limpa_residuos

GER = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(GER)
IA = os.path.join(RAIZ, 'retratos_ia')
OUT = os.path.join(RAIZ, 'retratos')

N = 80                       # quadro do sprite
COLS, LINHAS = 3, 2          # folha 3x2

# quadro do sprite -> posição na folha (ordem de leitura)
ORDEM = [3, 0, 2, 1, 4, 5]   # neutro, feliz, assustado, triste, surpreso, raiva


def _faixas_lim(frac, lim, tam_min):
    """Trechos consecutivos em que frac >= lim, com pelo menos tam_min de comprimento."""
    f = []
    ini = None
    for i, v in enumerate(frac):
        if v >= lim:
            if ini is None:
                ini = i
        elif ini is not None:
            if i - ini >= tam_min:
                f.append((ini, i))
            ini = None
    if ini is not None and len(frac) - ini >= tam_min:
        f.append((ini, len(frac)))
    return f


def _faixas(frac, tam_min):
    """Trechos consecutivos que NÃO são faixa escura (fração de pixels claros >= 2%).

    As molduras e os intervalos entre painéis quase não têm pixels claros; as
    faixas de rótulo são curtas (menos de tam_min) e ficam de fora.
    """
    return _faixas_lim(frac, 0.02, tam_min)


def paineis(img):
    """Devolve (colunas, linhas): trechos (início, fim) dos painéis claros da folha."""
    a = np.asarray(img.convert('RGB')).astype(int).mean(axis=2)
    claro = a > 150
    return _faixas(claro.mean(axis=0), 80), _faixas(claro.mean(axis=1), 80)


def paineis_gerada(img):
    """Painéis de uma folha gerada por IA (fundo claro e liso, sem moldura escura).

    Devolve (colunas, linhas) dos painéis.  As faixas de rótulo (o texto embaixo
    de cada painel) ocupam quase toda a largura e são descartadas: o painel é a
    parte de cima do grupo de linhas.
    """
    a = np.asarray(img.convert('RGB')).astype(int)
    fundo = a[2, 2]
    cont = np.abs(a - fundo).max(axis=2) > 40
    lin = cont.mean(axis=1)
    col = cont.mean(axis=0)
    grupos = _faixas(lin, 5)
    rotulos = _faixas_lim(lin, 0.9, 5)
    linhas = []
    for (g0, g1) in grupos:
        fim = g1
        for (r0, r1) in rotulos:
            if r0 >= g0 and r1 <= g1 and r0 - g0 > 20:
                fim = r0          # o rótulo fica embaixo do painel
        linhas.append((g0, fim))
    return _faixas(col, 0.02), linhas


def fundo_borda(miolo, toler=48, incluir_dominante=False):
    """Deixa transparente só o fundo que encosta nas bordas do painel.

    O fundo é claro e liso (branco/cinza).  Comparar a cor com o painel inteiro
    apagaria também o branco dos olhos nas expressões de susto e surpresa; por
    isso o preenchimento parte das bordas e para no contorno escuro do personagem.

    incluir_dominante: alguns painéis (folha gerada) têm o fundo claro fora das
    cores mais frequentes da borda; a cor dominante do painel resolve isso.
    """
    rgb = np.asarray(miolo.convert('RGB')).astype(int)
    h, w, _ = rgb.shape
    q = rgb // 8 * 8
    borda = [tuple(q[y, x]) for y in range(h) for x in (0, w - 1)]
    borda += [tuple(q[y, x]) for x in range(w) for y in (0, h - 1)]
    # fundo claro: as cores mais frequentes das bordas que nao sao escuras demais.
    # (a borda do painel pode ser cinza-medio, ex.: 160 -- se o corte fosse 170 o
    # fundo nao era removido e o quadro ficava opaco)
    comuns = collections.Counter(borda).most_common(4)
    if incluir_dominante:
        comuns = comuns + collections.Counter(map(tuple, q.reshape(-1, 3))).most_common(2)
    cores = [np.array(c) for c, _ in comuns if sum(c) / 3 > 150]
    if not cores:
        return miolo.convert('RGBA')

    def parece_fundo(y, x):
        return any(np.abs(rgb[y, x] - c).max() <= toler for c in cores)

    fundo = np.zeros((h, w), dtype=bool)
    fila = collections.deque()
    for y in range(h):
        for x in range(w):
            if (y in (0, h - 1) or x in (0, w - 1)) and parece_fundo(y, x):
                fundo[y, x] = True
                fila.append((y, x))
    while fila:
        y, x = fila.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not fundo[ny, nx] and parece_fundo(ny, nx):
                fundo[ny, nx] = True
                fila.append((ny, nx))
    rgba = np.asarray(miolo.convert('RGBA')).copy()
    rgba[fundo, 3] = 0
    return Image.fromarray(rgba)


def ajusta(rgba, w=N, h=N):
    """Encaixa o personagem em w x h (mantendo a proporção) e centraliza."""
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    cw, ch = rgba.size
    esc = min(w / cw, h / ch)
    rgba = rgba.resize((max(1, round(cw * esc)), max(1, round(ch * esc))), Image.LANCZOS)
    tela = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    tela.paste(rgba, ((w - rgba.width) // 2, (h - rgba.height) // 2), rgba)
    return tela


def corta_moldura(miolo):
    """Tira a moldura escura da folha gerada, ficando só o interior de fundo claro.

    A folha gerada tem uma moldura escura em volta de cada painel; a caixa que
    paineis_gerada devolve a inclui.  O fundo claro do painel e a maior regiao
    clara (a margem branca do lado de fora da moldura e menor e esta separada
    por ela), entao a caixa da moldura e trocada pela caixa dessa regiao.
    """
    a = np.asarray(miolo.convert('RGB')).astype(int)
    claro = a.mean(axis=2) > 200
    h, w = claro.shape
    rot = np.zeros((h, w), bool)
    melhor = None
    for y in range(h):
        for x in range(w):
            if not claro[y, x] or rot[y, x]:
                continue
            dq = collections.deque([(y, x)])
            rot[y, x] = True
            xs, ys = [], []
            while dq:
                cy, cx = dq.popleft()
                xs.append(cx); ys.append(cy)
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and claro[ny, nx] and not rot[ny, nx]:
                        rot[ny, nx] = True
                        dq.append((ny, nx))
            if melhor is None or len(xs) > melhor[0]:
                melhor = (len(xs), min(xs), max(xs), min(ys), max(ys))
    if melhor is None:
        return miolo
    _, x0, x1, y0, y1 = melhor
    return miolo.crop((x0, y0, x1 + 1, y1 + 1))


def quadro(img, box, gerada=False):
    # afasta 2 px das bordas: a faixa detectada inclui uma sombra/separador
    # cinza-medio, que senao vira a "cor de fundo" e o flood fill nao sai
    x0, y0, x1, y1 = box
    miolo = img.crop((x0, y0, x1, y1))
    if gerada:
        miolo = corta_moldura(miolo)
    else:
        miolo = miolo.crop((2, 2, miolo.width - 2, miolo.height - 2))
    return ajusta(limpa_residuos(fundo_borda(miolo, incluir_dominante=gerada)))


def monta(quadros_folha, nome):
    """Reordena os quadros da folha para a ordem do jogo e grava a folha 3x2."""
    folha = Image.new('RGBA', (N * COLS, N * LINHAS), (0, 0, 0, 0))
    for i, pos in enumerate(ORDEM):
        folha.paste(quadros_folha[pos], ((i % COLS) * N, (i // COLS) * N))
    saida = os.path.join(OUT, 'spr_%s_retrato.png' % nome)
    folha.save(saida)
    print('%-9s -> %s' % (nome, os.path.basename(saida)))


def main():
    os.makedirs(OUT, exist_ok=True)

    # tres folhas novas: um personagem por folha, grade 3 col x 2 lin
    for nome in ['policial', 'maria', 'pedro']:
        img = Image.open(os.path.join(IA, 'ref_%s_folha.png' % nome)).convert('RGB')
        cols, lins = paineis(img)
        assert len(cols) == 3 and len(lins) == 2, (nome, cols, lins)
        qs = [quadro(img, (x0, y0, x1, y1))
              for (y0, y1) in lins for (x0, x1) in cols]
        monta(qs, nome)

    # folha do João (3 colunas x 2 linhas)
    img = Image.open(os.path.join(IA, 'ref_joao_folha.png')).convert('RGB')
    cols, lins = paineis(img)
    assert len(cols) == 3 and len(lins) == 2, (cols, lins)
    qs = [quadro(img, (x0, y0, x1, y1)) for (y0, y1) in lins for (x0, x1) in cols]
    monta(qs, 'joao')

    # folha da vizinha (gerada por IA, 3 colunas x 2 linhas, mesmo roteiro de
    # rótulos: FELIZ, TRISTE, ASSUSTADO, NEUTRO, SURPRESO, COM RAIVA)
    img = Image.open(os.path.join(IA, 'ref_vizinha_folha.png')).convert('RGB')
    cols, lins = paineis_gerada(img)
    assert len(cols) == 3 and len(lins) == 2, (cols, lins)
    qs = [quadro(img, (x0, y0, x1, y1), gerada=True)
          for (y0, y1) in lins for (x0, x1) in cols]
    monta(qs, 'vizinha')


if __name__ == '__main__':
    main()
