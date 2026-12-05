// ===== obj_background (mundo): EVENTO CREATE =====
// Desenha o chão (tiles) e cria os objetos do cenário (árvores, barracas, casas...).
depth = 50;                   // atrás de tudo (as camadas de fundo da sala usam 100 e 200)
current_loop = 0;

global.map_w = 48;
global.map_h = 32;
global.world_tint = c_white;  // a cor do mundo muda um pouco a cada loop

// Chão: uma letra por tile de 16x16.
//  # pedra   , grama   . terra   o anel da praça   c tapete
ground = [
    ",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############ooo#############,,,,,,,,,",
    ".........############ooooooo###########.........",
    ".........############oo###oo###########.........",
    ",,,,,,,,,###########oo#####oo##########,,,,,,,,,",
    ",,,,,,,,,###########oo#####oo##########,,,,,,,,,",
    ",,,,,,,,,###########oo#####oo##########,,,,,,,,,",
    ",,,,,,,,,############oo###oo###########,,,,,,,,,",
    ",,,,,,,,,###cccc#####ooooooo######cccc#,,,,,,,,,",
    ",,,,,,,,,###cccc#######ooo########cccc#,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,##############################,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,####,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,####,,,,,,,,,,,,,,,,,,,,,,",
    ",,,,,,,,,,,,,,,,,,,,,,####,,,,,,,,,,,,,,,,,,,,,,"
];

// Cenário: cada letra é um objeto, ancorado no canto inferior esquerdo do tile.
//  T árvore laranja   P árvore roxa   H casa   X barraca   S banca
//  L poste   B barril   b arbusto
props = [
    "                                                ",
    "                                                ",
    "                                                ",
    "                                                ",
    "                                                ",
    "                                                ",
    "                                       b        ",
    "                                                ",
    "        b                                T      ",
    "                    S    S                      ",
    " T         H                  H                 ",
    "                                                ",
    "     P                                 b        ",
    "                                                ",
    "                                                ",
    "                  L           L                 ",
    "                                                ",
    "                                           T    ",
    "   T                                            ",
    "                                                ",
    "                B                               ",
    "            X   B                BX             ",
    "  P                                   B         ",
    "                                          P     ",
    "         L                            L         ",
    "                                                ",
    "T                                               ",
    "        b                                T      ",
    "                                                ",
    "                                                ",
    "     T                                          ",
    "                                                "
];

// Para cada tipo: recorte no tileset (sx, sy, w, h), deslocamento e tamanho da área sólida (em tiles)
global.prop_defs = {
    T: { sx: 0,   sy: 32,  w: 48, h: 64, ox: 1, fw: 1, fh: 1 },
    P: { sx: 48,  sy: 32,  w: 48, h: 64, ox: 1, fw: 1, fh: 1 },
    X: { sx: 96,  sy: 32,  w: 64, h: 64, ox: 0, fw: 4, fh: 2 },
    H: { sx: 0,   sy: 112, w: 96, h: 96, ox: 0, fw: 6, fh: 3 },
    B: { sx: 112, sy: 112, w: 16, h: 16, ox: 0, fw: 1, fh: 1 },
    L: { sx: 128, sy: 112, w: 16, h: 48, ox: 0, fw: 1, fh: 1 },
    S: { sx: 160, sy: 112, w: 48, h: 32, ox: 0, fw: 3, fh: 1 },
    b: { sx: 208, sy: 112, w: 16, h: 16, ox: 0, fw: 1, fh: 1 }
};

// Mapa de colisão
global.solid = [];
for (var _y = 0; _y < global.map_h; _y++) {
    var _row = [];
    for (var _x = 0; _x < global.map_w; _x++) array_push(_row, false);
    array_push(global.solid, _row);
}

for (var ty = 0; ty < global.map_h; ty++) {
    for (var tx = 0; tx < global.map_w; tx++) {
        var _ch = string_char_at(props[ty], tx + 1);
        if (_ch == " ") continue;
        var _d = global.prop_defs[$ _ch];
        if (is_undefined(_d)) continue;
        instance_create_layer(tx * 16, (ty + 1) * 16, "Instances", obj_prop, { kind: _ch });
        for (var fy = 0; fy < _d.fh; fy++) {
            for (var fx = 0; fx < _d.fw; fx++) {
                var _sx = tx + _d.ox + fx;
                var _sy = ty - fy;
                if (_sx >= 0 && _sx < global.map_w && _sy >= 0 && _sy < global.map_h) global.solid[_sy][_sx] = true;
            }
        }
    }
}

// Chame ao mudar de loop: o mundo ganha um tom mais estranho
set_loop = function(_n) {
    current_loop = clamp(_n, 0, 99);
    global.world_tint = merge_color(c_white, make_color_rgb(160, 150, 230), clamp(current_loop * 0.12, 0, 0.5));
};
