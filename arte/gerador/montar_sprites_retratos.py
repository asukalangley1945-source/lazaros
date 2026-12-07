# Monta no projeto os sprites de retrato com 6 quadros (um por expressao).
# Entrada : arte/retratos_ia/spr_<id>_retrato.png  (1434x241 = 6 quadros de 239x241)
# Saida   : detetive/detetive/sprites/spr_<id>_retrato/<quadro>.png + .yy
#
# IMPORTANTE: o GameMaker monta o caminho de cada imagem como
#   layers/<id do quadro>/<id da camada>.png
# e, para um sprite com N camadas, espera N arquivos em CADA quadro.  Como cada
# expressao e uma imagem unica, o sprite usa UMA unica camada e 6 quadros --
# exatamente como os sprites 16x32 do projeto (spr_joao_down etc.).
import os, shutil, uuid
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
IA = os.path.join(RAIZ, 'arte', 'retratos_ia')
PROJ = os.path.join(RAIZ, 'detetive', 'detetive')

IDS = ['joao', 'policial', 'vizinha', 'maria', 'pedro']
SPR_W, SPR_H = 239, 241
NQ = 6


def _uuid(*partes):
    """UUID fixo (uuid5) para o mesmo nome -- regerar nao reescreve os arquivos."""
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'spr_retrato/' + '/'.join(partes)))


def yy_sprite(nome, quadros, camada):
    """Monta o texto do .yy de um sprite com 6 quadros e 1 camada."""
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
        'w': SPR_W, 'h': SPR_H, 'bb_r': SPR_W - 1, 'bb_b': SPR_H - 1, 'nq': NQ}


def main():
    for _id in IDS:
        nome = 'spr_%s_retrato' % _id
        pasta = os.path.join(PROJ, 'sprites', nome)
        os.makedirs(pasta, exist_ok=True)
        # limpa quadros antigos
        for arq in os.listdir(pasta):
            if arq.endswith('.png') or arq == 'layers':
                caminho = os.path.join(pasta, arq)
                shutil.rmtree(caminho) if os.path.isdir(caminho) else os.remove(caminho)
        folha = Image.open(os.path.join(IA, '%s.png' % nome)).convert('RGBA')
        camada = _uuid(nome, 'camada')      # uma unica camada para todos os quadros
        quadros = []
        for i in range(NQ):
            q = _uuid(nome, 'quadro', str(i))
            quadro = folha.crop((i * SPR_W, 0, (i + 1) * SPR_W, SPR_H))
            quadro.save(os.path.join(pasta, '%s.png' % q))
            lugar = os.path.join(pasta, 'layers', q)
            os.makedirs(lugar, exist_ok=True)
            quadro.save(os.path.join(lugar, '%s.png' % camada))
            quadros.append(q)
        with open(os.path.join(pasta, '%s.yy' % nome), 'w', encoding='utf-8') as f:
            f.write(yy_sprite(nome, quadros, camada))
        print('%-22s 1 camada + 6 quadros -> %s' % (nome, pasta))


if __name__ == '__main__':
    main()
