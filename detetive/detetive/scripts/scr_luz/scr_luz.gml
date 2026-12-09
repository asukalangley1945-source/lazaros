// ===== scr_luz: luz, clima e textura do mundo =====
// Tudo desenhado por codigo: nenhuma arte nova e necessaria.
// Quem chama: obj_background (Create: luz_monta; Draw: luz_desenha),
//            obj_prop (Draw: luz_prop_brilho), obj_clock (Create/Draw GUI).

// ---------- configuracao ----------
function luz_init() {
    global.op_grain = true;        // granulado sutil (F2 desliga)
    global.op_letterbox = true;    // barras cinematograficas (F3 desliga)
    global.world_tint = luz_tint(global.loop);
    // Personagens: mesmo multiply do mundo, mas um pouco mais claros, para
    // não afundarem na sombra (o mundo é âmbar; o ator acompanha o âmbar).
    global.actor_tint = make_color_rgb(196, 172, 138);
    global.luz_lamps = [];
    global.luz_casas = [];
}

// NOITE ÂMBAR: o mundo é multiplicado por estas cores. O tint é um multiply
// (draw_sprite_part_ext), então a cor manda no tom e no brilho ao mesmo tempo.
// 0 âmbar natural · 1 mais dessaturado/aveludado · 2 mais amarelo e contrastado
// · 3 frio e desbotado (o loop "errado"). Medido por arte/gerador/preview_mundo.py.
function luz_tint(_loop) {
    var _a = [
        make_color_rgb(176, 142,  88),   // 0: âmbar quente, noite habitável
        make_color_rgb(172, 124,  88),   // 1: dessaturado, mais seco
        make_color_rgb(196, 150,  78),   // 2: amarelo, contraste maior
        make_color_rgb(116, 122, 140)    // 3+: frio, desbotado, estranho
    ];
    if (!is_real(_loop) || _loop < 0 || _loop != floor(_loop)) _loop = 0;
    return _a[clamp(_loop, 0, 3)];
}

// ---------- levantamento das fontes de luz ----------
// Chamado do obj_background (Create) com a grade de props.
function luz_monta(_props) {
    global.luz_lamps = [];
    global.luz_casas = [];
    for (var ty = 0; ty < array_length(_props); ty++) {
        var _row = _props[ty];
        var _n = string_length(_row);
        for (var tx = 0; tx < _n; tx++) {
            var _ch = string_char_at(_row, tx + 1);
            if (_ch == "L") {
                array_push(global.luz_lamps, [ tx * 16 + 8, (ty + 1) * 16 ]);
            } else if (_ch == "H") {
                array_push(global.luz_casas, [ tx * 16, (ty + 1) * 16 - 96 ]);
            }
        }
    }
}

// ---------- luz no chao ----------
// Queda quadratica: I(d) = _forca * (1 - d/_r)^2. Aproximada por 8 discos
// aditivos — o disco i (raio _r*i/8) recebe alpha _forca*(1-(i-1)/8)/8, e a
// soma dos discos que cobrem o pixel dá o perfil. _forca é o PICO, não o alpha
// de cada disco. O núcleo quente é o que faz a fonte ler como luz de verdade.
function luz_piscina(_x, _y, _r, _cor, _forca) {
    gpu_set_blendmode(bm_add);
    draw_set_color(_cor);
    for (var i = 1; i <= 8; i++) {
        draw_set_alpha(_forca * (1 - (i - 1) / 8) / 8);
        draw_circle(_x, _y, _r * i / 8, false);
    }
    draw_set_alpha(_forca * 0.62);
    draw_circle(_x, _y, _r * 0.22, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

// Uma poca: reflexo alongado da luz no chao molhado
function luz_poca(_x, _y, _cor) {
    draw_set_color(_cor);
    draw_set_alpha(0.10);
    draw_ellipse(_x - 8, _y - 2, _x + 8, _y + 2, false);
    draw_set_alpha(0.18);
    draw_ellipse(_x - 3, _y - 1, _x + 3, _y + 1, false);
    draw_set_alpha(1);
}

// ---------- o mundo a noite (Called by obj_background Draw) ----------
function luz_desenha() {
    var _cam = view_camera[0];
    var _vx = camera_get_view_x(_cam);
    var _vy = camera_get_view_y(_cam);
    var _vw = camera_get_view_width(_cam);
    var _vh = camera_get_view_height(_cam);
    var _ql = make_color_rgb(255, 198, 96);      // luz quente (tungsteno)
    var _t = current_time;

    // 0) sombra de ambiente: longe dos postes o mundo afunda. Os cones são
    // desenhados DEPOIS, em aditivo, e é isso que separa a área iluminada da
    // sombra — a luz tem dono, não é um campo uniforme.
    draw_set_color(c_black);
    draw_set_alpha(0.12);
    draw_rectangle(_vx, _vy, _vx + _vw, _vy + _vh, false);
    draw_set_alpha(1);

    // 1) luz dos postes: um cone no chao + duas pocas que o refletem.
    // A intensidade oscila devagar (lâmpada antiga), com fase própria por poste —
    // nunca um flicker rápido, que vira caricatura.
    for (var i = 0; i < array_length(global.luz_lamps); i++) {
        var _p = global.luz_lamps[i];
        if (_p[0] < _vx - 90 || _p[0] > _vx + _vw + 90) continue;
        var _fl = 1 + sin(_t * 0.004 + _p[0] * 0.7) * 0.06;
        luz_piscina(_p[0], _p[1], 46, _ql, 2.4 * _fl);
        luz_poca(_p[0] - 14, _p[1] + 7, _ql);
        luz_poca(_p[0] + 12, _p[1] + 11, _ql);
    }

    // 1.5) fios entre postes da mesma fileira: detalhe urbano (o mundo não é um
    // campo vazio). O fio cai num arco curto entre as duas cabeças de poste.
    draw_set_color(make_color_rgb(34, 38, 46));
    draw_set_alpha(0.9);
    for (var i = 0; i < array_length(global.luz_lamps) - 1; i++) {
        var _a = global.luz_lamps[i];
        var _b = global.luz_lamps[i + 1];
        if (_b[1] != _a[1]) continue;                 // fileiras diferentes: sem emenda
        if (_a[0] > _vx + _vw + 40 || _b[0] < _vx - 40) continue;
        var _fy = _a[1] - 44;
        for (var k = 0; k < 12; k++) {
            var _t0 = k / 12, _t1 = (k + 1) / 12;
            var _x0 = _a[0] + (_b[0] - _a[0]) * _t0;
            var _x1 = _a[0] + (_b[0] - _a[0]) * _t1;
            draw_line(_x0, _fy + 4 * _t0 * (1 - _t0) * 12,
                      _x1, _fy + 4 * _t1 * (1 - _t1) * 12);
        }
    }
    draw_set_alpha(1);

    // 2) nevoa baixa: tres faixas que deslizam devagar, sem emendar na borda
    var _nf = make_color_rgb(150, 160, 180);
    draw_set_color(_nf);
    for (var f = 0; f < 3; f++) {
        var _fy = 250 + f * 130;
        var _passo = 220;
        var _off = (_t * 0.006 * (f + 1)) mod _passo;
        for (var kx = -1; kx < 4; kx++) {
            var _bx = _vx + kx * _passo + _off - _passo;
            draw_set_alpha(0.045);
            draw_rectangle(_bx, _fy, _bx + _passo, _fy + 26, false);
        }
    }
    draw_set_alpha(1);

    // 3) chuva fina
    draw_set_color(make_color_rgb(190, 200, 220));
    for (var r = 0; r < 70; r++) {
        var _sp = 0.10 + (r mod 4) * 0.02;
        var _rx = ((r * 173.3) + _t * 0.03 * (1 + (r mod 3))) mod (_vw + 40) + _vx - 20;
        var _ry = ((r * 97.7) + _t * _sp) mod (_vh + 20) + _vy - 10;
        draw_set_alpha(0.10 + (r mod 3) * 0.04);
        draw_line(_rx, _ry, _rx - 1, _ry + 5);
    }
    draw_set_alpha(1);
}

// ---------- brilho proprio de cada prop (Called by obj_prop, depois do sprite) ----------
function luz_prop_brilho(_kind, _x, _y) {
    if (_kind == "L") {
        // o poste aceso: um ponto quente no topo, com a mesma oscilação do cone
        var _ql = make_color_rgb(255, 198, 96);
        var _fl = 1 + sin(current_time * 0.004 + _x * 0.7) * 0.06;
        gpu_set_blendmode(bm_add);
        draw_set_color(_ql);
        for (var i = 1; i <= 6; i++) {
            draw_set_alpha(1.2 * (1 - (i - 1) / 6) / 6 * _fl);
            draw_circle(_x + 8, _y - 44, 14 * i / 6, false);
        }
        draw_set_alpha(0.6 * _fl);
        draw_circle(_x + 8, _y - 44, 5, false);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
    } else if (_kind == "H") {
        // Janelas acesas: QUAIS acendem depende da casa (e muda por loop), para
        // a rua não virar uma fileira de janelas iguais. Três posições possíveis.
        var _loop = variable_global_exists("loop") ? global.loop : 0;
        var _seed = (floor(_x) * 7 + floor(_y) * 13 + _loop * 3) mod 100;
        var _j = [ [18, -70], [58, -52], [38, -30] ];
        draw_set_color(make_color_rgb(255, 198, 96));
        for (var i = 0; i < 3; i++) {
            if ((_seed + i * 37) mod 100 < 34) continue;   // ~2/3 das casas acesas
            draw_set_alpha(0.5);
            draw_rectangle(_x + _j[i][0], _y + _j[i][1],
                           _x + _j[i][0] + 4, _y + _j[i][1] + 5, false);
        }
        draw_set_alpha(1);
    }
}

// ---------- tela (Draw GUI): granulado + letterbox ----------
function luz_grain() {
    if (!global.op_grain) return;
    draw_set_color(make_color_rgb(255, 240, 210));
    // Determinístico: a posição deriva do índice e de um tempo QUANTIZADO, então
    // o granulado é estável em vez de "dançar" a cada quadro (irandom por frame
    // deixava o ruído instável e sujava a imagem).
    var _t = current_time >> 4;
    for (var i = 0; i < 100; i++) {
        draw_set_alpha(0.02 + (i mod 4) * 0.010);
        var _px = (i * 97 + (i mod 7) * 13 + _t * 7919) mod 1278;
        var _py = (i * 53 + (i mod 11) * 17 + _t * 104729) mod 720;
        draw_point(_px, _py);
    }
    draw_set_alpha(1);
}

// Barras cinematograficas: so nos momentos narrrativos (dialogo, perseguicao,
// inspecao de perto). Nao ficam permanentes durante a exploracao.
function luz_cinema() {
    if (!global.op_letterbox) return;
    if (!(global.dlg_open || global.chase_active || global.int_zoom)) return;
    draw_set_color(c_black);
    draw_set_alpha(1);
    draw_rectangle(0, 0, 1277, 54, false);
    draw_rectangle(0, 720 - 54, 1277, 719, false);
    draw_set_alpha(1);
}

function luz_gui_draw() {
    luz_grain();
    luz_cinema();
}
