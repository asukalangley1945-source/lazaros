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
    // O neutro (172,170,172) da main foi trocado pelo âmbar: o multiply neutro
    // devolveria o verde-cinza do mundo para o ator, fora da paleta Noite Âmbar.
    global.actor_tint = make_color_rgb(196, 172, 138);
    global.luz_lamps = [];
    global.luz_casas = [];
    global.darkness_surf = -1;
}

// NOITE ÂMBAR: o mundo é multiplicado por estas cores. O tint é um multiply
// (draw_sprite_part_ext), então a cor manda no tom e no brilho ao mesmo tempo.
// 0 âmbar natural · 1 mais seco · 2 mais amarelo · 3 frio/anômalo.
// O loop 3 mantém o matiz frio, com brilho suficiente para preservar leitura.
function luz_tint(_loop) {
    var _a = [
        make_color_rgb(176, 142,  88),   // 0: âmbar quente, noite habitável
        make_color_rgb(186, 138, 102),   // 1: seco, mesma matiz com mais leitura
        make_color_rgb(196, 150,  78),   // 2: amarelo, contraste maior
        make_color_rgb(140, 146, 164)    // 3+: frio, anômalo, sem afundar os detalhes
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
                // Base da casa (mesmo y do obj_prop); as janelas ficam 67 e 49 px
                // acima dela, como em luz_prop_brilho. Guardar a base mantém o
                // hash das janelas igual ao usado no desenho do prop.
                array_push(global.luz_casas, [ tx * 16, (ty + 1) * 16 ]);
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
// Poça elíptica em camadas aditivas: larga no chão, com núcleo mais concentrado.
function luz_piscina(_x, _y, _r, _cor, _forca) {
    gpu_set_blendmode(bm_add);
    draw_set_color(_cor);
    for (var i = 1; i <= 12; i++) {
        var _t = i / 12;
        draw_set_alpha(_forca * (1 - (i - 1) / 12) / 12);
        draw_ellipse(_x - _r * _t, _y - _r * 0.22 * _t,
                     _x + _r * _t, _y + _r * 0.22 * _t, false);
    }
    draw_set_alpha(_forca * 0.62);
    draw_ellipse(_x - _r * 0.22, _y - _r * 0.22 * 0.22,
                 _x + _r * 0.22, _y + _r * 0.22 * 0.22, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Uma poca: reflexo alongado da luz no chao molhado
function luz_poca(_x, _y, _cor) {
    draw_set_color(_cor);
    draw_set_alpha(0.07);
    draw_ellipse(_x - 8, _y - 2, _x + 8, _y + 2, false);
    draw_set_alpha(0.13);
    draw_ellipse(_x - 3, _y - 1, _x + 3, _y + 1, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Sombra curta de contato: três faixas pixeladas, sem deslocar os pés do sprite.
function luz_actor_sombra(_x, _y, _alpha = 1) {
    var _px = floor(_x);
    var _py = floor(_y);
    draw_set_color(make_color_rgb(22, 15, 11));
    draw_set_alpha(0.08 * _alpha);
    draw_rectangle(_px - 6, _py - 2, _px + 6, _py - 1, false);
    draw_set_alpha(0.14 * _alpha);
    draw_rectangle(_px - 4, _py - 1, _px + 4, _py, false);
    draw_set_alpha(0.20 * _alpha);
    draw_rectangle(_px - 2, _py, _px + 2, _py + 1, false);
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

    // 0) sombra de ambiente: longe dos postes o mundo afunda. Os cones são
    // desenhados DEPOIS, em aditivo, e é isso que separa a área iluminada da
    // sombra — a luz tem dono, não é um campo uniforme.
    draw_set_color(c_black);
    draw_set_alpha(0.08);
    draw_rectangle(_vx, _vy, _vx + _vw, _vy + _vh, false);
    draw_set_alpha(1);

    // 1) luz dos postes: um cone no chao + duas pocas que o refletem.
    // A intensidade oscila devagar (lâmpada antiga), com fase própria por poste —
    // nunca um flicker rápido, que vira caricatura.
    for (var i = 0; i < array_length(global.luz_lamps); i++) {
        var _p = global.luz_lamps[i];
        if (_p[0] < _vx - 90 || _p[0] > _vx + _vw + 90) continue;
        var _fl = 1 + sin(_t * 0.004 + _p[0] * 0.7) * 0.06;
        luz_piscina(_p[0], _p[1], 42, _ql, 2.2 * _fl);
        luz_poca(_p[0] - 14, _p[1] + 7, _ql);
        luz_poca(_p[0] + 12, _p[1] + 11, _ql);
    }

    // 1.2) luz das janelas acesas caindo no chao, abaixo da fachada. Usa a
    // mesma tabela de estados do desenho (luz_janela_estado), entao o chao
    // apaga junto quando a janela apaga e a rua muda por loop sem filtro global.
    var _loop = variable_global_exists("loop") ? global.loop : 0;
    for (var i = 0; i < array_length(global.luz_casas); i++) {
        var _c = global.luz_casas[i];
        if (_c[0] < _vx - 120 || _c[0] > _vx + _vw + 120) continue;
        luz_janela_chao(_c[0], _c[1], _loop);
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
    var _nf = make_color_rgb(154, 151, 140);
    draw_set_color(_nf);
    for (var f = 0; f < 3; f++) {
        var _fy = 250 + f * 130;
        var _passo = 220;
        var _off = (_t * 0.006 * (f + 1)) mod _passo;
        for (var kx = -1; kx < 4; kx++) {
            var _bx = _vx + kx * _passo + _off - _passo;
            draw_set_alpha(0.03);
            draw_rectangle(_bx, _fy, _bx + _passo, _fy + 26, false);
        }
    }
    draw_set_alpha(1);

    // 3) chuva fina e esparsa, para nao competir com a leitura do chao
    draw_set_color(make_color_rgb(190, 190, 180));
    for (var r = 0; r < 42; r++) {
        var _sp = 0.10 + (r mod 4) * 0.02;
        var _rx = ((r * 173.3) + _t * 0.03 * (1 + (r mod 3))) mod (_vw + 40) + _vx - 20;
        var _ry = ((r * 97.7) + _t * _sp) mod (_vh + 20) + _vy - 10;
        draw_set_alpha(0.055 + (r mod 3) * 0.018);
        draw_line(_rx, _ry, _rx - 1, _ry + 5);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// ---------- brilho proprio de cada prop (Called by obj_prop, depois do sprite) ----------
function luz_prop_brilho(_kind, _x, _y) {
    if (_kind == "L") {
        // Halo discreto e núcleo definido, com a oscilação lenta da lâmpada.
        var _ql = make_color_rgb(255, 198, 96);
        var _fl = 1 + sin(current_time * 0.004 + _x * 0.7) * 0.06;
        gpu_set_blendmode(bm_add);
        draw_set_color(_ql);
        for (var i = 12; i >= 1; i--) {
            draw_set_alpha((0.008 + (12 - i) * 0.004) * _fl);
            draw_circle(_x + 8, _y - 44, 14 * i / 12, false);
        }
        gpu_set_blendmode(bm_normal);
        draw_set_color(_ql);
        draw_set_alpha(0.9);
        draw_circle(_x + 8, _y - 44, 2, false);
        draw_set_alpha(1);
        draw_set_color(c_white);
    } else if (_kind == "H") {
        // janelas das casas: cada casa tem as suas (acesa, apagada, fraca ou TV
        // fria) e a escolha muda por loop (global.loop), para a rua não virar
        // uma fileira de janelas iguais a cada visita.
        var _loop = variable_global_exists("loop") ? global.loop : 0;
        var _w1 = luz_janela_estado(_x, _y, 0, _loop);
        var _w2 = luz_janela_estado(_x, _y, 1, _loop);
        luz_janela(_x + 20, _y - 67, _w1, 0);
        luz_janela(_x + 60, _y - 49, _w2, _x);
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
        draw_set_alpha(_a * 0.05);
        draw_ellipse(_cx - 16, _cy - 13, _cx + 16, _cy + 17, false);
        draw_set_alpha(_a * 0.10);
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

// Estado de uma janela da casa: 0 acesa, 1 apagada, 2 fraca, 3 televisao.
// A escolha e deterministicamente derivada da posicao e do loop, e muda por
// casa — e a mesma leitura usada no desenho (luz_prop_brilho) e na luz do
// chao (luz_janela_chao), para as duas nunca discordarem.
function luz_janela_estado(_hx, _hy, _indice, _loop) {
    var _h = floor(_hx * 7 + _hy * 3 + _loop * 5) mod 12;
    if (_indice == 0) return _h mod 3;
    var _w2 = (_h + 1) mod 4;
    return (_w2 == 3) ? 3 : (_w2 mod 3);
}

// Luz da janela caindo na rua: a fonte e a janela acesa, nao o comodo inteiro.
// A poça fica no chao, abaixo da fachada, e some quando a janela apaga —
// e por isso que a rua muda de leitura a cada loop sem trocar o tint global.
function luz_janela_chao(_hx, _hy, _loop) {
    for (var i = 0; i < 2; i++) {
        var _estado = luz_janela_estado(_hx, _hy, i, _loop);
        if (_estado == 1) continue;
        var _wx = _hx + ((i == 0) ? 20 : 60);
        var _cor = (_estado == 3) ? make_color_rgb(150, 196, 206) : make_color_rgb(255, 198, 96);
        var _forca = (_estado == 3) ? 0.55 : ((_estado == 2) ? 0.8 : 1.15);
        luz_piscina(_wx, _hy + 2, 26 + i * 6, _cor, _forca);
    }
}

// ---------- tela (Draw GUI): granulado + letterbox ----------
function luz_grain() {
    if (!global.op_grain) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_set_color(make_color_rgb(255, 240, 210));
    // Posição determinística, com o padrão atualizado em intervalos de ~0,1 s.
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

// Vinheta da exploracao: as bordas afundam em preto, sem moldura visivel.
// Faixas sobrepostas com draw_rectangle (recurso ja usado em todo o projeto)
// em vez de cor por vertice: 24 degraus de 6 px ficam lisos na tela 3x.
// Desenhada no Draw GUI, antes do HUD, para o texto continuar legivel.
function luz_vinheta() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _passos = 24;
    var _prof = 150;
    draw_set_color(c_black);
    for (var i = 0; i < _passos; i++) {
        var _t = i / _passos;
        draw_set_alpha(0.019 * (1 - _t));
        var _d = _prof * _t;
        draw_rectangle(0, 0, _gw - 1, _d, false);
        draw_rectangle(0, _gh - 1 - _d, _gw - 1, _gh - 1, false);
        draw_rectangle(0, 0, _d, _gh - 1, false);
        draw_rectangle(_gw - 1 - _d, 0, _gw - 1, _gh - 1, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function luz_chuva_draw() {
    if (!variable_global_exists("op_rain")) global.op_rain = true;
    if (!global.op_rain) return;
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _t = floor(current_time / 16);
    draw_set_color(make_color_rgb(172, 192, 214));
    draw_set_alpha(0.20);
    for (var i = 0; i < 42; i++) {
        var _rx = ((i * 97 + _t * 3) mod (_gw + 80)) - 40;
        var _ry = ((i * 71 + _t * 14) mod (_gh + 40)) - 20;
        draw_line(_rx, _ry, _rx - 5, _ry + 14);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function luz_lanterna_origem_gui() {
    if (global.casa_active) {
        var _rua = (variable_global_exists("prologo") && is_struct(global.prologo) && global.prologo.cena == "rua");
        var _cam = _rua ? global.cs_cam_x : 0;
        var _flip = (global.cs_dir == "left");
        var _sx = global.cs_x - _cam + (_flip ? 2 * CH_U : -2 * CH_U);
        var _sy = global.cs_y - 17 * CH_U;
        return {
            x: _sx * CS_Z,
            y: _sy * CS_Z + CS_OFF
        };
    }
    if (global.station_active) {
        var _flip = (global.st_face < 0);
        var _sx = global.st_px + (_flip ? 2 * CH_U : -2 * CH_U);
        var _sy = ST_FEET - 17 * CH_U;
        return {
            x: _sx * 3,
            y: _sy * 3 + ST_OFF
        };
    }
    if (instance_exists(obj_player)) {
        return ui_world_to_gui(obj_player.x, obj_player.y - 14);
    }
    return undefined;
}

function luz_lanterna_braco(_cx, _feet, _flip = false, _scale = CH_U) {
    if (!variable_global_exists("inv_flashlight") || !global.inv_flashlight) return;
    if (!variable_global_exists("inv_aim_angle")) return;
    var _ang = global.inv_aim_angle;

    // Cobre o braco estatico pintado no sprite lateral antes de desenhar o braco articulado
    var _sx = _cx + (_flip ? 2 * _scale : -2 * _scale);
    var _sy = _feet - 17 * _scale;
    var _ax1 = _flip ? (_cx - 1 * _scale) : (_cx - 3 * _scale);
    var _ax2 = _flip ? (_cx + 3 * _scale) : (_cx + 1 * _scale);
    draw_set_color(make_color_rgb(38, 40, 42));
    draw_rectangle(_ax1, _feet - 19 * _scale, _ax2, _feet - 10 * _scale, false);

    var _spr = asset_get_index("spr_lazaros_arm_lantern");
    if (_spr != -1) {
        var _ys = (lengthdir_x(1, _ang) < 0) ? -_scale : _scale;
        draw_sprite_ext(_spr, 0, _sx, _sy, _scale, _ys, _ang, c_white, 1);
    }
    draw_set_color(c_white);
}

function luz_lanterna_draw() {
    var _has_flash = (variable_global_exists("inv_flashlight") && global.inv_flashlight);
    var _in_city = (!global.casa_active && !global.station_active && !global.interior);
    var _dark_alpha = 0;

    if (_in_city) {
        _dark_alpha = _has_flash ? 0.72 : 0.44;
    } else if (global.casa_active) {
        if (_has_flash) _dark_alpha = 0.62;
    } else if (global.station_active) {
        var _is_day = (global.st_mode == "inicio" && global.hora < 18 * 60);
        if (_has_flash) _dark_alpha = _is_day ? 0.50 : 0.66;
        else if (!_is_day) _dark_alpha = 0.30;
    }

    var _pos = luz_lanterna_origem_gui();
    var _ang = variable_global_exists("inv_aim_angle") ? global.inv_aim_angle : 270;
    var _dx = lengthdir_x(1, _ang);
    var _dy = lengthdir_y(1, _ang);
    var _px = -_dy;
    var _py = _dx;

    if (_dark_alpha > 0) {
        var _sw = 426;
        var _sh = _in_city ? 240 : 186; // Em cenas laterais, preserva a barra inferior do HUD
        if (!variable_global_exists("darkness_surf") || !surface_exists(global.darkness_surf)) {
            global.darkness_surf = surface_create(_sw, 240);
        }

        surface_set_target(global.darkness_surf);
        draw_clear_alpha(c_black, 0);
        draw_set_color(make_color_rgb(3, 5, 12));
        draw_set_alpha(_dark_alpha);
        draw_rectangle(0, 0, _sw, _sh, false);

        // Recorte suave da escuridao em multiplas camadas (alpha gradual, sem borda dura)
        gpu_set_blendmode_ext(bm_zero, bm_inv_src_alpha);
        draw_set_color(c_white);

        // Aura suave ao redor do jogador
        if (!is_undefined(_pos)) {
            var _px0 = _pos.x / 3;
            var _py0 = _pos.y / 3;
            for (var r = 6; r >= 1; r--) {
                draw_set_alpha(0.16);
                draw_circle(_px0, _py0, r * (_has_flash ? 4.5 : 6), false);
            }
        }

        // Postes da praca tambem iluminam a noite
        if (_in_city && variable_global_exists("luz_lamps")) {
            for (var i = 0; i < array_length(global.luz_lamps); i++) {
                var _lp = ui_world_to_gui(global.luz_lamps[i][0], global.luz_lamps[i][1] - 28);
                if (_lp.x < -140 || _lp.x > 1420 || _lp.y < -140 || _lp.y > 860) continue;
                for (var r = 5; r >= 1; r--) {
                    draw_set_alpha(0.18);
                    draw_circle(_lp.x / 3, _lp.y / 3, r * 8, false);
                }
            }
        }

        // Cone da lanterna removendo 100% da escuridao no nucleo onde aponta
        if (_has_flash && !is_undefined(_pos)) {
            var _ox = (_pos.x + _dx * 30) / 3;
            var _oy = (_pos.y + _dy * 30) / 3;
            var _len = 165;
            var _spread = 46;

            for (var k = 6; k >= 1; k--) {
                var _f = 0.48 + 0.10 * k;
                var _tx = _ox + _dx * (_len * _f);
                var _ty = _oy + _dy * (_len * _f);
                var _sp = _spread * _f;
                draw_set_alpha(0.26);
                draw_triangle(_ox, _oy,
                              _tx + _px * _sp, _ty + _py * _sp,
                              _tx - _px * _sp, _ty - _py * _sp, false);
            }

            // Foco extra exatamente onde o cursor aponta
            var _mx = device_mouse_x_to_gui(0) / 3;
            var _my = device_mouse_y_to_gui(0) / 3;
            for (var r = 5; r >= 1; r--) {
                draw_set_alpha(0.24);
                draw_circle(_mx, _my, r * 6, false);
            }
        }

        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
        surface_reset_target();

        gpu_set_texfilter(false);
        draw_surface_ext(global.darkness_surf, 0, 0, 3, 3, 0, c_white, 1);
    }

    // Iluminacao volumetrica aditiva + foco no cursor + particulas de poeira no facho
    if (_has_flash && !is_undefined(_pos)) {
        var _ox = _pos.x + _dx * 32;
        var _oy = _pos.y + _dy * 32;
        var _len = 450;
        var _spread = 115;
        var _tx = _ox + _dx * _len;
        var _ty = _oy + _dy * _len;

        gpu_set_blendmode(bm_add);
        // 1. Halo externo quente
        draw_set_color(make_color_rgb(255, 224, 150));
        draw_set_alpha(0.09);
        draw_triangle(_ox, _oy,
                      _tx + _px * _spread, _ty + _py * _spread,
                      _tx - _px * _spread, _ty - _py * _spread, false);
        // 2. Feixe principal branco-quente
        draw_set_color(make_color_rgb(255, 244, 204));
        draw_set_alpha(0.14);
        draw_triangle(_ox, _oy,
                      _tx + _px * (_spread * 0.56), _ty + _py * (_spread * 0.56),
                      _tx - _px * (_spread * 0.56), _ty - _py * (_spread * 0.56), false);
        // 3. Nucleo concentrado
        draw_set_color(make_color_rgb(255, 250, 228));
        draw_set_alpha(0.11);
        draw_triangle(_ox, _oy,
                      _tx + _px * (_spread * 0.24), _ty + _py * (_spread * 0.24),
                      _tx - _px * (_spread * 0.24), _ty - _py * (_spread * 0.24), false);

        // Ponto de luz real no cursor
        var _mx = device_mouse_x_to_gui(0);
        var _my = device_mouse_y_to_gui(0);
        draw_set_color(make_color_rgb(255, 244, 206));
        for (var c = 3; c >= 1; c--) {
            draw_set_alpha(0.07);
            draw_circle(_mx, _my, c * 22, false);
        }

        // Poeira flutuando iluminada apenas dentro do cone
        var _t = current_time * 0.001;
        draw_set_color(make_color_rgb(255, 242, 198));
        for (var m = 0; m < 10; m++) {
            var _dist_f = frac(m * 0.37 + _t * 0.12) * 320 + 28;
            var _lat = sin(_t * 1.4 + m * 2.1) * (_dist_f * 0.16);
            var _dxm = _ox + _dx * _dist_f + _px * _lat;
            var _dym = _oy + _dy * _dist_f + _py * _lat;
            if (!_in_city && _dym >= 554) continue;
            draw_set_alpha(0.24 * (1 - _dist_f / 380));
            draw_rectangle(_dxm, _dym, _dxm + 2, _dym + 2, false);
        }

        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
        draw_set_color(c_white);
    }
}

function luz_lanterna_pistas_draw() {
    if (!variable_global_exists("inv_flashlight") || !global.inv_flashlight) return;
    if (!instance_exists(obj_player) || !instance_exists(obj_clue)) return;
    var _ang = variable_global_exists("inv_aim_angle") ? global.inv_aim_angle : 270;
    var _n = instance_number(obj_clue);
    for (var i = 0; i < _n; i++) {
        var _c = instance_find(obj_clue, i);
        if (point_distance(obj_player.x, obj_player.y, _c.x, _c.y) > 190) continue;
        var _dir = point_direction(obj_player.x, obj_player.y - 14, _c.x, _c.y - 6);
        if (abs(angle_difference(_ang, _dir)) <= 28) {
            var _gp = ui_world_to_gui(_c.x, _c.y - 6);
            var _pulse = 0.55 + 0.45 * sin(current_time / 180);
            draw_set_color(make_color_rgb(255, 244, 186));
            draw_set_alpha(0.55 * _pulse);
            draw_circle(_gp.x, _gp.y, 12, false);
            draw_set_alpha(0.95 * _pulse);
            draw_line(_gp.x - 9, _gp.y, _gp.x + 9, _gp.y);
            draw_line(_gp.x, _gp.y - 9, _gp.x, _gp.y + 9);
        }
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

function luz_lanterna_bateria_hud() {
    if (!variable_global_exists("inv_equipped") || global.inv_equipped != "lanterna_tatica") return;
    if (global.inv_open || global.me_open || global.pause_open || global.nb_open || global.mu_open) return;

    var _gw = display_get_gui_width();
    var _bat = variable_global_exists("inv_battery") ? clamp(global.inv_battery, 0, 100) : 0;
    var _bx = _gw - 122;
    var _by = global.casa_active ? 14 : 42;
    var _bw = 106;

    draw_set_alpha(0.75);
    draw_set_color(make_color_rgb(16, 18, 20));
    draw_rectangle(_bx, _by, _bx + _bw, _by + 20, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(54, 58, 66));
    draw_rectangle(_bx, _by, _bx + _bw, _by + 20, true);

    var _col = (_bat <= 20) ? make_color_rgb(204, 68, 62) : (global.inv_flashlight ? make_color_rgb(240, 196, 86) : make_color_rgb(127, 146, 114));
    draw_set_font(fnt_jogo_peq);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_text(_bx + 5, _by + 3, global.inv_flashlight ? "L/F ON" : "L/F");

    var _bar_x = _bx + 54;
    var _bar_w = 46;
    draw_set_color(make_color_rgb(28, 30, 34));
    draw_rectangle(_bar_x, _by + 6, _bar_x + _bar_w, _by + 13, false);
    draw_set_color(_col);
    if (_bat > 0) draw_rectangle(_bar_x, _by + 6, _bar_x + floor(_bar_w * (_bat / 100)), _by + 13, false);
    draw_set_color(c_white);
}

function luz_gui_draw() {
    luz_grain();
    luz_cinema();
}
