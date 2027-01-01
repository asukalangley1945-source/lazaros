// ===== scr_notebook: caderno investigativo do detetive Lazaros =====
// Tab abre e fecha. Setas / W-S: lista; A-D / 1-6 / clique: categorias; Esc/Tab fecha.
// Quem chama: obj_clock (Create: notebook_init, Step: notebook_step, Draw GUI: notebook_draw).

#macro NB_PANEL_X 69
#macro NB_PANEL_Y 44
#macro NB_PANEL_W 1140
#macro NB_PANEL_H 632
#macro NB_LIST_X 92
#macro NB_LIST_Y 124
#macro NB_LIST_W 362
#macro NB_LIST_H 504
#macro NB_DET_X 486
#macro NB_DET_Y 124
#macro NB_DET_W 700
#macro NB_DET_H 504

function notebook_init() {
    global.nb_open = false;
    global.nb_tab = 0;            // 0=Caso, 1=Testemunhas, 2=Pistas, 3=Locais, 4=Linha do Tempo, 5=Hipoteses
    global.nb_sel = [0, 0, 0, 0, 0, 0];
    global.nb_list_scroll = [0, 0, 0, 0, 0, 0];
    global.nb_det_scroll = 0;
    global.nb_det_max_scroll = 0;
    global.nb_tl_filter = 0;      // 0=Todos, 1=Fatos, 2=Relatos incertos, 3=Entrevistas
    global.nb_anim = 0;           // animacao de abertura (0..1)
    global.nb_tab_anim = 1;       // transicao suave entre abas/registros (0..1)
    global.nb_seen = 0;           // compatibilidade com contadores legados
    global.nb_unread = {};        // { "tab:id": true }
    global.nb_last_tab = -1;
    global.nb_data = [[], [], [], [], [], []];
    global.nb_dir = 0;
    global.nb_t = 0;
    global.nb_spread = 0;
    global.nb_pages = [];
    global.nb_last_page = 0;
}

// ---------- indicadores discretos de informacao nova ----------
function nb_unread_ensure() {
    if (!variable_global_exists("nb_unread") || !is_struct(global.nb_unread)) {
        global.nb_unread = {};
    }
}

function nb_mark_new(_tab, _id) {
    nb_unread_ensure();
    var _key = string(_tab) + ":" + string(_id);
    global.nb_unread[$ _key] = true;
    global.nb_last_tab = _tab;
}

function nb_clear_new(_tab, _id) {
    nb_unread_ensure();
    var _key = string(_tab) + ":" + string(_id);
    if (variable_struct_exists(global.nb_unread, _key)) {
        variable_struct_remove(global.nb_unread, _key);
    }
}

function nb_is_new(_tab, _id) {
    nb_unread_ensure();
    var _key = string(_tab) + ":" + string(_id);
    return variable_struct_exists(global.nb_unread, _key);
}

function nb_tab_has_new(_tab) {
    nb_unread_ensure();
    var _prefix = string(_tab) + ":";
    var _plen = string_length(_prefix);
    var _keys = variable_struct_get_names(global.nb_unread);
    for (var i = 0; i < array_length(_keys); i++) {
        if (string_copy(_keys[i], 1, _plen) == _prefix) return true;
    }
    return false;
}

function nb_has_unread() {
    nb_unread_ensure();
    var _keys = variable_struct_get_names(global.nb_unread);
    if (array_length(_keys) > 0) return true;
    return variable_global_exists("notebook") && variable_global_exists("nb_seen")
        && array_length(global.notebook) > global.nb_seen;
}

function nb_sync_discovered() {
    if (!variable_global_exists("nb_discovered") || !is_struct(global.nb_discovered)) {
        global.nb_discovered = {};
    }
    var _loop = variable_global_exists("loop") ? global.loop : 0;

    // 1. Evidencias atualmente marcadas como achadas
    if (variable_global_exists("ev_order") && variable_global_exists("ev")) {
        for (var i = 0; i < array_length(global.ev_order); i++) {
            var _id = global.ev_order[i];
            if (ev_achada(_id) && !variable_struct_exists(global.nb_discovered, _id)) {
                var _lp = (global.ev[$ _id].loop >= 0) ? global.ev[$ _id].loop : _loop;
                global.nb_discovered[$ _id] = { loop: _lp, ever: true };
            }
        }
    }

    // 2. Proposicoes no mural
    if (variable_global_exists("ev_props")) {
        for (var i = 0; i < array_length(global.ev_props); i++) {
            var _p = global.ev_props[i];
            if (variable_struct_exists(global.ev, _p.a) && !variable_struct_exists(global.nb_discovered, _p.a)) {
                global.nb_discovered[$ _p.a] = { loop: _p.loop, ever: true };
            }
            if (variable_struct_exists(global.ev, _p.b) && !variable_struct_exists(global.nb_discovered, _p.b)) {
                global.nb_discovered[$ _p.b] = { loop: _p.loop, ever: true };
            }
        }
    }

    // 3. Interrogatorios
    if (variable_global_exists("ev_log")) {
        for (var i = 0; i < array_length(global.ev_log); i++) {
            var _l = global.ev_log[i];
            if (variable_struct_exists(global.ev, _l.oque) && !variable_struct_exists(global.nb_discovered, _l.oque)) {
                global.nb_discovered[$ _l.oque] = { loop: _loop, ever: true };
            }
            var _npc_ev = interrog_npc_ev(_l.quem);
            if (_npc_ev != "" && !variable_struct_exists(global.nb_discovered, _npc_ev)) {
                global.nb_discovered[$ _npc_ev] = { loop: _loop, ever: true };
            }
        }
    }

    // 4. Anotacoes legadas em global.notebook (compatibilidade com saves antigos)
    if (variable_global_exists("notebook") && variable_global_exists("ev_order")) {
        for (var n = 0; n < array_length(global.notebook); n++) {
            var _txt = global.notebook[n];
            for (var k = 0; k < array_length(global.ev_order); k++) {
                var _eid = global.ev_order[k];
                var _ev = global.ev[$ _eid];
                if (variable_struct_exists(_ev, "desc") && _txt == _ev.desc) {
                    if (!variable_struct_exists(global.nb_discovered, _eid)) {
                        global.nb_discovered[$ _eid] = { loop: _loop, ever: true };
                    }
                }
            }
            if (variable_global_exists("int_clues")) {
                for (var c = 0; c < array_length(global.int_clues); c++) {
                    if (_txt == global.int_clues[c].text && !variable_struct_exists(global.nb_discovered, global.int_clues[c].key)) {
                        global.nb_discovered[$ global.int_clues[c].key] = { loop: _loop, ever: true };
                    }
                }
            }
            if (variable_global_exists("c2_texts")) {
                var _c2_keys = ["relogio", "porta", "xicara", "chao"];
                var _c2_evs  = ["relogio2", "fio", "xicara2", "chao2"];
                for (var j = 0; j < array_length(_c2_keys); j++) {
                    if (_txt == global.c2_texts[$ _c2_keys[j]] && !variable_struct_exists(global.nb_discovered, _c2_evs[j])) {
                        global.nb_discovered[$ _c2_evs[j]] = { loop: _loop, ever: true };
                    }
                }
            }
            var _wids = ["joao", "vizinha", "maria", "pedro", "seuze", "nina", "cosme", "ritinha"];
            for (var w = 0; w < array_length(_wids); w++) {
                var _wid = _wids[w];
                var _wm = nb_witness_meta(_wid);
                for (var a = 0; a < array_length(_wm.aliases); a++) {
                    if (string_pos(_wm.aliases[a] + " (testemunha):", _txt) == 1
                        || string_pos(_wm.aliases[a] + " (confrontado com", _txt) == 1) {
                        if (!variable_struct_exists(global.nb_discovered, _wid)) {
                            global.nb_discovered[$ _wid] = { loop: _loop, ever: true };
                        }
                    }
                }
            }
            if (variable_global_exists("int_neighbor") && _txt == global.int_neighbor
                && !variable_struct_exists(global.nb_discovered, "vizinha")) {
                global.nb_discovered[$ "vizinha"] = { loop: _loop, ever: true };
            }
        }
    }
    if (variable_global_exists("int_talked") && global.int_talked
        && !variable_struct_exists(global.nb_discovered, "vizinha")) {
        global.nb_discovered[$ "vizinha"] = { loop: _loop, ever: true };
    }
    if (variable_global_exists("scarf_found") && global.scarf_found
        && !variable_struct_exists(global.nb_discovered, "cachecol")) {
        global.nb_discovered[$ "cachecol"] = { loop: _loop, ever: true };
    }
}

// ---------- M8: bilhetes do detetive ----------
function nb_notes_init() {
    global.nb_notes = [];
}

function nb_note_slots() {
    return [
        [ 38 * 16 + 8, 23 * 16 + 15 ],   // perto da fonte
        [ 24 * 16 + 8, 17 * 16 + 15 ],   // perto do poco
        [ 46 * 16 + 8, 15 * 16 + 15 ]    // perto do banco
    ];
}

function nb_note_texto(_i, _loop) {
    var _base = [
        "Nao confie no que a casa diz. O relogio para porque alguem quer que pare.",
        "O chao foi limpo. Quem limpa o chao sabe o que ficou la.",
        "A xicara esta quente e o bule frio. Alguem serviu so para um."
    ];
    var _t = "BILHETE (loop " + string(_loop) + "): " + _base[_i mod array_length(_base)];
    if (variable_global_exists("scarf_found") && global.scarf_found) {
        _t += " O vermelho que achei e o mesmo do cachecol.";
    }
    if (variable_global_exists("chase_done") && global.chase_done) {
        _t += " O encapuzado nao corre atras de quem nao olha.";
    }
    return _t;
}

function nb_notes_monta(_loop = -1) {
    if (_loop < 0) _loop = global.loop;
    if (!variable_global_exists("nb_notes")) global.nb_notes = [];
    var _lidos = {};
    for (var i = 0; i < array_length(global.nb_notes); i++) {
        var _n = global.nb_notes[i];
        if (_n.loop == _loop && _n.lido) _lidos[$ _n.id] = true;
    }
    var _slots = nb_note_slots();
    var _r = [];
    for (var i = 0; i < array_length(_slots); i++) {
        var _s = _slots[i];
        var _id = "nb_" + string(i);
        array_push(_r, {
            id: _id, x: _s[0], y: _s[1], loop: _loop,
            texto: nb_note_texto(i, _loop),
            lido: variable_struct_exists(_lidos, _id)
        });
    }
    global.nb_notes = _r;
}

function nb_note_proximo(_x, _y) {
    if (!variable_global_exists("nb_notes")) return -1;
    for (var i = 0; i < array_length(global.nb_notes); i++) {
        var _n = global.nb_notes[i];
        if (point_distance(_x, _y, _n.x, _n.y) < 24) return i;
    }
    return -1;
}

function nb_note_ler(_i) {
    if (!variable_global_exists("nb_notes")) return;
    if (_i < 0 || _i >= array_length(global.nb_notes)) return;
    var _n = global.nb_notes[_i];
    if (_n.lido) {
        global.msg = "Ja li este bilhete.";
        global.msg_timer = 120;
        som_toca("snd_clique_tonal");
        return;
    }
    _n.lido = true;
    if (!lp_ja_anotado(_n.texto)) {
        array_push(global.notebook, _n.texto);
        nb_mark_new(0, _n.id + "_" + string(_n.loop));
    }
    global.msg = "BILHETE: " + _n.texto;
    global.msg_timer = 300;
    som_toca_varios(["snd_item", "snd_item_metalico"]);
}

function nb_desenha() {
    if (!variable_global_exists("nb_notes")) return;
    for (var i = 0; i < array_length(global.nb_notes); i++) {
        var _n = global.nb_notes[i];
        var _x = floor(_n.x), _y = floor(_n.y);
        draw_set_color(make_color_rgb(54, 36, 46));
        draw_rectangle(_x - 6, _y - 4, _x + 6, _y + 4, false);
        draw_set_color(_n.lido ? make_color_rgb(176, 136, 120) : make_color_rgb(225, 181, 152));
        draw_rectangle(_x - 5, _y - 3, _x + 5, _y + 3, false);
        draw_set_color(make_color_rgb(132, 52, 46));
        draw_rectangle(_x - 1, _y - 2, _x + 1, _y + 2, false);
    }
}

// ---------- helpers de texto e classificacao ----------
function notebook_title(_text, _n) {
    if (string_pos("BILHETE", _text) > 0) return "Bilhete do Lazaros";
    if (string_pos("CARTA", _text) == 1) return "Carta devolvida por Cosme";
    if (variable_global_exists("st_note") && _text == global.st_note) return "Registro da Delegacia";
    if (variable_global_exists("int_neighbor") && _text == global.int_neighbor) return "Depoimento: Vizinha";
    if (variable_global_exists("c2_texts")) {
        if (_text == global.c2_texts.relogio) return "O relógio mudou";
        if (_text == global.c2_texts.porta)   return "O fio vermelho";
        if (_text == global.c2_texts.xicara)  return "A xícara sumiu";
        if (_text == global.c2_texts.chao)    return "O chão mudou";
    }
    var _tag = string_pos(" (testemunha):", _text);
    if (_tag > 0) return "Depoimento: " + string_copy(_text, 1, _tag - 1);
    var _keys = ["corpo", "janela", "relogio", "porta", "xicara", "chao"];
    var _names = ["O corpo", "A janela", "O relógio", "A porta", "A xícara", "O chão"];
    if (variable_global_exists("int_clues")) {
        for (var i = 0; i < array_length(global.int_clues); i++) {
            if (global.int_clues[i].text == _text) {
                for (var k = 0; k < array_length(_keys); k++) {
                    if (_keys[k] == global.int_clues[i].key) return _names[k];
                }
            }
        }
    }
    return "Anotação " + string(_n);
}

function notebook_is_testimony(_text) {
    return string_pos("(testemunha):", _text) > 0
        || string_pos("(confrontado com", _text) > 0
        || (variable_global_exists("int_neighbor") && _text == global.int_neighbor);
}

function notebook_wrap(_text, _w) {
    var _lines = [];
    var _line = "";
    var _word = "";
    var _len = string_length(_text);
    for (var i = 1; i <= _len + 1; i++) {
        var _ch = (i <= _len) ? string_char_at(_text, i) : " ";
        if (_ch == "\n") {
            if (_word != "") {
                var _try_n = (_line == "") ? _word : _line + " " + _word;
                if (string_width(_try_n) > _w && _line != "") {
                    array_push(_lines, _line);
                    array_push(_lines, _word);
                } else {
                    array_push(_lines, _try_n);
                }
                _word = "";
                _line = "";
            } else {
                array_push(_lines, _line);
                _line = "";
            }
            continue;
        }
        if (_ch != " ") { _word += _ch; continue; }
        if (_word == "") continue;
        var _try = (_line == "") ? _word : _line + " " + _word;
        if (string_width(_try) > _w && _line != "") {
            array_push(_lines, _line);
            _line = _word;
        } else {
            _line = _try;
        }
        _word = "";
    }
    if (_line != "") array_push(_lines, _line);
    return _lines;
}

function nb_text_fit(_txt, _maxw) {
    if (string_width(_txt) <= _maxw) return _txt;
    var _s = _txt;
    while (string_length(_s) > 4 && string_width(_s + "...") > _maxw) {
        _s = string_copy(_s, 1, string_length(_s) - 1);
    }
    return _s + "...";
}

function nb_witness_meta(_id) {
    switch (_id) {
        case "joao":
            return {
                nome: "João",
                aliases: ["João", "Joao"],
                papel: "Morador da praça; testemunha ocular e suspeito na lista (João Silva).",
                local_padrao: "Praça"
            };
        case "vizinha":
            return {
                nome: "Vizinha",
                aliases: ["Vizinha"],
                papel: "Mora ao lado da casa azul; chamou a polícia após ouvir a porta.",
                local_padrao: "Praça / Ao lado da casa"
            };
        case "maria":
            return {
                nome: "Maria",
                aliases: ["Maria"],
                papel: "Dona da banca de pães; afirma ter visto João na praça (suspeita: Maria Costa).",
                local_padrao: "Praça"
            };
        case "pedro":
            return {
                nome: "Pedro",
                aliases: ["Pedro"],
                papel: "Faz consertos na vizinhança; trocou a bateria do relógio (suspeito: Pedro Santos).",
                local_padrao: "Praça"
            };
        case "seuze":
            return {
                nome: "Seu Zé",
                aliases: ["Seu Zé", "Seu Ze"],
                papel: "Dono do boteco da praça; relata fechamento às 20h e movimento noturno.",
                local_padrao: "Praça"
            };
        case "nina":
            return {
                nome: "Nina",
                aliases: ["Nina"],
                papel: "Estava na praça; relatou um homem de capa escura e cachecol vermelho.",
                local_padrao: "Praça"
            };
        case "cosme":
            return {
                nome: "Cosme",
                aliases: ["Cosme"],
                papel: "Carteiro da rua; entregou correspondência às 20h50 e guarda cartas entre loops.",
                local_padrao: "Praça"
            };
        case "ritinha":
            return {
                nome: "Dona Ritinha",
                aliases: ["Dona Ritinha", "Ritinha"],
                papel: "Dona da barraca de flores; ouviu as badaladas do relógio às 21h07.",
                local_padrao: "Praça"
            };
    }
    return { nome: _id, aliases: [_id], papel: "Testemunha do caso.", local_padrao: "Praça" };
}

function nb_string_starts_any(_txt, _prefixes) {
    for (var i = 0; i < array_length(_prefixes); i++) {
        var _p = _prefixes[i];
        if (string_copy(_txt, 1, string_length(_p)) == _p) return true;
    }
    return false;
}

function nb_loop_diff_para_chave(_chave) {
    var _out = [];
    var _vistos = {};
    if (variable_global_exists("nb_loops")) {
        for (var i = 0; i < array_length(global.nb_loops); i++) {
            var _lp = global.nb_loops[i];
            for (var m = 0; m < array_length(_lp.mudancas); m++) {
                var _mud = _lp.mudancas[m];
                if (_mud.chave != _chave) continue;
                var _sig = string(_lp.loop) + "|" + _mud.antes + "|" + _mud.agora;
                if (variable_struct_exists(_vistos, _sig)) continue;
                _vistos[$ _sig] = true;
                array_push(_out, "Loop " + string(_lp.loop) + ": \"" + _mud.antes + "\" -> \"" + _mud.agora + "\"");
            }
        }
    }
    var _cur = lp_diff();
    for (var d = 0; d < array_length(_cur.depoimentos); d++) {
        if (_cur.depoimentos[d].chave == _chave) {
            var _sig2 = "cur|" + _cur.depoimentos[d].antes + "|" + _cur.depoimentos[d].agora;
            if (!variable_struct_exists(_vistos, _sig2)) {
                _vistos[$ _sig2] = true;
                array_push(_out, "Loop " + string(global.loop) + ": \"" + _cur.depoimentos[d].antes + "\" -> \"" + _cur.depoimentos[d].agora + "\"");
            }
        }
    }
    for (var e = 0; e < array_length(_cur.evidencias); e++) {
        if (_cur.evidencias[e].chave == _chave) {
            var _sig3 = "cur|" + _cur.evidencias[e].antes + "|" + _cur.evidencias[e].agora;
            if (!variable_struct_exists(_vistos, _sig3)) {
                _vistos[$ _sig3] = true;
                array_push(_out, "Loop " + string(global.loop) + ": \"" + _cur.evidencias[e].antes + "\" -> \"" + _cur.evidencias[e].agora + "\"");
            }
        }
    }
    return _out;
}

// ---------- construtores por categoria ----------
function nb_build_caso() {
    var _recs = [];

    // 1. Visao geral do caso atual
    var _sec = [];
    var _obj_lines = [];
    if (global.chase_done) {
        if (global.case2_done) {
            array_push(_obj_lines, "Caso 2 resolvido neste loop.");
        } else {
            array_push(_obj_lines, "Examinar as mudanças na casa azul: " + string(global.c2_count) + " de " + string(global.c2_total) + ".");
            if (global.c2_count >= global.c2_total) {
                array_push(_obj_lines, "Retornar à casa para fechar o Caso 2.");
            }
        }
        if (!global.scarf_found) {
            array_push(_obj_lines, "Confrontar João na praça sobre o que esqueceu após a perseguição.");
        }
    } else if (global.case1_done) {
        array_push(_obj_lines, "Caso 1 resolvido neste loop.");
    } else {
        array_push(_obj_lines, "Examinar pistas da casa azul: " + string(global.clues_found) + " de " + string(global.total_clues) + ".");
        array_push(_obj_lines, global.int_talked
            ? "Relato da vizinha na casa: anotado."
            : "Ouvir a vizinha dentro da casa após encontrar 3 pistas.");
        if (global.clues_found >= global.total_clues && global.int_talked) {
            array_push(_obj_lines, "Fechar o Caso 1 na casa azul.");
        }
    }
    array_push(_sec, { titulo: "OBJETIVOS ATUAIS", itens: _obj_lines });

    var _situacao = [
        "Loop atual: " + string(global.loop) + "   (Dia " + string(global.dia) + ")",
        "Contradições detectadas entre loops: " + string(lp_diff().total),
        "Mural de investigação: tecla [M]   |   Tela de teoria: tecla [T]"
    ];
    if (variable_global_exists("tercelho")) {
        array_push(_situacao, "Terceiro tempo: " + string(floor(global.tercelho.min)) + " min do loop " + string(global.tercelho.loop) + ".");
    }
    array_push(_sec, { titulo: "SITUAÇÃO DO CICLO", itens: _situacao });

    array_push(_recs, {
        id: "caso_atual",
        titulo: global.chase_done ? "Caso 2: A sala reescrita" : "Caso 1: A sala limpa",
        subtitulo: global.chase_done
            ? (global.case2_done ? "Resolvido" : string(global.c2_count) + "/" + string(global.c2_total) + " mudanças")
            : (global.case1_done ? "Resolvido" : string(global.clues_found) + "/" + string(global.total_clues) + " pistas"),
        badge: "LOOP " + string(global.loop),
        badge_kind: "amber",
        portrait: -1,
        secoes: _sec
    });

    // 2. Registro inicial da delegacia
    if (variable_global_exists("st_note") && ((variable_global_exists("st_brief_loop") && global.st_brief_loop >= 0) || lp_ja_anotado(global.st_note))) {
        array_push(_recs, {
            id: "caso_briefing",
            titulo: "Registro da Delegacia",
            subtitulo: "Policial Ramos",
            badge: "INÍCIO",
            badge_kind: "sage",
            portrait: asset_get_index("spr_port_policial"),
            secoes: [
                { titulo: "DESCRIÇÃO DO CHAMADO", itens: [global.st_note] },
                { titulo: "ORIENTAÇÃO", itens: ["Conversar com os moradores da praça [E] e examinar a casa azul."] }
            ]
        });
    }

    // 3. Historico de loops (M1)
    if (variable_global_exists("nb_loops")) {
        for (var L = array_length(global.nb_loops) - 1; L >= 0; L--) {
            var _lp = global.nb_loops[L];
            var _mud_lines = [];
            for (var m = 0; m < array_length(_lp.mudancas); m++) {
                var _mud = _lp.mudancas[m];
                array_push(_mud_lines, ev_nome(_mud.chave) + ": \"" + _mud.antes + "\" -> \"" + _mud.agora + "\"");
            }
            if (array_length(_mud_lines) == 0) {
                array_push(_mud_lines, "Nenhuma divergência registrada ao encerrar este ciclo.");
            }
            array_push(_recs, {
                id: "loop_" + string(_lp.loop),
                titulo: "Ciclo do Loop " + string(_lp.loop),
                subtitulo: "Dia " + string(_lp.dia) + " — " + string(array_length(_lp.mudancas)) + " mudança(s)",
                badge: "MEMÓRIA",
                badge_kind: "amber",
                portrait: -1,
                secoes: [
                    { titulo: "RESUMO DO LOOP", itens: [_lp.resumo] },
                    { titulo: "MUDANÇAS REGISTRADAS", itens: _mud_lines }
                ]
            });
        }
    }

    // 4. Bilhetes e cartas em global.notebook (sem duplicar)
    if (variable_global_exists("notebook")) {
        var _vistos = {};
        for (var n = 0; n < array_length(global.notebook); n++) {
            var _txt = global.notebook[n];
            if (variable_struct_exists(_vistos, _txt)) continue;
            _vistos[$ _txt] = true;
            var _is_bilhete = (string_pos("BILHETE", _txt) == 1);
            var _is_carta = (string_pos("CARTA", _txt) == 1);
            if (!_is_bilhete && !_is_carta) continue;
            array_push(_recs, {
                id: (_is_bilhete ? "nb_" : "carta_") + string(n),
                titulo: _is_carta ? "Carta devolvida por Cosme" : "Bilhete do Lazaros",
                subtitulo: _is_carta ? "Entregue pelo carteiro" : "Encontrado na praça",
                badge: _is_carta ? "CARTA" : "BILHETE",
                badge_kind: "amber",
                portrait: -1,
                secoes: [
                    { titulo: "CONTEÚDO", itens: [_txt] }
                ]
            });
        }
    }

    return _recs;
}

function nb_build_testemunhas() {
    var _ids = ["joao", "vizinha", "maria", "pedro", "seuze", "nina", "cosme", "ritinha"];
    var _recs = [];

    for (var i = 0; i < array_length(_ids); i++) {
        var _id = _ids[i];
        var _meta = nb_witness_meta(_id);
        var _e = variable_struct_exists(global.ev, _id) ? global.ev[$ _id] : undefined;

        // Coletar declaracoes unicas de global.notebook e global.ev_log
        var _decls = [];
        var _decls_seen = {};
        var _testimony_only = [];
        if (variable_global_exists("notebook")) {
            var _dep_prefixes = [];
            var _conf_prefixes = [];
            for (var a = 0; a < array_length(_meta.aliases); a++) {
                array_push(_dep_prefixes, _meta.aliases[a] + " (testemunha):");
                array_push(_conf_prefixes, _meta.aliases[a] + " (confrontado com");
            }
            for (var n = 0; n < array_length(global.notebook); n++) {
                var _txt = global.notebook[n];
                var _match_dep = nb_string_starts_any(_txt, _dep_prefixes);
                var _match_conf = nb_string_starts_any(_txt, _conf_prefixes);
                var _match_house = (_id == "vizinha" && variable_global_exists("int_neighbor") && _txt == global.int_neighbor);
                var _match_scarf = (_id == "joao" && string_pos("cachecol vermelho", _txt) > 0 && string_pos("O passado foi reescrito", _txt) > 0);
                if (_match_dep || _match_conf || _match_house || _match_scarf) {
                    if (!variable_struct_exists(_decls_seen, _txt)) {
                        _decls_seen[$ _txt] = true;
                        array_push(_decls, _txt);
                        if (_match_dep || _match_house) array_push(_testimony_only, _txt);
                    }
                }
            }
        }

        // Confrontos em ev_log
        var _confrontos = [];
        if (variable_global_exists("ev_log")) {
            for (var l = 0; l < array_length(global.ev_log); l++) {
                var _log = global.ev_log[l];
                var _is_this = false;
                for (var a = 0; a < array_length(_meta.aliases); a++) {
                    if (_log.quem == _meta.aliases[a]) { _is_this = true; break; }
                }
                if (_is_this) array_push(_confrontos, _log);
            }
        }

        var _heard_now = ev_achada(_id) || (_id == "vizinha" && variable_global_exists("int_talked") && global.int_talked);
        var _known = _heard_now || ev_descoberta_memoria(_id) || array_length(_decls) > 0 || array_length(_confrontos) > 0;
        if (!_known) continue;

        // Se ouvida mas sem linha no notebook (ex.: save legado), usa desc
        if (array_length(_decls) == 0 && !is_undefined(_e)) {
            array_push(_decls, _e.desc);
        }
        for (var c = 0; c < array_length(_confrontos); c++) {
            var _cf = _confrontos[c];
            var _line_cf = "Confronto (" + ev_nome(_cf.oque) + "): " + _cf.resumo;
            if (!variable_struct_exists(_decls_seen, _line_cf)) {
                _decls_seen[$ _line_cf] = true;
                array_push(_decls, _line_cf);
            }
        }

        // Estado da entrevista
        var _estado_entrevista = "";
        var _badge = "";
        var _badge_kind = "amber";
        if (ev_achada(_id)) {
            if (_id == "joao" && global.chase_done && !global.scarf_found) {
                _estado_entrevista = "Ouvida neste loop (alega ter esquecido o ocorrido).";
                _badge = "REESCRITA";
                _badge_kind = "red";
            } else if (_id == "vizinha" && variable_global_exists("int_talked") && global.int_talked) {
                _estado_entrevista = "Ouvida na praça e dentro da casa neste loop.";
                _badge = "OUVIDA";
                _badge_kind = "sage";
            } else {
                _estado_entrevista = "Entrevistada no loop atual (Loop " + string(global.loop) + ").";
                _badge = "OUVIDA";
                _badge_kind = "sage";
            }
        } else if (_id == "vizinha" && variable_global_exists("int_talked") && global.int_talked) {
            _estado_entrevista = "Ouvida na casa do crime neste loop (ainda não ouvida na praça).";
            _badge = "CASA";
            _badge_kind = "sage";
        } else {
            _estado_entrevista = "Ouvida em loop anterior; ainda não reentrevistada no Loop " + string(global.loop) + ".";
            _badge = "MEMÓRIA";
            _badge_kind = "amber";
        }

        if (array_length(_confrontos) > 0) {
            _estado_entrevista += " Confrontos realizados: " + string(array_length(_confrontos)) + ".";
        }
        // Postura / confianca se ja houve confronto ou alteracao
        var _tr = ev_trust(_meta.nome);
        if (_tr.medo != 0 || _tr.respeito != 0 || _tr.cumplicidade != 0) {
            _estado_entrevista += " Postura — Respeito: " + string(_tr.respeito)
                                + ", Medo: " + string(_tr.medo)
                                + ", Cumplicidade: " + string(_tr.cumplicidade) + ".";
        }

        // Contradicoes detectadas
        var _contras = [];
        if (array_length(_testimony_only) > 1) {
            array_push(_contras, "Mudança nas declarações anotadas entre ciclos (" + string(array_length(_testimony_only)) + " versões).");
        }
        var _diffs = nb_loop_diff_para_chave(_id);
        for (var d = 0; d < array_length(_diffs); d++) {
            array_push(_contras, "Contradição entre loops — " + _diffs[d]);
        }
        for (var c2 = 0; c2 < array_length(_confrontos); c2++) {
            var _cf2 = _confrontos[c2];
            if (contradiz(_meta.nome, _cf2.oque)) {
                array_push(_contras, "Confronto com " + ev_nome(_cf2.oque) + " contradiz o relato: " + _cf2.resumo);
            }
        }
        if (variable_global_exists("ev_props")) {
            for (var p = 0; p < array_length(global.ev_props); p++) {
                var _pr = global.ev_props[p];
                if (_pr.a != _id && _pr.b != _id) continue;
                var _outro = (_pr.a == _id) ? _pr.b : _pr.a;
                if (_pr.estado == "CONTRADITA") {
                    array_push(_contras, "Dedução contradita com " + ev_nome(_outro) + " (proposto como " + _pr.tipo + ").");
                } else if (_pr.estado == "CONFIRMADA" && _pr.tipo == "CONTRADIZ") {
                    array_push(_contras, "Contradição confirmada no mural com " + ev_nome(_outro) + ".");
                }
            }
        }
        if (array_length(_contras) == 0) {
            array_push(_contras, "Nenhuma contradição registrada até o momento.");
        }

        // Perguntas em aberto
        var _abertas = [];
        if (!_heard_now && global.loop > 0) {
            array_push(_abertas, "O depoimento mudou no Loop " + string(global.loop) + "?");
        }
        if (_id == "joao" && global.chase_done && !global.scarf_found) {
            array_push(_abertas, "João diz não lembrar do que viu; confrontar novamente na praça.");
        }
        if (_id == "vizinha" && (!variable_global_exists("int_talked") || !global.int_talked) && global.clues_found >= 3) {
            array_push(_abertas, "Ouvir o relato da vizinha dentro da casa azul.");
        }
        if (variable_global_exists("ev_props")) {
            for (var p2 = 0; p2 < array_length(global.ev_props); p2++) {
                var _pr2 = global.ev_props[p2];
                if (_pr2.a != _id && _pr2.b != _id) continue;
                if (_pr2.estado != "CONFIRMADA") {
                    var _ou2 = (_pr2.a == _id) ? _pr2.b : _pr2.a;
                    array_push(_abertas, "Relação com " + ev_nome(_ou2) + " ainda sem confirmação (" + _pr2.estado + ").");
                }
            }
        }
        if (array_length(_abertas) == 0) {
            array_push(_abertas, "Sem perguntas pendentes no momento.");
        }

        var _local_txt = (!is_undefined(_e) && _e.local != "") ? _e.local : _meta.local_padrao;
        if (_id == "vizinha" && variable_global_exists("int_talked") && global.int_talked) {
            _local_txt = "Praça / Casa do crime";
        }

        var _port = asset_get_index("spr_port_" + _id);
        if (_port == -1) _port = asset_get_index("spr_" + _id + "_down");

        array_push(_recs, {
            id: _id,
            titulo: _meta.nome,
            subtitulo: _local_txt + " — " + string(array_length(_decls)) + " reg.",
            badge: _badge,
            badge_kind: _badge_kind,
            portrait: _port,
            relacao: _meta.papel,
            local: _local_txt,
            estado: _estado_entrevista,
            secoes: [
                { titulo: "FICHA E ENTREVISTA", itens: ["Relação com o caso: " + _meta.papel, "Local: " + _local_txt, "Estado: " + _estado_entrevista] },
                { titulo: "DECLARAÇÕES", itens: _decls },
                { titulo: "CONTRADIÇÕES", itens: _contras },
                { titulo: "PERGUNTAS EM ABERTO", itens: _abertas }
            ]
        });
    }

    return _recs;
}

function nb_build_pistas() {
    var _recs = [];
    if (!variable_global_exists("ev_order")) return _recs;

    for (var i = 0; i < array_length(global.ev_order); i++) {
        var _id = global.ev_order[i];
        var _e = global.ev[$ _id];
        if (_e.categoria == "Testemunha") continue;
        if (!ev_descoberta_memoria(_id)) continue;

        var _ativa_agora = ev_achada(_id);
        var _lp = ev_descoberta_loop(_id);

        // Relacoes deduzidas (ev_props) + conexoes (ev_links) + interrogatorios (ev_log)
        var _rels = [];
        var _conf_n = 0;
        var _pend_n = 0;
        if (variable_global_exists("ev_props")) {
            for (var p = 0; p < array_length(global.ev_props); p++) {
                var _pr = global.ev_props[p];
                if (_pr.a != _id && _pr.b != _id) continue;
                var _outro = (_pr.a == _id) ? _pr.b : _pr.a;
                array_push(_rels, ev_nome(_outro) + " [" + _pr.tipo + "] -> " + _pr.estado);
                if (_pr.estado == "CONFIRMADA") _conf_n++; else _pend_n++;
            }
        }
        if (variable_global_exists("ev_links")) {
            for (var l = 0; l < array_length(global.ev_links); l++) {
                var _lk = global.ev_links[l];
                if (_lk.a != _id && _lk.b != _id) continue;
                var _ou_l = (_lk.a == _id) ? _lk.b : _lk.a;
                array_push(_rels, "Ligação manual com " + ev_nome(_ou_l) + " [" + _lk.tipo + "]");
            }
        }
        if (variable_global_exists("ev_log")) {
            for (var g = 0; g < array_length(global.ev_log); g++) {
                var _lg = global.ev_log[g];
                if (_lg.oque == _id) {
                    array_push(_rels, "Apresentada a " + _lg.quem + ": " + _lg.resumo);
                }
            }
        }
        if (array_length(_rels) == 0) {
            array_push(_rels, "Nenhuma relação deduzida no mural [M] ainda.");
        }

        // Estado de analise
        var _estado = _ativa_agora
            ? "Ativa no Loop " + string(global.loop) + " (disponível para confronto e mural)."
            : "Memória registrada (Loop " + string(max(0, _lp)) + "); precisa ser reencontrada no Loop " + string(global.loop) + ".";
        if (_conf_n > 0) _estado += " Deduções confirmadas: " + string(_conf_n) + ".";
        if (_pend_n > 0) _estado += " Proposições pendentes/contraditas: " + string(_pend_n) + ".";
        if (_e.anomalia != "") _estado += " Anomalia em relação a: " + ev_nome(_e.anomalia) + ".";

        // Contexto
        var _ctx = [
            "Local: " + _e.local,
            "Origem: " + _e.origem + ((_e.hora >= 0) ? (" (" + _e.hora_txt + ")") : ""),
            "Associada a: " + _e.person,
            "Categoria: " + _e.categoria
        ];
        var _is_context_obj = false;
        var _ctxs = ev_contextos();
        for (var cx = 0; cx < array_length(_ctxs); cx++) {
            if (_ctxs[cx] == _id) { _is_context_obj = true; break; }
        }
        if (_is_context_obj) {
            var _cd = ev_contexto_dados(_id);
            if (array_length(_cd.mencoes) > 0) {
                var _mstr = "";
                for (var m = 0; m < array_length(_cd.mencoes); m++) {
                    if (m > 0) _mstr += ", ";
                    _mstr += _cd.mencoes[m];
                }
                array_push(_ctx, "Fio condutor mencionado por: " + _mstr);
            }
        }
        var _diffs = nb_loop_diff_para_chave(_id);
        for (var d = 0; d < array_length(_diffs); d++) {
            array_push(_ctx, "Alteração entre loops: " + _diffs[d]);
        }

        var _badge = _ativa_agora ? ((_e.anomalia != "") ? "ANOMALIA" : "ATIVA") : "MEMÓRIA";
        var _bkind = _ativa_agora ? ((_e.anomalia != "") ? "red" : "sage") : "amber";

        array_push(_recs, {
            id: _id,
            titulo: _e.nome,
            subtitulo: _e.local + " · " + _e.categoria,
            badge: _badge,
            badge_kind: _bkind,
            portrait: -1,
            secoes: [
                { titulo: "DESCRIÇÃO", itens: [_e.desc] },
                { titulo: "LOCAL E CONTEXTO", itens: _ctx },
                { titulo: "ESTADO DE ANÁLISE", itens: [_estado] },
                { titulo: "RELAÇÕES E CONFRONTOS", itens: _rels }
            ]
        });
    }

    return _recs;
}

function nb_build_locais() {
    var _recs = [];

    // 1. Casa do Lazaros (Prologo)
    if (variable_global_exists("prologo") && is_struct(global.prologo)) {
        var _p = global.prologo;
        var _casa_info = [];
        if (variable_struct_exists(_p, "vestido") && _p.vestido) array_push(_casa_info, "Farda vestida para o plantão.");
        if (variable_struct_exists(_p, "chave") && _p.chave) array_push(_casa_info, "Chaves de casa recolhidas no aparador.");
        if (variable_struct_exists(_p, "casaco") && _p.casaco) array_push(_casa_info, "Casaco policial recolhido.");
        if (variable_struct_exists(_p, "correio") && _p.correio) array_push(_casa_info, "Conta vencida e envelope sem remetente no aparador.");
        if (variable_struct_exists(_p, "radio") && _p.radio) array_push(_casa_info, "Transmissão de rádio ouvida na sala.");
        if (array_length(_casa_info) == 0 && (global.casa_active || (variable_struct_exists(_p, "feito") && _p.feito))) {
            array_push(_casa_info, "Residência inicial do detetive antes de sair para o plantão.");
        }
        if (array_length(_casa_info) > 0) {
            var _casa_pend = [];
            if (global.casa_active && (!variable_struct_exists(_p, "vestido") || !_p.vestido)) {
                array_push(_casa_pend, "Vestir a farda no guarda-roupas.");
            }
            if (array_length(_casa_pend) == 0) array_push(_casa_pend, "Nenhuma pendência imediata.");
            array_push(_recs, {
                id: "loc_casa_lazaros",
                titulo: "Residência do Lazaros",
                subtitulo: "Casa do detetive",
                badge: "PRÓLOGO",
                badge_kind: "amber",
                portrait: -1,
                secoes: [
                    { titulo: "DESCRIÇÃO", itens: ["Apartamento/casa do detetive Lazaros, ponto de partida antes do chamado."] },
                    { titulo: "INFORMAÇÕES DESCOBERTAS", itens: _casa_info },
                    { titulo: "PESSOAS ASSOCIADAS", itens: ["Detetive Lazaros"] },
                    { titulo: "PISTAS E OBJETOS", itens: ["Itens pessoais guardados na jaqueta [I]."] },
                    { titulo: "PENDÊNCIAS", itens: _casa_pend }
                ]
            });
        }
    }

    // 2. Delegacia
    var _del_info = [];
    var _del_pistas = [];
    var _del_pend = [];
    if ((variable_global_exists("st_brief_loop") && global.st_brief_loop >= 0) || lp_ja_anotado(global.st_note)) {
        array_push(_del_info, global.st_note);
    } else {
        array_push(_del_info, "Ponto de registro do chamado inicial de homicídio.");
    }
    if (global.loop >= 1) {
        array_push(_del_info, "Ramos menciona uma carta deixada no escaninho: \"O carteiro guarda o que o loop esquece.\"");
    }
    if (ev_descoberta_memoria("tercelho")) {
        array_push(_del_pistas, ev_nome("tercelho") + (ev_achada("tercelho") ? " [Ativa]" : " [Memória]"));
    } else {
        array_push(_del_pistas, "Nenhuma pista vinculada até o momento.");
    }
    if (global.station_active && !station_can_leave()) {
        array_push(_del_pend, "Falar com o policial Ramos antes de sair.");
    } else {
        array_push(_del_pend, "Sem pendências imediatas na delegacia.");
    }
    array_push(_recs, {
        id: "loc_delegacia",
        titulo: "Delegacia",
        subtitulo: "Plantão e arquivo",
        badge: "BASE",
        badge_kind: "sage",
        portrait: -1,
        secoes: [
            { titulo: "DESCRIÇÃO", itens: ["Delegacia onde Lazaros recebe o chamado do caso e retorna no reinício de ciclo."] },
            { titulo: "INFORMAÇÕES DESCOBERTAS", itens: _del_info },
            { titulo: "PESSOAS ASSOCIADAS", itens: ["Policial Ramos", "Detetive Lazaros"] },
            { titulo: "PISTAS", itens: _del_pistas },
            { titulo: "PENDÊNCIAS", itens: _del_pend }
        ]
    });

    // 3. Praca da Cidade (disponivel apos sair da delegacia / iniciar investigacao)
    var _praca_info = [];
    var _praca_pessoas = [];
    var _praca_pistas = [];
    var _praca_pend = [];
    var _w_ids = ["joao", "vizinha", "maria", "pedro", "seuze", "nina", "cosme", "ritinha"];
    var _nao_ouvidos = 0;
    for (var w = 0; w < array_length(_w_ids); w++) {
        var _wid = _w_ids[w];
        var _wm = nb_witness_meta(_wid);
        if (ev_descoberta_memoria(_wid)) {
            array_push(_praca_pessoas, _wm.nome + (ev_achada(_wid) ? " (ouvida neste loop)" : " (memória)"));
        } else {
            _nao_ouvidos++;
        }
    }
    if (array_length(_praca_pessoas) == 0) {
        array_push(_praca_pessoas, "Moradores locais (ainda não entrevistados).");
    }
    if (variable_global_exists("tl")) {
        for (var t = 0; t < array_length(global.tl); t++) {
            var _te = global.tl[t];
            if (_te.local == "Praca" || _te.local == "Praça") {
                array_push(_praca_info, tl_hora_txt(_te.hora) + " — " + _te.desc);
            }
        }
    }
    if (array_length(_praca_info) == 0) array_push(_praca_info, "Área central ao ar livre diante da casa azul.");
    if (ev_descoberta_memoria("cachecol")) {
        array_push(_praca_pistas, ev_nome("cachecol") + (ev_achada("cachecol") ? " [Ativa]" : " [Memória]"));
    }
    if (variable_global_exists("nb_notes")) {
        var _unread_notes = 0;
        for (var bn = 0; bn < array_length(global.nb_notes); bn++) {
            if (global.nb_notes[bn].lido) array_push(_praca_pistas, "Bilhete " + string(bn + 1) + " lido (Loop " + string(global.nb_notes[bn].loop) + ")");
            else _unread_notes++;
        }
        if (_unread_notes > 0 && !global.casa_active) {
            array_push(_praca_pend, string(_unread_notes) + " bilhete(s) do Lazaros na praça ainda não lido(s).");
        }
    }
    if (array_length(_praca_pistas) == 0) array_push(_praca_pistas, "Nenhuma pista física recolhida na praça.");
    if (_nao_ouvidos > 0) array_push(_praca_pend, string(_nao_ouvidos) + " morador(es) ainda sem entrevista registrada.");
    if (global.chase_done && !global.scarf_found) array_push(_praca_pend, "Confrontar João sobre o que esqueceu após a perseguição.");
    if (array_length(_praca_pend) == 0) array_push(_praca_pend, "Nenhuma pendência pendente na praça.");

    if (!global.casa_active && (!global.station_active || global.loop > 0 || (variable_global_exists("st_brief_loop") && global.st_brief_loop >= 0))) {
        array_push(_recs, {
            id: "loc_praca",
            titulo: "Praça da Cidade",
            subtitulo: "Moradores e comércio",
            badge: "ZONA",
            badge_kind: "amber",
            portrait: -1,
            secoes: [
                { titulo: "DESCRIÇÃO", itens: ["Praça central com fonte, bancos, banca de pães, boteco e barraca de flores, diante da casa azul."] },
                { titulo: "INFORMAÇÕES DESCOBERTAS", itens: _praca_info },
                { titulo: "PESSOAS ASSOCIADAS", itens: _praca_pessoas },
                { titulo: "PISTAS E BILHETES", itens: _praca_pistas },
                { titulo: "PENDÊNCIAS", itens: _praca_pend }
            ]
        });
    }

    // 4. Casa do Crime (Casa Azul)
    var _cc_info = [];
    var _cc_pessoas = ["A vítima"];
    if (global.int_talked || ev_descoberta_memoria("vizinha")) array_push(_cc_pessoas, "Vizinha (ao lado)");
    if (global.chase_done) array_push(_cc_pessoas, "O encapuzado (rastros)");

    var _cc_pistas = [];
    var _cc_keys = ["corpo", "janela", "relogio", "porta", "xicara", "chao", "foto", "relogio2", "fio", "xicara2", "chao2"];
    for (var k = 0; k < array_length(_cc_keys); k++) {
        var _ck = _cc_keys[k];
        if (ev_descoberta_memoria(_ck)) {
            var _ce = global.ev[$ _ck];
            array_push(_cc_pistas, _ce.nome + (ev_achada(_ck) ? " [Ativa]" : " [Memória]"));
            array_push(_cc_info, _ce.nome + ": " + _ce.desc);
        }
    }
    if (array_length(_cc_pistas) == 0) array_push(_cc_pistas, "Nenhuma pista examinada na casa ainda.");
    if (array_length(_cc_info) == 0) array_push(_cc_info, "Local do homicídio às 21h07. Sem sinais externos de arrombamento.");

    var _cc_pend = [];
    if (global.chase_done) {
        if (!global.case2_done) {
            array_push(_cc_pend, "Examinar mudanças na sala: " + string(global.c2_count) + " de " + string(global.c2_total) + ".");
            if (global.c2_count >= global.c2_total) array_push(_cc_pend, "Fechar o Caso 2 dentro da casa.");
        } else {
            array_push(_cc_pend, "Caso 2 encerrado neste loop.");
        }
    } else if (!global.case1_done) {
        array_push(_cc_pend, "Examinar pistas da casa: " + string(global.clues_found) + " de " + string(global.total_clues) + ".");
        if (!global.int_talked) array_push(_cc_pend, "Ouvir a vizinha após encontrar 3 pistas.");
        else if (global.clues_found >= global.total_clues) array_push(_cc_pend, "Fechar o Caso 1 dentro da casa.");
    } else {
        array_push(_cc_pend, "Caso 1 encerrado neste loop.");
    }

    array_push(_recs, {
        id: "loc_casa_crime",
        titulo: "Casa do Crime (Casa Azul)",
        subtitulo: "Sala, cozinha e corredor",
        badge: global.chase_done ? "REESCRITA" : "CRIME",
        badge_kind: global.chase_done ? "red" : "amber",
        portrait: -1,
        secoes: [
            { titulo: "DESCRIÇÃO", itens: ["Casa azul ao lado da praça com sala de estar, cozinha e corredor."] },
            { titulo: "INFORMAÇÕES DESCOBERTAS", itens: _cc_info },
            { titulo: "PESSOAS ASSOCIADAS", itens: _cc_pessoas },
            { titulo: "PISTAS", itens: _cc_pistas },
            { titulo: "PENDÊNCIAS", itens: _cc_pend }
        ]
    });

    return _recs;
}

function nb_tl_classifica(_e) {
    var _has_contra = false;
    var _reason = "";
    if (_e.ev != "" && variable_global_exists("ev_props")) {
        for (var p = 0; p < array_length(global.ev_props); p++) {
            var _pr = global.ev_props[p];
            if ((_pr.a == _e.ev || _pr.b == _e.ev)
                && (_pr.estado == "CONTRADITA" || (_pr.estado == "CONFIRMADA" && _pr.tipo == "CONTRADIZ"))) {
                _has_contra = true;
                _reason = "Há contradição registrada envolvendo esta evidência.";
                break;
            }
        }
    }
    if (!_has_contra && _e.ev != "") {
        var _diffs = nb_loop_diff_para_chave(_e.ev);
        if (array_length(_diffs) > 0) {
            _has_contra = true;
            _reason = "Relato mudou entre ciclos do loop.";
        }
    }

    if (_e.origem == "exame" || _e.origem == "loop" || _e.fixo || _e.conf >= 5) {
        return {
            tag: "FATO",
            kind: "sage",
            nota: (_e.origem == "loop")
                ? "Fato temporal do ciclo (verificado diretamente)."
                : "Fato apurado por exame direto."
        };
    }
    if (_has_contra || _e.conf <= 2) {
        return {
            tag: "INCERTO",
            kind: "red",
            nota: (_reason != "")
                ? "Relato incerto — " + _reason
                : "Relato incerto (" + tl_conf(_e.conf) + "); requer confirmação cruzada."
        };
    }
    return {
        tag: "PROVÁVEL",
        kind: "amber",
        nota: "Relato consistente (" + tl_conf(_e.conf) + "), ainda sujeito a verificação."
    };
}

function nb_build_timeline() {
    var _recs = [];
    if (!variable_global_exists("tl")) return _recs;

    for (var i = 0; i < array_length(global.tl); i++) {
        var _e = global.tl[i];
        var _cls = nb_tl_classifica(_e);

        if (global.nb_tl_filter == 1 && _cls.tag != "FATO") continue;
        if (global.nb_tl_filter == 2 && _cls.tag != "INCERTO") continue;
        if (global.nb_tl_filter == 3 && _e.origem != "depoimento") continue;

        var _hora = tl_hora_txt(_e.hora);
        var _det = [
            "Horário: " + ((_e.hora >= 0) ? _hora : "Desconhecido (--:--)"),
            "Classificação: " + _cls.nota,
            "Origem: " + _e.origem + " (confiabilidade: " + tl_conf(_e.conf) + ")",
            "Local: " + ((_e.local != "") ? _e.local : "Não especificado"),
            "Pessoa / Fonte: " + ((_e.person != "") ? _e.person : "Não especificada"),
            "Ciclo: " + ((_e.loop >= 0) ? ("Loop " + string(_e.loop)) : "Conhecimento inicial do caso")
        ];
        if (_e.ev != "") {
            array_push(_det, "Registro associado: " + ev_nome(_e.ev));
        }

        array_push(_recs, {
            id: _e.id,
            titulo: _hora + " — " + _e.desc,
            subtitulo: ((_e.person != "") ? _e.person : _e.origem) + ((_e.local != "") ? (" · " + _e.local) : ""),
            badge: _cls.tag,
            badge_kind: _cls.kind,
            portrait: -1,
            secoes: [
                { titulo: "ACONTECIMENTO", itens: [_e.desc] },
                { titulo: "CLASSIFICAÇÃO E CONTEXTO", itens: _det }
            ]
        });
    }

    return _recs;
}

function nb_build_hipoteses() {
    var _recs = [];
    if (!variable_global_exists("theory_suspects")) global.theory_suspects = th_suspects();
    if (!variable_global_exists("theory_hipoteses") || array_length(global.theory_hipoteses) == 0) th_monta();

    var _v = dd_veredito();
    if (variable_global_exists("theory_hipoteses")) {
        for (var i = 0; i < array_length(global.theory_hipoteses); i++) {
            var _h = global.theory_hipoteses[i];
            var _provas = dd_provas_da_hipotese(_h);
            var _contra_n = dd_contradicoes_da_hipotese(_h);

            var _fav = [];
            var _contras = [];
            var _abertas = [];

            // Evidencias da hipotese ja descobertas vs pendentes
            for (var k = 0; k < array_length(_h.evidencias); k++) {
                var _ek = _h.evidencias[k];
                if (ev_descoberta_memoria(_ek)) {
                    array_push(_fav, ev_nome(_ek) + (ev_achada(_ek) ? " [Ativa neste loop]" : " [Memória]"));
                } else {
                    array_push(_abertas, "Evidência ainda não examinada: " + ev_nome(_ek) + ".");
                }
            }

            // Proposicoes no mural ligadas as evidencias desta hipotese
            for (var p = 0; p < array_length(global.ev_props); p++) {
                var _pr = global.ev_props[p];
                var _toca = false;
                for (var k2 = 0; k2 < array_length(_h.evidencias); k2++) {
                    if (_pr.a == _h.evidencias[k2] || _pr.b == _h.evidencias[k2]) { _toca = true; break; }
                }
                if (!_toca) continue;
                var _desc_p = ev_nome(_pr.a) + " <-> " + ev_nome(_pr.b) + " [" + _pr.tipo + "]";
                if (_pr.estado == "CONFIRMADA") {
                    if (_pr.tipo == "CONTRADIZ") array_push(_contras, "Confirmada no mural: " + _desc_p);
                    else array_push(_fav, "Dedução confirmada: " + _desc_p);
                } else if (_pr.estado == "CONTRADITA") {
                    array_push(_contras, "Proposição contradita: " + _desc_p);
                } else {
                    array_push(_abertas, "Proposição inconclusiva: " + _desc_p);
                }
            }

            // Loop diffs que tocam evidencias da hipotese
            for (var k3 = 0; k3 < array_length(_h.evidencias); k3++) {
                var _diffs = nb_loop_diff_para_chave(_h.evidencias[k3]);
                for (var d = 0; d < array_length(_diffs); d++) {
                    array_push(_contras, ev_nome(_h.evidencias[k3]) + ": " + _diffs[d]);
                }
            }

            if (array_length(_fav) == 0) array_push(_fav, "Nenhuma evidência favorável registrada ainda.");
            if (array_length(_contras) == 0) array_push(_contras, "Nenhuma contradição registrada para esta hipótese.");

            var _concl = [];
            var _res_ac = dd_acusar_hipotese(_h);
            array_push(_concl, "Provas confirmadas: " + string(_provas) + " de " + string(_h.min_provas) + " necessárias.");
            array_push(_concl, _res_ac.msg);
            if (global.case1_done) {
                array_push(_concl, "Conclusão do Caso 1: alguém está repetindo esta cena.");
            }
            if (global.chase_done && !is_undefined(_h.suspeito)) {
                array_push(_abertas, "Nenhum suspeito da lista explicou o cachecol vermelho do encapuzado.");
            }
            if (is_undefined(_h.suspeito) && global.chase_done) {
                if (!global.scarf_found) array_push(_abertas, "Descobrir com João o detalhe do cachecol vermelho.");
                if (!variable_struct_exists(global.c2_found, "porta")) array_push(_abertas, "Examinar a porta reescrita na casa azul.");
                if (!variable_struct_exists(global.c2_found, "relogio")) array_push(_abertas, "Examinar o relógio reescrito na casa azul.");
            }
            if (array_length(_abertas) == 0) {
                array_push(_abertas, "Use o Mural [M] para cruzar mais pistas ou Teoria [T] para acusar.");
            }

            var _bkind = (_provas >= _h.min_provas && _contra_n == 0) ? "sage" : ((_contra_n > 0) ? "red" : "amber");
            var _btxt = string(_provas) + "/" + string(_h.min_provas);

            array_push(_recs, {
                id: "hip_" + string(_h.id),
                titulo: "H" + string(i + 1) + ": " + _h.afirma,
                subtitulo: string(_provas) + "/" + string(_h.min_provas) + " provas · " + string(_contra_n) + " contr.",
                badge: _btxt,
                badge_kind: _bkind,
                portrait: -1,
                secoes: [
                    { titulo: "EVIDÊNCIAS FAVORÁVEIS", itens: _fav },
                    { titulo: "CONTRADIÇÕES", itens: _contras },
                    { titulo: "CONCLUSÕES", itens: _concl },
                    { titulo: "QUESTÕES EM ABERTO", itens: _abertas }
                ]
            });
        }
    }

    // Entrada consolidada das proposicoes do mural
    var _props_txt = [];
    if (variable_global_exists("ev_props") && array_length(global.ev_props) > 0) {
        for (var p2 = 0; p2 < array_length(global.ev_props); p2++) {
            var _pr2 = global.ev_props[p2];
            array_push(_props_txt, ev_nome(_pr2.a) + " <-> " + ev_nome(_pr2.b)
                       + " [" + _pr2.tipo + "] — " + _pr2.estado + " (Loop " + string(_pr2.loop) + ")");
        }
    } else {
        array_push(_props_txt, "Nenhuma proposição registrada ainda. Combine pistas no Mural [M] ou na Jaqueta [I].");
    }
    var _ver_txt = [
        "Confirmadas: " + string(_v.confirmadas) + "   |   Contraditas: " + string(_v.contraditas),
        "Inconclusivas: " + string(_v.inconclusivas) + "   |   Anomalias: " + string(_v.anomalias),
        "Contradições entre loops: " + string(_v.contradicoes)
    ];
    array_push(_recs, {
        id: "ded_placar",
        titulo: "Placar e Proposições",
        subtitulo: string(array_length(global.ev_props)) + " proposição(ões) no mural",
        badge: string(_v.confirmadas) + " CONF",
        badge_kind: (_v.confirmadas > 0) ? "sage" : "amber",
        portrait: -1,
        secoes: [
            { titulo: "PLACAR ATUAL", itens: _ver_txt },
            { titulo: "PROPOSIÇÕES REGISTRADAS", itens: _props_txt },
            { titulo: "SISTEMAS INTEGRADOS", itens: ["Combine evidências no Mural [M] ou na Jaqueta [I] e acuse na tela de Teoria [T]."] }
        ]
    });

    return _recs;
}

function notebook_build() {
    nb_sync_discovered();
    global.nb_data = [
        nb_build_caso(),
        nb_build_testemunhas(),
        nb_build_pistas(),
        nb_build_locais(),
        nb_build_timeline(),
        nb_build_hipoteses()
    ];
    for (var t = 0; t < 6; t++) {
        var _n = array_length(global.nb_data[t]);
        if (_n == 0) {
            global.nb_sel[t] = 0;
            global.nb_list_scroll[t] = 0;
        } else {
            global.nb_sel[t] = clamp(global.nb_sel[t], 0, _n - 1);
            global.nb_list_scroll[t] = clamp(global.nb_list_scroll[t], 0, max(0, _n - 1));
        }
    }
}

function nb_clear_current_new() {
    var _recs = global.nb_data[global.nb_tab];
    if (array_length(_recs) == 0) return;
    var _idx = clamp(global.nb_sel[global.nb_tab], 0, array_length(_recs) - 1);
    nb_clear_new(global.nb_tab, _recs[_idx].id);
}

// ---------- controle ----------
function notebook_open() {
    draw_set_font(fnt_jogo_peq);
    notebook_build();
    global.nb_open = true;
    global.nb_anim = 0;
    global.nb_tab_anim = 0;
    global.nb_det_scroll = 0;
    sfx(snd_caderno_abrir);

    // Se houver novidade em alguma categoria, abre direto nela
    if (global.nb_last_tab >= 0 && global.nb_last_tab < 6 && nb_tab_has_new(global.nb_last_tab)) {
        global.nb_tab = global.nb_last_tab;
    } else {
        for (var t = 0; t < 6; t++) {
            if (nb_tab_has_new(t)) { global.nb_tab = t; break; }
        }
    }
    var _recs = global.nb_data[global.nb_tab];
    for (var i = 0; i < array_length(_recs); i++) {
        if (nb_is_new(global.nb_tab, _recs[i].id)) {
            global.nb_sel[global.nb_tab] = i;
            break;
        }
    }
    nb_clear_current_new();
    global.nb_seen = array_length(global.notebook);
    som_toca("snd_item");
}

function notebook_close() {
    global.nb_open = false;
    global.nb_dir = 0;
    if (variable_global_exists("notebook")) global.nb_seen = array_length(global.notebook);
    sfx(snd_caderno_fechar);
    som_toca("snd_clique_tonal");
}

function nb_set_tab(_t) {
    var _nt = (_t + 6) mod 6;
    if (_nt == global.nb_tab) return;
    global.nb_tab = _nt;
    global.nb_tab_anim = 0;
    global.nb_det_scroll = 0;
    nb_clear_current_new();
    som_toca("snd_clique");
}

function nb_move_sel(_delta) {
    var _recs = global.nb_data[global.nb_tab];
    var _n = array_length(_recs);
    if (_n <= 0) return;
    var _cur = clamp(global.nb_sel[global.nb_tab], 0, _n - 1);
    var _nxt = clamp(_cur + _delta, 0, _n - 1);
    if (_nxt != _cur) {
        global.nb_sel[global.nb_tab] = _nxt;
        global.nb_det_scroll = 0;
        global.nb_tab_anim = 0.35;
        nb_clear_current_new();
        som_toca("snd_clique");
    }
}

function nb_tab_rect(_i) {
    var _x0 = NB_PANEL_X + 20 + _i * 184;
    return [_x0, NB_PANEL_Y + 18, _x0 + 178, NB_PANEL_Y + 56];
}

function nb_tl_filter_rect() {
    return [NB_LIST_X + NB_LIST_W - 146, NB_LIST_Y + 4, NB_LIST_X + NB_LIST_W - 6, NB_LIST_Y + 26];
}

function notebook_step() {
    if (global.nb_anim < 1) global.nb_anim = min(1, global.nb_anim + 0.14);
    if (global.nb_tab_anim < 1) global.nb_tab_anim = min(1, global.nb_tab_anim + 0.16);

    if (keyboard_check_pressed(vk_tab) || keyboard_check_pressed(vk_escape)) {
        notebook_close();
        return;
    }

    // Atalhos 1..6 para categorias
    for (var k = 0; k < 6; k++) {
        if (keyboard_check_pressed(ord(string(k + 1)))) {
            nb_set_tab(k);
            return;
        }
    }

    if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))) nb_set_tab(global.nb_tab + 1);
    if (keyboard_check_pressed(vk_left)  || keyboard_check_pressed(ord("A"))) nb_set_tab(global.nb_tab - 1);
    if (keyboard_check_pressed(vk_down)  || keyboard_check_pressed(ord("S"))) nb_move_sel(1);
    if (keyboard_check_pressed(vk_up)    || keyboard_check_pressed(ord("W"))) nb_move_sel(-1);

    // Filtro da Linha do Tempo (tecla F)
    if (global.nb_tab == 4 && keyboard_check_pressed(ord("F"))) {
        global.nb_tl_filter = (global.nb_tl_filter + 1) mod 4;
        notebook_build();
        global.nb_det_scroll = 0;
        som_toca("snd_selecao");
    }

    // Rolagem do painel de detalhes (PgUp / PgDn)
    if (keyboard_check_pressed(vk_pagedown)) global.nb_det_scroll = min(global.nb_det_max_scroll, global.nb_det_scroll + 80);
    if (keyboard_check_pressed(vk_pageup))   global.nb_det_scroll = max(0, global.nb_det_scroll - 80);

    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);

    // Roda do mouse: rola a lista ou o painel de detalhes dependendo de onde o cursor esta
    var _wheel = mouse_wheel_down() - mouse_wheel_up();
    if (_wheel != 0) {
        if (_gx >= NB_DET_X && _gx <= NB_DET_X + NB_DET_W && _gy >= NB_DET_Y && _gy <= NB_DET_Y + NB_DET_H) {
            global.nb_det_scroll = clamp(global.nb_det_scroll + _wheel * 42, 0, global.nb_det_max_scroll);
        } else {
            nb_move_sel(_wheel);
        }
    }

    // Cliques do mouse
    if (mouse_check_button_pressed(mb_left)) {
        // Fora do caderno fecha
        if (_gx < NB_PANEL_X || _gx > NB_PANEL_X + NB_PANEL_W || _gy < NB_PANEL_Y || _gy > NB_PANEL_Y + NB_PANEL_H) {
            notebook_close();
            return;
        }
        // Abas superiores
        for (var t = 0; t < 6; t++) {
            var _tr = nb_tab_rect(t);
            if (_gx >= _tr[0] && _gx <= _tr[2] && _gy >= _tr[1] && _gy <= _tr[3]) {
                nb_set_tab(t);
                return;
            }
        }
        // Filtro da Linha do Tempo
        if (global.nb_tab == 4) {
            var _fr = nb_tl_filter_rect();
            if (_gx >= _fr[0] && _gx <= _fr[2] && _gy >= _fr[1] && _gy <= _fr[3]) {
                global.nb_tl_filter = (global.nb_tl_filter + 1) mod 4;
                notebook_build();
                global.nb_det_scroll = 0;
                som_toca("snd_selecao");
                return;
            }
        }
        // Lista de registros (esquerda)
        var _recs = global.nb_data[global.nb_tab];
        var _list_y0 = NB_LIST_Y + 34;
        var _row_h = 52;
        var _max_vis = floor((NB_LIST_H - 36) / _row_h);
        var _scroll = global.nb_list_scroll[global.nb_tab];
        for (var v = 0; v < _max_vis; v++) {
            var _idx = _scroll + v;
            if (_idx >= array_length(_recs)) break;
            var _ry0 = _list_y0 + v * _row_h;
            var _ry1 = _ry0 + _row_h - 4;
            if (_gx >= NB_LIST_X && _gx <= NB_LIST_X + NB_LIST_W && _gy >= _ry0 && _gy <= _ry1) {
                if (global.nb_sel[global.nb_tab] != _idx) {
                    global.nb_sel[global.nb_tab] = _idx;
                    global.nb_det_scroll = 0;
                    global.nb_tab_anim = 0.35;
                    nb_clear_current_new();
                    som_toca("snd_clique");
                }
                return;
            }
        }
    }
}

// ---------- desenho ----------
function nb_badge_colors(_kind) {
    if (_kind == "sage") return { bg: make_color_rgb(76, 100, 68),  fg: make_color_rgb(240, 234, 214) };
    if (_kind == "red")  return { bg: make_color_rgb(152, 52, 48),  fg: make_color_rgb(245, 234, 224) };
    return { bg: make_color_rgb(186, 110, 40), fg: make_color_rgb(248, 238, 216) };
}

function notebook_draw() {
    gpu_set_texfilter(false);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    var _ease = 1 - power(1 - global.nb_anim, 3);
    var _slide = round((1 - _ease) * 34);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);

    // Paleta: papel envelhecido moderado, creme, ambar, marrom e grafite
    var _backdrop  = make_color_rgb(14, 13, 12);
    var _leather   = make_color_rgb(56, 40, 32);
    var _leather_d = make_color_rgb(34, 24, 20);
    var _graphite  = make_color_rgb(38, 36, 38);
    var _ink       = make_color_rgb(32, 28, 26);
    var _muted     = make_color_rgb(98, 82, 70);
    var _paper     = make_color_rgb(235, 222, 198);
    var _paper_alt = make_color_rgb(223, 208, 178);
    var _paper_hi  = make_color_rgb(244, 234, 212);
    var _rule      = make_color_rgb(206, 189, 158);
    var _spine     = make_color_rgb(168, 148, 118);
    var _amber     = make_color_rgb(204, 124, 42);
    var _amber_hdr = make_color_rgb(154, 78, 28);
    var _brass     = make_color_rgb(206, 158, 82);
    var _cream     = make_color_rgb(241, 234, 216);

    // Fundo escurecido
    draw_set_alpha(0.72 * _ease);
    draw_set_color(_backdrop);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(_ease);

    var _px = NB_PANEL_X;
    var _py = NB_PANEL_Y + _slide;
    var _pw = NB_PANEL_W;
    var _ph = NB_PANEL_H;

    // Capa de couro marrom com cantoneiras ambar/latao
    draw_set_color(_leather_d);
    draw_rectangle(_px - 4, _py - 4, _px + _pw + 4, _py + _ph + 4, false);
    draw_set_color(_leather);
    draw_rectangle(_px, _py, _px + _pw, _py + _ph, false);
    draw_set_color(_brass);
    draw_rectangle(_px + 2, _py + 2, _px + 20, _py + 8, false);
    draw_rectangle(_px + 2, _py + 2, _px + 8, _py + 20, false);
    draw_rectangle(_px + _pw - 20, _py + 2, _px + _pw - 2, _py + 8, false);
    draw_rectangle(_px + _pw - 8, _py + 2, _px + _pw - 2, _py + 20, false);
    draw_rectangle(_px + 2, _py + _ph - 8, _px + 20, _py + _ph - 2, false);
    draw_rectangle(_px + _pw - 20, _py + _ph - 8, _px + _pw - 2, _py + _ph - 2, false);

    // Abas de categorias no topo
    var _tab_names = ["1 Caso", "2 Testemunhas", "3 Pistas", "4 Locais", "5 Linha do Tempo", "6 Hipóteses"];
    draw_set_font(fnt_jogo_peq);
    for (var t = 0; t < 6; t++) {
        var _tr = nb_tab_rect(t);
        var _ty0 = _tr[1] + _slide;
        var _ty1 = _tr[3] + _slide;
        var _active = (t == global.nb_tab);
        var _hover = (_gx >= _tr[0] && _gx <= _tr[2] && _gy >= _ty0 && _gy <= _ty1);
        draw_set_color(_active ? _paper : (_hover ? make_color_rgb(78, 58, 48) : _graphite));
        draw_rectangle(_tr[0], _ty0, _tr[2], _ty1 + (_active ? 6 : 0), false);
        if (_active) {
            draw_set_color(_amber);
            draw_rectangle(_tr[0], _ty0, _tr[2], _ty0 + 4, false);
        } else {
            draw_set_color(_leather_d);
            draw_rectangle(_tr[0], _ty0, _tr[2], _ty1, true);
        }
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_color(_active ? _ink : _cream);
        draw_text((_tr[0] + _tr[2]) * 0.5, (_ty0 + _ty1) * 0.5 + 1, _tab_names[t]);
        if (nb_tab_has_new(t)) {
            draw_set_color(_amber);
            draw_circle(_tr[2] - 10, _ty0 + 10, 4, false);
        }
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // Miolo de papel envelhecido (pagina esquerda + lombada + pagina direita)
    var _inner_x = _px + 14;
    var _inner_y = _py + 56;
    var _inner_w = _pw - 28;
    var _inner_h = _ph - 96;
    draw_set_color(_paper);
    draw_rectangle(_inner_x, _inner_y, _inner_x + _inner_w, _inner_y + _inner_h, false);
    draw_set_color(_paper_alt);
    draw_rectangle(_inner_x, _inner_y, NB_LIST_X + NB_LIST_W + 10, _inner_y + _inner_h, false);

    // Pauta discreta na pagina direita
    draw_set_color(_rule);
    for (var ry = _inner_y + 38; ry < _inner_y + _inner_h - 12; ry += 24) {
        draw_line(NB_DET_X - 4, ry, _inner_x + _inner_w - 14, ry);
    }

    // Lombada central discreta
    var _spine_x = NB_LIST_X + NB_LIST_W + 12;
    draw_set_color(_spine);
    draw_rectangle(_spine_x, _inner_y, _spine_x + 5, _inner_y + _inner_h, false);
    draw_set_color(_rule);
    draw_rectangle(_spine_x + 5, _inner_y, _spine_x + 8, _inner_y + _inner_h, false);

    // ----- COLUNA ESQUERDA: LISTA DE REGISTROS -----
    var _recs = global.nb_data[global.nb_tab];
    var _count = array_length(_recs);
    var _cat_titles = ["RESUMO DO CASO", "TESTEMUNHAS", "PISTAS E EVIDÊNCIAS", "LOCAIS", "LINHA DO TEMPO", "HIPÓTESES E DEDUÇÕES"];

    draw_set_font(fnt_jogo_peq);
    draw_set_color(_amber_hdr);
    draw_text(NB_LIST_X, NB_LIST_Y + _slide + 4, _cat_titles[global.nb_tab] + " (" + string(_count) + ")");

    // Filtro rapido na aba Linha do Tempo
    if (global.nb_tab == 4) {
        var _flabels = ["Filtro: Todos", "Filtro: Fatos", "Filtro: Incertos", "Filtro: Relatos"];
        var _fr = nb_tl_filter_rect();
        var _fover = (_gx >= _fr[0] && _gx <= _fr[2] && _gy >= _fr[1] + _slide && _gy <= _fr[3] + _slide);
        draw_set_color(_fover ? _amber : _graphite);
        draw_rectangle(_fr[0], _fr[1] + _slide, _fr[2], _fr[3] + _slide, false);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_color(_cream);
        draw_text((_fr[0] + _fr[2]) * 0.5, (_fr[1] + _fr[3]) * 0.5 + _slide, _flabels[global.nb_tl_filter]);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }

    draw_set_color(_spine);
    draw_rectangle(NB_LIST_X, NB_LIST_Y + _slide + 26, NB_LIST_X + NB_LIST_W, NB_LIST_Y + _slide + 27, false);

    if (_count == 0) {
        var _empty_msgs = [
            "Ainda não há anotações de caso ou ciclos registrados.",
            "Nenhuma testemunha foi entrevistada ainda.\nConverse com os moradores na praça [E] ou examine a casa.",
            "Nenhuma pista registrada ainda.\nExamine os detalhes dentro da casa azul ou pela praça.",
            "Nenhum local investigado ainda.",
            "Nenhum acontecimento registrado para este filtro.",
            "Nenhuma hipótese disponível ainda."
        ];
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_muted);
        draw_text_ext(NB_LIST_X + 6, NB_LIST_Y + _slide + 48, _empty_msgs[global.nb_tab], 20, NB_LIST_W - 12);
    } else {
        var _sel_idx = clamp(global.nb_sel[global.nb_tab], 0, _count - 1);
        var _row_h = 52;
        var _max_vis = floor((NB_LIST_H - 36) / _row_h);
        var _scroll = global.nb_list_scroll[global.nb_tab];
        if (_sel_idx < _scroll) _scroll = _sel_idx;
        if (_sel_idx >= _scroll + _max_vis) _scroll = _sel_idx - _max_vis + 1;
        _scroll = clamp(_scroll, 0, max(0, _count - _max_vis));
        global.nb_list_scroll[global.nb_tab] = _scroll;

        var _list_y0 = NB_LIST_Y + _slide + 34;
        for (var v = 0; v < _max_vis; v++) {
            var _idx = _scroll + v;
            if (_idx >= _count) break;
            var _rec = _recs[_idx];
            var _ry0 = _list_y0 + v * _row_h;
            var _ry1 = _ry0 + _row_h - 4;
            var _is_sel = (_idx == _sel_idx);
            var _is_over = (_gx >= NB_LIST_X && _gx <= NB_LIST_X + NB_LIST_W && _gy >= _ry0 && _gy <= _ry1);

            draw_set_color(_is_sel ? _paper_hi : (_is_over ? _paper : make_color_rgb(229, 215, 187)));
            draw_rectangle(NB_LIST_X, _ry0, NB_LIST_X + NB_LIST_W, _ry1, false);
            draw_set_color(_is_sel ? _amber : _rule);
            draw_rectangle(NB_LIST_X, _ry0, NB_LIST_X + NB_LIST_W, _ry1, true);
            if (_is_sel) {
                draw_set_color(_amber);
                draw_rectangle(NB_LIST_X, _ry0, NB_LIST_X + 5, _ry1, false);
            }

            // Badge compacto a direita
            var _bc = nb_badge_colors(_rec.badge_kind);
            var _bw = max(58, string_width(_rec.badge) + 12);
            var _bx0 = NB_LIST_X + NB_LIST_W - _bw - 8;
            draw_set_color(_bc.bg);
            draw_rectangle(_bx0, _ry0 + 6, _bx0 + _bw, _ry0 + 22, false);
            draw_set_halign(fa_center);
            draw_set_valign(fa_middle);
            draw_set_color(_bc.fg);
            draw_text(_bx0 + _bw * 0.5, _ry0 + 14, _rec.badge);
            draw_set_halign(fa_left);
            draw_set_valign(fa_top);

            var _title_x = NB_LIST_X + 12;
            if (nb_is_new(global.nb_tab, _rec.id)) {
                draw_set_color(_amber);
                draw_circle(_title_x + 3, _ry0 + 14, 3, false);
                _title_x += 12;
            }
            draw_set_color(_ink);
            draw_text(_title_x, _ry0 + 6, nb_text_fit(_rec.titulo, _bx0 - _title_x - 8));
            draw_set_color(_muted);
            draw_text(NB_LIST_X + 12, _ry0 + 26, nb_text_fit(_rec.subtitulo, NB_LIST_W - 24));
        }

        if (_count > _max_vis) {
            draw_set_color(_muted);
            draw_set_halign(fa_right);
            draw_text(NB_LIST_X + NB_LIST_W - 4, NB_LIST_Y + _slide + NB_LIST_H - 14,
                      string(_scroll + 1) + "-" + string(min(_count, _scroll + _max_vis)) + " de " + string(_count));
            draw_set_halign(fa_left);
        }
    }

    // ----- COLUNA DIREITA: PAINEL DE DETALHES -----
    var _tab_ease = 1 - power(1 - global.nb_tab_anim, 2);
    var _det_alpha = _ease * _tab_ease;
    draw_set_alpha(_det_alpha);

    if (_count == 0) {
        draw_set_font(fnt_jogo);
        draw_set_color(_muted);
        draw_text(NB_DET_X + 16, NB_DET_Y + _slide + 28, "Nenhum registro selecionado");
        draw_set_font(fnt_jogo_peq);
        draw_text_ext(NB_DET_X + 16, NB_DET_Y + _slide + 64,
                      "Quando Lazaros descobrir pistas, ouvir testemunhas ou registrar eventos, os detalhes aparecerão aqui.",
                      22, NB_DET_W - 32);
    } else {
        var _sel_rec = _recs[clamp(global.nb_sel[global.nb_tab], 0, _count - 1)];
        var _dx = NB_DET_X;
        var _dy = NB_DET_Y + _slide;
        var _has_port = (_sel_rec.portrait != -1);
        var _hdr_w = _has_port ? (NB_DET_W - 112) : NB_DET_W;

        // Retrato (quando existir)
        if (_has_port) {
            var _prx = _dx + NB_DET_W - 96;
            var _pry = _dy + 4;
            draw_set_color(_leather);
            draw_rectangle(_prx - 4, _pry - 4, _prx + 88, _pry + 88, false);
            draw_set_color(_paper_alt);
            draw_rectangle(_prx, _pry, _prx + 84, _pry + 84, false);
            draw_sprite_stretched_ext(_sel_rec.portrait, 0, _prx, _pry, 84, 84, c_white, _det_alpha);
            draw_set_color(_amber);
            draw_rectangle(_prx - 4, _pry - 4, _prx + 88, _pry + 88, true);
        }

        // Cabecalho do registro
        draw_set_font(fnt_jogo);
        draw_set_color(_ink);
        draw_text(_dx, _dy + 2, nb_text_fit(_sel_rec.titulo, _hdr_w - 8));

        draw_set_font(fnt_jogo_peq);
        var _bc2 = nb_badge_colors(_sel_rec.badge_kind);
        var _bw2 = max(66, string_width(_sel_rec.badge) + 14);
        draw_set_color(_bc2.bg);
        draw_rectangle(_dx, _dy + 34, _dx + _bw2, _dy + 52, false);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_set_color(_bc2.fg);
        draw_text(_dx + _bw2 * 0.5, _dy + 43, _sel_rec.badge);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);

        draw_set_color(_muted);
        draw_text(_dx + _bw2 + 10, _dy + 35, nb_text_fit(_sel_rec.subtitulo, _hdr_w - _bw2 - 16));

        var _body_top = _dy + (_has_port ? 100 : 66);
        draw_set_color(_amber);
        draw_rectangle(_dx, _body_top - 8, _dx + NB_DET_W - 10, _body_top - 6, false);

        // Montar todas as linhas renderizaveis para rolagem limpa sem estourar o painel
        var _render_lines = [];
        var _wrap_w = NB_DET_W - 28;
        draw_set_font(fnt_jogo_peq);
        for (var s = 0; s < array_length(_sel_rec.secoes); s++) {
            var _sec = _sel_rec.secoes[s];
            array_push(_render_lines, { txt: _sec.titulo, kind: 1, h: 24 });
            for (var it = 0; it < array_length(_sec.itens); it++) {
                var _raw = _sec.itens[it];
                var _prefix = (array_length(_sec.itens) > 1) ? "- " : "";
                var _wrapped = notebook_wrap(_prefix + _raw, _wrap_w - 8);
                for (var wl = 0; wl < array_length(_wrapped); wl++) {
                    array_push(_render_lines, { txt: _wrapped[wl], kind: 0, h: 20 });
                }
            }
            array_push(_render_lines, { txt: "", kind: 2, h: 10 });
        }

        var _total_h = 0;
        for (var rl = 0; rl < array_length(_render_lines); rl++) _total_h += _render_lines[rl].h;
        var _view_h = (_dy + NB_DET_H) - _body_top;
        global.nb_det_max_scroll = max(0, _total_h - _view_h);
        global.nb_det_scroll = clamp(global.nb_det_scroll, 0, global.nb_det_max_scroll);

        var _cur_y = _body_top - global.nb_det_scroll;
        for (var rl2 = 0; rl2 < array_length(_render_lines); rl2++) {
            var _ln = _render_lines[rl2];
            var _next_y = _cur_y + _ln.h;
            if (_next_y > _body_top && _cur_y + 16 <= _dy + NB_DET_H) {
                if (_ln.kind == 1) {
                    draw_set_color(_amber_hdr);
                    draw_rectangle(_dx, _cur_y + 4, _dx + 4, _cur_y + 18, false);
                    draw_text(_dx + 10, _cur_y + 2, _ln.txt);
                } else if (_ln.kind == 0) {
                    draw_set_color(_ink);
                    draw_text(_dx + 8, _cur_y, _ln.txt);
                }
            }
            _cur_y = _next_y;
        }

        // Barra discreta de rolagem no painel de detalhes
        if (global.nb_det_max_scroll > 0) {
            var _sb_x = _dx + NB_DET_W - 6;
            var _sb_h = max(24, _view_h * (_view_h / max(1, _total_h)));
            var _sb_y = _body_top + (global.nb_det_scroll / global.nb_det_max_scroll) * (_view_h - _sb_h);
            draw_set_color(_rule);
            draw_rectangle(_sb_x, _body_top, _sb_x + 4, _dy + NB_DET_H, false);
            draw_set_color(_amber);
            draw_rectangle(_sb_x, _sb_y, _sb_x + 4, _sb_y + _sb_h, false);
        }
    }

    // Rodape de navegacao
    draw_set_alpha(_ease);
    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_center);
    draw_set_color(_cream);
    var _hint_tl = (global.nb_tab == 4) ? "   [F] Filtro" : "";
    draw_text(639, _py + _ph - 26,
              "[1-6 / A-D] Categoria   [W/S] Registro   [Roda / PgUp-Dn] Rolar" + _hint_tl + "   [Tab / Esc] Fechar");
    draw_set_halign(fa_left);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Icone de caderno fechado (usado no botao dentro da casa)
function notebook_icon(_x, _y, _s) {
    var _parts = [
        [0, 0, 24, 30, make_color_rgb(34, 24, 20)],
        [1, 1, 23, 29, make_color_rgb(78, 56, 44)],
        [4, 1, 5, 29, make_color_rgb(56, 40, 32)],
        [23, 3, 26, 28, make_color_rgb(235, 222, 198)],
        [19, 1, 23, 5, make_color_rgb(206, 158, 82)],
        [19, 25, 23, 29, make_color_rgb(206, 158, 82)],
        [9, 8, 19, 13, make_color_rgb(235, 222, 198)],
        [14, 29, 17, 35, make_color_rgb(164, 62, 48)]
    ];
    for (var i = 0; i < array_length(_parts); i++) {
        var _r = _parts[i];
        draw_set_color(_r[4]);
        draw_rectangle(_x + _r[0] * _s, _y + _r[1] * _s, _x + _r[2] * _s - 1, _y + _r[3] * _s - 1, false);
    }
}
