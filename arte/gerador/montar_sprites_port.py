# Monta os retratos 80x80 (spr_port_<id>) com 6 ou 9 quadros de expressao.
# Entrada : arte/retratos/spr_<id>_retrato.png (3 colunas x 2 ou 3 linhas de quadros 80x80)
#           gerada por arte/gerador/gerar_retratos.py
# Saida   : arte/retratos/spr_port_<id>_<i>.png     (80x80, um por expressao)
#           detetive/detetive/sprites/spr_port_<id>/ (1 camada + 6 quadros)
#
# O sprite usa UMA camada e N quadros (o GameMaker monta
# layers/<quadro>/<camada>.png).  A ordem dos quadros e:
#   0 neutro, 1 feliz, 2 assustado, 3 triste, 4 surpreso, 5 raiva,
#   6 desconfiada, 7 preocupada, 8 irritada (quando a folha tem 9 quadros)
import os, re, shutil, uuid
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(RAIZ, 'arte', 'retratos')
PROJ = os.path.join(RAIZ, 'detetive', 'detetive')
YYP = os.path.join(PROJ, 'detetive.yyp')

IDS = ['joao', 'policial', 'vizinha', 'maria', 'pedro',
       'seuze', 'nina', 'cosme', 'ritinha', 'lazaros']
SPR_W, SPR_H = 80, 80


def _uuid(*partes):
    """UUID fixo (uuid5) para o mesmo nome -- regerar nao reescreve os arquivos."""
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'spr_port/' + '/'.join(partes)))


def yy_sprite(nome, quadros, camada, nq):
    """Monta o texto do .yy de um sprite 80x80 com N quadros e 1 camada."""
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
  "bbox_left":0,
  "bbox_right":%(bb_r)s,
  "bbox_top":0,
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
    "playbackSpeed":1.0,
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
  "width":%(w)s,
}''' % {'nome': nome, 'frames': frames, 'layers': layers, 'keys': keys,
        'w': SPR_W, 'h': SPR_H, 'bb_r': SPR_W - 1, 'bb_b': SPR_H - 1, 'nq': nq}


def _nome_recurso(linha):
    m = re.search(r'"name":"([^"]+)"', linha)
    return m.group(1) if m else ''


def atualiza_yyp(novos):
    """Acrescenta recursos de sprite no detetive.yyp, na ordem dos sprites."""
    texto = open(YYP, encoding='utf-8').read()
    if all(('"%s"' % n) in texto for n in novos):
        print('detetive.yyp: entradas ja estavam la')
        return
    linhas = texto.split('\n')

    def eh_sp(l):
        return bool(re.search(r'"path":"sprites/', l)) and \
            _nome_recurso(l).startswith(('spr_', 'Sprite'))

    nomes = {_nome_recurso(l) for l in linhas if eh_sp(l)}
    faltaram = [n for n in novos if n not in nomes]
    for n in faltaram:
        linhas.append('    {"id":{"name":"%s","path":"sprites/%s/%s.yy",},},'
                      % (n, n, n))
    # spr_* primeiro, depois Sprite* (a ordem do GameMaker); dentro, por nome
    sprites = sorted([l for l in linhas if eh_sp(l)],
                     key=lambda l: (0 if _nome_recurso(l).startswith('spr_') else 1,
                                    _nome_recurso(l).lower()))
    resto = [l for l in linhas if not eh_sp(l)]
    pos = next(i for i, l in enumerate(resto) if _nome_recurso(l).startswith('TileSet'))
    novas_linhas = resto[:pos] + sprites + resto[pos:]
    open(YYP, 'w', encoding='utf-8').write('\n'.join(novas_linhas))
    print('detetive.yyp: %d entradas novas' % len(faltaram))


def main():
    os.makedirs(OUT, exist_ok=True)
    for _id in IDS:
        nome = 'spr_port_%s' % _id
        folha = Image.open(os.path.join(OUT, 'spr_%s_retrato.png' % _id)).convert('RGBA')
        pasta = os.path.join(PROJ, 'sprites', nome)
        os.makedirs(pasta, exist_ok=True)
        for arq in os.listdir(pasta):
            if arq.endswith('.png') or arq == 'layers':
                caminho = os.path.join(pasta, arq)
                shutil.rmtree(caminho) if os.path.isdir(caminho) else os.remove(caminho)
        camada = _uuid(nome, 'camada')
        quadros = []
        if folha.width != SPR_W * 3 or folha.height % SPR_H:
            raise ValueError('%s deve ser uma folha com 3 colunas de 80x80' % nome)
        nq = 3 * (folha.height // SPR_H)
        if nq not in (6, 9):
            raise ValueError('%s deve ter 6 ou 9 quadros, recebeu %d' % (nome, nq))
        for i in range(nq):
            q = _uuid(nome, 'quadro', str(i))
            _cx = i % 3; _cy = i // 3
            quadro = folha.crop((_cx * SPR_W, _cy * SPR_H, (_cx + 1) * SPR_W, (_cy + 1) * SPR_H))
            quadro.save(os.path.join(OUT, '%s_%d.png' % (nome, i)))
            quadro.save(os.path.join(pasta, '%s.png' % q))
            lugar = os.path.join(pasta, 'layers', q)
            os.makedirs(lugar, exist_ok=True)
            quadro.save(os.path.join(lugar, '%s.png' % camada))
            quadros.append(q)
        with open(os.path.join(pasta, '%s.yy' % nome), 'w', encoding='utf-8') as f:
            f.write(yy_sprite(nome, quadros, camada, nq))
        print('%-18s 80x80, 1 camada + %d quadros -> %s' % (nome, nq, pasta))
    atualiza_yyp(['spr_port_%s' % _id for _id in IDS])


if __name__ == '__main__':
    main()
