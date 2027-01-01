// ===== scr_evidence: dados das evidencias, relacoes e deducao =====
// Quem chama: obj_clock (Create: ev_init), scr_interior (registra), obj_npc (depoimento),
//             obj_clue (pista de rua), scr_mural (interface), scr_interrogate (confronto).
//
// Separacao importante para os loops:
//   - o MUNDO muda de versao a cada loop (global.evidence_data / evidence_prev);
//   - o registro das descobertas fica em global.ev, mas a maioria das pistas
//     volta a nao-achada quando o loop termina;
//   - a lembranca do cachecol sobrevive quando global.scarf_found e verdadeira.
// Caderno, deducoes e linha do tempo continuam como registros permanentes.

// Cada evidencia: id -> { nome, desc, origem, local, hora, hora_txt, personagem,
//                         categoria, relevancia, achada, loop, anomalia }
function ev_init() {
    global.ev = {};
    global.ev_order = [];
    global.ev_links = [];      // conexoes feitas pelo jogador: { a, b, tipo }
    global.ev_log = [];        // interrogatorios e marcas: { quem, oque, resumo }
    global.ev_props = [];      // proposicoes de deducao: { a, b, tipo, estado, loop }
    global.ev_contextos = ["cachecol"];   // M4: fios condutores do caso
    global.nb_discovered = {}; // memoria permanente do que ja foi descoberto no caderno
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

// Registra que Lazaros encontrou a evidencia neste loop.
function ev_achar(_id, _loop = -1) {
    if (!variable_struct_exists(global.ev, _id)) return;
    var _e = global.ev[$ _id];
    var _nova = !_e.achada;
    _e.achada = true;
    var _lp = (_loop >= 0) ? _loop : (variable_global_exists("loop") ? global.loop : 0);
    if (_loop >= 0 && _e.loop < 0) _e.loop = _loop;
    if (!variable_global_exists("nb_discovered") || !is_struct(global.nb_discovered)) global.nb_discovered = {};
    var _nova_mem = !variable_struct_exists(global.nb_discovered, _id);
    if (_nova_mem) {
        global.nb_discovered[$ _id] = { loop: _lp, ever: true };
    }
    if (_nova) inventory_notify(_e.nome, _e.categoria == "Testemunha");
    if (_nova || _nova_mem) {
        var _tab = (_e.categoria == "Testemunha") ? 1 : 2;
        nb_mark_new(_tab, _id);
    }
}

function ev_descoberta_memoria(_id) {
    if (ev_achada(_id)) return true;
    return variable_global_exists("nb_discovered")
        && is_struct(global.nb_discovered)
        && variable_struct_exists(global.nb_discovered, _id);
}

function ev_descoberta_loop(_id) {
    if (variable_global_exists("nb_discovered") && is_struct(global.nb_discovered)
        && variable_struct_exists(global.nb_discovered, _id)) {
        return global.nb_discovered[$ _id].loop;
    }
    return variable_struct_exists(global.ev, _id) ? global.ev[$ _id].loop : -1;
}

function ev_achada(_id) {
    return variable_struct_exists(global.ev, _id) && global.ev[$ _id].achada;
}

// No novo loop, as pistas precisam ser reencontradas. A memoria explicita do
// cachecol e a unica excecao narrativa (Joao ainda se lembra dele).
function ev_loop_novo() {
    if (global.scarf_found) ev_achar("cachecol", global.loop);
    for (var i = 0; i < array_length(global.ev_order); i++) {
        var _id = global.ev_order[i];
        if (_id == "cachecol" && global.scarf_found) continue;
        var _e = global.ev[$ _id];
        _e.achada = false;
        _e.loop = -1;
    }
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
    ev_registra("foto",    "A fotografia", "Tres pessoas na moldura. O rosto do meio foi raspado com uma lamina.",
                "exame na sala", "Casa do crime", -1, "A vitima", "Objeto", 2);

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

// Inventario do Lazaros em tempo real (estilo jaqueta aberta).
// Sem pausar o mundo ao redor: 5 espacos na aba esquerda, 4 na direita,
// bolsos fixos para itens-chave e combinacao direta na jaqueta.
function inventory_init() {
    global.inv_open = false;
    global.inv_anim = 0;
    global.inv_selected = 0;
    global.inv_combine_src = -1;
    global.inv_combine_src_item = undefined;
    global.inv_page = 0;
    global.inv_msg = "";
    global.inv_msg_t = 0;
    global.inv_toast = "";
    global.inv_toast_t = 0;
    global.inv_crafted = {};
    global.inv_flashlight = false;
    global.inv_equipped = "";
    global.inv_aim_angle = 0;
    global.inv_battery = 60;
    global.inv_has_batteries = true;
    global.op_controls_hud = true;
    global.surface_inventory = -1;
}

function inventory_notify(_nome, _testimony = false) {
    if (!variable_global_exists("inv_toast")) return;
    global.inv_toast = _testimony ? "Depoimento no caderno: " + _nome : _nome;
    global.inv_toast_t = 180;
}

function inventory_toast_step() {
    if (variable_global_exists("inv_toast_t") && global.inv_toast_t > 0) {
        global.inv_toast_t -= 1;
    }
}

function inventory_toast_draw() {
    if (global.inv_open) return;
    if (!variable_global_exists("inv_toast_t") || global.inv_toast_t <= 0) return;
    if (!inventory_pode_abrir()) return;

    var _gw = display_get_gui_width();
    var _a = min(1, global.inv_toast_t / 30);
    var _txt = string_pos("Depoimento no caderno:", global.inv_toast) == 1
        ? global.inv_toast : "Jaqueta [I]: + " + global.inv_toast;
    draw_set_font(fnt_jogo_peq);
    var _tw = string_width(_txt) + 24;
    var _x1 = _gw - 16 - _tw;
    var _y1 = 54;
    var _x2 = _gw - 16;
    var _y2 = 82;

    draw_set_alpha(0.86 * _a);
    draw_set_color(make_color_rgb(18, 20, 22));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(_a);
    draw_set_color(make_color_rgb(217, 119, 47));
    draw_rectangle(_x1, _y1, _x1 + 3, _y2, false);
    draw_set_color(make_color_rgb(225, 228, 190));
    draw_set_halign(fa_right);
    draw_set_valign(fa_middle);
    draw_text(_x2 - 10, (_y1 + _y2) * 0.5, _txt);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);
}

function inventory_toggle_pressed() {
    if (keyboard_check_pressed(ord("I"))) return true;
    var _count = gamepad_get_device_count();
    for (var i = 0; i < _count; i++) {
        if (gamepad_is_connected(i) && gamepad_button_check_pressed(i, gp_select)) {
            return true;
        }
    }
    return false;
}

function inventory_pode_abrir() {
    if (!variable_global_exists("prologo") || !is_struct(global.prologo)) return true;
    var _vestido = (variable_struct_exists(global.prologo, "vestido") && global.prologo.vestido)
                || (variable_struct_exists(global.prologo, "feito") && global.prologo.feito);
    return _vestido;
}

function inventory_open() {
    if (global.inv_open) return;
    if (!inventory_pode_abrir()) {
        if (global.casa_active && variable_global_exists("prologo") && is_struct(global.prologo)) {
            global.prologo.msg = "Vista a farda no guarda-roupas antes de abrir o inventario.";
            global.prologo.msg_t = 180;
        }
        return;
    }
    global.inv_open = true;
    global.inv_anim = 0;
    global.inv_selected = 0;
    global.inv_combine_src = -1;
    global.inv_combine_src_item = undefined;
    global.inv_page = 0;
    global.inv_msg = "";
    global.inv_msg_t = 0;
    if (inventory_evidence_page_count() > 1) {
        global.inv_msg = "Use PgUp/PgDn ou roda para trocar a pagina de pistas.";
        global.inv_msg_t = 180;
    }
    som_toca("snd_saco_abre", 0, false, 0.35);
}

function inventory_close() {
    if (!global.inv_open) return;
    global.inv_open = false;
    global.inv_combine_src = -1;
    global.inv_combine_src_item = undefined;
    som_toca("snd_caderno_fechar", 0, false, 0.35);
}

function inventory_category_color(_category) {
    if (_category == "Objeto") return make_color_rgb(217, 119, 47);
    if (_category == "Anomalia") return make_color_rgb(184, 92, 92);
    if (_category == "Testemunha") return make_color_rgb(127, 146, 114);
    if (_category == "Pista") return make_color_rgb(194, 154, 72);
    if (_category == "Combinado") return make_color_rgb(225, 185, 95);
    return make_color_rgb(217, 227, 184);
}

function inventory_evidence_page_count() {
    return max(1, ceil(array_length(inventory_evidence_list()) / 7));
}

function inventory_change_page(_delta) {
    var _count = inventory_evidence_page_count();
    if (_count <= 1) return false;

    global.inv_page = (global.inv_page + _delta + _count) mod _count;
    global.inv_selected = (array_length(inventory_evidence_list()) > 0) ? 1 : 0;
    global.inv_combine_src = -1;
    if (!is_undefined(global.inv_combine_src_item)) {
        global.inv_msg = "Combinando com " + global.inv_combine_src_item.nome + ". Escolha outra pista.";
    } else {
        global.inv_msg = "Pagina de pistas " + string(global.inv_page + 1) + "/" + string(_count) + ".";
    }
    global.inv_msg_t = 100;
    som_toca("snd_clique");
    return true;
}

// Testemunhos ficam registrados no caderno e continuam no mural, nao nos bolsos da jaqueta.
function inventory_evidence_list() {
    var _all = ev_lista();
    var _items = [];
    for (var i = 0; i < array_length(_all); i++) {
        var _id = _all[i];
        if (!variable_struct_exists(global.ev, _id)) continue;
        var _e = global.ev[$ _id];
        if (_e.categoria != "Testemunha") array_push(_items, _id);
    }
    return _items;
}

// Monta os 12 espacos da jaqueta:
//   0..4  -> 5 espacos modulares do lado esquerdo
//   5..8  -> 4 bolsos do lado direito
//   9..11 -> 3 bolsos fixos para itens-chave
function inventory_slots() {
    var _slots = array_create(12, undefined);

    // Bolsos fixos (9..11): itens-chave pessoais
    var _has_chave = variable_global_exists("prologo") && is_struct(global.prologo)
                  && variable_struct_exists(global.prologo, "chave") && global.prologo.chave;
    var _has_casaco = variable_global_exists("prologo") && is_struct(global.prologo)
                   && variable_struct_exists(global.prologo, "casaco") && global.prologo.casaco;
    var _has_correio = variable_global_exists("prologo") && is_struct(global.prologo)
                    && variable_struct_exists(global.prologo, "correio") && global.prologo.correio;

    if (_has_chave) {
        _slots[9] = {
            id: "chave_casa", nome: "Chaves de casa", categoria: "Objeto",
            desc: "As chaves da casa do Lazaros. Estavam no aparador."
        };
    }
    if (_has_casaco) {
        _slots[10] = {
            id: "casaco_policial", nome: "Casaco policial", categoria: "Objeto",
            desc: "O casaco do uniforme, ainda com cheiro de chuva."
        };
    }
    if (_has_correio) {
        _slots[11] = {
            id: "envelope_fechado", nome: "Envelope sem remetente", categoria: "Objeto",
            desc: "Envelope fechado encontrado no aparador, junto a uma conta vencida."
        };
    }

    // Equipamento padrao da farda no forro (quando ja vestida)
    var _left_idx = 0;
    var _right_idx = 5;
    if (inventory_pode_abrir()) {
        _slots[_left_idx++] = {
            id: "lanterna_tatica",
            nome: "Lanterna tatica (" + string(ceil(global.inv_battery)) + "%)",
            categoria: "Objeto",
            desc: (global.inv_equipped == "lanterna_tatica")
                ? "Item principal [EQUIPADO]. Use F ou L fora da jaqueta para mirar."
                : "Aperte F para equipar como item principal e mirar com F/L."
        };
        if (global.inv_has_batteries) {
            _slots[_right_idx++] = {
                id: "pilhas_extras",
                nome: "Pilhas alcalinas",
                categoria: "Objeto",
                desc: "Par de pilhas novas. Combine [C] com a lanterna para recarregar."
            };
        }
    }

    // As pistas ocupam sete bolsos por pagina; a lanterna e as pilhas ficam fixas.
    var _ev_ids = inventory_evidence_list();
    var _page_count = inventory_evidence_page_count();
    global.inv_page = clamp(global.inv_page, 0, _page_count - 1);
    var _evidence_slots = [1, 2, 3, 4, 6, 7, 8];
    var _start = global.inv_page * array_length(_evidence_slots);
    var _end = min(_start + array_length(_evidence_slots), array_length(_ev_ids));
    for (var i = _start; i < _end; i++) {
        var _ev_item = global.ev[$ _ev_ids[i]];
        if (is_struct(_ev_item) && _ev_item.categoria != "Testemunha") {
            _slots[_evidence_slots[i - _start]] = _ev_item;
        }
    }

    return _slots;
}

function inventory_slot_rect(_idx) {
    // Coordenadas na superficie 426x240 da jaqueta aberta em 1a pessoa (POV olhando para baixo)
    if (_idx >= 0 && _idx <= 4) {
        // Lado esquerdo: 5 espacos (2 coldres superiores + 3 encaixes inferiores)
        switch (_idx) {
            case 0: return [68, 76, 102, 114];
            case 1: return [106, 86, 138, 122];
            case 2: return [66, 128, 92, 166];
            case 3: return [96, 132, 120, 166];
            case 4: return [124, 132, 148, 166];
        }
    }
    if (_idx >= 5 && _idx <= 8) {
        // Lado direito: 4 bolsos de couro (2 superiores + 2 inferiores)
        switch (_idx) {
            case 5: return [288, 80, 322, 118];
            case 6: return [326, 74, 360, 114];
            case 7: return [288, 128, 322, 166];
            case 8: return [326, 130, 360, 166];
        }
    }
    // Bolsos fixos (9..11): faixa do cinto / parte inferior da jaqueta (itens-chave)
    var _fk = _idx - 9;
    var _x = 152 + _fk * 42;
    var _y = 172;
    return [_x, _y, _x + 36, _y + 28];
}

function inventory_draw_icon(_item, _cx, _cy) {
    var _id = _item.id;
    // Lanterna tatica e pilhas
    if (_id == "lanterna_tatica") {
        var _spr_lan = asset_get_index("spr_item_lanterna");
        if (_spr_lan != -1) {
            draw_sprite_ext(_spr_lan, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
    }
    if (_id == "pilhas_extras") {
        var _spr_pil = asset_get_index("spr_item_pilhas");
        if (_spr_pil != -1) {
            draw_sprite_ext(_spr_pil, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
    }
    // Chaves de casa (usa o sprite spr_molho_chaves quando disponivel)
    if (_id == "chave_casa") {
        var _spr_chaves = asset_get_index("spr_molho_chaves");
        if (_spr_chaves != -1) {
            draw_sprite_ext(_spr_chaves, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
        draw_set_color(make_color_rgb(218, 182, 92));
        draw_circle(_cx - 4, _cy - 2, 4, true);
        draw_rectangle(_cx, _cy - 3, _cx + 8, _cy - 1, false);
        draw_rectangle(_cx + 4, _cy, _cx + 5, _cy + 3, false);
        draw_rectangle(_cx + 7, _cy, _cx + 8, _cy + 2, false);
        return;
    }
    // Envelope / Bilhete (usa sprites quando disponiveis)
    if (_id == "envelope_fechado" || _id == "bilhete_envelope") {
        var _spr_env = asset_get_index((_id == "bilhete_envelope") ? "spr_item_bilhete" : "spr_item_envelope");
        if (_spr_env != -1) {
            draw_sprite_ext(_spr_env, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
    }
    // Casaco / Distintivo policial
    if (_id == "casaco_policial") {
        var _spr_dis = asset_get_index("spr_item_distintivo");
        if (_spr_dis != -1) {
            draw_sprite_ext(_spr_dis, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
    }
    // Relogio
    if (_id == "relogio" || _id == "relogio2" || _id == "tercelho") {
        var _spr_rel = asset_get_index("spr_item_relogio");
        if (_spr_rel != -1) {
            draw_sprite_ext(_spr_rel, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
    }
    // Xicara
    if (_id == "xicara" || _id == "xicara2") {
        var _spr_xic = asset_get_index("spr_item_xicara");
        if (_spr_xic != -1) {
            draw_sprite_ext(_spr_xic, 0, _cx, _cy, 1, 1, 0, c_white, 1);
            return;
        }
    }
    // Cachecol / Fio vermelho
    if (_id == "cachecol" || _id == "fio") {
        draw_set_color(make_color_rgb(178, 54, 48));
        draw_rectangle(_cx - 7, _cy - 4, _cx + 7, _cy, false);
        draw_rectangle(_cx - 2, _cy, _cx + 2, _cy + 7, false);
        return;
    }
    // Padrao por categoria (objetos/pistas fisicas)
    draw_set_color(inventory_category_color(_item.categoria));
    draw_rectangle(_cx - 7, _cy - 7, _cx + 7, _cy + 7, false);
    draw_set_color(make_color_rgb(20, 22, 20));
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_cx, _cy, string_copy(_item.nome, 1, 1));
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

function inventory_try_combine(_ia, _ib) {
    if (is_undefined(_ia) || is_undefined(_ib)) return false;

    // Combinacao fisica na jaqueta: Lanterna + Pilhas -> recarrega 100%
    if ((_ia.id == "lanterna_tatica" && _ib.id == "pilhas_extras")
        || (_ib.id == "lanterna_tatica" && _ia.id == "pilhas_extras")) {
        global.inv_battery = 100;
        global.inv_has_batteries = false;
        global.inv_msg = "Lanterna recarregada para 100%!";
        global.inv_msg_t = 180;
        som_toca("snd_clique_positivo", 0, false, 0.35);
        return true;
    }

    // Combinacao de evidencias diretamente na jaqueta
    if (variable_struct_exists(global.ev, _ia.id) && variable_struct_exists(global.ev, _ib.id)) {
        var _tipo = ev_relacao_declarada(_ia.id, _ib.id);
        if (_tipo != "") {
            global.inv_msg_t = 180;
            var _ja_descoberta = false;
            for (var i = 0; i < array_length(global.ev_props); i++) {
                var _p = global.ev_props[i];
                if (((_p.a == _ia.id && _p.b == _ib.id) || (_p.a == _ib.id && _p.b == _ia.id))
                    && _p.estado == "CONFIRMADA") {
                    _ja_descoberta = true;
                    break;
                }
            }
            if (_ja_descoberta) {
                global.inv_msg = "Essa combinacao ja esta no mural.";
                som_toca("snd_clique");
            } else {
                var _estado = dd_propor(_ia.id, _ib.id, _tipo);
                if (_tipo == "CONTRADIZ") {
                    global.inv_msg = "CONTRADICAO DESCOBERTA [CONTRADIZ]";
                } else if (_tipo == "INCONCLUSIVO") {
                    global.inv_msg = "INCONCLUSIVO: essas pistas nao sustentam conclusao.";
                } else if (_estado == "CONFIRMADA") {
                    global.inv_msg = "RELACAO DESCOBERTA: " + _tipo;
                } else {
                    global.inv_msg = "Sem conclusao nova para essas pistas.";
                }
            }
            return true;
        }
    }

    global.inv_msg = "Esses itens nao se combinam.";
    global.inv_msg_t = 120;
    som_toca("snd_clique");
    return false;
}

function inventory_step() {
    global.inv_anim = min(1, global.inv_anim + 0.11);
    if (global.inv_msg_t > 0) global.inv_msg_t--;

    var _page_delta = 0;
    if (keyboard_check_pressed(vk_pageup) || mouse_wheel_up()) _page_delta = -1;
    if (keyboard_check_pressed(vk_pagedown) || mouse_wheel_down()) _page_delta = 1;
    var _pad_count = gamepad_get_device_count();
    for (var p = 0; p < _pad_count; p++) {
        if (!gamepad_is_connected(p)) continue;
        if (gamepad_button_check_pressed(p, gp_shoulderl)) _page_delta = -1;
        if (gamepad_button_check_pressed(p, gp_shoulderr)) _page_delta = 1;
    }
    if (_page_delta != 0) inventory_change_page(_page_delta);

    var _slots = inventory_slots();

    // Navegacao entre os 12 espacos (teclado / gamepad)
    if (ui_action_pressed("down")) {
        if (global.inv_selected <= 4) global.inv_selected = min(4, global.inv_selected + 2);
        else if (global.inv_selected <= 8) global.inv_selected = min(8, global.inv_selected + 2);
        som_toca("snd_clique");
    }
    if (ui_action_pressed("up")) {
        if (global.inv_selected <= 4) global.inv_selected = max(0, global.inv_selected - 2);
        else if (global.inv_selected <= 8) global.inv_selected = max(5, global.inv_selected - 2);
        else global.inv_selected = 2;
        som_toca("snd_clique");
    }
    if (keyboard_check_pressed(ord("A")) || keyboard_check_pressed(vk_left)) {
        global.inv_selected = (global.inv_selected + 11) mod 12;
        som_toca("snd_clique");
    }
    if (keyboard_check_pressed(ord("D")) || keyboard_check_pressed(vk_right)) {
        global.inv_selected = (global.inv_selected + 1) mod 12;
        som_toca("snd_clique");
    }

    // Selecao e hover por mouse (escala 3x da superficie 426x240).
    // Usa o mesmo deslocamento _pull do desenho: enquanto a jaqueta abre, os
    // espacos se movem e o clique tem de acompanhar a posicao desenhada.
    var _mx = device_mouse_x_to_gui(0) / 3;
    var _my = device_mouse_y_to_gui(0) / 3;
    var _open = 1 - power(1 - global.inv_anim, 3);
    var _pull = floor((1 - _open) * 72);
    var _clicked_slot = -1;
    for (var s = 0; s < 12; s++) {
        var _r = inventory_slot_rect(s);
        var _dx = (s <= 4) ? -_pull : ((s <= 8) ? _pull : 0);
        var _dy = (s >= 9) ? _pull : 0;
        if (_mx >= _r[0] + _dx && _mx <= _r[2] + _dx
            && _my >= _r[1] + _dy && _my <= _r[3] + _dy) {
            if (mouse_check_button_pressed(mb_left) || mouse_check_button_pressed(mb_right)) {
                global.inv_selected = s;
                _clicked_slot = s;
            }
            break;
        }
    }

    // Equipar item principal ou examinar direto na jaqueta (tecla F)
    if (keyboard_check_pressed(ord("F"))) {
        var _fitem = _slots[global.inv_selected];
        if (!is_undefined(_fitem)) {
            if (_fitem.id == "lanterna_tatica") {
                if (global.inv_equipped == "lanterna_tatica") {
                    global.inv_equipped = "";
                    global.inv_flashlight = false;
                    global.inv_msg = "Lanterna desequipada.";
                    som_toca("snd_clique");
                } else {
                    global.inv_equipped = "lanterna_tatica";
                    global.inv_msg = "Lanterna equipada! Use F ou L fora da jaqueta para mirar.";
                    som_toca("snd_clique_positivo", 0, false, 0.35);
                }
                global.inv_msg_t = 180;
            } else {
                global.inv_msg = _fitem.nome + ": " + _fitem.desc;
                global.inv_msg_t = 220;
                som_toca("snd_clique");
            }
        }
    }

    // Combinar itens diretamente na jaqueta (C, E/Enter ou clique)
    var _combine_key = keyboard_check_pressed(ord("C"))
                    || keyboard_check_pressed(vk_enter)
                    || keyboard_check_pressed(ord("E"))
                    || mouse_check_button_pressed(mb_right)
                    || (_clicked_slot >= 0 && !is_undefined(global.inv_combine_src_item));

    var _pad_combine = false;
    var _pcount = gamepad_get_device_count();
    for (var p = 0; p < _pcount; p++) {
        if (gamepad_is_connected(p) && (gamepad_button_check_pressed(p, gp_face3) || gamepad_button_check_pressed(p, gp_face1))) {
            _pad_combine = true;
        }
    }

    if (_combine_key || _pad_combine) {
        var _sel_item = _slots[global.inv_selected];
        if (is_undefined(global.inv_combine_src_item)) {
            if (!is_undefined(_sel_item)) {
                global.inv_combine_src = global.inv_selected;
                global.inv_combine_src_item = _sel_item;
                global.inv_msg = "Selecione outro item para combinar com " + _sel_item.nome + ".";
                global.inv_msg_t = 180;
                som_toca("snd_clique");
            }
        } else if (is_undefined(_sel_item)) {
            global.inv_combine_src = -1;
            global.inv_combine_src_item = undefined;
            global.inv_msg = "Escolha um item preenchido para combinar.";
            global.inv_msg_t = 120;
            som_toca("snd_negado");
        } else if (global.inv_combine_src_item.id == _sel_item.id) {
            global.inv_combine_src = -1;
            global.inv_combine_src_item = undefined;
            global.inv_msg = "Combinacao cancelada.";
            global.inv_msg_t = 90;
        } else {
            inventory_try_combine(global.inv_combine_src_item, _sel_item);
            global.inv_combine_src = -1;
            global.inv_combine_src_item = undefined;
        }
    }

    if (inventory_toggle_pressed()
        || ui_action_pressed("cancel")
        || keyboard_check_pressed(vk_escape)) {
        if (!is_undefined(global.inv_combine_src_item) && !inventory_toggle_pressed()) {
            global.inv_combine_src = -1;
            global.inv_combine_src_item = undefined;
            global.inv_msg = "Combinacao cancelada.";
            global.inv_msg_t = 90;
        } else {
            inventory_close();
        }
    }
}

function inventory_draw() {
    var _sw = 426;
    var _sh = 240;
    var _open = 1 - power(1 - global.inv_anim, 3);

    if (!surface_exists(global.surface_inventory)) {
        global.surface_inventory = surface_create(_sw, _sh);
    }
    surface_set_target(global.surface_inventory);
    // Mundo em tempo real visivel nos cantos superiores atras dos ombros
    draw_clear_alpha(make_color_rgb(8, 9, 10), 0.44 * _open);

    var _pull = floor((1 - _open) * 72);

    // Paleta preta refinada da farda policial em 1a pessoa (POV)
    var _coat_edge    = make_color_rgb(42, 46, 54);
    var _coat_dark    = make_color_rgb(14, 15, 18);
    var _coat_mid     = make_color_rgb(25, 27, 32);
    var _lining_col   = make_color_rgb(31, 34, 41);
    var _quilt_col    = make_color_rgb(24, 26, 32);
    var _pouch_dark   = make_color_rgb(36, 39, 46);
    var _pouch_col    = make_color_rgb(48, 52, 62);
    var _pouch_flap   = make_color_rgb(58, 63, 74);
    var _stitch_col   = make_color_rgb(20, 22, 26);
    var _shirt_col    = make_color_rgb(10, 11, 13);
    var _pants_col    = make_color_rgb(22, 24, 28);
    var _skin_col     = make_color_rgb(198, 148, 122);
    var _skin_hi      = make_color_rgb(218, 170, 142);
    var _skin_shadow  = make_color_rgb(146, 102, 78);
    var _silver       = make_color_rgb(184, 190, 198);

    draw_set_alpha(_open);

    // Peito escuro (camisa preta vista de cima para baixo) + dobra sutil
    draw_set_color(_shirt_col);
    draw_rectangle(108, 0, 318, 164, false);
    draw_set_color(make_color_rgb(16, 17, 20));
    draw_rectangle(211, 0, 215, 154, false); // Linha central da camisa

    // Queixo / pescoco no topo central (olhando para baixo)
    draw_set_color(_skin_shadow);
    draw_rectangle(195, 0, 231, 8, false);
    draw_set_color(_skin_col);
    draw_rectangle(199, 0, 227, 6, false);

    // Calca, cinto e fivela metalica na base central
    draw_set_color(_pants_col);
    draw_rectangle(124, 162, 302, _sh, false);
    draw_set_color(make_color_rgb(18, 19, 22));
    draw_rectangle(212, 165, 214, _sh, false);
    draw_set_color(make_color_rgb(28, 28, 30));
    draw_rectangle(126, 153, 300, 165, false); // Cinto preto policial
    draw_set_color(make_color_rgb(46, 48, 52));
    draw_rectangle(126, 154, 300, 155, false);
    draw_set_color(_silver);
    draw_rectangle(203, 152, 223, 166, true);  // Fivela prateada
    draw_rectangle(204, 153, 222, 165, true);
    draw_rectangle(212, 156, 214, 162, false);

    // Ombros e mangas saindo das bordas inferiores laterais
    draw_set_color(_coat_mid);
    draw_triangle(0, 146, 0, _sh, 54 - _pull, 118, false);
    draw_triangle(_sw, 146, _sw, _sh, 372 + _pull, 118, false);
    draw_set_color(_coat_edge);
    draw_line(0, 146, 52 - _pull, 118);
    draw_line(_sw, 146, 374 + _pull, 118);

    // Aba esquerda da jaqueta (couro/tecido preto + forro interno acolchoado)
    draw_set_color(_coat_dark);
    draw_triangle(142 - _pull, 0, 44 - _pull, 82, 150 - _pull, 188, false);
    draw_triangle(44 - _pull, 82, 38 - _pull, _sh, 150 - _pull, 188, false);
    draw_triangle(38 - _pull, _sh, 150 - _pull, _sh, 150 - _pull, 188, false);

    draw_set_color(_lining_col);
    draw_rectangle(54 - _pull, 60, 152 - _pull, 176, false);
    // Costura acolchoada do forro esquerdo
    draw_set_color(_quilt_col);
    for (var ql = 68; ql <= 144; ql += 12) {
        draw_line(ql - _pull, 62, ql - _pull, 174);
    }
    draw_set_color(_coat_edge);
    draw_rectangle(44 - _pull, 60, 54 - _pull, 186, false); // Dobra da aba esquerda
    // Botoes metalicos na aba esquerda
    draw_set_color(_silver);
    draw_circle(49 - _pull, 78, 2, false);
    draw_circle(49 - _pull, 152, 2, false);

    // Aba direita da jaqueta (couro/tecido preto + forro interno acolchoado)
    draw_set_color(_coat_dark);
    draw_triangle(284 + _pull, 0, 382 + _pull, 82, 276 + _pull, 188, false);
    draw_triangle(382 + _pull, 82, 388 + _pull, _sh, 276 + _pull, 188, false);
    draw_triangle(388 + _pull, _sh, 276 + _pull, _sh, 276 + _pull, 188, false);

    draw_set_color(_lining_col);
    draw_rectangle(274 + _pull, 60, 372 + _pull, 176, false);
    // Costura acolchoada do forro direito
    draw_set_color(_quilt_col);
    for (var qr = 282; qr <= 366; qr += 12) {
        draw_line(qr + _pull, 62, qr + _pull, 174);
    }
    draw_set_color(_coat_edge);
    draw_rectangle(372 + _pull, 60, 382 + _pull, 186, false); // Dobra da aba direita
    // Botoes metalicos na aba direita
    draw_set_color(_silver);
    draw_circle(377 + _pull, 78, 2, false);
    draw_circle(377 + _pull, 152, 2, false);

    // Gola da farda no topo com dobra iluminada
    draw_set_color(_coat_mid);
    draw_triangle(134, 0, 196, 0, 152, 48, false);
    draw_triangle(230, 0, 292, 0, 274, 48, false);
    draw_set_color(_coat_edge);
    draw_line(196, 0, 152, 48);
    draw_line(230, 0, 274, 48);

    // Punhos da farda + Maos detalhadas puxando as duas abas
    // Mao esquerda
    draw_set_color(_coat_dark);
    draw_rectangle(8 - _pull, 102, 22 - _pull, 134, false); // Punho da manga
    draw_set_color(_skin_shadow);
    draw_rectangle(20 - _pull, 102, 48 - _pull, 134, false);
    draw_set_color(_skin_col);
    draw_rectangle(22 - _pull, 104, 46 - _pull, 130, false);
    draw_set_color(_skin_hi);
    draw_rectangle(44 - _pull, 105, 54 - _pull, 110, false); // Polegar / dedos
    draw_rectangle(44 - _pull, 112, 55 - _pull, 117, false);
    draw_rectangle(44 - _pull, 119, 54 - _pull, 124, false);
    draw_set_color(_skin_shadow);
    draw_line(44 - _pull, 111, 54 - _pull, 111);
    draw_line(44 - _pull, 118, 54 - _pull, 118);

    // Mao direita
    draw_set_color(_coat_dark);
    draw_rectangle(404 + _pull, 102, 418 + _pull, 134, false); // Punho da manga
    draw_set_color(_skin_shadow);
    draw_rectangle(378 + _pull, 102, 406 + _pull, 134, false);
    draw_set_color(_skin_col);
    draw_rectangle(380 + _pull, 104, 404 + _pull, 130, false);
    draw_set_color(_skin_hi);
    draw_rectangle(372 + _pull, 105, 382 + _pull, 110, false);
    draw_rectangle(371 + _pull, 112, 382 + _pull, 117, false);
    draw_rectangle(372 + _pull, 119, 382 + _pull, 124, false);
    draw_set_color(_skin_shadow);
    draw_line(372 + _pull, 111, 382 + _pull, 111);
    draw_line(372 + _pull, 118, 382 + _pull, 118);

    // Bolsos fixos na faixa inferior (itens-chave)
    draw_set_color(_coat_dark);
    draw_rectangle(144, 167 + _pull, 282, 204 + _pull, false);
    draw_set_color(_coat_edge);
    draw_rectangle(144, 167 + _pull, 282, 204 + _pull, true);

    // Rotulos sutis das secoes no forro
    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(108, 116, 124));
    draw_text(103 - _pull, 64, "EQUIP.");
    if (inventory_evidence_page_count() > 1) draw_text(324 + _pull, 52, "[PgUp/Dn] Roda/LB-RB");
    draw_text(324 + _pull, 64, "PISTAS " + string(global.inv_page + 1) + "/" + string(inventory_evidence_page_count()));
    draw_set_halign(fa_left);

    var _slots = inventory_slots();

    for (var s = 0; s < 12; s++) {
        var _r = inventory_slot_rect(s);
        var _dx = (s <= 4) ? -_pull : ((s <= 8) ? _pull : 0);
        var _dy = (s >= 9) ? _pull : 0;
        var _x1 = _r[0] + _dx;
        var _y1 = _r[1] + _dy;
        var _x2 = _r[2] + _dx;
        var _y2 = _r[3] + _dy;
        var _item = _slots[s];
        var _selected = (s == global.inv_selected);
        var _is_src = (s == global.inv_combine_src)
                   || (!is_undefined(global.inv_combine_src_item)
                       && !is_undefined(_item)
                       && _item.id == global.inv_combine_src_item.id);

        // Sombra do coldre/bolso
        draw_set_color(make_color_rgb(10, 11, 13));
        draw_rectangle(_x1 + 1, _y1 + 7, _x2 + 1, _y2 + 2, false);

        // Corpo do bolso + aba superior
        draw_set_color(is_undefined(_item) ? _stitch_col : _pouch_dark);
        draw_rectangle(_x1, _y1 + 5, _x2, _y2, false);
        if (!is_undefined(_item)) {
            draw_set_color(_pouch_col);
            draw_rectangle(_x1 + 1, _y1 + 6, _x2 - 1, _y2 - 1, false);
            draw_set_color(_pouch_flap);
            draw_rectangle(_x1, _y1 + 5, _x2, _y1 + 10, false);
        }
        draw_set_color(make_color_rgb(16, 18, 22));
        draw_rectangle(_x1, _y1 + 5, _x2, _y2, true);

        // Moldura de selecao em cantoneiras (mais limpa e diegetica)
        if (_is_src || _selected) {
            draw_set_color(_is_src ? make_color_rgb(240, 160, 55) : make_color_rgb(225, 228, 190));
            var _c = 5;
            // Canto superior esquerdo
            draw_line(_x1 - 2, _y1 - 1, _x1 - 2 + _c, _y1 - 1);
            draw_line(_x1 - 2, _y1 - 1, _x1 - 2, _y1 - 1 + _c);
            // Canto superior direito
            draw_line(_x2 + 2 - _c, _y1 - 1, _x2 + 2, _y1 - 1);
            draw_line(_x2 + 2, _y1 - 1, _x2 + 2, _y1 - 1 + _c);
            // Canto inferior esquerdo
            draw_line(_x1 - 2, _y2 + 1, _x1 - 2 + _c, _y2 + 1);
            draw_line(_x1 - 2, _y2 + 1 - _c, _x1 - 2, _y2 + 1);
            // Canto inferior direito
            draw_line(_x2 + 2 - _c, _y2 + 1, _x2 + 2, _y2 + 1);
            draw_line(_x2 + 2, _y2 + 1 - _c, _x2 + 2, _y2 + 1);
        }

        if (!is_undefined(_item)) {
            var _cx = (_x1 + _x2) * 0.5;
            var _cy = (_y1 + _y2) * 0.5 - 1;
            inventory_draw_icon(_item, _cx, _cy);
            if (variable_global_exists("inv_equipped") && _item.id == global.inv_equipped) {
                draw_set_color(make_color_rgb(138, 206, 118));
                draw_rectangle(_x2 - 6, _y1 + 7, _x2 - 2, _y1 + 11, false);
            }
        }
    }

    // Faixa discreta e refinada na base
    var _cur = _slots[global.inv_selected];
    draw_set_alpha(0.88 * _open);
    draw_set_color(make_color_rgb(14, 15, 18));
    draw_rectangle(36, 208, _sw - 36, 237, false);
    draw_set_alpha(_open);
    draw_set_color(make_color_rgb(46, 50, 58));
    draw_rectangle(36, 208, _sw - 36, 237, true);

    if (global.inv_msg_t > 0 && global.inv_msg != "") {
        draw_set_color(make_color_rgb(240, 160, 55));
        draw_rectangle(36, 208, 39, 237, false);
        draw_text(46, 217, global.inv_msg);
    } else if (!is_undefined(_cur)) {
        var _cc = inventory_category_color(_cur.categoria);
        draw_set_color(_cc);
        draw_rectangle(36, 208, 39, 237, false);
        draw_text(46, 211, _cur.nome);
        draw_set_color(make_color_rgb(196, 202, 182));
        var _desc = string_copy(_cur.desc, 1, 44);
        if (_cur.id == "cachecol" && global.scarf_found
            && _cur.loop >= 0 && _cur.loop < global.loop) {
            _desc = "Lembranca que sobreviveu ao loop.";
        }
        draw_text(46, 223, _desc);
        draw_set_halign(fa_right);
        draw_set_color(make_color_rgb(132, 144, 128));
        var _fhint = (_cur.id == "lanterna_tatica")
            ? ((global.inv_equipped == "lanterna_tatica") ? "[F] Desequipar  [C] Combinar" : "[F] Equipar  [C] Combinar")
            : "[F] Ver  [C] Combinar";
        draw_text(_sw - 42, 211, _fhint);
        draw_set_halign(fa_left);
    } else {
        draw_set_color(make_color_rgb(122, 134, 122));
        draw_text(46, 217, "Espaco vazio   [WASD/Mouse] Navegar   [I / Select] Fechar");
    }

    draw_set_alpha(1);
    surface_reset_target();
    draw_surface_ext(global.surface_inventory, 0, 0, 3, 3, 0, c_white, 1);
}
