"""Gera os sprites laterais de Lazaros usados na casa e na delegacia."""
from pathlib import Path
import re
import uuid

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / "detetive" / "detetive"
YYP = PROJECT / "detetive.yyp"
W, H = 18, 21

HEAD = [
    "......HHHHHH......", "....HHHHHHHHHH....", "...HHHhhhhHHHHH...",
    "...HHHHHHHHHHHH...", "...HHHHHHSSSSSS...", "...HHHHHSSSSSSS...",
    "...HHHHHSSSSESS...", "...HHHHsSSSSESSS..", "....HHHsSSSSSSS...",
    ".....HsSSSSSSSS...", "......sssSSSSS....", ".......ssSS.......",
]

COAT = HEAD + [
    ".....CCCCWWW......", "....CCcccCCWT.....", "...CCCccCCCCT.....",
    "...CCCccdCCGT.....", "...CCCccdCCCC.....", "...CCCccdCCCC.....",
    "...CCCCcdCCCC.....", "...CCCCSSCCCC.....", "...CCCCSSCCCC.....",
]

PAJAMAS = HEAD + [
    "......jjjjj.......", ".....jJJJJJj......", "....jJJJJJJJj.....",
    "...jJJJJJJJJJ.....", "...jJJWWJJJJJj....", "...jJJJJJJJJJj....",
    "....jJJJJJJJj.....", ".....jjjjjjj......", "......jjjjj.......",
]

PALETTE = {
    "H": (217, 119, 47), "h": (176, 88, 34),
    "S": (232, 180, 138), "s": (196, 142, 108),
    "E": (26, 28, 25), "C": (44, 46, 44),
    "c": (70, 74, 70), "d": (24, 25, 24),
    "W": (217, 227, 184), "T": (18, 18, 16),
    "G": (220, 192, 84), "A": (120, 144, 168),
    "a": (72, 88, 112), "J": (116, 132, 150),
    "j": (74, 88, 108), "B": (16, 14, 16),
}


def uid(*parts):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "lazaros-lateral/" + "/".join(parts)))


def com_bracos(rows, is_pijama):
    pixels = [list(row.ljust(W, ".")[:W]) for row in rows]
    if is_pijama:
        arm = {
            14: {13: "A", 14: "A"},
            15: {13: "a", 14: "A", 15: "S"},
            16: {13: "a", 14: "A", 15: "S"},
            17: {13: "a", 14: "A", 15: "S"},
            18: {13: "a", 14: "S"},
        }
    else:
        arm = {
            13: {13: "A", 14: "A"},
            14: {13: "a", 14: "A", 15: "S"},
            15: {13: "a", 14: "A", 15: "S"},
            16: {13: "a", 14: "A", 15: "S"},
            17: {13: "a", 14: "S"},
        }
    for y, row in arm.items():
        for x, color in row.items():
            pixels[y][x] = color
    return ["".join(row) for row in pixels]


def imagem(rows):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                im.putpixel((x, y), (*PALETTE[key], 255))
    return im


def sprite_yy(name, frame_ids, layer_id, bb):
    left, top, right, bottom = bb
    frames = ",\n".join(
        '    {"$GMSpriteFrame":"v1","%%Name":"%s","name":"%s","resourceType":"GMSpriteFrame","resourceVersion":"2.0",}'
        % (frame_id, frame_id) for frame_id in frame_ids
    )
    keys = ",\n".join(
        '            {"$Keyframe<SpriteFrameKeyframe>":"","Channels":{'
        '"0":{"$SpriteFrameKeyframe":"","Id":{"name":"%s","path":"sprites/%s/%s.yy",},'
        '"resourceType":"SpriteFrameKeyframe","resourceVersion":"2.0",},'
        '},"Disabled":false,"id":"%s","IsCreationKey":false,"Key":%d.0,"Length":1.0,'
        '"resourceType":"Keyframe<SpriteFrameKeyframe>","resourceVersion":"2.0","Stretch":false,}'
        % (frame_id, name, name, uid(name, "key", str(i)), i)
        for i, frame_id in enumerate(frame_ids)
    )
    return f'''{{
  "$GMSprite":"v2",
  "%Name":"{name}",
  "bboxMode":0,"bbox_bottom":{bottom},"bbox_left":{left},"bbox_right":{right},"bbox_top":{top},
  "collisionKind":1,"collisionTolerance":0,"DynamicTexturePage":false,"edgeFiltering":false,"For3D":false,
  "frames":[
{frames}
  ],
  "gridX":0,"gridY":0,"height":{H},"HTile":false,
  "layers":[
    {{"$GMImageLayer":"","%Name":"{layer_id}","blendMode":0,"displayName":"default","isLocked":false,"name":"{layer_id}","opacity":100.0,"resourceType":"GMImageLayer","resourceVersion":"2.0","visible":true,}}
  ],
  "name":"{name}","nineSlice":null,"origin":7,"parent":{{"name":"detetive","path":"detetive.yyp",}},
  "preMultiplyAlpha":false,"resourceType":"GMSprite","resourceVersion":"2.0",
  "sequence":{{
    "$GMSequence":"v1","%Name":"{name}","autoRecord":true,"backdropHeight":768,"backdropImageOpacity":0.5,
    "backdropImagePath":"","backdropWidth":1366,"backdropXOffset":0.0,"backdropYOffset":0.0,
    "events":{{"$KeyframeStore<MessageEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MessageEventKeyframe>","resourceVersion":"2.0",}},
    "eventStubScript":null,"eventToFunction":{{}},
    "length":{len(frame_ids)}.0,"lockOrigin":false,
    "moments":{{"$KeyframeStore<MomentsEventKeyframe>":"","Keyframes":[],"resourceType":"KeyframeStore<MomentsEventKeyframe>","resourceVersion":"2.0",}},
    "name":"{name}","playback":1,"playbackSpeed":8.0,"playbackSpeedType":0,
    "resourceType":"GMSequence","resourceVersion":"2.0","showBackdrop":true,"showBackdropImage":false,
    "timeUnits":1,"tracks":[
      {{"$GMSpriteFramesTrack":"","builtinName":0,"events":[],"inheritsTrackColour":true,"interpolation":1,"isCreationTrack":false,
       "keyframes":{{"$KeyframeStore<SpriteFrameKeyframe>":"","Keyframes":[
{keys}
       ],"resourceType":"KeyframeStore<SpriteFrameKeyframe>","resourceVersion":"2.0",}},
       "modifiers":[],"name":"frames","resourceType":"GMSpriteFramesTrack","resourceVersion":"2.0","spriteId":null,"trackColour":0,"tracks":[],"traits":0,}},
    ],
    "visibleRange":null,"volume":1.0,"xorigin":9,"yorigin":0,
  }},
  "swatchColours":null,"swfPrecision":0.5,"textureGroupId":{{"name":"Default","path":"texturegroups/Default",}},
  "type":0,"VTile":false,"width":{W}
}}'''


def gera_sprite(name, rows, is_pijama):
    folder = PROJECT / "sprites" / name
    folder.mkdir(parents=True, exist_ok=True)
    layer_id = uid(name, "layer")
    frames = []
    normal = com_bracos(rows, is_pijama)
    for index, frame_rows in enumerate((normal, [row.replace("E", "S") for row in normal])):
        frame_id = uid(name, "frame", str(index))
        im = imagem(frame_rows)
        im.save(folder / (frame_id + ".png"))
        layer_folder = folder / "layers" / frame_id
        layer_folder.mkdir(parents=True, exist_ok=True)
        im.save(layer_folder / (layer_id + ".png"))
        frames.append(frame_id)
    opaque = imagem(normal).getchannel("A").getbbox()
    bbox = (opaque[0], opaque[1], opaque[2] - 1, opaque[3] - 1)
    (folder / (name + ".yy")).write_text(sprite_yy(name, frames, layer_id, bbox), encoding="utf-8")


def registra_sprites(names):
    text = YYP.read_text(encoding="utf-8")
    lines = text.splitlines()
    is_sprite = lambda line: bool(re.search(r'"path":"sprites/', line)) and re.search(r'"name":"(spr_|Sprite)', line)
    sprite_lines = [line for line in lines if is_sprite(line)]
    for name in names:
        if not any(f'"name":"{name}"' in line for line in sprite_lines):
            sprite_lines.append(f'    {{"id":{{"name":"{name}","path":"sprites/{name}/{name}.yy",}},}},')
    if not sprite_lines:
        raise RuntimeError("Não encontrei o bloco de sprites no detetive.yyp")
    sprite_lines.sort(key=lambda line: re.search(r'"name":"([^"]+)"', line).group(1).lower())
    rest = [line for line in lines if not is_sprite(line)]
    insert_at = next(i for i, line in enumerate(rest) if '"name":"TileSet' in line)
    YYP.write_text("\n".join(rest[:insert_at] + sprite_lines + rest[insert_at:]) + "\n", encoding="utf-8")


def main():
    names = ["spr_lazaros_lateral_body", "spr_lazaros_pijama_lateral_body"]
    gera_sprite(names[0], COAT, False)
    gera_sprite(names[1], PAJAMAS, True)
    registra_sprites(names)
    print("Sprites laterais de Lazaros gerados e registrados.")


if __name__ == "__main__":
    main()
