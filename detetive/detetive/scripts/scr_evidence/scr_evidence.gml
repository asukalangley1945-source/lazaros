// ===== scr_evidence: dados das evidencias, relacoes e deducao =====
// Quem chama: obj_clock (Create: ev_init), scr_interior (registra), obj_npc (depoimento),
//             obj_clue (pista de rua), scr_mural (interface), scr_interrogate (confronto).
//
// Separacao importante para os loops:
//   - o MUNDO muda de versao a cada loop (global.evidence_data / evidence_prev);
//   - a MEMORIA do Lazaros (global.ev, o que ele ja achou) NAO e apagada.
// Por isso uma evidencia pode continuar registrada depois que o cenario muda.

// Cada evidencia: id -> { nome, desc, origem, local, hora, hora_txt, personagem,
//                         categoria, relevancia, achada, loop, anomalia }
function ev_init() {
    global.ev = {};
    global.ev_order = [];
    global.ev_links = [];      // conexoes feitas pelo jogador: { a, b, tipo }
    global.ev_log = [];        // interrogatorios e marcas: { quem, oque, resumo }
    global.ev_props = [];      // proposicoes de deducao: { a, b, tipo, estado, loop }
    global.ev_contextos = ["cachecol"];   // M4: fios condutores do caso
    ev_define();
}

// Cria uma evidencia (ou atualiza os campos). Nao marca como achada.
function ev_registra(_id, _nome, _desc, _origem, _local, _hora, _person, _cat, _rel, _anomalia = "") {
    if (variable_struct_exists(global.ev, _id)) {
        var _e = global.ev[$ _id];
        _e.nome = _nome; _e.desc = _desc; _e.origem = _origem; _e.local = _local;
        _e.hora = _hora; _e.person = _person; _e.categoria = _cat;
        _e.relevancia = _rel; _e.anomalia = _anomalia;
        return;
    }
    global.ev[$ _id] = {
        id: _id, nome: _nome, desc: _desc, origem: _origem, local: _local,
        hora: _hora, hora_txt: ev_hora_txt(_hora), person: _person,
        categoria: _cat, relevancia: _rel, anomalia: _anomalia,
        npc: (_cat == "Testemunha" || _cat == "Pista") ? _id : "",
        achada: false, loop: -1
    };
    array_push(global.ev_order, _id);
}

// No Caso 2 a casa foi reescrita: a mesma chave do cenario aponta para uma
// evidencia de anomalia (relogio -> relogio2, porta -> fio, ...)
function ev_id_do_caso(_key) {
    if (!global.chase_done) return _key;
    if (_key == "relogio") return "relogio2";
    if (_key == "porta")   return "fio";
    if (_key == "xicara")  return "xicara2";
    if (_key == "chao")    return "chao2";
    return _key;
}

// Marca como achada pelo Lazaros (memoria: nao se perde com o loop)
function ev_achar(_id, _loop = -1) {
    if (!variable_struct_exists(global.ev, _id)) return;
    var _e = global.ev[$ _id];
    _e.achada = true;
    if (_loop >= 0 && _e.loop < 0) _e.loop = _loop;
}

function ev_achada(_id) {
    return variable_struct_exists(global.ev, _id) && global.ev[$ _id].achada;
}

function ev_nome(_id) {
    return variable_struct_exists(global.ev, _id) ? global.ev[$ _id].nome : _id;
}

function ev_desc(_id) {
    return variable_struct_exists(global.ev, _id) ? global.ev[$ _id].desc : "";
}

function ev_lista() {
    // ids achadas, na ordem em que foram definidas
    var _l = [];
    for (var i = 0; i < array_length(global.ev_order); i++) {
        if (ev_achada(global.ev_order[i])) array_push(_l, global.ev_order[i]);
    }
    return _l;
}

function ev_total() {
    return array_length(global.ev_order);
}

function ev_hora_txt(_min) {
    if (_min < 0) return "--:--";
    var _h = _min div 60;
    var _m = _min mod 60;
    return ((_h < 10) ? "0" : "") + string(_h) + "h" + ((_m < 10) ? "0" : "") + string(_m);
}

// ---------- relacoes ----------
// Regras fixas do caso: { a, b, tipo }. So entram em jogo quando as duas foram achadas.
// Tipos: CONFIRMA, CONTRADIZ, RELACIONA, INCONCLUSIVO, TEMPORAL, ANOMALIA.
function ev_conecta(_a, _b, _tipo) {
    if (!ev_achada(_a) || !ev_achada(_b)) return false;
    for (var i = 0; i < array_length(global.ev_links); i++) {
        var _l = global.ev_links[i];
        if ((_l.a == _a && _l.b == _b) || (_l.a == _b && _l.b == _a)) return false;
    }
    array_push(global.ev_links, { a: _a, b: _b, tipo: _tipo });
    return true;
}

function ev_desconecta(_a, _b) {
    for (var i = 0; i < array_length(global.ev_links); i++) {
        var _l = global.ev_links[i];
        if ((_l.a == _a && _l.b == _b) || (_l.a == _b && _l.b == _a)) {
            array_delete(global.ev_links, i, 1);
            return true;
        }
    }
    return false;
}

function ev_tem_conexao(_a, _b) {
    for (var i = 0; i < array_length(global.ev_links); i++) {
        var _l = global.ev_links[i];
        if ((_l.a == _a && _l.b == _b) || (_l.a == _b && _l.b == _a)) return true;
    }
    return false;
}

function ev_conexoes(_a) {
    var _c = [];
    for (var i = 0; i < array_length(global.ev_links); i++) {
        var _l = global.ev_links[i];
        if (_l.a == _a) array_push(_c, { outro: _l.b, tipo: _l.tipo });
        else if (_l.b == _a) array_push(_c, { outro: _l.a, tipo: _l.tipo });
    }
    return _c;
}

// Relacoes do caso que estao em jogo (as duas evidencias achadas)
function ev_relacoes() {
    var _r = [];
    for (var i = 0; i < array_length(global.ev_rules); i++) {
        var _reg = global.ev_rules[i];
        if (ev_achada(_reg.a) && ev_achada(_reg.b)) {
            array_push(_r, { a: _reg.a, b: _reg.b, tipo: _reg.tipo });
        }
    }
    return _r;
}

// Tipo declarado nos dados entre duas evidencias, ou "" se nao ha regra.
// E o que a deducao compara: nada de palavra-chave no texto.
function ev_relacao_declarada(_a, _b) {
    for (var i = 0; i < array_length(global.ev_rules); i++) {
        var _r = global.ev_rules[i];
        if ((_r.a == _a && _r.b == _b) || (_r.a == _b && _r.b == _a)) return _r.tipo;
    }
    return "";
}

// ---------- M4: objeto de contexto ----------
// Objetos que o jogo trata como fio condutor (hoje so o cachecol).
function ev_contextos() {
    if (!variable_global_exists("ev_contextos")) return [];
    return global.ev_contextos;
}

// Tudo o que cerca um objeto: relacoes declaradas e quem tem algo a dizer.
function ev_contexto_dados(_id) {
    var _rel = [];
    for (var i = 0; i < array_length(global.ev_rules); i++) {
        var _r = global.ev_rules[i];
        var _outro = "";
        if (_r.a == _id) _outro = _r.b;
        else if (_r.b == _id) _outro = _r.a;
        if (_outro == "") continue;
        array_push(_rel, {
            outro: _outro, tipo: _r.tipo,
            loop: ev_achada(_outro) ? global.ev[$ _outro].loop : -1
        });
    }
    var _men = [];
    var _npcs = ["João", "Vizinha", "Maria", "Pedro", "Seu Zé", "Nina", "Cosme", "Dona Ritinha"];
    for (var n = 0; n < array_length(_npcs); n++) {
        if (!is_undefined(npc_ev_data(_npcs[n], _id))) array_push(_men, _npcs[n]);
    }
    var _e = variable_struct_exists(global.ev, _id) ? global.ev[$ _id] : undefined;
    return {
        achada: (!is_undefined(_e)) ? _e.achada : false,
        loop: (!is_undefined(_e)) ? _e.loop : -1,
        relacoes: _rel,
        mencoes: _men
    };
}

// Contradicoes entre loops: a mesma chave com texto diferente do loop anterior
function ev_contradicoes() {
    var _l = [];
    var _keys = ds_map_keys_to_array(global.evidence_data);
    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        if (!ds_map_exists(global.evidence_prev, _k)) continue;
        var _antes = global.evidence_prev[? _k];
        var _agora = global.evidence_data[? _k];
        if (_antes != _agora) {
            array_push(_l, { id: _k, antes: _antes, agora: _agora });
        }
    }
    return _l;
}

// Forca da deducao: quantas relacoes do caso e quantas anomalias estao visiveis
function ev_forca() {
    var _rel = ev_relacoes();
    var _anom = 0;
    for (var i = 0; i < array_length(_rel); i++) if (_rel[i].tipo == "ANOMALIA") _anom++;
    // P16: a contagem vem de lp_diff, que separa depoimento de evidencia fisica
    return { relacoes: array_length(_rel), anomalias: _anom, contradicoes: lp_diff().total };
}

// Registro de interrogatorio (para o caderno e o mural)
function ev_log(_quem, _oque, _resumo) {
    for (var i = 0; i < array_length(global.ev_log); i++) {
        if (global.ev_log[i].oque == _oque && global.ev_log[i].quem == _quem) return;
    }
    array_push(global.ev_log, { quem: _quem, oque: _oque, resumo: _resumo });
}

// ---------- os dados do caso ----------
function ev_define() {
    global.ev_rules = [];

    // Casa do crime (Caso 1)
    ev_registra("corpo",   "O corpo",   "Sem sinais de luta. Hora da morte: 21h07, ao minuto. Ninguem lutou, ninguem correu, ninguem gritou.",
                "exame na sala", "Casa do crime", 21 * 60 + 7, "A vitima", "Local", 5);
    ev_registra("janela",  "A janela",  "Trancada por dentro, sem marca de arrombamento. A poeira do parapeito esta intacta.",
                "exame na sala", "Casa do crime", -1, "A vitima", "Local", 3);
    ev_registra("relogio", "O relogio", "Parado as 21h07, o exato horario da morte. A bateria e nova.",
                "exame na sala", "Casa do crime", 21 * 60 + 7, "A vitima", "Objeto", 5);
    ev_registra("porta",   "A porta",   "Sem arrombamento. Macaneta gasta demais e riscos no piso, como se a porta fosse aberta centenas de vezes.",
                "exame na sala", "Casa do crime", -1, "A vitima", "Local", 4);
    ev_registra("xicara",  "A xicara",  "Cha ainda quente na xicara, mas o bule na cozinha esta frio. Quem serviu esse cha?",
                "exame na sala", "Casa do crime", -1, "A vitima", "Objeto", 4);
    ev_registra("chao",    "O chao",    "Nenhuma pegada, nem do assassino, nem da vitima. Alguem limpou o chao antes de qualquer um chegar.",
                "exame na sala", "Casa do crime", -1, "A vitima", "Local", 4);

    // Testemunhas
    ev_registra("joao",    "Joao (testemunha)", "Vi alguem sair correndo da casa as 21h06, logo depois de uma porta bater forte. Nao vi o rosto.",
                "conversa na praca", "Praca", 21 * 60 + 6, "Joao", "Testemunha", 5);
    ev_registra("vizinha", "Vizinha (testemunha)", "Ouvi uma porta bater com muita forca as 21h06. Parecia um barulho que eu ja conhecia.",
                "conversa na praca", "Praca", 21 * 60 + 6, "Vizinha", "Testemunha", 4);
    ev_registra("maria",   "Maria (testemunha)", "O Joao ficou sentado na praca o tempo todo. Fechei a banca as 20h30.",
                "conversa na praca", "Praca", 20 * 60 + 30, "Maria", "Testemunha", 2);
    ev_registra("pedro",   "Pedro (testemunha)", "Troquei a bateria do relogio da casa dois dias antes. O dono me pediu.",
                "conversa na praca", "Praca", -1, "Pedro", "Testemunha", 3);
    ev_registra("seuze",   "Seu Ze (testemunha)", "O boteco fechou as 20h. Depois que escureceu, ninguem entrou nem saiu da praca.",
                "conversa na praca", "Praca", 20 * 60, "Seu Ze", "Testemunha", 3);
    ev_registra("nina",    "Nina (testemunha)", "Vi um homem de cachecol vermelho e capa escura saindo da casa, correndo para o lado do rio.",
                "conversa na praca", "Praca", -1, "Nina", "Testemunha", 4);
    ev_registra("cosme",   "Cosme (testemunha)", "A casa estava com a luz da cozinha acesa e a porta entreaberta as 20h50.",
                "conversa na praca", "Praca", 20 * 60 + 50, "Cosme", "Testemunha", 3);
    ev_registra("ritinha", "Ritinha (testemunha)", "Ouvi um relogio badalando dentro da casa as 21h07. Desconfio que ha dois relogios.",
                "conversa na praca", "Praca", 21 * 60 + 7, "Ritinha", "Testemunha", 4);

    // Caso 2: a sala reescrita (anomalias em relacao ao que esta no caderno)
    ev_registra("relogio2", "O relogio mudou", "Agora marca 21h02. No meu caderno ele estava parado as 21h07.",
                "comparacao com o caderno", "Casa do crime", 21 * 60 + 2, "A vitima", "Anomalia", 5, "relogio");
    ev_registra("fio",      "O fio vermelho", "Um fio vermelho preso na macaneta. E do cachecol. Ele passou por aqui.",
                "comparacao com o caderno", "Casa do crime", -1, "O culpado", "Anomalia", 5, "porta");
    ev_registra("xicara2",  "A xicara sumiu", "Sobrou so a marca redonda na mesa, como se nunca tivesse existido cha.",
                "comparacao com o caderno", "Casa do crime", -1, "O culpado", "Anomalia", 4, "xicara");
    ev_registra("chao2",    "O chao mudou", "Os riscos no chao sumiram. Ele voltou para limpar o que tinha deixado passar.",
                "comparacao com o caderno", "Casa do crime", -1, "O culpado", "Anomalia", 4, "chao");

    // O que sobra da memoria
    ev_registra("cachecol", "O cachecol", "Joao lembrou de um cachecol vermelho. O mesmo do homem que persegui.",
                "confronto com o Joao", "Praca", -1, "Joao", "Pista", 5);

    // M15 — o terceiro relogio: o tempo do loop (pista clara a partir do loop 1)
    ev_registra("tercelho", "O terceiro relogio", "Ha um tempo que nem a casa nem a praca marcam: o tempo do loop. Ele recomeca a cada ciclo.",
                "observacao do loop", "Delegacia", -1, "Lazaros", "Pista", 5);

    // ---------- relacoes do caso (dados, nao texto solto) ----------
    array_push(global.ev_rules, { a: "corpo",   b: "relogio", tipo: "TEMPORAL"   });
    array_push(global.ev_rules, { a: "pedro",   b: "relogio", tipo: "CONFIRMA"   });
    array_push(global.ev_rules, { a: "ritinha", b: "relogio", tipo: "CONFIRMA"   });
    array_push(global.ev_rules, { a: "joao",    b: "vizinha", tipo: "TEMPORAL"   });
    array_push(global.ev_rules, { a: "joao",    b: "maria",   tipo: "INCONCLUSIVO"});
    array_push(global.ev_rules, { a: "xicara",  b: "seuze",   tipo: "CONTRADIZ"  });
    array_push(global.ev_rules, { a: "cosme",   b: "xicara",  tipo: "TEMPORAL"   });
    array_push(global.ev_rules, { a: "chao",    b: "corpo",   tipo: "RELACIONA"  });
    array_push(global.ev_rules, { a: "janela",  b: "porta",   tipo: "INCONCLUSIVO"});
    array_push(global.ev_rules, { a: "vizinha", b: "porta",   tipo: "RELACIONA"  });
    array_push(global.ev_rules, { a: "nina",    b: "cachecol", tipo: "CONFIRMA"  });
    array_push(global.ev_rules, { a: "fio",     b: "cachecol", tipo: "RELACIONA" });
    array_push(global.ev_rules, { a: "relogio2", b: "relogio", tipo: "ANOMALIA"  });
    array_push(global.ev_rules, { a: "fio",     b: "porta",   tipo: "ANOMALIA"   });
    array_push(global.ev_rules, { a: "xicara2", b: "xicara",  tipo: "ANOMALIA"   });
    array_push(global.ev_rules, { a: "chao2",   b: "chao",    tipo: "ANOMALIA"   });
}

// Inventario do Lazaros. Usa a memoria existente de evidencias: nao cria um
// segundo estoque nem mostra pistas que ainda nao foram adquiridas.
function inventory_init() {
    global.inv_open = false;
    global.inv_anim = 0;
    global.inv_selected = 0;
    global.inv_scroll = 0;
    global.surface_inventory = -1;
}

function inventory_open() {
    if (global.inv_open) return;
    global.inv_open = true;
    global.inv_anim = 0;
    global.inv_selected = 0;
    global.inv_scroll = 0;
    som_toca("snd_saco_abre", 0, false, 0.35);
}

function inventory_close() {
    if (!global.inv_open) return;
    global.inv_open = false;
    som_toca("snd_caderno_fechar", 0, false, 0.35);
}

function inventory_category_color(_category) {
    if (_category == "Objeto") return make_color_rgb(217, 119, 47);
    if (_category == "Anomalia") return make_color_rgb(184, 92, 92);
    if (_category == "Testemunha") return make_color_rgb(127, 146, 114);
    if (_category == "Pista") return make_color_rgb(194, 154, 72);
    return make_color_rgb(217, 227, 184);
}

function inventory_lista() {
    var _itens = [];
    if (variable_global_exists("prologo") && is_struct(global.prologo)) {
        if (variable_struct_exists(global.prologo, "chave") && global.prologo.chave) {
            array_push(_itens, {
                nome: "Chaves de casa",
                categoria: "Objeto",
                desc: "As chaves da casa do Lazaros. Estavam onde deixou ontem."
            });
        }
        if (variable_struct_exists(global.prologo, "casaco") && global.prologo.casaco) {
            array_push(_itens, {
                nome: "Casaco policial",
                categoria: "Objeto",
                desc: "O casaco do uniforme, ainda com cheiro de chuva."
            });
        }
        if (variable_struct_exists(global.prologo, "correio") && global.prologo.correio) {
            array_push(_itens, {
                nome: "Envelope sem remetente",
                categoria: "Objeto",
                desc: "Um envelope fechado encontrado junto com uma conta vencida."
            });
        }
    }

    var _ev_ids = ev_lista();
    for (var i = 0; i < array_length(_ev_ids); i++) {
        array_push(_itens, global.ev[$ _ev_ids[i]]);
    }
    return _itens;
}

function inventory_step() {
    global.inv_anim = min(1, global.inv_anim + 0.045);

    var _lista = inventory_lista();
    if (array_length(_lista) == 0) global.inv_selected = 0;
    else {
        if (ui_action_pressed("down")) {
            global.inv_selected = min(array_length(_lista) - 1, global.inv_selected + 1);
            som_toca("snd_clique");
        }
        if (ui_action_pressed("up")) {
            global.inv_selected = max(0, global.inv_selected - 1);
            som_toca("snd_clique");
        }
        if (keyboard_check_pressed(ord("A")) || keyboard_check_pressed(vk_left)) {
            global.inv_selected = max(0, global.inv_selected - 1);
            som_toca("snd_clique");
        }
        if (keyboard_check_pressed(ord("D")) || keyboard_check_pressed(vk_right)) {
            global.inv_selected = min(array_length(_lista) - 1, global.inv_selected + 1);
            som_toca("snd_clique");
        }

        if (global.inv_selected < global.inv_scroll) global.inv_scroll = global.inv_selected;
        if (global.inv_selected >= global.inv_scroll + 5) global.inv_scroll = global.inv_selected - 4;
    }

    if (keyboard_check_pressed(ord("I"))
        || ui_action_pressed("cancel")
        || keyboard_check_pressed(vk_escape)) {
        inventory_close();
    }
}

function inventory_draw() {
    var _sw = 426;
    var _sh = 240;

    if (!surface_exists(global.surface_inventory)) {
        global.surface_inventory = surface_create(_sw, _sh);
    }
    surface_set_target(global.surface_inventory);
    draw_clear_alpha(make_color_rgb(26, 28, 25), 0.96);

    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);

    draw_set_color(make_color_rgb(217, 119, 47));
    draw_rectangle(0, 0, _sw, 3, false);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_text(12, 10, "INVENTARIO");
    draw_set_color(make_color_rgb(127, 146, 114));
    draw_text(12, 24, "I  FECHAR");

    var _spr = asset_get_index("spr_lazaros_down");
    var _cx = 83;
    var _feet = 218;
    var _scale = 5.5;
    var _gap = _spr != -1 ? floor(20 * global.inv_anim) : 0;

    if (_spr != -1) {
        if (global.inv_anim <= 0) {
            draw_sprite_ext(_spr, 0, _cx, _feet, _scale, _scale, 0, c_white, 1);
        } else {
            draw_sprite_part_ext(_spr, 0, 0, 0, 8, 32,
                _cx - 44 - _gap, _feet - 176, _scale, _scale, c_white, 1);
            draw_sprite_part_ext(_spr, 0, 8, 0, 8, 32,
                _cx + _gap, _feet - 176, _scale, _scale, c_white, 1);

            var _inner = make_color_rgb(83, 74, 68);
            draw_set_color(_inner);
            draw_rectangle(_cx - 12 - _gap * 0.15, _feet - 132,
                           _cx + 12 + _gap * 0.15, _feet - 48, false);
        }

        // O que aparece no bolso acompanha a quantidade real possuida.
        var _lista = inventory_lista();
        var _shown = min(array_length(_lista), 3);
        for (var p = 0; p < _shown; p++) {
            var _e = _lista[p];
            var _ix = _cx - 27 + p * 27;
            var _iy = _feet - 82 - floor(sin(p * 1.7) * 8);
            var _pocket_alpha = global.inv_anim;
            draw_set_alpha(_pocket_alpha);
            draw_set_color(inventory_category_color(_e.categoria));
            draw_rectangle(_ix - 8, _iy - 8, _ix + 8, _iy + 8, false);
            draw_set_alpha(1);
            draw_set_color(make_color_rgb(26, 28, 25));
            draw_set_halign(fa_center);
            draw_set_valign(fa_middle);
            var _mark = string_copy(_e.nome, 1, 1);
            draw_text(_ix, _iy, _mark);
            draw_set_halign(fa_left);
            draw_set_valign(fa_top);
        }
    } else {
        draw_set_color(make_color_rgb(217, 227, 184));
        draw_rectangle(_cx - 22, _feet - 176, _cx + 22, _feet, false);
    }

    var _lista = inventory_lista();
    var _panel_x = 174;
    var _panel_w = 240;
    draw_set_color(make_color_rgb(18, 20, 18));
    draw_rectangle(_panel_x, 36, _panel_x + _panel_w, 226, false);
    draw_set_color(make_color_rgb(217, 119, 47));
    draw_rectangle(_panel_x, 36, _panel_x + _panel_w, 38, false);

    if (array_length(_lista) == 0) {
        draw_set_color(make_color_rgb(217, 227, 184));
        draw_text(_panel_x + 10, 52, "Nenhum item adquirido.");
        draw_set_color(make_color_rgb(127, 146, 114));
        draw_text_ext(_panel_x + 10, 72,
            "Examine pistas e ouca testemunhas para encontrar o que o Lazaros pode guardar.",
            10, _panel_w - 20);
    } else {
        var _visible = min(5, array_length(_lista) - global.inv_scroll);
        for (var i = 0; i < _visible; i++) {
            var _idx = global.inv_scroll + i;
            var _e = _lista[_idx];
            var _y = 46 + i * 30;
            var _selected = (_idx == global.inv_selected);

            if (_selected) {
                draw_set_color(make_color_rgb(217, 119, 47));
                draw_rectangle(_panel_x + 6, _y - 2, _panel_x + _panel_w - 6, _y + 26, false);
                draw_set_color(make_color_rgb(26, 28, 25));
            } else {
                draw_set_color(make_color_rgb(54, 58, 50));
                draw_rectangle(_panel_x + 6, _y - 2, _panel_x + _panel_w - 6, _y + 26, false);
                draw_set_color(make_color_rgb(217, 227, 184));
            }

            draw_set_halign(fa_left);
            draw_set_valign(fa_top);
            draw_set_font(fnt_jogo_peq);
            draw_text(_panel_x + 12, _y + 3, _e.nome);
            draw_set_color(_selected ? make_color_rgb(26, 28, 25) : inventory_category_color(_e.categoria));
            draw_text(_panel_x + 12, _y + 15, _e.categoria);

            if (_selected) {
                var _dy = 205;
                draw_set_color(make_color_rgb(217, 227, 184));
                draw_text_ext(_panel_x + 10, _dy - 5, _e.desc, 9, _panel_w - 20);
            }
        }
    }

    surface_reset_target();
    draw_surface_ext(global.surface_inventory, 0, 0, 3, 3, 0, c_white, 1);
}
