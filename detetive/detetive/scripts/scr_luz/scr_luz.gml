// ===== scr_luz: luz, clima e textura do mundo =====
// Tudo desenhado por codigo: nenhuma arte nova e necessaria.
// Quem chama: obj_background (Create: luz_monta; Draw: luz_desenha),
//            obj_prop (Draw: luz_prop_brilho), obj_clock (Create/Draw GUI).

// ---------- configuracao ----------
function luz_init() {
    global.op_grain = true;        // granulado sutil (F2 desliga)
    global.op_letterbox = true;    // barras cinematograficas (F3 desliga)
    global.world_tint = luz_tint(global.loop);
    global.actor_tint = make_color_rgb(166, 164, 156);   // pele/roupa mantem calor sem amarelar o mundo
    global.luz_lamps = [];
    global.luz_casas = [];
}

// O mundo a noite: sombras frias. Cada loop desloca o tom (e perceptivel).
function luz_tint(_loop) {
    var _a = [
        make_color_rgb(112, 116, 108),   // 0: noite verde-cinza com calor localizado
        make_color_rgb(118, 104, 96),    // 1: dessaturada e levemente avermelhada
        make_color_rgb(126, 112, 92),    // 2: ambar envelhecido, mais contraste
        make_color_rgb(88, 94, 96)       // 3+: fria, desbotada e estranha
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

// Queda de intensidade com a distancia: I = forca * (1 - d/R)^2 (0 fora do alcance)
function luz_intensidade(_dist, _raio, _forca) {
    if (_dist >= _raio) return 0;
    var _t = 1 - (_dist / _raio);
    return _forca * _t * _t;
}

// Oscilacao discreta de uma lampada antiga (so desta fonte, nunca da tela toda).
// _fase tira a sincronia entre fontes: use algo da posicao.
function luz_oscila(_fase) {
    return 1 + sin(current_time * 0.004 + _fase) * 0.025;
}

// ---------- luz no chao ----------
// Uma piscina eliptica em modo aditivo, com o centro mais concentrado.
function luz_piscina(_x, _y, _r, _cor, _a) {
    gpu_set_blendmode(bm_add);
    draw_set_color(_cor);
    for (var i = 8; i >= 1; i--) {
        var _t = i / 8;
        draw_set_alpha(_a * (1 - _t) * (1 - _t));
        draw_ellipse(_x - _r * _t, _y - _r * 0.22 * _t,
                     _x + _r * _t, _y + _r * 0.22 * _t, false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Uma poca: reflexo alongado da luz no chao molhado
function luz_poca(_x, _y, _cor) {
    draw_set_color(_cor);
    draw_set_alpha(0.10);
    draw_ellipse(_x - 8, _y - 2, _x + 8, _y + 2, false);
    draw_set_alpha(0.18);
    draw_ellipse(_x - 3, _y - 1, _x + 3, _y + 1, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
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
        luz_piscina(_p[0], _p[1], 58, _ql, 0.068);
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

    // 3) chuva fina e esparsa, para nao competir com a leitura do chao
    draw_set_color(make_color_rgb(190, 200, 220));
    for (var r = 0; r < 42; r++) {
        var _sp = 0.10 + (r mod 4) * 0.02;
        var _rx = ((r * 173.3) + _t * 0.03 * (1 + (r mod 3))) mod (_vw + 40) + _vx - 20;
        var _ry = ((r * 97.7) + _t * _sp) mod (_vh + 20) + _vy - 10;
        draw_set_alpha(0.07 + (r mod 3) * 0.025);
        draw_line(_rx, _ry, _rx - 1, _ry + 5);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// ---------- brilho proprio de cada prop (Called by obj_prop, depois do sprite) ----------
function luz_prop_brilho(_kind, _x, _y) {
    if (_kind == "L") {
        // Halo discreto e nucleo definido para identificar a lampada no poste.
        var _ql = make_color_rgb(255, 198, 96);
        gpu_set_blendmode(bm_add);
        draw_set_color(_ql);
        var _osc = luz_oscila(_x * 0.37 + _y * 0.11);
        for (var i = 6; i >= 1; i--) {
            draw_set_alpha((0.018 + (6 - i) * 0.009) * _osc);
            draw_circle(_x + 8, _y - 44, 14 * i / 6, false);
        }
        gpu_set_blendmode(bm_normal);
        draw_set_color(_ql);
        draw_set_alpha(0.9);
        draw_circle(_x + 8, _y - 44, 2, false);
        draw_set_alpha(1);
        draw_set_color(c_white);
    } else if (_kind == "H") {
        // janelas das casas: cada casa tem as suas (acesa, apagada, fraca ou TV fria)
        var _h = floor(_x * 7 + _y * 3) mod 12;
        var _w1 = _h mod 3;            // 0 acesa, 1 apagada, 2 fraca
        var _w2 = (_h + 1) mod 4;      // 3 = televisao ligada
        luz_janela(_x + 20, _y - 67, _w1, 0);
        luz_janela(_x + 60, _y - 49, (_w2 == 3) ? 3 : (_w2 mod 3), _x);
    }
}

// Uma janela de casa. _estado: 0 acesa (lampada), 1 apagada, 2 fraca, 3 televisao (luz fria que cintila)
function luz_janela(_cx, _cy, _estado, _fase) {
    var _cor = make_color_rgb(255, 198, 96);
    var _a = 0.52;
    if (_estado == 1) { _a = 0.045; }
    else if (_estado == 2) { _a = 0.22; }
    else if (_estado == 3) {
        _cor = make_color_rgb(150, 196, 206);
        _a = (sin(current_time * 0.011 + _fase) > 0.35) ? 0.50 : 0.28;
    }
    if (_estado != 1) {
        // Halo curto; o retangulo do vidro e desenhado depois para continuar legivel.
        gpu_set_blendmode(bm_add);
        draw_set_color(_cor);
        draw_set_alpha(_a * 0.035);
        draw_ellipse(_cx - 16, _cy - 13, _cx + 16, _cy + 17, false);
        draw_set_alpha(_a * 0.07);
        draw_ellipse(_cx - 9, _cy - 7, _cx + 9, _cy + 10, false);
        gpu_set_blendmode(bm_normal);
    }
    draw_set_color(_cor);
    draw_set_alpha(_a);
    draw_rectangle(_cx - 3, _cy - 3, _cx + 3, _cy + 4, false);
    if (_estado != 1) {
        draw_set_alpha(_a * 0.55);
        draw_rectangle(_cx - 1, _cy - 2, _cx + 1, _cy + 2, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// ---------- tela (Draw GUI): granulado + letterbox ----------
function luz_grain() {
    if (!global.op_grain) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_set_color(make_color_rgb(255, 240, 210));
    // posicoes deterministas (sem irandom no Draw); o padrao muda a cada ~0,1 s
    var _sem = floor(current_time / 100) mod 37;
    for (var i = 0; i < 48; i++) {
        var _px = (i * 97 + (i mod 7) * 13 + _sem * 211) mod _gw;
        var _py = (i * 53 + (i mod 11) * 17 + _sem * 131) mod _gh;
        draw_set_alpha(0.01 + (i mod 4) * 0.005);
        draw_point(_px, _py);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Barras cinematograficas: so nos momentos narrrativos (dialogo, perseguicao,
// inspecao de perto). Nao ficam permanentes durante a exploracao.
function luz_cinema() {
    if (!global.op_letterbox) return;
    if (!(global.dlg_open || global.chase_active || global.int_zoom)) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_set_color(c_black);
    draw_set_alpha(1);
    var _bar = clamp(floor(_gh * 0.075), 32, 54);
    draw_rectangle(0, 0, _gw - 1, _bar, false);
    draw_rectangle(0, _gh - _bar, _gw - 1, _gh - 1, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function luz_gui_draw() {
    luz_grain();
    luz_cinema();
}
