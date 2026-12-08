// ===== scr_mural: mural de investigacao (papeis, alfinetes e linhas) =====
// Quem chama: obj_clock (Create: mural_init; Step: mural_step; Draw GUI: mural_draw).
// Tecla M abre e fecha. Tudo com o mouse; Esc tambem fecha.

function mural_init() {
    global.mu_open = false;
    global.mu_sel = -1;     // indice na lista de evidencias
    global.mu_det = -1;     // indice no painel de detalhe
    global.mu_modo = 0;     // 0 = normal, 1 = ligando
    global.mu_aba = 0;      // 0 = mural, 1 = linha do tempo
    global.mu_msg = "";
    global.mu_msg_t = 0;
}

function mural_open() {
    var _l = ev_lista();
    if (array_length(_l) == 0) {
        global.msg = "Ainda nao ha nenhuma evidencia para pendurar no mural.";
        global.msg_timer = 240;
        return;
    }
    global.mu_open = true;
    global.mu_modo = 0;
    global.mu_aba = 0;
    if (global.mu_sel < 0 || global.mu_sel >= array_length(_l)) global.mu_sel = 0;
    global.mu_det = global.mu_sel;
    som_toca("snd_item");
}

function mural_close() {
    global.mu_open = false;
    global.mu_modo = 0;
    som_toca("snd_clique_tonal");
}

function mural_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// Layout dos papeis: grade fixa, 5 colunas
function mural_papel(_i) {
    var _col = _i mod 5;
    var _row = _i div 5;
    return [ 40 + _col * 138, 100 + _row * 96, 128, 86 ];
}

function mural_botao(_x, _y, _x0, _y0, _x1, _y1) {
    return mural_hit(_x, _y, _x0, _y0, _x1, _y1);
}

function mural_indice(_id) {
    var _l = ev_lista();
    for (var i = 0; i < array_length(_l); i++) if (_l[i] == _id) return i;
    return -1;
}

function mural_desfaz() {
    var _l = ev_lista();
    if (global.mu_sel < 0 || global.mu_sel >= array_length(_l)) {
        // sem selecao: tira a ultima conexao feita
        if (array_length(global.ev_links) == 0) { global.mu_msg = "Nenhuma conexao para desfazer."; return; }
        var _u = global.ev_links[array_length(global.ev_links) - 1];
        array_delete(global.ev_links, array_length(global.ev_links) - 1, 1);
        global.mu_msg = "Conexao desfeita.";
        som_toca("snd_clique_tonal");
        return;
    }
    var _a = _l[global.mu_sel];
    var _c = ev_conexoes(_a);
    if (array_length(_c) == 0) { global.mu_msg = "Esta evidencia nao tem conexoes."; return; }
    ev_desconecta(_a, _c[0].outro);
    global.mu_msg = "Conexao desfeita: " + ev_nome(_a) + " <-> " + ev_nome(_c[0].outro);
    som_toca("snd_clique_tonal");
}

function mural_step() {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);
    var _lista = ev_lista();

    if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(ord("M"))) { mural_close(); return; }
    if (keyboard_check_pressed(vk_tab)) { global.mu_aba = (global.mu_aba == 0) ? 1 : 0; return; }

    // teclado: setas / A D navegam entre os papeis
    if (array_length(_lista) > 0) {
        if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) {
            global.mu_sel = (global.mu_sel + 1) mod array_length(_lista);
            global.mu_det = global.mu_sel; som_toca("snd_clique");
        }
        if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) {
            global.mu_sel = (global.mu_sel - 1 + array_length(_lista)) mod array_length(_lista);
            global.mu_det = global.mu_sel; som_toca("snd_clique");
        }
    }
    if (keyboard_check_pressed(ord("L"))) global.mu_modo = (global.mu_modo == 1) ? 0 : 1;

    if (!_click) return;

    // --- botoes ---
    if (mural_botao(_gx, _gy, 770, 600, 1000, 640)) {
        if (global.mu_sel < 0) { global.mu_msg = "Escolha a primeira evidencia."; return; }
        global.mu_modo = 1;
        global.mu_msg = "Agora clique na segunda evidencia.";
        som_toca("snd_clique");
        return;
    }
    if (mural_botao(_gx, _gy, 1010, 600, 1240, 640)) { mural_desfaz(); return; }
    if (mural_botao(_gx, _gy, 770, 650, 1000, 690)) { global.mu_aba = 1; som_toca("snd_clique"); return; }
    if (mural_botao(_gx, _gy, 1010, 650, 1240, 690)) { mural_close(); return; }
    if (global.mu_aba == 1 && mural_botao(_gx, _gy, 40, 650, 270, 690)) { global.mu_aba = 0; som_toca("snd_clique"); return; }

    // --- papeis ---
    for (var i = 0; i < array_length(_lista); i++) {
        var _r = mural_papel(i);
        if (mural_hit(_gx, _gy, _r[0], _r[1], _r[0] + _r[2], _r[1] + _r[3])) {
            if (global.mu_modo == 1) {
                if (i == global.mu_sel) { global.mu_modo = 0; return; }
                var _a = _lista[global.mu_sel];
                var _b = _lista[i];
                if (ev_conecta(_a, _b, "RELACIONA")) {
                    global.mu_msg = "Conectado: " + ev_nome(_a) + "  <->  " + ev_nome(_b);
                    som_toca("snd_item");
                } else {
                    global.mu_msg = "Essas duas ja estao conectadas.";
                    som_toca("snd_negado");
                }
                global.mu_modo = 0;
            } else {
                global.mu_sel = i;
                global.mu_det = i;
                som_toca("snd_clique");
            }
            return;
        }
    }
}

// ---------- desenho ----------
function mural_draw() {
    var _ink = make_color_rgb(26, 28, 25);
    var _pale = make_color_rgb(217, 227, 184);
    var _paper = make_color_rgb(225, 181, 152);
    var _paper2 = make_color_rgb(198, 152, 128);
    var _orange = make_color_rgb(217, 119, 47);
    var _sage = make_color_rgb(127, 146, 114);
    var _slate = make_color_rgb(70, 70, 122);
    var _chalk = make_color_rgb(241, 239, 226);
    var _red = make_color_rgb(190, 46, 52);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);

    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(_ink);
    draw_rectangle(0, 0, 1278, 720, false);

    // moldura de madeira do mural
    draw_set_color(make_color_rgb(58, 46, 38));
    draw_rectangle(24, 24, 1254, 700, false);
    draw_set_color(_ink);
    draw_rectangle(32, 32, 1246, 692, false);

    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    draw_text(40, 42, "M U R A L   D E   I N V E S T I G A C A O");
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_pale);
    draw_text(40, 70, "clique num papel para ver; L ou 'Ligar' para conectar dois; M ou Esc fecha");

    var _lista = ev_lista();
    if (array_length(_lista) == 0) {
        draw_set_font(fnt_jogo);
        draw_text(320, 330, "Nada pendurado ainda.");
    }

    // --- conexoes (linhas atras dos papeis) ---
    for (var i = 0; i < array_length(global.ev_links); i++) {
        var _l = global.ev_links[i];
        var _ia = mural_indice(_l.a);
        var _ib = mural_indice(_l.b);
        if (_ia < 0 || _ib < 0) continue;
        var _ra = mural_papel(_ia);
        var _rb = mural_papel(_ib);
        var _ax = _ra[0] + _ra[2] / 2, _ay = _ra[1] + _ra[3] / 2;
        var _bx = _rb[0] + _rb[2] / 2, _by = _rb[1] + _rb[3] / 2;
        // linha tracejada
        var _passos = 24;
        draw_set_color(_l.tipo == "CONTRADIZ" ? _red : _orange);
        for (var p = 0; p < _passos; p += 2) {
            var _t0 = p / _passos, _t1 = (p + 1) / _passos;
            draw_line(_ax + (_bx - _ax) * _t0, _ay + (_by - _ay) * _t0,
                      _ax + (_bx - _ax) * _t1, _ay + (_by - _ay) * _t1);
        }
    }

    // --- papeis ---
    draw_set_font(fnt_jogo_peq);
    for (var i = 0; i < array_length(_lista); i++) {
        var _id = _lista[i];
        var _e = global.ev[$ _id];
        var _r = mural_papel(i);
        var _x = _r[0]; var _y = _r[1]; var _w = _r[2]; var _h = _r[3];
        var _sel = (i == global.mu_sel);
        var _over = mural_hit(_gx, _gy, _x, _y, _x + _w, _y + _h);

        draw_set_color(c_black);
        draw_set_alpha(0.4);
        draw_rectangle(_x + 3, _y + 4, _x + _w + 3, _y + _h + 4, false);
        draw_set_alpha(1);
        draw_set_color(_sel ? _orange : (_over ? _paper2 : _paper));
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);
        if (_sel) {
            draw_set_color(_chalk);
            draw_rectangle(_x, _y, _x + _w, _y + 2, false);
            draw_rectangle(_x, _y + _h - 2, _x + _w, _y + _h, false);
            draw_rectangle(_x, _y, _x + 2, _y + _h, false);
            draw_rectangle(_x + _w - 2, _y, _x + _w, _y + _h, false);
        }
        // alfinete
        draw_set_color(_e.anomalia != "" ? _red : _orange);
        draw_circle(_x + _w / 2, _y + 7, 4, false);
        // nome e horario
        draw_set_color(_ink);
        var _nome = _e.nome;
        if (string_width(_nome) > _w - 8) _nome = string_copy(_nome, 1, 14) + "...";
        draw_text(_x + 6, _y + 16, _nome);
        if (_e.hora >= 0) draw_text(_x + 6, _y + _h - 18, _e.hora_txt);
        if (_e.anomalia != "") {
            draw_set_color(_red);
            draw_text(_x + _w - 20, _y + 4, "!");
        }
    }

    // --- painel direito ---
    var _px = 770, _py = 100, _pw = 470, _ph = 480;
    draw_set_color(make_color_rgb(36, 39, 34));
    draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
    draw_set_color(_sage);
    draw_rectangle(_px, _py, _px + _pw, _py + 2, false);
    draw_rectangle(_px, _py + _ph - 2, _px + _pw, _py + _ph, false);
    draw_rectangle(_px, _py, _px + 2, _py + _ph, false);
    draw_rectangle(_px + _pw - 2, _py, _px + _pw, _py + _ph, false);

    if (global.mu_aba == 0) {
        var _di = global.mu_det;
        if (_di < 0 || _di >= array_length(_lista)) _di = 0;
        if (_di >= 0 && _di < array_length(_lista)) {
            var _e = global.ev[$ _lista[_di]];
            // retrato da personagem (spr_port_<id>), quando houver
            var _port = (_e.npc != "") ? asset_get_index("spr_port_" + _e.npc) : -1;
            if (_port != -1) {
                draw_set_color(make_color_rgb(36, 39, 34));
                draw_rectangle(_px + _pw - 104, _py + 12, _px + _pw - 14, _py + 102, false);
                draw_set_color(_sage);
                draw_rectangle(_px + _pw - 104, _py + 12, _px + _pw - 14, _py + 14, false);
                gpu_set_texfilter(false);
                draw_sprite_stretched_ext(_port, 0, _px + _pw - 100, _py + 16, 84, 84, c_white, 1);
            }
            draw_set_font(fnt_jogo);
            draw_set_color(_orange);
            draw_text(_px + 14, _py + 12, _e.nome);
            draw_set_font(fnt_jogo_peq);
            draw_set_color(_chalk);
            var _linhas = dialog_wrap(_e.desc, _pw - 28, 1);
            var _yy = _py + 44;
            for (var i = 0; i < array_length(_linhas); i++) {
                draw_text(_px + 14, _yy, _linhas[i]);
                _yy += 16;
            }
            draw_set_color(_pale);
            draw_text(_px + 14, _yy + 6, "origem: " + _e.origem);
            draw_text(_px + 14, _yy + 22, "local: " + _e.local);
            draw_text(_px + 14, _yy + 38, "personagem: " + _e.person);
            draw_text(_px + 14, _yy + 54, "categoria: " + _e.categoria + (global.ev[$ _lista[_di]].loop >= 0 ? ("  loop " + string(_e.loop)) : ""));
            if (_e.anomalia != "") {
                draw_set_color(_red);
                draw_text(_px + 14, _yy + 74, "ANOMALIA de " + ev_nome(_e.anomalia));
            }

            // conexoes feitas pelo jogador
            var _c = ev_conexoes(_lista[_di]);
            var _cy = _yy + 92;
            draw_set_color(_orange);
            draw_text(_px + 14, _cy, "CONEXOES (" + string(array_length(_c)) + ")");
            _cy += 16;
            draw_set_font(fnt_jogo_peq);
            if (array_length(_c) == 0) {
                draw_set_color(_pale);
                draw_text(_px + 14, _cy, "nenhuma ainda");
            }
            for (var i = 0; i < array_length(_c) && i < 3; i++) {
                draw_set_color(_chalk);
                draw_text(_px + 14, _cy, "- " + ev_nome(_c[i].outro) + "  [" + _c[i].tipo + "]");
                _cy += 15;
            }

            // relacoes do caso (definidas nos dados), se tiver a evidencia
            var _rel = ev_relacoes();
            var _rr = [];
            for (var i = 0; i < array_length(_rel); i++) {
                if (_rel[i].a == _lista[_di] || _rel[i].b == _lista[_di]) array_push(_rr, _rel[i]);
            }
            _cy += 6;
            draw_set_color(_orange);
            draw_text(_px + 14, _cy, "RELACIONADA AO CASO (" + string(array_length(_rr)) + ")");
            _cy += 16;
            if (array_length(_rr) == 0) {
                draw_set_color(_pale);
                draw_text(_px + 14, _cy, "nada apos a prova");
            }
            for (var i = 0; i < array_length(_rr) && i < 3; i++) {
                var _outra = (_rr[i].a == _lista[_di]) ? _rr[i].b : _rr[i].a;
                draw_set_color(_chalk);
                draw_text(_px + 14, _cy, "- " + ev_nome(_outra) + "  [" + _rr[i].tipo + "]");
                _cy += 15;
            }
        }

        // contradicoes entre loops
        var _contra = ev_contradicoes();
        var _cy2 = _py + 360;
        draw_set_font(fnt_jogo);
        draw_set_color(_red);
        draw_text(_px + 14, _cy2, "CONTRADICOES ENTRE LOOPS (" + string(array_length(_contra)) + ")");
        draw_set_font(fnt_jogo_peq);
        var _cy3 = _cy2 + 24;
        for (var i = 0; i < array_length(_contra) && i < 4; i++) {
            draw_set_color(_chalk);
            var _t = ev_nome(_contra[i].id) + ": mudou do loop anterior";
            draw_text(_px + 14, _cy3, _t);
            _cy3 += 16;
        }
    } else {
        // --- linha do tempo ---
        draw_set_font(fnt_jogo);
        draw_set_color(_orange);
        draw_text(_px + 14, _py + 12, "L I N H A   D O   T E M P O");
        draw_set_font(fnt_jogo_peq);
        var _ev = tl_lista();
        var _yy = _py + 44;
        for (var i = 0; i < array_length(_ev) && i < 12; i++) {
            var _e = _ev[i];
            draw_set_color(_orange);
            draw_text(_px + 14, _yy, tl_hora_txt(_e.hora));
            draw_set_color(_chalk);
            var _t = _e.desc;
            if (string_width(_t) > _pw - 120) _t = string_copy(_t, 1, 60) + "...";
            draw_text(_px + 78, _yy, _t);
            draw_set_color(_pale);
            draw_text(_px + 78, _yy + 13, tl_conf(_e.conf) + "  -  " + _e.origem);
            _yy += 30;
        }
        draw_set_color(_pale);
        draw_text(_px + 14, _py + 430, "Tab volta ao mural");
    }

    // --- botoes ---
    var _b1 = (global.mu_modo == 1);
    mural_botao_draw(770, 600, 1000, 640, "Ligar", _b1 ? _orange : _slate, _ink);
    mural_botao_draw(1010, 600, 1240, 640, "Desfazer", _slate, _chalk);
    mural_botao_draw(770, 650, 1000, 690, "Linha do tempo", _slate, _chalk);
    mural_botao_draw(1010, 650, 1240, 690, "Fechar (M)", _slate, _chalk);
    if (global.mu_aba == 1) mural_botao_draw(40, 650, 270, 690, "< Mural", _slate, _chalk);

    // recado
    if (global.mu_msg_t > 0) {
        global.mu_msg_t--;
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_chalk);
        draw_text(40, 620, global.mu_msg);
    }
    if (global.mu_modo == 1) {
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_orange);
        draw_text(40, 600, "MODO LIGAR: clique na segunda evidencia (Esc cancela)");
    }

    draw_set_color(c_white);
    draw_set_alpha(1);
}

function mural_botao_draw(_x0, _y0, _x1, _y1, _label, _col, _txt) {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _over = mural_hit(_gx, _gy, _x0, _y0, _x1, _y1);
    draw_set_color(_over ? merge_color(_col, c_white, 0.15) : _col);
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    draw_set_color(_txt);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_font(fnt_jogo_peq);
    draw_text((_x0 + _x1) / 2, (_y0 + _y1) / 2, _label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
