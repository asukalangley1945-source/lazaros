// ===== scr_notebook: caderno em pixel art com páginas que viram =====
// Tab abre e fecha. Setas / A / D ou clique nas páginas para virar. Esc fecha.
// Quem chama: obj_clock (Create: notebook_init, Step: notebook_step, Draw GUI: notebook_draw).

#macro NB_S 4        // tamanho do "pixel" do livro na tela
#macro NB_OX 99      // posição do livro na GUI (1278x720)
#macro NB_OY 30
#macro NB_BW 270     // tamanho do livro em pixels da arte
#macro NB_BH 165
#macro NB_MID 135    // lombada (x)
#macro NB_PW 120     // largura de uma página
#macro NB_TY 22      // topo da área de texto
#macro NB_TW 224     // surface do texto (ampliado 2x = 112x106 pixels da arte)
#macro NB_TH 212
#macro NB_FRAMES 22  // duração da virada de página
#macro NB_MINPAG 8   // o caderno sempre tem pelo menos estas páginas

function notebook_init() {
    global.nb_open = false;
    global.nb_spread = 0;     // par de páginas visível
    global.nb_dir = 0;        // 0 = parado, 1 = virando para frente, -1 = para trás
    global.nb_t = 0;
    global.nb_anim = 0;       // animação de abrir (0 a 1)
    global.nb_seen = 0;       // quantas anotações já foram vistas
    global.nb_pages = [];
    global.nb_last_page = 0;  // página da anotação mais recente
    global.nb_book = -1;      // surfaces
    global.nb_leaf = -1;
    global.nb_txt = [-1, -1, -1];
}

// ---------- M8: bilhetes do detetive ----------
// global.nb_notes (MEMORIA): [{ id, x, y, loop, texto, lido }].
// O Lazaros deixa bilhetes para si mesmo na praca; ao passar e apertar E, o
// texto entra no caderno. lp_novo remonta os bilhetes para o loop novo.
function nb_notes_init() {
    global.nb_notes = [];
}

// Pontos do mapa (pixels) onde os bilhetes aparecem. Todos em tiles livres e
// alcancaveis da praca (fonte, poco e banco).
function nb_note_slots() {
    return [
        [ 38 * 16 + 8, 23 * 16 + 15 ],   // perto da fonte
        [ 24 * 16 + 8, 17 * 16 + 15 ],   // perto do poco
        [ 46 * 16 + 8, 15 * 16 + 15 ]    // perto do banco
    ];
}

// Texto do bilhete _i no loop _loop. Muda com o loop e com o que ele ja sabe.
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

// Remonta os bilhetes do loop (no Create e em lp_novo). Quem ja foi lido neste
// mesmo loop continua marcado como lido.
function nb_notes_monta(_loop = -1) {
    if (_loop < 0) _loop = global.loop;
    if (!variable_global_exists("nb_notes")) global.nb_notes = [];
    var _lidos = {};
    for (var i = 0; i < array_length(global.nb_notes); i++) {
        var _n = global.nb_notes[i];
        if (_n.loop == _loop) _lidos[$ _n.id] = true;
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

// Indice do bilhete perto de (_x,_y), ou -1
function nb_note_proximo(_x, _y) {
    if (!variable_global_exists("nb_notes")) return -1;
    for (var i = 0; i < array_length(global.nb_notes); i++) {
        var _n = global.nb_notes[i];
        if (point_distance(_x, _y, _n.x, _n.y) < 24) return i;
    }
    return -1;
}

// Entrega o bilhete ao caderno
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
    array_push(global.notebook, _n.texto);
    global.msg = "BILHETE: " + _n.texto;
    global.msg_timer = 300;
    som_toca_varios(["snd_item", "snd_item_metalico"]);
}

// Desenha os bilhetes no chao (mundo). Nao e mais chamado: a pedido do usuario
// o papel saiu do chao, e a leitura por proximidade (E) continuou. Para voltar
// o papel, chame nb_desenha() no Draw do obj_background.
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

// ---------- conteúdo ----------
function notebook_title(_text, _n) {
    if (string_pos("BILHETE", _text) > 0) return "Bilhete do Lazaros";
    if (_text == global.int_neighbor) return "Depoimento";
    if (_text == global.c2_texts.relogio) return "O relógio mudou";
    if (_text == global.c2_texts.porta)   return "O fio vermelho";
    if (_text == global.c2_texts.xicara)  return "A xícara sumiu";
    if (_text == global.c2_texts.chao)    return "O chão mudou";
    var _tag = string_pos(" (testemunha):", _text);
    if (_tag > 0) return "Depoimento: " + string_copy(_text, 1, _tag - 1);
    var _keys = ["corpo", "janela", "relogio", "porta", "xicara", "chao"];
    var _names = ["O corpo", "A janela", "O relógio", "A porta", "A xícara", "O chão"];
    for (var i = 0; i < array_length(global.int_clues); i++) {
        if (global.int_clues[i].text == _text) {
            for (var k = 0; k < array_length(_keys); k++) {
                if (_keys[k] == global.int_clues[i].key) return _names[k];
            }
        }
    }
    return "Anotação " + string(_n);
}

function notebook_is_testimony(_text) {
    return string_pos("(testemunha):", _text) > 0
        || (variable_global_exists("int_neighbor") && _text == global.int_neighbor);
}

// Quebra o texto em linhas que cabem na largura da página
function notebook_wrap(_text, _w) {
    var _lines = [];
    var _line = "";
    var _word = "";
    var _len = string_length(_text);
    for (var i = 1; i <= _len + 1; i++) {
        var _ch = (i <= _len) ? string_char_at(_text, i) : " ";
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

function notebook_line_h() {
    return max(16, string_height("Ág"));
}

// Linhas de texto por página (a última fica para o número da página)
function notebook_rows() {
    return floor(NB_TH / notebook_line_h()) - 1;
}

// Monta as páginas. Cada página é uma lista de linhas { s: texto, k: tipo }
function notebook_build() {
    var _rows = notebook_rows();
    var _first = [
        { s: "", k: 0 },
        { s: "CADERNO", k: 2 },
        { s: "do detetive Lazaros", k: 2 },
        { s: "", k: 0 },
        { s: global.chase_done ? "Caso 2: A sala reescrita" : "Caso 1: A sala limpa", k: 1 },
        { s: "", k: 0 },
        { s: global.chase_done
            ? "Mudancas: " + string(global.c2_count) + " de " + string(global.c2_total)
            : "Pistas: " + string(global.clues_found) + " de " + string(global.total_clues), k: 0 },
        { s: global.chase_done
            ? (global.case2_done ? "Caso 2: resolvido" : "Revisao: em andamento")
            : (global.int_talked ? "Vizinha: ouvida" : "Vizinha: ainda nao ouvida"), k: 0 },
        { s: "Contradicoes entre loops: " + string(lp_diff().total), k: 0 },
        { s: "Mural: tecla M   Confrontar: Q", k: 0 }
    ];
    var _pages = [_first];
    var _cur = [];
    global.nb_last_page = 0;

    // Visao atual do caso, derivada dos mesmos contadores e evidencias usados
    // pela casa e pela jaqueta; as perguntas vêm das proposicoes nao resolvidas.
    var _overview = [];
    var _objetivos = [];
    if (global.chase_done) {
        if (global.case2_done) {
            array_push(_objetivos, "Caso 2 resolvido neste loop.");
        } else {
            array_push(_objetivos, "Examinar as mudancas na casa: "
                + string(global.c2_count) + " de " + string(global.c2_total) + ".");
            if (global.c2_count >= global.c2_total) {
                array_push(_objetivos, "Fechar o caso na casa.");
            }
        }
    } else if (global.case1_done) {
        array_push(_objetivos, "Caso 1 resolvido.");
    } else {
        array_push(_objetivos, "Pistas da casa: " + string(global.clues_found)
            + " de " + string(global.total_clues) + ".");
        array_push(_objetivos, global.int_talked
            ? "Relato da vizinha: anotado."
            : "Falar com a vizinha apos encontrar 3 pistas.");
        if (global.clues_found >= global.total_clues && global.int_talked) {
            array_push(_objetivos, "Fechar o caso na casa.");
        }
    }

    array_push(_overview, { s: "OBJETIVOS", k: 1 });
    for (var g = 0; g < array_length(_objetivos); g++) {
        var _obj_lines = notebook_wrap(_objetivos[g], NB_TW - 16);
        for (var ol = 0; ol < array_length(_obj_lines); ol++) {
            array_push(_overview, { s: _obj_lines[ol], k: 0 });
        }
    }

    var _found = inventory_evidence_list();
    array_push(_overview, { s: "PISTAS NA JAQUETA", k: 1 });
    if (array_length(_found) == 0) {
        array_push(_overview, { s: "Nenhuma pista disponivel agora.", k: 0 });
    } else {
        for (var e = 0; e < array_length(_found); e++) {
            var _e = global.ev[$ _found[e]];
            var _memoria = (_e.loop >= 0 && _e.loop < global.loop) ? "MEMORIA: " : "";
            var _clue_lines = notebook_wrap(_memoria + _e.nome, NB_TW - 16);
            for (var cl = 0; cl < array_length(_clue_lines); cl++) {
                array_push(_overview, { s: _clue_lines[cl], k: 0 });
            }
        }
    }

    array_push(_overview, { s: "PERGUNTAS EM ABERTO", k: 1 });
    var _pendentes = 0;
    if (!global.chase_done && !global.case1_done) {
        array_push(_overview, { s: "O que explica essa cena?", k: 0 });
        _pendentes++;
    }
    for (var p = 0; p < array_length(global.ev_props); p++) {
        var _prop = global.ev_props[p];
        if (_prop.estado == "CONFIRMADA") continue;
        var _pergunta = (_prop.estado == "CONTRADITA")
            ? "Relacao entre " + ev_nome(_prop.a) + " e " + ev_nome(_prop.b)
                + ": proposta contradita, sem confirmacao."
            : "Relacao entre " + ev_nome(_prop.a) + " e " + ev_nome(_prop.b)
                + ": inconclusiva.";
        var _prop_lines = notebook_wrap(_pergunta, NB_TW - 16);
        for (var pl = 0; pl < array_length(_prop_lines); pl++) {
            array_push(_overview, { s: _prop_lines[pl], k: 0 });
        }
        _pendentes++;
    }
    if (_pendentes == 0) {
        array_push(_overview, {
            s: (array_length(global.ev_props) == 0)
                ? "Combine pistas no mural (M) para registrar uma pergunta."
                : "Nenhuma proposicao pendente.",
            k: 0
        });
    }

    var _overview_page = [];
    for (var o = 0; o < array_length(_overview); o++) {
        if (array_length(_overview_page) >= _rows) {
            array_push(_pages, _overview_page);
            _overview_page = [];
        }
        array_push(_overview_page, _overview[o]);
    }
    if (array_length(_overview_page) > 0) array_push(_pages, _overview_page);

    // Depoimentos ja anotados ficam agrupados aqui e nao se perdem entre loops.
    var _witness_start_page = array_length(_pages);
    var _witness_count = 0;
    var _witness_page = [{ s: "DEPOIMENTOS", k: 1 }];
    for (var w = 0; w < array_length(global.notebook); w++) {
        var _statement = global.notebook[w];
        if (!notebook_is_testimony(_statement)) continue;
        _witness_count++;
        var _tag = string_pos(" (testemunha):", _statement);
        var _title = (_tag > 0)
            ? "Depoimento: " + string_copy(_statement, 1, _tag - 1)
            : notebook_title(_statement, w + 1);
        var _body = (_tag > 0)
            ? string_copy(_statement, _tag + string_length(" (testemunha): "), string_length(_statement))
            : _statement;
        var _statement_lines = notebook_wrap(_body, NB_TW - 20);
        var _entry_rows = 1 + array_length(_statement_lines) + 1;
        if (array_length(_witness_page) > 1 && array_length(_witness_page) + _entry_rows > _rows) {
            array_push(_pages, _witness_page);
            _witness_page = [{ s: "DEPOIMENTOS (CONT.)", k: 1 }];
        }
        array_push(_witness_page, { s: _title, k: 1 });
        for (var wl = 0; wl < array_length(_statement_lines); wl++) {
            if (array_length(_witness_page) >= _rows) {
                array_push(_pages, _witness_page);
                _witness_page = [{ s: "DEPOIMENTOS (CONT.)", k: 1 }];
            }
            array_push(_witness_page, { s: _statement_lines[wl], k: 3 });
        }
        if (array_length(_witness_page) < _rows) {
            array_push(_witness_page, { s: "", k: 0 });
        }
    }
    if (_witness_count == 0) {
        array_push(_witness_page, { s: "Nenhum depoimento registrado.", k: 0 });
    }
    if (array_length(_witness_page) > 0) array_push(_pages, _witness_page);

    // M1 — caderno de loops: uma secao por ciclo vivido (MEMORIA).
    // Fica depois da capa e do resumo atual do caso.
    // As linhas sao quebradas (notebook_wrap) e a secao e paginada como as
    // anotacoes, para nao estourar a pagina.
    if (variable_global_exists("nb_loops")) {
        var _sec = [];
        for (var L = 0; L < array_length(global.nb_loops); L++) {
            var _lp = global.nb_loops[L];
            array_push(_sec, { s: "LOOP " + string(_lp.loop), k: 1 });
            var _r = notebook_wrap(_lp.resumo, NB_TW - 16);
            for (var r = 0; r < array_length(_r); r++) array_push(_sec, { s: _r[r], k: 0 });
            for (var m = 0; m < array_length(_lp.mudancas); m++) {
                var _mud = _lp.mudancas[m];
                var _txt = ev_nome(_mud.chave) + ": " + _mud.antes + "  ->  " + _mud.agora;
                var _w = notebook_wrap(_txt, NB_TW - 16);
                for (var k2 = 0; k2 < array_length(_w); k2++) array_push(_sec, { s: _w[k2], k: 0 });
            }
            array_push(_sec, { s: "", k: 0 });
        }
        var _pg = [];
        for (var s2 = 0; s2 < array_length(_sec); s2++) {
            if (array_length(_pg) >= _rows) { array_push(_pages, _pg); _pg = []; }
            array_push(_pg, _sec[s2]);
        }
        if (array_length(_pg) > 0) array_push(_pages, _pg);
    }

    var _total = array_length(global.notebook);
    if (_total == 0) array_push(_cur, { s: "Nada anotado ainda.", k: 0 });

    for (var n = 0; n < _total; n++) {
        if (notebook_is_testimony(global.notebook[n])) continue;
        var _body = notebook_wrap(global.notebook[n], NB_TW - 16);
        var _need = array_length(_body) + 1;
        var _gap = (array_length(_cur) > 0) ? 1 : 0;
        // começa numa página nova se a anotação não couber inteira no que sobrou
        if (array_length(_cur) > 0 && array_length(_cur) + _gap + _need > _rows) {
            if (array_length(_cur) > 0 || _total == 0) array_push(_pages, _cur);
            _cur = [];
            _gap = 0;
        }
        if (_gap == 1) array_push(_cur, { s: "", k: 0 });
        array_push(_cur, { s: notebook_title(global.notebook[n], n + 1), k: 1 });
        global.nb_last_page = array_length(_pages);
        for (var i = 0; i < array_length(_body); i++) {
            if (array_length(_cur) >= _rows) { array_push(_pages, _cur); _cur = []; }
            array_push(_cur, { s: _body[i], k: 0 });
        }
    }
    array_push(_pages, _cur);

    // Resultados dos interrogatorios (confrontos com evidencia)
    if (array_length(global.ev_log) > 0) {
        array_push(_pages, [ { s: "INTERROGATORIO", k: 1 } ]);
        for (var i = 0; i < array_length(global.ev_log); i++) {
            var _r = global.ev_log[i];
            array_push(_pages, [
                { s: _r.quem + "  (com " + ev_nome(_r.oque) + ")", k: 1 },
                { s: _r.resumo, k: 0 }
            ]);
        }
    }

    if (array_length(global.notebook) > global.nb_seen
        && notebook_is_testimony(global.notebook[array_length(global.notebook) - 1])) {
        global.nb_last_page = _witness_start_page;
    }
    while (array_length(_pages) < NB_MINPAG || (array_length(_pages) % 2) != 0) array_push(_pages, []);
    global.nb_pages = _pages;
}

function notebook_spreads() {
    return floor(array_length(global.nb_pages) / 2);
}

// ---------- controle ----------
function notebook_open() {
    // o caderno quebra as linhas com string_width, que usa a fonte da vez
    draw_set_font(fnt_jogo);
    notebook_build();
    global.nb_open = true;
    sfx(snd_caderno_abrir);
    global.nb_dir = 0;
    global.nb_anim = 0;
    // se há anotação nova, abre direto nela; senão, onde parou
    if (array_length(global.notebook) > global.nb_seen) global.nb_spread = floor(global.nb_last_page / 2);
    global.nb_spread = clamp(global.nb_spread, 0, notebook_spreads() - 1);
    global.nb_seen = array_length(global.notebook);
    som_toca("snd_item");            // abrir o caderno
}

function notebook_close() {
    global.nb_open = false;
    sfx(snd_caderno_fechar);
    global.nb_dir = 0;
    som_toca("snd_clique_tonal");
}

function notebook_flip(_dir) {
    if (global.nb_dir != 0) return;
    var _dest = global.nb_spread + _dir;
    if (_dest < 0 || _dest >= notebook_spreads()) return;
    global.nb_dir = _dir;
    global.nb_t = 0;
    som_toca("snd_clique");          // virar a página
}

// Chamada todo frame pelo obj_clock enquanto o caderno está aberto
function notebook_step() {
    if (global.nb_anim < 1) global.nb_anim = min(1, global.nb_anim + 0.12);

    if (global.nb_dir != 0) {
        global.nb_t += 1;
        if (global.nb_t >= NB_FRAMES) {
            global.nb_spread += global.nb_dir;
            global.nb_dir = 0;
        }
    }

    if (keyboard_check_pressed(vk_tab) || keyboard_check_pressed(vk_escape)) { notebook_close(); return; }
    if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D")) || mouse_wheel_down()) notebook_flip(1);
    if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A")) || mouse_wheel_up()) notebook_flip(-1);

    if (mouse_check_button_pressed(mb_left)) {
        var _mx = (device_mouse_x_to_gui(0) - NB_OX) / NB_S;
        var _my = (device_mouse_y_to_gui(0) - NB_OY) / NB_S;
        if (_mx < 8 || _mx > NB_BW - 8 || _my < 8 || _my > NB_BH - 5) notebook_close();
        else notebook_flip((_mx >= NB_MID) ? 1 : -1);
    }
}

// ---------- arte ----------
function notebook_px(_x0, _y0, _x1, _y1, _col) {
    draw_set_color(_col);
    draw_rectangle(_x0, _y0, _x1 - 1, _y1 - 1, false);
}

// Curva do topo e da base das páginas, pela distância até a lombada
function notebook_top(_d) {
    if (_d < 3) return 18;
    if (_d < 6) return 16;
    if (_d < 10) return 14;
    if (_d < 16) return 12;
    if (_d < 24) return 11;
    if (_d < 66) return 10;
    if (_d < 92) return 11;
    return 12;
}
function notebook_bottom(_d) {
    if (_d < 4) return 148;
    if (_d < 9) return 146;
    if (_d < 15) return 144;
    if (_d < 23) return 142;
    if (_d < 36) return 140;
    return 139;
}

// Capa, miolo e detalhes do livro aberto (desenhado em tamanho pequeno)
function notebook_art() {
    var _line = make_color_rgb(54, 36, 46);
    var _cover = make_color_rgb(88, 82, 116);
    var _coverd = make_color_rgb(68, 60, 92);
    var _paper = make_color_rgb(225, 181, 152);
    var _edge = make_color_rgb(176, 136, 120);
    var _deep = make_color_rgb(120, 86, 82);
    var _gold = make_color_rgb(216, 164, 84);

    // capa
    for (var s = -1; s <= 1; s += 2) {
        for (var d = 0; d < NB_PW + 7; d++) {
            var _x = (s > 0) ? NB_MID + d : NB_MID - 1 - d;
            var _t = notebook_top(min(d, NB_PW - 1)) + 7;
            var _b = notebook_bottom(d) + 9;
            notebook_px(_x, _t - 1, _x + 1, _b + 1, _line);
            notebook_px(_x, _t, _x + 1, _b, _cover);
            notebook_px(_x, _b - 3, _x + 1, _b, _coverd);
        }
        var _ex = (s > 0) ? NB_MID + NB_PW + 7 : NB_MID - NB_PW - 8;
        notebook_px(_ex, notebook_top(NB_PW - 1) + 6, _ex + 1, notebook_bottom(NB_PW) + 10, _line);
        // cantoneiras douradas
        var _cx = (s > 0) ? NB_MID + NB_PW + 2 : NB_MID - NB_PW - 9;
        notebook_px(_cx, 17, _cx + 7, 25, _line);
        notebook_px(_cx + 1, 18, _cx + 6, 24, _gold);
        notebook_px(_cx, 141, _cx + 7, 150, _line);
        notebook_px(_cx + 1, 142, _cx + 6, 149, _gold);
    }

    // páginas
    for (var s = -1; s <= 1; s += 2) {
        for (var d = 0; d < NB_PW; d++) {
            var _x = (s > 0) ? NB_MID + d : NB_MID - 1 - d;
            var _t = notebook_top(d);
            var _b = notebook_bottom(d);
            notebook_px(_x, _t - 1, _x + 1, _b + 1, _line);
            notebook_px(_x, _t, _x + 1, _b, _paper);
            var _sh = _b - 8 + ((d > 88 && d < 104) ? -2 : 0) + ((d > 30 && d < 37) ? -1 : 0);
            notebook_px(_x, _sh, _x + 1, _b, _edge);
            if (d < 4) notebook_px(_x, _b - 7, _x + 1, _b, _deep);
        }
        var _ox = (s > 0) ? NB_MID + NB_PW : NB_MID - NB_PW - 1;
        notebook_px(_ox, notebook_top(NB_PW - 1) - 1, _ox + 1, notebook_bottom(NB_PW - 1) + 1, _line);
    }
    // vinco da lombada
    notebook_px(NB_MID - 1, 18, NB_MID + 1, 148, _edge);
    // marcador de fita
    var _red = make_color_rgb(160, 62, 62);
    notebook_px(NB_MID + 2, 147, NB_MID + 7, 160, _line);
    notebook_px(NB_MID + 3, 147, NB_MID + 6, 159, _red);
    notebook_px(NB_MID + 4, 157, NB_MID + 5, 160, _line);
    // orelha rasgada
    notebook_px(33, 10, 35, 13, _line);
    notebook_px(32, 13, 33, 15, _line);
    // Abas coloridas marcam as secoes do caderno na borda das paginas.
    var _tabs = [
        make_color_rgb(194, 154, 72),
        make_color_rgb(127, 146, 114),
        make_color_rgb(184, 92, 92),
        make_color_rgb(88, 82, 116)
    ];
    for (var t = 0; t < array_length(_tabs); t++) {
        var _ty = 34 + t * 17;
        notebook_px(260, _ty, 269, _ty + 7, _line);
        notebook_px(261, _ty + 1, 268, _ty + 6, _tabs[t]);
    }
}

// Escreve uma página num surface próprio
function notebook_render(_slot, _page) {
    if (!surface_exists(global.nb_txt[_slot])) global.nb_txt[_slot] = surface_create(NB_TW, NB_TH);
    var _ink = make_color_rgb(54, 36, 46);
    var _red = make_color_rgb(132, 52, 46);
    var _rule = make_color_rgb(213, 168, 142);
    var _lh = notebook_line_h();
    var _rows = notebook_rows();

    surface_set_target(global.nb_txt[_slot]);
    draw_clear(make_color_rgb(225, 181, 152));
    notebook_px(5, 0, 6, NB_TH, make_color_rgb(194, 132, 112));
    for (var r = 1; r <= _rows; r++) notebook_px(4, r * _lh - 1, NB_TW - 4, r * _lh, _rule);

    var _lines = global.nb_pages[_page];
    for (var i = 0; i < array_length(_lines); i++) {
        var _l = _lines[i];
        draw_set_color((_l.k == 3) ? make_color_rgb(88, 112, 80) : ((_l.k == 0) ? _ink : _red));
        if (_l.k == 1) {
            notebook_px(8, i * _lh + _lh - 2, 14, i * _lh + _lh - 1, make_color_rgb(216, 164, 84));
        } else if (_l.k == 3) {
            notebook_px(8, i * _lh + 3, 10, i * _lh + _lh - 2, make_color_rgb(127, 146, 114));
        }
        if (_l.k == 2) {
            draw_set_halign(fa_center);
            draw_text(NB_TW / 2, i * _lh, _l.s);
            draw_set_halign(fa_left);
        } else {
            draw_text(8, i * _lh, _l.s);
        }
    }
    draw_set_color(make_color_rgb(120, 86, 82));
    draw_set_halign(fa_center);
    draw_text(NB_TW / 2, _rows * _lh, "- " + string(_page + 1) + " -");
    draw_set_halign(fa_left);
    surface_reset_target();
}

// A folha no meio da virada: _side (1 direita, -1 esquerda), _c = largura (0 a 1), _lift = altura
function notebook_leaf(_slot, _side, _c, _lift, _oy) {
    var _line = make_color_rgb(54, 36, 46);
    var _paper = merge_color(make_color_rgb(225, 181, 152), make_color_rgb(150, 110, 100), _lift * 0.3);
    var _edge = make_color_rgb(176, 136, 120);

    if (!surface_exists(global.nb_leaf)) global.nb_leaf = surface_create(NB_BW, NB_BH);
    surface_set_target(global.nb_leaf);
    draw_clear_alpha(c_black, 0);
    var _wid = max(1, round(NB_PW * _c));
    for (var i = 0; i < _wid; i++) {
        var _d = min(NB_PW - 1, floor(i / max(_c, 0.001)));
        var _up = round(_lift * 10 * _d / NB_PW);
        var _x = (_side > 0) ? NB_MID + i : NB_MID - 1 - i;
        var _t = notebook_top(_d) - _up;
        var _b = notebook_bottom(_d) - _up;
        notebook_px(_x, _t - 1, _x + 1, _b + 1, _line);
        if (i < _wid - 1) {
            notebook_px(_x, _t, _x + 1, _b, _paper);
            notebook_px(_x, _b - 8, _x + 1, _b, _edge);
        }
    }
    surface_reset_target();
    draw_surface_ext(global.nb_leaf, NB_OX, _oy, NB_S, NB_S, 0, c_white, 1);

    // texto da folha, em tiras, para acompanhar a curva
    var _tint = merge_color(c_white, make_color_rgb(170, 150, 145), _lift * 0.6);
    for (var u = 0; u < 112; u++) {
        var _dist = (_side > 0) ? 4 + u : 115 - u;
        var _upt = round(_lift * 10 * _dist / NB_PW);
        var _lx = (_side > 0) ? NB_MID + (4 + u) * _c : NB_MID - (116 - u) * _c;
        draw_surface_part_ext(global.nb_txt[_slot], u * 2, 0, 2, NB_TH,
            NB_OX + _lx * NB_S, _oy + (NB_TY - _upt) * NB_S, (NB_S / 2) * _c, NB_S / 2, _tint, 1);
    }
}

// Chamada pelo obj_clock no Draw GUI quando o caderno está aberto
function notebook_draw() {
    gpu_set_texfilter(false);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // escurece o jogo atrás
    draw_set_alpha(0.65 * global.nb_anim);
    draw_set_color(c_black);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);

    // o livro sobe ao abrir
    var _oy = NB_OY + round((1 - global.nb_anim) * (1 - global.nb_anim) * 90) * NB_S;

    // qual par de páginas fica embaixo e quanto a folha já virou (0 = à direita, 1 = à esquerda)
    var _base = global.nb_spread;
    var _p = 0;
    if (global.nb_dir == 1) _p = global.nb_t / NB_FRAMES;
    if (global.nb_dir == -1) { _base -= 1; _p = 1 - global.nb_t / NB_FRAMES; }
    var _turning = (global.nb_dir != 0);

    var _left = _base * 2;
    var _right = _turning ? _base * 2 + 3 : _base * 2 + 1;
    var _side = (_p < 0.5) ? 1 : -1;
    var _face = (_p < 0.5) ? _base * 2 + 1 : _base * 2 + 2;

    notebook_render(0, _left);
    notebook_render(1, _right);
    if (_turning) notebook_render(2, _face);

    if (!surface_exists(global.nb_book)) global.nb_book = surface_create(NB_BW, NB_BH);
    surface_set_target(global.nb_book);
    draw_clear_alpha(c_black, 0);
    notebook_art();
    surface_reset_target();
    draw_surface_ext(global.nb_book, NB_OX, _oy, NB_S, NB_S, 0, c_white, 1);

    draw_surface_ext(global.nb_txt[0], NB_OX + (NB_MID - 116) * NB_S, _oy + NB_TY * NB_S, NB_S / 2, NB_S / 2, 0, c_white, 1);
    draw_surface_ext(global.nb_txt[1], NB_OX + (NB_MID + 4) * NB_S, _oy + NB_TY * NB_S, NB_S / 2, NB_S / 2, 0, c_white, 1);

    if (_turning) {
        var _c = abs(cos(_p * pi));
        var _lift = sin(_p * pi);
        notebook_leaf(2, _side, _c, _lift, _oy);
    }

    // setas e ajuda
    draw_set_halign(fa_center);
    draw_set_color(make_color_rgb(241, 239, 226));
    if (global.nb_spread > 0) draw_text_transformed(50, 336, "<", 3, 3, 0);
    if (global.nb_spread < notebook_spreads() - 1) draw_text_transformed(1228, 336, ">", 3, 3, 0);
    draw_text(639, 692, "A/D, setas ou clique na página: virar    Tab ou Esc: fechar");
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

// Ícone de caderno fechado (usado no botão dentro da casa)
function notebook_icon(_x, _y, _s) {
    var _parts = [
        [0, 0, 24, 30, make_color_rgb(54, 36, 46)],
        [1, 1, 23, 29, make_color_rgb(88, 82, 116)],
        [4, 1, 5, 29, make_color_rgb(68, 60, 92)],
        [23, 3, 26, 28, make_color_rgb(225, 181, 152)],
        [19, 1, 23, 5, make_color_rgb(216, 164, 84)],
        [19, 25, 23, 29, make_color_rgb(216, 164, 84)],
        [9, 8, 19, 13, make_color_rgb(225, 181, 152)],
        [14, 29, 17, 35, make_color_rgb(160, 62, 62)]
    ];
    for (var i = 0; i < array_length(_parts); i++) {
        var _r = _parts[i];
        draw_set_color(_r[4]);
        draw_rectangle(_x + _r[0] * _s, _y + _r[1] * _s, _x + _r[2] * _s - 1, _y + _r[3] * _s - 1, false);
    }
}
