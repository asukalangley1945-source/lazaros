// ===== scr_mural: mural de investigacao (papeis, alfinetes e linhas) =====
// Quem chama: obj_clock (Create: mural_init; Step: mural_step; Draw GUI: mural_draw).
// Tecla M abre e fecha. Tudo com o mouse; Esc tambem fecha.
//
// F3: papeis arrastaveis (global.mu_pos), tipo de relacao escolhido
// (global.mu_tipo, 6 tipos), cadeia dd_cadeia visivel, contradicoes por loop
// e placar dd_veredito.

function mural_init() {
    global.mu_open = false;
    global.mu_sel = -1;     // indice na lista de evidencias
    global.mu_det = -1;     // indice no painel de detalhe
    global.mu_modo = 0;     // 0 = normal, 1 = propondo, 2 = comparando (M13)
    global.mu_aba = 0;      // 0 = mural, 1 = linha do tempo, 2 = versoes, 3 = contexto
    global.mu_ver_sel = -1; // M2: mudanca escolhida na aba VERSOES
    global.mu_ctx_sel = 0;  // M4: objeto de contexto escolhido
    global.mu_cmp_a = -1;   // M13: primeira evidencia da comparacao
    global.mu_cmp_b = -1;   // M13: segunda evidencia da comparacao
    global.mu_rp_sel = 0;   // M3: objeto da cena no replay
    global.mu_mapa_loop = 0; // M14: loop mostrado no mapa
    global.mu_mapa_npc = -1; // M14: pessoa escolhida no mapa
    global.mu_msg = "";
    global.mu_msg_t = 0;
    global.mu_tipos = ["CONFIRMA", "CONTRADIZ", "RELACIONA", "INCONCLUSIVO", "TEMPORAL", "ANOMALIA"];
    global.mu_tipo = 0;     // indice em mu_tipos
    global.tl_f_person = "";   // filtro da linha do tempo ("" = todos)
    global.tl_f_local = "";
    global.tl_f_loop = -1;
    global.mu_tl_modo = 0;     // M6: 0 = lista corrida, 1 = agenda por pessoa
    global.mu_pos = [];     // { x, y } por evidencia, alinhado a ev_lista()
    global.mu_drag = -1;    // indice do papel arrastado
    global.mu_drag_dx = 0;
    global.mu_drag_dy = 0;
}

// Recado do mural (P1: mu_msg_t sempre 0, o recado nunca aparecia)
function mural_recado(_t) {
    global.mu_msg = _t;
    global.mu_msg_t = 180;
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
    global.mu_ver_sel = -1;
    global.mu_ctx_sel = 0;
    mural_garante_pos();
    if (global.mu_sel < 0 || global.mu_sel >= array_length(_l)) global.mu_sel = 0;
    global.mu_det = global.mu_sel;
    som_toca("snd_item");
}

function mural_close() {
    global.mu_open = false;
    global.mu_modo = 0;
    global.mu_drag = -1;
    som_toca("snd_clique_tonal");
}

function mural_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// Grade fixa (posicao inicial dos papeis)
function mural_papel_grade(_i) {
    var _col = _i mod 5;
    var _row = _i div 5;
    return [ 40 + _col * 138, 100 + _row * 96, 128, 86 ];
}

// Garante que mu_pos tenha uma posicao para cada evidencia ( indices estaveis:
// ev_lista() segue a ordem de definicao, entao uma evidencia nova entra no fim )
function mural_garante_pos() {
    var _l = ev_lista();
    while (array_length(global.mu_pos) < array_length(_l)) {
        var _i = array_length(global.mu_pos);
        var _r = mural_papel_grade(_i);
        array_push(global.mu_pos, { x: _r[0], y: _r[1] });
    }
}

// Layout do papel: posicao arrastavel se existir, senao a grade
function mural_papel(_i) {
    if (_i >= 0 && _i < array_length(global.mu_pos)) {
        var _p = global.mu_pos[_i];
        return [ _p.x, _p.y, 128, 86 ];
    }
    return mural_papel_grade(_i);
}

function mural_botao(_x, _y, _x0, _y0, _x1, _y1) {
    return mural_hit(_x, _y, _x0, _y0, _x1, _y1);
}

function mural_indice(_id) {
    var _l = ev_lista();
    for (var i = 0; i < array_length(_l); i++) if (_l[i] == _id) return i;
    return -1;
}

function mural_suspeitos_evidencias(_ids) {
    var _suspeitos = variable_global_exists("theory_suspects")
        ? global.theory_suspects : th_suspects();
    var _ligados = [];
    for (var i = 0; i < array_length(_suspeitos); i++) {
        var _suspeito = _suspeitos[i];
        var _ligado = false;
        for (var k = 0; k < array_length(_suspeito.evidence_keys); k++) {
            for (var e = 0; e < array_length(_ids); e++) {
                if (_suspeito.evidence_keys[k] == _ids[e]) {
                    _ligado = true;
                    break;
                }
            }
            if (_ligado) break;
        }
        if (_ligado) array_push(_ligados, _suspeito.name);
    }
    return _ligados;
}

function mural_locais_evidencias(_ids) {
    var _locais = [];
    for (var i = 0; i < array_length(_ids); i++) {
        if (!variable_struct_exists(global.ev, _ids[i])) continue;
        var _local = global.ev[$ _ids[i]].local;
        var _ja_incluido = false;
        for (var j = 0; j < array_length(_locais); j++) {
            if (_locais[j] == _local) {
                _ja_incluido = true;
                break;
            }
        }
        if (!_ja_incluido) array_push(_locais, _local);
    }
    return _locais;
}

function mural_lista_texto(_itens) {
    var _texto = "";
    for (var i = 0; i < array_length(_itens); i++) {
        if (i > 0) _texto += ", ";
        _texto += _itens[i];
    }
    return _texto;
}

function mural_texto_cabe(_texto, _largura) {
    while (string_width(_texto) > _largura && string_length(_texto) > 4) {
        _texto = string_copy(_texto, 1, string_length(_texto) - 4) + "...";
    }
    return _texto;
}

function mural_desfaz() {
    var _l = ev_lista();
    if (global.mu_sel < 0 || global.mu_sel >= array_length(_l)) {
        // sem selecao: tira a ultima proposicao feita
        if (array_length(global.ev_props) == 0) { mural_recado("Nenhuma proposicao para desfazer."); return; }
        var _u = global.ev_props[array_length(global.ev_props) - 1];
        array_delete(global.ev_props, array_length(global.ev_props) - 1, 1);
        mural_recado("Proposicao desfeita: " + ev_nome(_u.a) + " <-> " + ev_nome(_u.b));
        som_toca("snd_clique_tonal");
        return;
    }
    var _a = _l[global.mu_sel];
    // tira a ultima proposicao que envolve a evidencia selecionada
    for (var i = array_length(global.ev_props) - 1; i >= 0; i--) {
        var _p = global.ev_props[i];
        if (_p.a == _a || _p.b == _a) {
            array_delete(global.ev_props, i, 1);
            mural_recado("Proposicao desfeita: " + ev_nome(_p.a) + " <-> " + ev_nome(_p.b));
            som_toca("snd_clique_tonal");
            return;
        }
    }
    mural_recado("Esta evidencia nao tem proposicoes.");
}

function mural_step() {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);
    var _hold = mouse_check_button(mb_left);
    var _release = mouse_check_button_released(mb_left);
    var _lista = ev_lista();
    mural_garante_pos();

    if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(ord("M"))) { mural_close(); return; }
    if (keyboard_check_pressed(vk_tab)) {
        // o mural tem seis abas, em ciclo
        // (mural -> timeline -> versoes -> contexto -> replay -> mapa -> mural)
        if (global.mu_aba >= 5) global.mu_aba = 0;
        else global.mu_aba = global.mu_aba + 1;
        global.mu_ver_sel = -1;
        return;
    }

    // teclado: na aba VERSOES, setas / W S navegam pelas mudancas; nas outras,
    // setas / A D navegam entre os papeis
    if (global.mu_aba == 3) {
        var _ctxs = ev_contextos();
        var _n = array_length(_ctxs);
        if (_n > 0) {
            if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
                global.mu_ctx_sel = (global.mu_ctx_sel + 1) mod _n;
                som_toca("snd_clique");
            }
            if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
                global.mu_ctx_sel = (global.mu_ctx_sel - 1 + _n) mod _n;
                som_toca("snd_clique");
            }
        }
    } else if (global.mu_aba == 2) {
        var _itens = mural_ver_itens();
        var _n = array_length(_itens);
        if (_n > 0) {
            if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
                global.mu_ver_sel = (global.mu_ver_sel + 1) mod _n;
                som_toca("snd_clique");
            }
            if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
                global.mu_ver_sel = (global.mu_ver_sel - 1 + _n) mod _n;
                som_toca("snd_clique");
            }
        }
    } else if (global.mu_aba == 4) {
        // M3: navega pelos objetos da cena
        var _it = rp_casa_itens();
        var _n = array_length(_it);
        if (_n > 0) {
            if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
                global.mu_rp_sel = (global.mu_rp_sel + 1) mod _n;
                som_toca("snd_clique");
            }
            if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
                global.mu_rp_sel = (global.mu_rp_sel - 1 + _n) mod _n;
                som_toca("snd_clique");
            }
        }
    } else if (global.mu_aba == 5) {
        // M14: ←/→ trocam o loop; ↑/↓ trocam a pessoa
        var _max_loop = global.loop;
        if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) {
            global.mu_mapa_loop = (global.mu_mapa_loop >= _max_loop) ? 0 : global.mu_mapa_loop + 1;
            som_toca("snd_clique");
        }
        if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) {
            global.mu_mapa_loop = (global.mu_mapa_loop <= 0) ? _max_loop : global.mu_mapa_loop - 1;
            som_toca("snd_clique");
        }
        var _nn = array_length(mural_mapa_npcs());
        if (_nn > 0) {
            if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
                if (global.mu_mapa_npc < 0) global.mu_mapa_npc = 0;
                else { global.mu_mapa_npc++; if (global.mu_mapa_npc >= _nn) global.mu_mapa_npc = -1; }
                som_toca("snd_clique");
            }
            if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
                if (global.mu_mapa_npc < 0) global.mu_mapa_npc = _nn - 1;
                else global.mu_mapa_npc--;
                som_toca("snd_clique");
            }
        }
    } else if (array_length(_lista) > 0) {
        if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) {
            global.mu_sel = (global.mu_sel + 1) mod array_length(_lista);
            global.mu_det = global.mu_sel; som_toca("snd_clique");
        }
        if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))) {
            global.mu_sel = (global.mu_sel - 1 + array_length(_lista)) mod array_length(_lista);
            global.mu_det = global.mu_sel; som_toca("snd_clique");
        }
    }
    if (keyboard_check_pressed(ord("L"))) {
        if (global.mu_sel < 0) {
            mural_recado("Escolha a primeira evidencia.");
        } else {
            global.mu_modo = (global.mu_modo == 1) ? 0 : 1;
            if (global.mu_modo == 1) mural_recado("Agora clique na segunda evidencia.");
        }
    }
    // M13: C alterna o modo de comparar evidencias (so na aba do mural)
    if (keyboard_check_pressed(ord("C")) && global.mu_aba == 0) {
        global.mu_modo = (global.mu_modo == 2) ? 0 : 2;
        global.mu_cmp_a = -1; global.mu_cmp_b = -1;
        som_toca("snd_selecao");
        mural_recado((global.mu_modo == 2) ? "Comparar: clique em dois papeis." : "Mural normal.");
        return;
    }

    // --- botoes de tipo de relacao (6) ---
    if (_click) {
        for (var t = 0; t < array_length(global.mu_tipos); t++) {
            var _tb = mural_tipo_botao(t);
            if (mural_botao(_gx, _gy, _tb[0], _tb[1], _tb[2], _tb[3])) {
                global.mu_tipo = t;
                som_toca("snd_selecao");
                mural_recado("Tipo de relacao: " + global.mu_tipos[t]);
                return;
            }
        }
    }

    // --- seletores de filtro (so na aba da linha do tempo) ---
    if (global.mu_aba == 1 && _click) {
        var _fq = ["person", "local", "loop"];
        for (var f = 0; f < 3; f++) {
            var _fr = mural_filtro_caixa(_fq[f]);
            if (mural_botao(_gx, _gy, _fr[0], _fr[1], _fr[2], _fr[3])) {
                mural_filtro_cicla(_fq[f]);
                return;
            }
        }
        // M6: alternar entre a lista corrida e a agenda por pessoa
        var _mb = mural_tl_modo_botao();
        if (mural_botao(_gx, _gy, _mb[0], _mb[1], _mb[2], _mb[3])) {
            global.mu_tl_modo = (global.mu_tl_modo == 1) ? 0 : 1;
            som_toca("snd_selecao");
            mural_recado((global.mu_tl_modo == 1) ? "Agenda por pessoa." : "Lista corrida.");
            return;
        }
    }
    // M6: tecla G tambem alterna (na aba da linha do tempo)
    if (global.mu_aba == 1 && keyboard_check_pressed(ord("G"))) {
        global.mu_tl_modo = (global.mu_tl_modo == 1) ? 0 : 1;
        som_toca("snd_selecao");
        mural_recado((global.mu_tl_modo == 1) ? "Agenda por pessoa." : "Lista corrida.");
        return;
    }

    // --- botoes de acao ---
    if (_click && mural_botao(_gx, _gy, 770, 684, 995, 716)) {
        if (global.mu_sel < 0) { mural_recado("Escolha a primeira evidencia."); return; }
        global.mu_modo = 1;
        mural_recado("Propondo [" + global.mu_tipos[global.mu_tipo] + "]: clique na segunda evidencia.");
        som_toca("snd_clique");
        return;
    }
    if (_click && mural_botao(_gx, _gy, 1005, 684, 1240, 716)) { mural_desfaz(); return; }
    // --- M2: aba VERSOES, escolher uma mudanca ---
    if (global.mu_aba == 2 && _click) {
        var _vits = mural_ver_itens();
        for (var i = 0; i < array_length(_vits) && i < 10; i++) {
            var _vr = mural_ver_item(i);
            if (mural_botao(_gx, _gy, _vr[0], _vr[1], _vr[2], _vr[3])) {
                global.mu_ver_sel = i;
                som_toca("snd_selecao");
                return;
            }
        }
    }

    // --- M4: aba CONTEXTO, escolher um objeto ---
    if (global.mu_aba == 3 && _click) {
        var _cxs = ev_contextos();
        for (var i = 0; i < array_length(_cxs) && i < 5; i++) {
            var _cr = mural_ctx_item(i);
            if (mural_botao(_gx, _gy, _cr[0], _cr[1], _cr[2], _cr[3])) {
                global.mu_ctx_sel = i;
                som_toca("snd_selecao");
                return;
            }
        }
    }

    // --- M3: aba REPLAY, escolher um objeto da cena ---
    if (global.mu_aba == 4 && _click) {
        var _it = rp_casa_itens();
        for (var i = 0; i < array_length(_it) && i < 6; i++) {
            var _rr = rp_item(i);
            if (mural_botao(_gx, _gy, _rr[0], _rr[1], _rr[2], _rr[3])) {
                global.mu_rp_sel = i;
                som_toca("snd_selecao");
                return;
            }
        }
    }

    // --- botoes de aba (M2/M4/M3/M14: agora sao seis) ---
    if (_click) {
        var _aba_vai = [2, 1, 3, 4, 5];
        for (var ab = 0; ab < 5; ab++) {
            var _ab = mural_aba_botao(ab);
            if (mural_botao(_gx, _gy, _ab[0], _ab[1], _ab[2], _ab[3])) {
                global.mu_aba = _aba_vai[ab];
                global.mu_ver_sel = -1;
                som_toca("snd_clique");
                return;
            }
        }
        var _bf = mural_aba_botao(5);
        if (mural_botao(_gx, _gy, _bf[0], _bf[1], _bf[2], _bf[3])) { mural_close(); return; }
    }
    if (global.mu_aba >= 1 && _click && mural_botao(_gx, _gy, 40, 688, 270, 716)) { global.mu_aba = 0; som_toca("snd_clique"); return; }
    // M13: botao do modo comparar (so na aba do mural)
    if (global.mu_aba == 0 && _click && mural_botao(_gx, _gy, 280, 688, 520, 716)) {
        global.mu_modo = (global.mu_modo == 2) ? 0 : 2;
        global.mu_cmp_a = -1; global.mu_cmp_b = -1;
        som_toca("snd_selecao");
        mural_recado((global.mu_modo == 2) ? "Comparar: clique em dois papeis." : "Mural normal.");
        return;
    }

    // --- arrastar / clicar nos papeis ---
    if (_release) global.mu_drag = -1;

    if (_click) {
        for (var i = 0; i < array_length(_lista); i++) {
            var _r = mural_papel(i);
            if (mural_hit(_gx, _gy, _r[0], _r[1], _r[0] + _r[2], _r[1] + _r[3])) {
                if (global.mu_modo == 2) {
                    // M13: escolhe as duas evidencias da comparacao
                    if (global.mu_cmp_a < 0) {
                        global.mu_cmp_a = i;
                        mural_recado("Comparar: primeira = " + ev_nome(_lista[i]) + ". Clique na segunda.");
                    } else if (global.mu_cmp_b < 0 && i != global.mu_cmp_a) {
                        global.mu_cmp_b = i;
                        mural_recado("Comparando " + ev_nome(_lista[global.mu_cmp_a]) + " com " + ev_nome(_lista[i]) + ".");
                    } else {
                        global.mu_cmp_a = i; global.mu_cmp_b = -1;
                        mural_recado("Nova comparacao: primeira = " + ev_nome(_lista[i]) + ".");
                    }
                    global.mu_sel = i; global.mu_det = i;
                    som_toca("snd_clique");
                } else if (global.mu_modo == 1) {
                    if (global.mu_sel < 0 || global.mu_sel >= array_length(_lista)) { global.mu_modo = 0; return; }
                    if (i == global.mu_sel) { global.mu_modo = 0; return; }
                    var _a = _lista[global.mu_sel];
                    var _b = _lista[i];
                    var _est = dd_propor(_a, _b, global.mu_tipos[global.mu_tipo]);
                    if (_est == "CONFIRMADA") {
                        mural_recado("CONFIRMADA: " + ev_nome(_a) + "  <->  " + ev_nome(_b) + "  [" + global.mu_tipos[global.mu_tipo] + "]");
                    } else if (_est == "CONTRADITA") {
                        mural_recado("CONTRADITA: " + ev_nome(_a) + "  <->  " + ev_nome(_b) + "  nao e " + global.mu_tipos[global.mu_tipo]);
                    } else {
                        mural_recado("INCONCLUSIVO: " + ev_nome(_a) + "  <->  " + ev_nome(_b) + "  nao tem relacao declarada");
                    }
                    global.mu_modo = 0;
                } else {
                    global.mu_sel = i;
                    global.mu_det = i;
                    global.mu_drag = i;
                    global.mu_drag_dx = _gx - _r[0];
                    global.mu_drag_dy = _gy - _r[1];
                    som_toca("snd_clique");
                }
                return;
            }
        }
    }

    if (_hold && global.mu_drag >= 0 && global.mu_drag < array_length(global.mu_pos)) {
        var _nx = _gx - global.mu_drag_dx;
        var _ny = _gy - global.mu_drag_dy;
        global.mu_pos[global.mu_drag].x = clamp(_nx, 36, 1240 - 128);
        global.mu_pos[global.mu_drag].y = clamp(_ny, 78, 692 - 86);
    }
}

// Faixa com os 6 tipos: 2 linhas de 3 botoes (150x28)
function mural_tipo_botao(_t) {
    var _col = _t mod 3;
    var _row = _t div 3;
    var _x = 774 + _col * 156;
    var _y = 578 + _row * 32;
    return [ _x, _y, _x + 150, _y + 28 ];
}

// Seletores de filtro da linha do tempo (personagem / local / loop)
function mural_filtro_caixa(_qual) {
    if (_qual == "person") return [ 774, 536, 924, 566 ];
    if (_qual == "local") return [ 930, 536, 1080, 566 ];
    return [ 1086, 536, 1236, 566 ];
}

// M2/M4/M3/M14: os 6 botoes de aba
// (Versoes / Linha / Contexto / Replay / Mapa / Fechar).
// Unica fonte de geometria (desenho e hit-test).
function mural_aba_botao(_i) {
    var _x = 770 + _i * 78;
    return [ _x, 646, _x + 74, 678 ];
}

// M6: botao que alterna a agenda por pessoa (mesma geometria do desenho)
function mural_tl_modo_botao() {
    return [ 774, 506, 1236, 534 ];
}

function mural_filtro_rotulo(_qual) {
    if (_qual == "person") return "Person: " + ((global.tl_f_person == "") ? "todos" : global.tl_f_person);
    if (_qual == "local") return "Local: " + ((global.tl_f_local == "") ? "todos" : global.tl_f_local);
    return "Loop: " + ((global.tl_f_loop < 0) ? "todos" : string(global.tl_f_loop));
}

function mural_filtro_draw(_qual) {
    var _r = mural_filtro_caixa(_qual);
    mural_botao_draw(_r[0], _r[1], _r[2], _r[3], mural_filtro_rotulo(_qual), _slate, _chalk);
}

function mural_filtro_cicla(_qual) {
    var _ops = [];
    if (_qual == "person") _ops = tl_persons();
    else if (_qual == "local") _ops = tl_locals();
    else {
        for (var i = 0; i <= global.loop; i++) array_push(_ops, string(i));
    }
    var _atual;
    if (_qual == "person") _atual = global.tl_f_person;
    else if (_qual == "local") _atual = global.tl_f_local;
    else _atual = (global.tl_f_loop < 0) ? "" : string(global.tl_f_loop);
    var _idx = -1;
    for (var i = 0; i < array_length(_ops); i++) if (_ops[i] == _atual) { _idx = i; break; }
    var _prox = (_idx + 1 < array_length(_ops)) ? _ops[_idx + 1] : "";
    if (_qual == "person") global.tl_f_person = _prox;
    else if (_qual == "local") global.tl_f_local = _prox;
    else global.tl_f_loop = (_prox == "") ? -1 : real(_prox);
    som_toca("snd_selecao");
}

// ---------- M2: aba VERSOES ----------
// As mudancas entre o mundo de agora e o do loop anterior, na ordem:
// primeiro os depoimentos, depois as evidencias fisicas.
function mural_ver_itens() {
    var _diff = lp_diff();
    var _itens = [];
    for (var i = 0; i < array_length(_diff.depoimentos); i++) {
        array_push(_itens, { m: _diff.depoimentos[i], tipo: "[dep]" });
    }
    for (var j = 0; j < array_length(_diff.evidencias); j++) {
        array_push(_itens, { m: _diff.evidencias[j], tipo: "[fis]" });
    }
    return _itens;
}

// Retangulo do item _i na lista da aba VERSOES (mesma geometria do desenho)
function mural_ver_item(_i) {
    var _vy = 100 + 48 + _i * 22;   // _py = 100 (lista comeca em _py + 48)
    return [ 784, _vy, 1226, _vy + 18 ];
}

// Retangulo do objeto de contexto _i (M4; mesma geometria do desenho)
function mural_ctx_item(_i) {
    var _vy = 100 + 48 + _i * 20;   // _py = 100 (lista comeca em _py + 48)
    return [ 784, _vy, 1226, _vy + 18 ];
}

// ---------- M13: comparador de evidencias ----------
function mural_cmp_corta(_s) {
    if (string_width(_s) > 168) return string_copy(_s, 1, 20) + "...";
    return _s;
}

// Valor de um campo da evidencia para a comparacao (nao e relacao de deducao)
function mural_cmp_valor(_e, _campo) {
    if (is_undefined(_e)) return "-";
    switch (_campo) {
        case "hora": return (_e.hora >= 0) ? _e.hora_txt : "?";
        case "local": return (_e.local == "") ? "?" : mural_cmp_corta(_e.local);
        case "person": return (_e.person == "") ? "?" : mural_cmp_corta(_e.person);
        case "categoria": return _e.categoria;
        case "origem": return mural_cmp_corta(_e.origem);
        case "loop": return (_e.loop >= 0) ? string(_e.loop) : "?";
        case "confiab": return tl_conf(_e.relevancia);
    }
    return "?";
}

function mural_cmp_draw(_px, _py, _ph) {
    var _orange = make_color_rgb(217, 119, 47);
    var _pale = make_color_rgb(217, 227, 184);
    var _chalk = make_color_rgb(241, 239, 226);
    var _lista = ev_lista();
    var _a = (global.mu_cmp_a >= 0 && global.mu_cmp_a < array_length(_lista)) ? global.ev[$ _lista[global.mu_cmp_a]] : undefined;
    var _b = (global.mu_cmp_b >= 0 && global.mu_cmp_b < array_length(_lista)) ? global.ev[$ _lista[global.mu_cmp_b]] : undefined;

    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    draw_text(_px + 14, _py + 12, "COMPARAR EVIDENCIAS");
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_pale);
    draw_text(_px + 14, _py + 30, "clique em dois papeis; C sai");

    var _yy = _py + 52;
    draw_set_color(_orange);
    draw_text(_px + 100, _yy, "A");
    draw_text(_px + 280, _yy, "B");
    _yy += 16;
    draw_set_color(_chalk);
    draw_text(_px + 100, _yy, mural_cmp_corta(is_undefined(_a) ? "-" : _a.nome));
    draw_text(_px + 280, _yy, mural_cmp_corta(is_undefined(_b) ? "-" : _b.nome));
    _yy += 20;

    var _campos = ["hora", "local", "person", "categoria", "origem", "loop", "confiab"];
    var _rots = ["hora", "local", "personagem", "categoria", "origem", "loop", "confiabl."];
    for (var i = 0; i < array_length(_campos); i++) {
        draw_set_color(_pale);
        draw_text(_px + 14, _yy, _rots[i]);
        draw_set_color(_chalk);
        draw_text(_px + 100, _yy, mural_cmp_valor(_a, _campos[i]));
        draw_text(_px + 280, _yy, mural_cmp_valor(_b, _campos[i]));
        _yy += 16;
    }
    draw_set_color(_pale);
    draw_text(_px + 14, _py + _ph - 28, "Comparacao de campos, nao proposicao de deducao.");
}

// ---------- M14: mapa de movimentos ----------
function mural_mapa_npcs() {
    return ["joao", "vizinha", "maria", "pedro", "seuze", "nina", "cosme", "ritinha"];
}

function mural_mapa_nome(_npc) {
    switch (_npc) {
        case "joao": return "Joao";
        case "vizinha": return "Vizinha";
        case "maria": return "Maria";
        case "pedro": return "Pedro";
        case "seuze": return "Seu Ze";
        case "nina": return "Nina";
        case "cosme": return "Cosme";
        case "ritinha": return "Ritinha";
    }
    return _npc;
}

function mural_mapa_desenha(_px, _py, _pw, _ph) {
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _chalk = make_color_rgb(241, 239, 226);
    var _slate = make_color_rgb(70, 70, 122);

    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    draw_text(_px + 14, _py + 12, "MAPA DE MOVIMENTOS");
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_pale);
    draw_text(_px + 14, _py + 30, "setas: loop e pessoa");
    draw_set_color(_chalk);
    draw_text(_px + 14, _py + 46, "Loop: " + string(global.mu_mapa_loop));

    // mini-mapa da praca (80x48 tiles, 4 px por tile)
    var _mx = _px + 14, _my = _py + 66, _es = 4;
    var _bg = instance_find(obj_background, 0);
    for (var ty = 0; ty < global.map_h; ty++) {
        for (var tx = 0; tx < global.map_w; tx++) {
            var _ch = (_bg != noone) ? string_char_at(_bg.ground[ty], tx + 1) : ",";
            var _c = make_color_rgb(127, 146, 114);
            if (_ch == "#") _c = make_color_rgb(90, 90, 90);
            else if (_ch == "r") _c = make_color_rgb(60, 60, 60);
            else if (_ch == ".") _c = make_color_rgb(110, 90, 70);
            else if (_ch == "o") _c = make_color_rgb(150, 120, 80);
            else if (_ch == "c") _c = make_color_rgb(120, 60, 60);
            draw_set_color(_c);
            draw_rectangle(_mx + tx * _es, _my + ty * _es,
                           _mx + (tx + 1) * _es - 1, _my + (ty + 1) * _es - 1, false);
        }
    }

    // pontos dos moradores naquele loop
    var _ids = mural_mapa_npcs();
    for (var i = 0; i < array_length(_ids); i++) {
        var _p = npc_pos_loop(_ids[i], global.mu_mapa_loop);
        if (_p[0] < 0) continue;
        var _dx = _mx + _p[0] * _es + _es / 2;
        var _dy = _my + _p[1] * _es + _es / 2;
        var _sel = (i == global.mu_mapa_npc);
        draw_set_color(_sel ? _orange : _chalk);
        draw_circle(_dx, _dy, _sel ? 4 : 3, false);
        draw_set_color(_sel ? _orange : _pale);
        draw_text(_dx + 5, _dy - 6, mural_mapa_nome(_ids[i]));
    }

    // eventos da pessoa escolhida naquele loop
    var _yy = _my + global.map_h * _es + 12;
    if (global.mu_mapa_npc >= 0 && global.mu_mapa_npc < array_length(_ids)) {
        var _nm = mural_mapa_nome(_ids[global.mu_mapa_npc]);
        draw_set_color(_orange);
        draw_text(_px + 14, _yy, _nm + "  no loop " + string(global.mu_mapa_loop));
        _yy += 16;
        var _todos = tl_filtra("", "", global.mu_mapa_loop);
        var _ev = [];
        for (var e = 0; e < array_length(_todos); e++) {
            if (string_pos(_nm, _todos[e].person) > 0 || string_pos(_todos[e].person, _nm) > 0) {
                array_push(_ev, _todos[e]);
            }
        }
        draw_set_font(fnt_jogo_peq);
        if (array_length(_ev) == 0) {
            draw_set_color(_pale);
            draw_text(_px + 14, _yy, "nenhum evento neste loop");
        }
        for (var e2 = 0; e2 < array_length(_ev) && e2 < 6; e2++) {
            draw_set_color(_chalk);
            var _t = tl_hora_txt(_ev[e2].hora) + "  " + _ev[e2].desc;
            if (string_width(_t) > _pw - 28) _t = string_copy(_t, 1, 60) + "...";
            draw_text(_px + 14, _yy, _t);
            _yy += 14;
        }
    } else {
        draw_set_color(_slate);
        draw_text(_px + 14, _yy, "Escolha uma pessoa (setas) para ver onde ela estava.");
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
    mural_garante_pos();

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
    draw_text(40, 70, "arraste os papeis; L ou 'Propor' para deduzir; M ou Esc fecha");

    var _lista = ev_lista();
    var _detail_idx = global.mu_det;
    if (_detail_idx < 0 || _detail_idx >= array_length(_lista)) _detail_idx = global.mu_sel;
    if (_detail_idx < 0 || _detail_idx >= array_length(_lista)) _detail_idx = -1;
    var _graph_evidence = [];
    var _graph_suspects = [];
    var _graph_places = [];
    if (global.mu_aba == 0 && global.mu_modo != 2 && _detail_idx >= 0) {
        _graph_evidence = dd_cadeia(_lista[_detail_idx]);
        _graph_suspects = mural_suspeitos_evidencias(_graph_evidence);
        _graph_places = mural_locais_evidencias(_graph_evidence);
    }
    if (array_length(_lista) == 0) {
        draw_set_font(fnt_jogo);
        draw_text(320, 330, "Nada pendurado ainda.");
    }

    // --- linhas das proposicoes de deducao (ev_props) ---
    for (var i = 0; i < array_length(global.ev_props); i++) {
        var _l = global.ev_props[i];
        var _ia = mural_indice(_l.a);
        var _ib = mural_indice(_l.b);
        if (_ia < 0 || _ib < 0) continue;
        var _ra = mural_papel(_ia);
        var _rb = mural_papel(_ib);
        var _ax = _ra[0] + _ra[2] / 2, _ay = _ra[1] + _ra[3] / 2;
        var _bx = _rb[0] + _rb[2] / 2, _by = _rb[1] + _rb[3] / 2;
        var _passos = 24;
        draw_set_color(_l.estado == "CONFIRMADA" ? _sage : (_l.estado == "CONTRADITA" ? _red : _slate));
        for (var p = 0; p < _passos; p += 2) {
            var _t0 = p / _passos, _t1 = (p + 1) / _passos;
            draw_line(_ax + (_bx - _ax) * _t0, _ay + (_by - _ay) * _t0,
                      _ax + (_bx - _ax) * _t1, _ay + (_by - _ay) * _t1);
        }
    }

    // --- cadeia dd_cadeia a partir do papel selecionado ---
    if (global.mu_sel >= 0 && global.mu_sel < array_length(_lista)) {
        var _cad = dd_cadeia(_lista[global.mu_sel]);
        for (var i = 0; i < array_length(global.ev_props); i++) {
            var _l = global.ev_props[i];
            if (_l.estado != "CONFIRMADA") continue;
            var _na = false, _nb = false;
            for (var k = 0; k < array_length(_cad); k++) {
                if (_cad[k] == _l.a) _na = true;
                if (_cad[k] == _l.b) _nb = true;
            }
            if (!_na || !_nb) continue;
            var _ia = mural_indice(_l.a);
            var _ib = mural_indice(_l.b);
            if (_ia < 0 || _ib < 0) continue;
            var _ra = mural_papel(_ia);
            var _rb = mural_papel(_ib);
            var _ax = _ra[0] + _ra[2] / 2, _ay = _ra[1] + _ra[3] / 2;
            var _bx = _rb[0] + _rb[2] / 2, _by = _rb[1] + _rb[3] / 2;
            draw_set_color(_pale);
            draw_line(_ax, _ay, _bx, _by);
            draw_circle(_bx, _by, 3, false);
        }
    }

    // Liga o papel selecionado ao painel de entidades, sem classificar culpados.
    if (array_length(_lista) > 0 && global.mu_aba == 0 && global.mu_modo != 2 && _detail_idx >= 0) {
        var _link_papel = mural_papel(_detail_idx);
        draw_set_color(make_color_rgb(111, 119, 126));
        draw_line(_link_papel[0] + _link_papel[2] / 2,
                  _link_papel[1] + _link_papel[3] / 2, 770, 322);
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
    var _px = 770, _py = 100, _pw = 470, _ph = 470;
    draw_set_color(make_color_rgb(36, 39, 34));
    draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
    draw_set_color(_sage);
    draw_rectangle(_px, _py, _px + _pw, _py + 2, false);
    draw_rectangle(_px, _py + _ph - 2, _px + _pw, _py + _ph, false);
    draw_rectangle(_px, _py, _px + 2, _py + _ph, false);
    draw_rectangle(_px + _pw - 2, _py, _px + _pw, _py + _ph, false);

    if (global.mu_aba == 0 && global.mu_modo == 2) {
        // M13: painel de comparacao de evidencias (campos, nao deducao)
        mural_cmp_draw(_px, _py, _ph);
    } else if (global.mu_aba == 0) {
        var _di = _detail_idx;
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
            draw_text(_px + 14, _yy + 54, "categoria: " + _e.categoria + (_e.loop >= 0 ? ("  loop " + string(_e.loop)) : ""));
            if (_e.anomalia != "") {
                draw_set_color(_red);
                draw_text(_px + 14, _yy + 74, "ANOMALIA de " + ev_nome(_e.anomalia));
            }

            // Grafo contextual: evidencia selecionada e cadeia confirmada no mural.
            var _node_y = _py + 210;
            var _node_h = 24;
            var _node_left = _px + 14;
            var _node_right = _px + _pw - 14;
            var _node_gap = 8;
            var _line_y = _node_y + _node_h / 2;
            draw_set_font(fnt_jogo_peq);
            draw_set_color(_orange);
            draw_text(_node_left, _py + 190, "CADEIA, CANDIDATOS E LOCAIS");
            draw_set_color(make_color_rgb(111, 119, 126));

            if (array_length(_graph_suspects) > 0) {
                var _sus_w = (_node_right - _node_left - _node_gap) / 2;
                var _loc_x = _node_left + _sus_w + _node_gap;
                draw_line(_px, _line_y, _node_left, _line_y);
                draw_line(_node_left + _sus_w, _line_y, _loc_x, _line_y);

                var _sus_text = mural_texto_cabe("CANDIDATOS: " + mural_lista_texto(_graph_suspects), _sus_w - 12);
                draw_set_color(make_color_rgb(36, 39, 34));
                draw_rectangle(_node_left, _node_y, _node_left + _sus_w, _node_y + _node_h, false);
                draw_set_color(_slate);
                draw_rectangle(_node_left, _node_y, _node_left + _sus_w, _node_y + _node_h, true);
                draw_set_color(_chalk);
                draw_text(_node_left + 6, _node_y + 6, _sus_text);

                draw_set_color(make_color_rgb(36, 39, 34));
                draw_rectangle(_loc_x, _node_y, _node_right, _node_y + _node_h, false);
                draw_set_color(_slate);
                draw_rectangle(_loc_x, _node_y, _node_right, _node_y + _node_h, true);
                draw_set_color(_chalk);
                draw_text(_loc_x + 6, _node_y + 6, mural_texto_cabe("LOCAIS: " + mural_lista_texto(_graph_places), _node_right - _loc_x - 12));
            } else {
                draw_line(_px, _line_y, _node_left, _line_y);
                draw_set_color(make_color_rgb(36, 39, 34));
                draw_rectangle(_node_left, _node_y, _node_right, _node_y + _node_h, false);
                draw_set_color(_slate);
                draw_rectangle(_node_left, _node_y, _node_right, _node_y + _node_h, true);
                draw_set_color(_chalk);
                draw_text(_node_left + 6, _node_y + 6, mural_texto_cabe("LOCAIS: " + mural_lista_texto(_graph_places), _node_right - _node_left - 12));
                draw_set_color(_pale);
                draw_text(_node_left, _py + 202, "Sem candidato ligado pela cadeia confirmada.");
            }
        }

        // --- placar da deducao ---
        var _v = dd_veredito();
        var _vy = _py + 240;
        draw_set_font(fnt_jogo);
        draw_set_color(_orange);
        draw_text(_px + 14, _vy, "PLACAR DA DEDUCAO");
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_chalk);
        draw_text(_px + 14, _vy + 22, "CONFIRMADAS " + string(_v.confirmadas) + "   CONTRADITAS " + string(_v.contraditas));
        draw_text(_px + 14, _vy + 38, "INCONCLUSIVAS " + string(_v.inconclusivas) + "   ANOMALIAS " + string(_v.anomalias));

        // --- contradicoes entre loops, separadas (lp_diff / P16) ---
        var _cdiff = lp_diff();
        var _cy2 = _vy + 58;
        draw_set_font(fnt_jogo);
        draw_set_color(_red);
        draw_text(_px + 14, _cy2, "CONTRADICOES (loop " + string(global.loop)
                 + ": " + string(array_length(_cdiff.depoimentos)) + " dep, "
                 + string(array_length(_cdiff.evidencias)) + " fis)");
        draw_set_font(fnt_jogo_peq);
        var _cy3 = _cy2 + 24;
        var _itens = [];
        for (var i = 0; i < array_length(_cdiff.depoimentos); i++) {
            array_push(_itens, ev_nome(_cdiff.depoimentos[i].chave) + "  [dep]");
        }
        for (var i = 0; i < array_length(_cdiff.evidencias); i++) {
            array_push(_itens, ev_nome(_cdiff.evidencias[i].chave) + "  [fis]");
        }
        if (array_length(_itens) == 0) {
            draw_set_color(_pale);
            draw_text(_px + 14, _cy3, "nenhuma");
        }
        for (var i = 0; i < array_length(_itens) && i < 3; i++) {
            draw_set_color(_chalk);
            draw_text(_px + 14, _cy3, _itens[i]);
            _cy3 += 15;
        }

        // --- proposicoes da evidencia selecionada ---
        var _cy = _py + 358;
        var _pr = [];
        if (global.mu_sel >= 0 && global.mu_sel < array_length(_lista)) {
            var _id = _lista[global.mu_sel];
            for (var i = 0; i < array_length(global.ev_props); i++) {
                if (global.ev_props[i].a == _id || global.ev_props[i].b == _id) array_push(_pr, global.ev_props[i]);
            }
        }
        draw_set_color(_orange);
        draw_text(_px + 14, _cy, "PROPOSICOES (" + string(array_length(_pr)) + ")");
        _cy += 16;
        draw_set_font(fnt_jogo_peq);
        if (array_length(_pr) == 0) {
            draw_set_color(_pale);
            draw_text(_px + 14, _cy, "nenhuma ainda");
        }
        for (var i = 0; i < array_length(_pr) && i < 3; i++) {
            var _outra = (_pr[i].a == _lista[global.mu_sel]) ? _pr[i].b : _pr[i].a;
            draw_set_color(_pr[i].estado == "CONFIRMADA" ? _sage : (_pr[i].estado == "CONTRADITA" ? _red : _slate));
            draw_text(_px + 14, _cy, "- " + ev_nome(_outra) + "  [" + _pr[i].tipo + "] " + _pr[i].estado);
            _cy += 15;
        }

        // --- relacoes do caso ---
        var _rel = ev_relacoes();
        var _rr = [];
        var _sel_id = (global.mu_sel >= 0 && global.mu_sel < array_length(_lista)) ? _lista[global.mu_sel] : "";
        for (var i = 0; i < array_length(_rel); i++) {
            if (_rel[i].a == _sel_id || _rel[i].b == _sel_id) array_push(_rr, _rel[i]);
        }
        draw_set_color(_orange);
        draw_text(_px + 14, _py + 420, "RELACIONADA AO CASO (" + string(array_length(_rr)) + ")");
        draw_set_font(fnt_jogo_peq);
        if (array_length(_rr) == 0) {
            draw_set_color(_pale);
            draw_text(_px + 14, _py + 436, "nada apos a prova");
        }
        for (var i = 0; i < array_length(_rr) && i < 2; i++) {
            var _outra = (_rr[i].a == _sel_id) ? _rr[i].b : _rr[i].a;
            draw_set_color(_chalk);
            draw_text(_px + 14, _py + 436 + i * 15, "- " + ev_nome(_outra) + "  [" + _rr[i].tipo + "]");
        }
    } else if (global.mu_aba == 1) {
        // --- linha do tempo ---
        draw_set_font(fnt_jogo);
        draw_set_color(_orange);
        draw_text(_px + 14, _py + 12, "L I N H A   D O   T E M P O");
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_pale);
        draw_text(_px + 14, _py + 30, "Tab: trocar de aba - G agrupa por pessoa");
        var _yy = _py + 44;
        if (global.mu_tl_modo == 0) {
            var _ev = tl_filtra(global.tl_f_person, global.tl_f_local, global.tl_f_loop);
            for (var i = 0; i < array_length(_ev) && i < 12; i++) {
                var _e = _ev[i];
                draw_set_color(_orange);
                draw_text(_px + 14, _yy, tl_hora_txt(_e.hora));
                draw_set_color(_chalk);
                var _t = _e.desc;
                if (string_width(_t) > _pw - 92) _t = string_copy(_t, 1, 60) + "...";
                draw_text(_px + 78, _yy, _t);
                draw_set_color(_pale);
                // os 7 campos: hora, local, person, ev, origem, loop e conf
                var _det = tl_conf(_e.conf) + " - " + _e.origem;
                if (_e.local != "") _det += " - " + _e.local;
                if (_e.person != "" && _e.person != "A vitima") _det += " - " + _e.person;
                if (_e.loop >= 0) _det += " - loop " + string(_e.loop);
                if (string_width(_det) > _pw - 92) _det = string_copy(_det, 1, 70) + "...";
                draw_text(_px + 78, _yy + 13, _det);
                _yy += 30;
            }
        } else {
            // M6: agenda por pessoa, todos os loops (local e versao)
            var _ag = tl_agenda_pessoa(global.tl_f_person, global.tl_f_local);
            var _linhas = 0;
            for (var g = 0; g < array_length(_ag) && _linhas < 20; g++) {
                var _grp = _ag[g];
                draw_set_color(_orange);
                draw_text(_px + 14, _yy, "PESSOA: " + _grp.person + "  (" + string(array_length(_grp.eventos)) + ")");
                _yy += 18; _linhas++;
                for (var i = 0; i < array_length(_grp.eventos) && _linhas < 20; i++) {
                    var _e = _grp.eventos[i];
                    var _t = "  " + tl_hora_txt(_e.hora) + "  " + _e.desc;
                    var _det = "";
                    if (_e.local != "") _det = _e.local;
                    if (_e.loop >= 0) _det += ((_det == "") ? "" : " - ") + "loop " + string(_e.loop);
                    if (_det != "") _t += "  [" + _det + "]";
                    if (string_width(_t) > _pw - 28) _t = string_copy(_t, 1, 66) + "...";
                    draw_set_color(_chalk);
                    draw_text(_px + 14, _yy, _t);
                    _yy += 18; _linhas++;
                }
                _yy += 4;
            }
            if (array_length(_ag) == 0) {
                draw_set_color(_pale);
                draw_text(_px + 14, _yy, "nenhum evento para este filtro.");
            }
        }

        // M6: alternador da agenda por pessoa
        var _mb = mural_tl_modo_botao();
        mural_botao_draw(_mb[0], _mb[1], _mb[2], _mb[3],
                         "Agrupar por pessoa: " + ((global.mu_tl_modo == 1) ? "SIM" : "NAO"),
                         (global.mu_tl_modo == 1) ? _orange : _slate, _ink);

        // seletores de filtro (personagem / local / loop)
        mural_filtro_draw("person");
        mural_filtro_draw("local");
        mural_filtro_draw("loop");
    } else if (global.mu_aba == 2) {
        // --- M2: versoes do mundo (antes e depois de cada mudanca) ---
        draw_set_font(fnt_jogo);
        draw_set_color(_orange);
        draw_text(_px + 14, _py + 12, "VERSOES DO MUNDO");
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_pale);
        draw_text(_px + 14, _py + 30, "clique numa mudanca para ver antes e depois");
        var _itens = mural_ver_itens();
        if (array_length(_itens) == 0) {
            draw_text(_px + 14, _py + 48, "Nenhuma mudanca entre os loops.");
        }
        for (var i = 0; i < array_length(_itens) && i < 10; i++) {
            var _it = _itens[i];
            var _vr = mural_ver_item(i);
            var _sel = (i == global.mu_ver_sel);
            var _over = mural_hit(_gx, _gy, _vr[0], _vr[1], _vr[2], _vr[3]);
            if (_sel || _over) {
                draw_set_color(_sel ? _orange : _slate);
                draw_rectangle(_vr[0], _vr[1], _vr[2], _vr[3], false);
            }
            draw_set_color(_sel ? _ink : _chalk);
            draw_text(_vr[0] + 6, _vr[1] + 4, ev_nome(_it.m.chave) + "  " + _it.tipo);
        }
        // detalhe do selecionado: antes e depois, com quebra de linha
        if (global.mu_ver_sel >= 0 && global.mu_ver_sel < array_length(_itens)) {
            var _sel_it = _itens[global.mu_ver_sel];
            var _dy = _py + 330;
            draw_set_color(_orange);
            draw_text(_px + 14, _dy, ev_nome(_sel_it.m.chave) + "  " + _sel_it.tipo);
            var _la = dialog_wrap("ANTES: " + _sel_it.m.antes, _pw - 28, 1);
            var _lg = dialog_wrap("AGORA:  " + _sel_it.m.agora, _pw - 28, 1);
            var _yy = _dy + 20;
            draw_set_color(_pale);
            for (var a = 0; a < array_length(_la); a++) { draw_text(_px + 14, _yy, _la[a]); _yy += 15; }
            draw_set_color(_chalk);
            for (var g = 0; g < array_length(_lg); g++) { draw_text(_px + 14, _yy, _lg[g]); _yy += 15; }
        }
    } else if (global.mu_aba == 3) {
        // --- M4: objeto de contexto (fio condutor do caso) ---
        draw_set_font(fnt_jogo);
        draw_set_color(_orange);
        draw_text(_px + 14, _py + 12, "OBJETO DE CONTEXTO");
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_pale);
        draw_text(_px + 14, _py + 30, "o que conecta este objeto");
        var _ctxs = ev_contextos();
        if (array_length(_ctxs) == 0) {
            draw_text(_px + 14, _py + 48, "Nenhum objeto de contexto.");
        }
        var _sel_ctx = "";
        for (var i = 0; i < array_length(_ctxs) && i < 5; i++) {
            var _cid = _ctxs[i];
            var _cr = mural_ctx_item(i);
            var _sel = (i == global.mu_ctx_sel);
            var _over = mural_hit(_gx, _gy, _cr[0], _cr[1], _cr[2], _cr[3]);
            if (_sel || _over) {
                draw_set_color(_sel ? _orange : _slate);
                draw_rectangle(_cr[0], _cr[1], _cr[2], _cr[3], false);
            }
            var _ce = variable_struct_exists(global.ev, _cid) ? global.ev[$ _cid] : undefined;
            var _marc = (!is_undefined(_ce) && _ce.achada) ? "  (loop " + string(_ce.loop) + ")" : "  (nao achado)";
            draw_set_color(_sel ? _ink : _chalk);
            draw_text(_cr[0] + 6, _cr[1] + 4, ev_nome(_cid) + _marc);
            if (_sel) _sel_ctx = _cid;
        }
        if (_sel_ctx != "") {
            var _d = ev_contexto_dados(_sel_ctx);
            var _yy = _py + 200;
            draw_set_color(_orange);
            draw_text(_px + 14, _yy, "RELACOES DECLARADAS");
            _yy += 16;
            draw_set_font(fnt_jogo_peq);
            if (array_length(_d.relacoes) == 0) {
                draw_set_color(_pale);
                draw_text(_px + 14, _yy, "nenhuma");
                _yy += 15;
            }
            for (var i = 0; i < array_length(_d.relacoes) && i < 6; i++) {
                var _r = _d.relacoes[i];
                draw_set_color(_chalk);
                var _t = "- " + ev_nome(_r.outro) + "  [" + _r.tipo + "]";
                if (_r.loop >= 0) _t += "  loop " + string(_r.loop);
                draw_text(_px + 14, _yy, _t);
                _yy += 15;
            }
            _yy += 8;
            draw_set_color(_orange);
            draw_text(_px + 14, _yy, "QUEM MENCIONA");
            _yy += 16;
            draw_set_font(fnt_jogo_peq);
            if (array_length(_d.mencoes) == 0) {
                draw_set_color(_pale);
                draw_text(_px + 14, _yy, "ninguem");
                _yy += 15;
            }
            for (var i = 0; i < array_length(_d.mencoes) && i < 5; i++) {
                draw_set_color(_chalk);
                draw_text(_px + 14, _yy, "- " + _d.mencoes[i]);
                _yy += 15;
            }
            _yy += 8;
            draw_set_color(_pale);
            draw_text(_px + 14, _yy, "Fale com quem menciona e aperte Q.");
        }
    } else if (global.mu_aba == 4) {
        // --- M3: replay da cena (leitura de dados) ---
        rp_desenha(_px, _py, _pw, _ph);
    } else {
        // --- M14: mapa de movimentos ---
        mural_mapa_desenha(_px, _py, _pw, _ph);
    }

    // --- faixa dos 6 tipos de relacao ---
    for (var t = 0; t < array_length(global.mu_tipos); t++) {
        var _tb = mural_tipo_botao(t);
        var _on = (t == global.mu_tipo);
        mural_botao_draw(_tb[0], _tb[1], _tb[2], _tb[3], global.mu_tipos[t],
                         _on ? _orange : _slate, _ink);
    }

    // --- botoes de acao ---
    mural_botao_draw(770, 684, 995, 716, "Propor", (global.mu_modo == 1) ? _orange : _slate, _ink);
    mural_botao_draw(1005, 684, 1240, 716, "Desfazer", _slate, _chalk);
    // M2/M4/M3/M14: seis abas — Versoes / Linha / Contexto / Replay / Mapa / Fechar
    var _rot_aba = ["Versoes", "Linha", "Contexto", "Replay", "Mapa", "Fechar"];
    var _aba_alvo = [2, 1, 3, 4, 5, -1];
    for (var ab = 0; ab < 6; ab++) {
        var _ab = mural_aba_botao(ab);
        var _on = (global.mu_aba == _aba_alvo[ab]);
        mural_botao_draw(_ab[0], _ab[1], _ab[2], _ab[3], _rot_aba[ab],
                         _on ? _orange : _slate, _on ? _ink : _chalk);
    }
    if (global.mu_aba >= 1) mural_botao_draw(40, 688, 270, 716, "< Mural", _slate, _chalk);
    // M13: botao do modo comparar (so na aba do mural)
    if (global.mu_aba == 0) {
        mural_botao_draw(280, 688, 520, 716,
                         (global.mu_modo == 2) ? "Sair de comparar (C)" : "Comparar (C)",
                         (global.mu_modo == 2) ? _orange : _slate, _ink);
    }

    // recado (P1)
    if (global.mu_msg_t > 0) {
        global.mu_msg_t--;
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_chalk);
        var _rt = global.mu_msg;
        if (string_width(_rt) > 720) _rt = string_copy(_rt, 1, 78) + "...";
        draw_text(40, 650, _rt);
    }
    if (global.mu_modo == 1) {
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_orange);
        draw_text(40, 672, "MODO PROPOR: clique na segunda evidencia (Esc cancela)");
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
