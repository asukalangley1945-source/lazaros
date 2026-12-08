// ===== scr_replay: replay da cena (leitura de dados, nao minigame) =====
// Quem chama: scr_mural (aba REPLAY, mu_aba == 4).
//
// A casa e so dados (int_clues / c2_texts / evidence_data). O replay mostra a
// cena do loop ANTERIOR (evidence_prev) ao lado da cena ATUAL (evidence_data),
// objeto por objeto. Nao re-executa a investigacao: e leitura de dados.

function rp_loop_anterior() {
    if (!variable_global_exists("L")) return -1;
    if (!variable_struct_exists(global.L, "anterior")) return -1;
    if (!variable_struct_exists(global.L.anterior, "loop")) return -1;
    return global.L.anterior.loop;
}

function rp_loop_atual() {
    return variable_global_exists("loop") ? global.loop : 0;
}

function rp_tem_anterior() {
    return rp_loop_anterior() >= 0;
}

// Uma cena: a casa do crime. Cada objeto com o texto de antes e de agora.
function rp_casa_itens() {
    var _r = [];
    if (!variable_global_exists("int_clues")) return _r;
    for (var i = 0; i < array_length(global.int_clues); i++) {
        var _c = global.int_clues[i];
        var _antes = ds_map_exists(global.evidence_prev, _c.key) ? global.evidence_prev[? _c.key] : "";
        var _agora = ds_map_exists(global.evidence_data, _c.key) ? global.evidence_data[? _c.key] : "";
        array_push(_r, { key: _c.key, nome: _c.nome, antes: _antes, agora: _agora });
    }
    return _r;
}

function rp_mudadas() {
    var _r = [];
    var _it = rp_casa_itens();
    for (var i = 0; i < array_length(_it); i++) {
        if (_it[i].antes != _it[i].agora) array_push(_r, _it[i]);
    }
    return _r;
}

// Retangulo do item _i na lista do replay (mesma geometria do desenho)
function rp_item(_i) {
    var _vy = 100 + 60 + _i * 20;   // _py = 100 (lista comeca em _py + 60)
    return [ 784, _vy, 1226, _vy + 18 ];
}

// Desenha o painel do replay
function rp_desenha(_px, _py, _pw, _ph) {
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _chalk = make_color_rgb(241, 239, 226);
    var _red = make_color_rgb(190, 46, 52);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _it = rp_casa_itens();

    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    draw_text(_px + 14, _py + 12, "REPLAY DA CENA");
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_pale);
    draw_text(_px + 14, _py + 30, "a casa como era vs. como esta");

    var _la = rp_loop_anterior();
    var _lt = rp_loop_atual();
    draw_set_color(_chalk);
    if (_la < 0) {
        draw_text(_px + 14, _py + 46, "Primeiro loop: ainda nao ha cena anterior.");
    } else {
        draw_text(_px + 14, _py + 46, "Loop " + string(_la) + " (antes)  vs.  loop " + string(_lt) + " (agora)");
    }

    // lista de objetos da cena
    var _n = array_length(_it);
    if (_n == 0) {
        draw_set_color(_pale);
        draw_text(_px + 14, _py + 62, "Nenhuma cena carregada.");
    }
    for (var i = 0; i < _n && i < 6; i++) {
        var _c = _it[i];
        var _r = rp_item(i);
        var _sel = (i == global.mu_rp_sel);
        var _over = (_gx >= _r[0] && _gx <= _r[2] && _gy >= _r[1] && _gy <= _r[3]);
        if (_sel || _over) {
            draw_set_color(_sel ? _orange : make_color_rgb(70, 70, 122));
            draw_rectangle(_r[0], _r[1], _r[2], _r[3], false);
        }
        var _mudou = (_c.antes != _c.agora);
        draw_set_color(_sel ? make_color_rgb(26, 28, 25) : (_mudou ? _red : _chalk));
        draw_text(_r[0] + 6, _r[1] + 4, _c.nome + (_mudou ? "  *" : ""));
    }

    // detalhe do objeto escolhido
    if (_n > 0) {
        var _si = clamp(global.mu_rp_sel, 0, _n - 1);
        var _c = _it[_si];
        var _yy = _py + 190;
        draw_set_color(_orange);
        draw_text(_px + 14, _yy, _c.nome);
        _yy += 18;
        var _la2 = dialog_wrap("ANTES: " + ((_c.antes == "") ? "(nao havia)" : _c.antes), _pw - 28, 1);
        var _lg2 = dialog_wrap("AGORA:  " + ((_c.agora == "") ? "(nao ha)" : _c.agora), _pw - 28, 1);
        draw_set_color(_pale);
        for (var a = 0; a < array_length(_la2) && a < 4; a++) { draw_text(_px + 14, _yy, _la2[a]); _yy += 15; }
        draw_set_color(_chalk);
        for (var g = 0; g < array_length(_lg2) && g < 4; g++) { draw_text(_px + 14, _yy, _lg2[g]); _yy += 15; }
    }

    draw_set_color(_pale);
    draw_text(_px + 14, _py + _ph - 22, "Leitura de dados: nao e um minigame.");
}
