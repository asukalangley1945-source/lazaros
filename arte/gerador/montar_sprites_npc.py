# Monta os sprites de personagem 16x32 (spr_<id>_<dir>) com 4 quadros.
# Entrada : gerar_personagens.py (CHARS + make) -- os pixels sao gerados aqui mesmo
# Saida   : detetive/detetive/sprites/spr_<id>_<dir>/ (1 camada + 4 quadros)
#           + entradas novas em detetive/detetive/detetive.yyp
#
# Formato do .yy: igual ao dos sprites ja existentes (origin 7 = base centrada,
# xorigin 8, yorigin 32, sequence 4 quadros a 8 quadros/s).
import os
import re
import shutil
import sys
import uuid

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_personagens import make  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, 'detetive', 'detetive')
YYP = os.path.join(PROJ, 'detetive.yyp')

IDS = ['joao', 'vizinha', 'maria', 'pedro', 'assassino',
       'seuze', 'nina', 'cosme', 'ritinha', 'lazaros']
DIRS = ['down', 'up', 'left', 'right']
SPR_W, SPR_H = 16, 32
NQ = 4


def _uuid(*partes):
    """UUID fixo (uuid5): regerar nao muda os arquivos."""
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'spr_npc/' + '/'.join(partes)))


def bbox(quadros):
    """Caixa do sprite: uniao dos pixels opacos dos 4 quadros."""
    x0, y0, x1, y1 = SPR_W, SPR_H, -1, -1
    for q in quadros:
        caixa = q.getchannel('A').getbbox()
        if caixa is None:
            continue
        x0 = min(x0, caixa[0]); y0 = min(y0, caixa[1])
        x1 = max(x1, caixa[2] - 1); y1 = max(y1, caixa[3] - 1)
    if x1 < 0:
        return 0, 0, SPR_W - 1, SPR_H - 1
    return x0, y0, x1, y1


def yy_sprite(nome, quadros, camada, bb):
    bb_l, bb_t, bb_r, bb_b = bb
    frames = ',\n'.join(
        '    {"$GMSpriteFrame":"v1","%%Name":"%s","name":"%s","resourceType":"GMSpriteFrame","resourceVersion":"2.0",}'
        % (q, q) for q in quadros)
    layers = (
        '    {"$GMImageLayer":"","%%Name":"%s","blendMode":0,"displayName":"default","isLocked":false,'
        '"name":"%s","opacity":100.0,"resourceType":"GMImageLayer","resourceVersion":"2.0","visible":true,}'
        % (camada, camada))
    keys = ',\n'.join(
        '            {"$Keyframe<SpriteFrameKeyframe>":"","Channels":{\n'
        '                "0":{"$SpriteFrameKeyframe":"","Id":{"name":"%s","path":"sprites/%s/%s.yy",},'
        '"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",},\n'
        '              },"Disabled":false,"id":"%s","IsCreationKey":false,"Key":%d.0,"Length":1.0,'
        '"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,}'
        % (q, nome, nome, _uuid(nome, 'key', str(i)), i) for i, q in enumerate(quadros))
    return '''{
  "$GMSprite":"v2",
  "%%Name":"%(nome)s",
  "bboxMode":0,
  "bbox_bottom":%(bb_b)s,
  "bbox_left":%(bb_l)s,
  "bbox_right":%(bb_r)s,
  "bbox_top":%(bb_t)s,
  "collisionKind":1,
  "collisionTolerance":0,
  "DynamicTexturePage":false,
  "edgeFiltering":false,
  "For3D":false,
  "frames":[
%(frames)s
  ],
  "gridX":0,
  "gridY":0,
  "height":%(h)s,
  "HTile":false,
  "layers":[
%(layers)s
  ],
  "name":"%(nome)s",
  "nineSlice":null,
  "origin":7,
  "parent":{
    "name":"detetive",
    "path":"detetive.yyp",
  },
  "preMultiplyAlpha":false,
  "resourceType":"GMSprite",
  "resourceVersion":"2.0",
  "sequence":{
    "$GMSequence":"v1",
    "%%Name":"%(nome)s",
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
    "length":%(nq)d.0,
    "lockOrigin":false,
    "moments":{"$KeyframeStore<MomentsEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MomentsEventKeyframe>","resourceVersion":"2.0",},
    "name":"%(nome)s",
    "playback":1,
    "playbackSpeed":8.0,
    "playbackSpeedType":0,
    "resourceType":"GMSequence",
    "resourceVersion":"2.0",
    "showBackdrop":true,
    "showBackdropImage":false,
    "timeUnits":1,
    "tracks":[
      {"$GMSpriteFramesTrack":"","builtinName":0,"events":[],"inheritsTrackColour":true,"interpolation":1,"isCreationTrack":false,"keyframes":{"$KeyframeStore<SpriteFrameKeyframe>":"","Keyframes":[
%(keys)s
          ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>","resourceVersion":"2.0",},"modifiers":[],"name":"frames","resourceType":"GMSpriteFramesTrack","resourceVersion":"2.0","spriteId":null,"trackColour":0,"tracks":[],"traits":0,},
    ],
    "visibleRange":null,
    "volume":1.0,
    "xorigin":8,
    "yorigin":32,
  },
  "swatchColours":null,
  "swfPrecision":0.5,
  "textureGroupId":{
    "name":"Default",
    "path":"texturegroups/Default",
  },
  "type":0,
  "VTile":false,
  "width":%(w)s,
}''' % {'nome': nome, 'frames': frames, 'layers': layers, 'keys': keys,
        'w': SPR_W, 'h': SPR_H, 'bb_l': bb_l, 'bb_t': bb_t, 'bb_r': bb_r,
        'bb_b': bb_b, 'nq': NQ}


def monta(_id, dirs):
    """Gera os 4 sprites (um por direcao) do personagem _id."""
    # O gerador mantém o nome artístico legado; no jogo, o vigia é assassino.
    folhas = make('encapuzado' if _id == 'assassino' else _id)
    for d in DIRS:
        nome = 'spr_%s_%s' % (_id, d)
        pasta = os.path.join(PROJ, 'sprites', nome)
        os.makedirs(pasta, exist_ok=True)
        for arq in os.listdir(pasta):
            if arq.endswith('.png') or arq == 'layers':
                caminho = os.path.join(pasta, arq)
                shutil.rmtree(caminho) if os.path.isdir(caminho) else os.remove(caminho)
        quadros_png = folhas[d]
        camada = _uuid(nome, 'camada')
        quadros = []
        for i, q in enumerate(quadros_png):
            fu = _uuid(nome, 'quadro', str(i))
            q.save(os.path.join(pasta, '%s.png' % fu))
            lugar = os.path.join(pasta, 'layers', fu)
            os.makedirs(lugar, exist_ok=True)
            q.save(os.path.join(lugar, '%s.png' % camada))
            quadros.append(fu)
        with open(os.path.join(pasta, '%s.yy' % nome), 'w', encoding='utf-8') as f:
            f.write(yy_sprite(nome, quadros, camada, bbox(quadros_png)))
        print('%-18s 16x32, 1 camada + 4 quadros -> %s' % (nome, pasta))


def _linha_recurso(nome):
    return '    {"id":{"name":"%s","path":"sprites/%s/%s.yy",},},' % (nome, nome, nome)


def _nome_recurso(linha):
    m = re.search(r'"name":"([^"]+)"', linha)
    return m.group(1) if m else ''


def atualiza_yyp(ids):
    """Acrescenta as entradas dos sprites novos no detetive.yyp (na ordem dos sprites)."""
    texto = open(YYP, encoding='utf-8').read()
    novas = ['spr_%s_%s' % (_id, d) for _id in ids for d in DIRS]
    if all(('"%s"' % n) in texto for n in novas):
        print('detetive.yyp: entradas ja estavam la')
        return
    linhas = texto.split('\n')
    eh_sp = lambda l: bool(re.search(r'"path":"sprites/', l)) and _nome_recurso(l).startswith(('spr_', 'Sprite'))
    idx = [i for i, l in enumerate(linhas) if eh_sp(l)]
    nomes = {_nome_recurso(linhas[i]) for i in idx}
    for n in novas:
        if n not in nomes:
            linhas.append(_linha_recurso(n))
    # o bloco de sprites e um trato contiguo: reordena ele por nome e devolve ao lugar
    ini = min(idx)
    # spr_* primeiro, depois Sprite* (a ordem do GameMaker); dentro de cada grupo, nome
    sprites = sorted([l for l in linhas if eh_sp(l)],
                     key=lambda l: (0 if _nome_recurso(l).startswith('spr_') else 1,
                                    _nome_recurso(l).lower()))
    resto = [l for l in linhas if not eh_sp(l)]
    pos = next(i for i, l in enumerate(resto) if _nome_recurso(l).startswith('TileSet'))
    novas_linhas = resto[:pos] + sprites + resto[pos:]
    open(YYP, 'w', encoding='utf-8').write('\n'.join(novas_linhas))
    print('detetive.yyp: %d entradas de sprite novas' % len(novas))


def main():
    ids = sys.argv[1:] or IDS
    for _id in ids:
        monta(_id, DIRS)
    atualiza_yyp(ids)


if __name__ == '__main__':
    main()
