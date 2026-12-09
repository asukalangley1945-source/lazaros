// ===== scr_luz: luz, clima e textura do mundo =====
// Tudo desenhado por codigo: nenhuma arte nova e necessaria.
// Quem chama: obj_background (Create: luz_monta; Draw: luz_desenha),
//            obj_prop (Draw: luz_prop_brilho), obj_clock (Create/Draw GUI).

// ---------- configuracao ----------
function luz_init() {
    global.op_grain = true;        // granulado sutil (F2 desliga)
    global.op_letterbox = true;    // barras cinematograficas (F3 desliga)
    global.world_tint = luz_tint(global.loop);
    global.actor_tint = make_color_rgb(164, 172, 190);   // personagens: luar
    global.luz_lamps = [];
    global.luz_casas = [];
}

// O mundo a noite: sombras frias. Cada loop desloca o tom (e perceptivel).
function luz_tint(_loop) {
    var _a = [
        make_color_rgb(124, 134, 164),   // 0: noite fria
        make_color_rgb(132, 120, 136),   // 1: mais fechado
        make_color_rgb(136, 108, 100),   // 2: mais quente
        make_color_rgb( 94,  96, 116)    // 3+: escuro e frio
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
// Um conjunto de circulos concentricos em modo aditivo: o centro acumula mais.
function luz_piscina(_x, _y, _r, _cor, _a) {
    gpu_set_blendmode(bm_add);
    draw_set_color(_cor);
    for (var i = 1; i <= 8; i++) {
        draw_set_alpha(_a);
        draw_circle(_x, _y, _r * i / 8, false);
    }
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

    // 1) luz dos postes: um cone no chao + duas pocas que o refletem
    for (var i = 0; i < array_length(global.luz_lamps); i++) {
        var _p = global.luz_lamps[i];
        if (_p[0] < _vx - 90 || _p[0] > _vx + _vw + 90) continue;
        luz_piscina(_p[0], _p[1], 46, _ql, 0.055);
        luz_poca(_p[0] - 14, _p[1] + 7, _ql);
        luz_poca(_p[0] + 12, _p[1] + 11, _ql);
    }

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
        // o poste aceso: um ponto quente no topo
        var _ql = make_color_rgb(255, 198, 96);
        gpu_set_blendmode(bm_add);
        draw_set_color(_ql);
        for (var i = 1; i <= 6; i++) {
            draw_set_alpha(0.09);
            draw_circle(_x + 8, _y - 44, 14 * i / 6, false);
        }
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
    } else if (_kind == "H") {
        // janelas acesas nas casas
        draw_set_color(make_color_rgb(255, 198, 96));
        draw_set_alpha(0.5);
        draw_rectangle(_x + 18, _y - 70, _x + 22, _y - 65, false);
        draw_rectangle(_x + 58, _y - 52, _x + 62, _y - 47, false);
        draw_set_alpha(1);
    }
}

// ---------- tela (Draw GUI): granulado + letterbox ----------
function luz_grain() {
    if (!global.op_grain) return;
    draw_set_color(make_color_rgb(255, 240, 210));
    for (var i = 0; i < 100; i++) {
        draw_set_alpha(0.02 + (i mod 4) * 0.010);
        draw_point(irandom(1278), irandom(720));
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
