# Gera o interior da geladeira em pixel art (426x240, a surface da casa).
# Entrada : nada (a forma e desenhada aqui, com a paleta da casa em mente)
# Saida   : detetive/detetive/sprites/spr_geladeira_int/ (1 quadro + .yy)
#           + entrada nova em detetive/detetive/detetive.yyp
#           + arte/gerador/preview_geladeira.png (2x, para conferir)
#
# O desenho replica o enquadramento que casa_geladeira_pinta() fazia por codigo
# (surface 426x240, ampliada 3x), incluindo as caixas de clique de
# casa_geladeira_item_em(): geleia, marmita, leite, pao, verduras, mostarda,
# vinho e azeite. Se o item mudou de lugar aqui, a caixa de clique junto.
import os
import re
import shutil
import sys
import uuid

from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, 'detetive', 'detetive')
YYP = os.path.join(PROJ, 'detetive.yyp')
PASTA = os.path.join(PROJ, 'sprites', 'spr_geladeira_int')
W, H = 426, 240

# ---------------------------------------------------------------------------
# Paleta (fria por natureza: e o ponto frio da cozinha ambar; so a luz do teto
# e que puxa para o neutro). Quantizada no fim para garantir o conjunto.
# ---------------------------------------------------------------------------
PAL = [
    (10, 13, 13),    # 0  contorno / fundo
    (20, 25, 25),    # 1  metal muito escuro
    (29, 38, 37),    # 2  gaveta escura
    (36, 45, 44),    # 3  porta da geladeira
    (44, 55, 51),    # 4  painel traseiro
    (55, 66, 62),    # 5  parede lateral
    (66, 79, 74),    # 6  porta interna
    (75, 90, 79),    # 7  teto
    (93, 111, 112),  # 8  metal claro (caixa de leite)
    (109, 111, 91),  # 9  vidro do pote
    (120, 140, 132), # 10 vidro da prateleira
    (139, 158, 136), # 11 vidro claro
    (166, 171, 151), # 12 rotulo / metal medio
    (176, 202, 157), # 13 luz do teto
    (205, 226, 188), # 14 nucleo da luz
    (95, 55, 45),    # 15 geleia
    (113, 103, 75),  # 16 comida da marmita
    (150, 120, 80),  # 17 pao
    (67, 84, 60),    # 18 verdura escura
    (93, 105, 68),   # 19 verdura clara / caixa
    (60, 60, 45),    # 20 casca / semente
]
C = {i: c for i, c in enumerate(PAL)}


def nova():
    img = Image.new('RGB', (W, H), C[0])
    return img, ImageDraw.Draw(img)


def r(d, x0, y0, x1, y1, cor):
    d.rectangle([x0, y0, x1, y1], fill=C[cor])


def poli(d, pts, cor):
    d.polygon(pts, fill=C[cor])


def elip(d, x0, y0, x1, y1, cor):
    d.ellipse([x0, y0, x1, y1], fill=C[cor])


def contorno(d, x0, y0, x1, y1, cor=C[0]):
    d.rectangle([x0, y0, x1, y1], outline=cor)


# ---------------------------------------------------------------------------
# 1. Caixa: paredes em perspectiva, teto, painel de fundo e chao
# ---------------------------------------------------------------------------
def caixa(d):
    r(d, 38, 0, 390, 239, 1)          # moldura da caixa
    r(d, 47, 0, 374, 239, 5)          # parede
    # laterais em perspectiva (degraus de 2px para nao ficar reta demais)
    poli(d, [(51, 18), (99, 42), (99, 211), (57, 230)], 5)
    poli(d, [(373, 18), (329, 42), (329, 211), (370, 230)], 5)
    poli(d, [(54, 20), (97, 43), (97, 209), (59, 227)], 4)
    poli(d, [(370, 20), (331, 43), (331, 209), (368, 227)], 4)
    # teto e chao
    poli(d, [(51, 18), (373, 18), (329, 43), (99, 43)], 7)
    poli(d, [(57, 230), (99, 211), (329, 211), (370, 230)], 5)
    # painel de fundo
    r(d, 99, 43, 329, 211, 4)
    # textura fixa do fundo (pontos, como no desenho original)
    for i in range(48):
        sx = 105 + ((i * 37 + 13) % 214)
        sy = 48 + ((i * 23 + 7) % 153)
        r(d, sx, sy, sx + (i % 3), sy + 1, 5 if i % 3 == 0 else 3)


# ---------------------------------------------------------------------------
# 2. Luz do teto + brilho no fundo
# ---------------------------------------------------------------------------
def luz(d):
    r(d, 145, 26, 278, 39, 5)
    r(d, 147, 27, 276, 38, 13)
    r(d, 157, 28, 268, 35, 14)
    # brilho: cone em dithering (xadrez) para nao ficar um bloco solido
    for y in range(35, 92):
        t = (y - 35) / 57.0
        meia = int(66 * (1 - t))
        for x in range(212 - meia, 212 + meia):
            if (x + y) % 2 == 0:
                d.point((x, y), fill=C[13])


# ---------------------------------------------------------------------------
# 3. Prateleiras de vidro
# ---------------------------------------------------------------------------
def prateleira(d, y):
    r(d, 89, y + 5, 345, y + 11, 1)      # sombra sob o vidro
    r(d, 89, y, 345, y + 5, 10)          # vidro
    r(d, 89, y, 345, y + 1, 11)          # brilho do vidro
    r(d, 89, y + 5, 345, y + 6, 5)       # borda inferior
    # suporte
    r(d, 94, y + 6, 97, y + 11, 3)
    r(d, 340, y + 6, 343, y + 11, 3)


# ---------------------------------------------------------------------------
# 4. Os oito itens (nas mesmas caixas de casa_geladeira_item_em)
# ---------------------------------------------------------------------------
def geleia(d):
    r(d, 117, 55, 155, 61, 1)            # tampa
    r(d, 119, 57, 153, 91, 0)            # contorno do corpo
    r(d, 122, 61, 150, 90, 9)            # vidro
    r(d, 124, 70, 148, 88, 15)           # geleia
    r(d, 124, 62, 127, 89, 11)           # brilho do vidro
    r(d, 146, 62, 149, 89, 8)
    r(d, 129, 74, 143, 80, 20)           # semente / fundo do pote


def marmita(d):
    r(d, 208, 66, 288, 73, 0)
    r(d, 211, 69, 285, 91, 1)
    r(d, 215, 73, 281, 89, 8)            # tampa
    r(d, 217, 75, 279, 87, 12)
    r(d, 225, 82, 272, 88, 16)           # comida
    r(d, 227, 83, 270, 85, 17)


def leite(d):
    r(d, 115, 116, 159, 151, 0)
    r(d, 117, 118, 157, 149, 8)
    poli(d, [(115, 116), (137, 103), (159, 116)], 8)   # topo
    r(d, 115, 116, 159, 117, 0)
    r(d, 120, 117, 154, 147, 9)
    r(d, 123, 123, 152, 140, 12)         # rotulo
    r(d, 125, 126, 150, 134, 8)
    r(d, 119, 141, 155, 149, 3)          # base


def pao(d):
    elip(d, 226, 134, 296, 150, 12)      # prato
    elip(d, 228, 136, 294, 150, 8)
    r(d, 226, 138, 297, 151, 3)          # sombra do prato
    elip(d, 249, 130, 282, 146, 17)      # pao
    elip(d, 257, 132, 275, 143, 20)      # casca
    r(d, 252, 133, 258, 142, 17)


def verduras(d):
    r(d, 91, 177, 343, 207, 1)           # gaveta
    r(d, 99, 181, 334, 202, 2)
    r(d, 101, 183, 332, 200, 4)
    poli(d, [(145, 198), (162, 183), (184, 198)], 18)
    poli(d, [(159, 198), (178, 181), (203, 198)], 19)
    r(d, 216, 184, 286, 199, 19)         # caixa de verdura
    r(d, 218, 186, 284, 197, 18)
    r(d, 216, 184, 286, 186, 4)


# ---------------------------------------------------------------------------
# 5. Porta aberta com os bolsos
# ---------------------------------------------------------------------------
def porta(d):
    poli(d, [(353, 17), (426, 4), (426, 236), (353, 221)], 3)
    poli(d, [(361, 25), (421, 14), (421, 228), (361, 214)], 6)
    # tres bolsos
    for y in (84, 151, 207):
        r(d, 356, y, 426, y + 8, 1)
        r(d, 359, y - 1, 426, y + 2, 12)
    # mostarda
    r(d, 365, 66, 389, 82, 0)
    r(d, 367, 69, 387, 80, 19)
    r(d, 369, 71, 385, 78, 20)
    r(d, 365, 66, 389, 68, 16)
    # vinho (garrafa escura)
    r(d, 396, 40, 411, 81, 0)
    r(d, 393, 50, 414, 76, 0)
    r(d, 399, 35, 408, 43, 0)
    r(d, 397, 52, 412, 74, 5)
    r(d, 399, 55, 410, 70, 15)
    r(d, 401, 37, 406, 41, 20)           # rolha
    # azeite
    r(d, 366, 170, 390, 202, 0)
    r(d, 371, 160, 386, 175, 0)
    r(d, 373, 155, 384, 162, 0)
    r(d, 368, 172, 388, 200, 5)
    r(d, 370, 174, 386, 198, 19)
    r(d, 372, 162, 384, 173, 5)
    r(d, 367, 188, 390, 195, 16)         # rotulo


# ---------------------------------------------------------------------------
# 6. Vinheta (como a do codigo original)
# ---------------------------------------------------------------------------
def vinheta(img):
    v = Image.new('L', (W, H), 0)
    dv = ImageDraw.Draw(v)
    dv.rectangle([0, 0, 27, 239], fill=122)
    dv.rectangle([399, 0, 425, 239], fill=122)
    preto = Image.new('RGB', (W, H), (0, 0, 0))
    return Image.composite(preto, img, v)


# ---------------------------------------------------------------------------
def gerar():
    img, d = nova()
    caixa(d)
    luz(d)
    prateleira(d, 91)
    prateleira(d, 150)
    prateleira(d, 206)
    geleia(d)
    marmita(d)
    leite(d)
    pao(d)
    verduras(d)
    porta(d)
    img = vinheta(img)
    # quantiza para a paleta (pixel art de paleta fechada)
    pal_img = Image.new('P', (1, 1))
    pal_img.putpalette([c for rgb in PAL for c in rgb] + [0, 0, 0] * (256 - len(PAL)))
    img = img.quantize(colors=len(PAL), palette=pal_img).convert('RGB')

    os.makedirs(PASTA, exist_ok=True)
    for arq in os.listdir(PASTA):
        caminho = os.path.join(PASTA, arq)
        shutil.rmtree(caminho) if os.path.isdir(caminho) else os.remove(caminho)

    fu = str(uuid.uuid5(uuid.NAMESPACE_URL, 'spr_cena/geladeira/quadro'))
    camada = str(uuid.uuid5(uuid.NAMESPACE_URL, 'spr_cena/geladeira/camada'))
    img.save(os.path.join(PASTA, '%s.png' % fu))
    lugar = os.path.join(PASTA, 'layers', fu)
    os.makedirs(lugar, exist_ok=True)
    img.save(os.path.join(lugar, '%s.png' % camada))

    with open(os.path.join(PASTA, 'spr_geladeira_int.yy'), 'w', encoding='utf-8') as f:
        f.write(yy_sprite('spr_geladeira_int', fu, camada))
    print('spr_geladeira_int 426x240 -> %s' % PASTA)

    # preview 2x
    prev = os.path.join(RAIZ, 'arte', 'gerador')
    os.makedirs(prev, exist_ok=True)
    img.resize((W * 2, H * 2), Image.NEAREST).save(os.path.join(prev, 'preview_geladeira.png'))
    print('preview -> arte/gerador/preview_geladeira.png')
    return img


def yy_sprite(nome, quadro, camada):
    return '''{
  "$GMSprite":"v2",
  "%%Name":"%s",
  "bboxMode":0,
  "bbox_bottom":239,
  "bbox_left":0,
  "bbox_right":425,
  "bbox_top":0,
  "collisionKind":1,
  "collisionTolerance":0,
  "DynamicTexturePage":false,
  "edgeFiltering":false,
  "For3D":false,
  "frames":[
    {"$GMSpriteFrame":"v1","%%Name":"%s","name":"%s","resourceType":"GMSpriteFrame","resourceVersion":"2.0",}
  ],
  "gridX":0,
  "gridY":0,
  "height":240,
  "HTile":false,
  "layers":[
    {"$GMImageLayer":"","%%Name":"%s","blendMode":0,"displayName":"default","isLocked":false,"name":"%s","opacity":100.0,"resourceType":"GMImageLayer","resourceVersion":"2.0","visible":true,}
  ],
  "name":"%s",
  "nineSlice":null,
  "origin":0,
  "parent":{
    "name":"detetive",
    "path":"detetive.yyp",
  },
  "preMultiplyAlpha":false,
  "resourceType":"GMSprite",
  "resourceVersion":"2.0",
  "sequence":{
    "$GMSequence":"v1",
    "%%Name":"%s",
    "autoRecord":true,
    "backdropHeight":768,
    "backdropImageOpacity":0.5,
    "backdropImagePath":"",
    "backdropWidth":1366,
    "backdropXOffset":0.0,
    "backdropYOffset":0.0,
    "events":{"$KeyframeStore<MessageEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MessageEventKeyframe>","resourceVersion":"2.0",},
    "eventStubScript":null,
    "eventToFunction":{},
    "length":1.0,
    "lockOrigin":false,
    "moments":{"$KeyframeStore<MomentsEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MomentsEventKeyframe>","resourceVersion":"2.0",},
    "name":"%s",
    "playback":1,
    "playbackSpeed":1.0,
    "playbackSpeedType":0,
    "resourceType":"GMSequence",
    "resourceVersion":"2.0",
    "showBackdrop":true,
    "showBackdropImage":false,
    "timeUnits":1,
    "tracks":[
      {"$GMSpriteFramesTrack":"","builtinName":0,"events":[],"inheritsTrackColour":true,"interpolation":1,"isCreationTrack":false,"keyframes":{"$KeyframeStore<SpriteFrameKeyframe>":"","Keyframes":[
            {"$Keyframe<SpriteFrameKeyframe>":"","Channels":{
                "0":{"$SpriteFrameKeyframe":"","Id":{"name":"%s","path":"sprites/%s/%s.yy",},"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",},
              },"Disabled":false,"id":"%s","IsCreationKey":false,"Key":0.0,"Length":1.0,"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,}
          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>","resourceVersion":"2.0",},"modifiers":[],"name":"frames","resourceType":"GMSpriteFramesTrack","resourceVersion":"2.0","spriteId":null,"trackColour":0,"tracks":[],"traits":0,},
    ],
    "visibleRange":null,
    "volume":1.0,
    "xorigin":0,
    "yorigin":0,
  },
  "swatchColours":null,
  "swfPrecision":0.5,
  "textureGroupId":{
    "name":"Default",
    "path":"texturegroups/Default",
  },
  "type":0,
  "VTile":false,
  "width":426,
}''' % (nome, quadro, quadro, camada, camada, nome, nome, nome,
        quadro, nome, nome, str(uuid.uuid5(uuid.NAMESPACE_URL, 'spr_cena/geladeira/key')))


def _nome_recurso(linha):
    m = re.search(r'"name":"([^"]+)"', linha)
    return m.group(1) if m else ''


def atualiza_yyp():
    texto = open(YYP, encoding='utf-8').read()
    nome = 'spr_geladeira_int'
    if '"%s"' % nome in texto:
        print('detetive.yyp: entrada ja estava la')
        return
    linhas = texto.split('\n')
    eh_sp = lambda l: bool(re.search(r'"path":"sprites/', l)) and _nome_recurso(l).startswith('spr_')
    idx = [i for i, l in enumerate(linhas) if eh_sp(l)]
    # ATENCAO: a virgula no fim e obrigatoria — sem ela o recurso quebra o JSON
    # do .yyp quando nao e o ultimo do array (foi o que corrompeu o projeto).
    linha = '    {"id":{"name":"%s","path":"sprites/%s/%s.yy",},},' % (nome, nome, nome)
    linhas.append(linha)
    sprites = sorted([l for l in linhas if eh_sp(l)],
                     key=lambda l: _nome_recurso(l).lower())
    resto = [l for l in linhas if not eh_sp(l)]
    pos = next(i for i, l in enumerate(resto) if _nome_recurso(l).startswith('TileSet'))
    open(YYP, 'w', encoding='utf-8').write('\n'.join(resto[:pos] + sprites + resto[pos:]))
    print('detetive.yyp: entrada nova de spr_geladeira_int')


if __name__ == '__main__':
    gerar()
    atualiza_yyp()
