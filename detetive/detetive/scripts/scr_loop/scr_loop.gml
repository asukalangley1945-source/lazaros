// ===== scr_loop: fundacao de dados e integracao dos loops =====
// Quem chama: obj_clock (Create: lp_init + lp_monta_mundo; Step: lp_novo),
//             scr_interior e obj_npc (lp_ja_anotado).
//             obj_background continua o unico dono do tint (set_loop).
//
// Tres camadas de estado, com ciclo de vida diferente:
//   MUNDO      o que a cidade E agora. Zera a cada loop.
//   MEMORIA    registros que ficam; a disponibilidade das pistas e seletiva.
//   PERMANENTE transicao de ato. Nunca zera.
//
// O mundo mora em global.evidence_data (loop atual) e global.evidence_prev
// (loop anterior). A memoria mora em global.ev / ev_order / ev_links / ev_log /
// ev_trust / tl / notebook / ev_props / mu_pos. O permanente em chase_done /
// station_returned / scarf_found.
//
// L (a memoria do loop): { n, historico, anterior, mundo }.
//   historico  um resumo por loop: { n, tint }
//   anterior   snapshot do mundo que TERMINOU: { loop, tint, dia, diff }
//   mundo      o mundo atual: { loop, tint }
//
// Importante: evidence_data NAO e "o que o jogador ja viu" -- e o que a cidade
// DIZ neste loop. Por isso ele e montado no Create e a cada lp_novo(), antes de
// qualquer exame. Quem registra o que foi visto e a camada de evidencias
// (ev_achar); ev_loop_novo limpa as pistas do ciclo, preservando o cachecol
// quando a lembranca de Joao foi confirmada. O caderno guarda o historico.

function lp_init() {
    global.L = {
        n: 0,            // loop atual
        historico: [],   // um resumo por loop: { n, tint }
        anterior: {},    // snapshot do mundo que terminou
        mundo: {}        // mundo atual
    };

    // M1 — caderno de loops: o que o Lazaros ja viveu (MEMORIA: nunca zera).
    // Alimentado por lp_registra_loop(), em lp_novo().
    global.nb_loops = [];

    // M15 — o terceiro relogio (MUNDO): o tempo do loop. Recomeca a cada ciclo.
    global.tercelho = { loop: 0, min: 0, rotulo: "tempo do loop 0" };

    // M12 — o badalado (MUNDO): recomeça a cada loop.
    global.badalou = false;
    global.badaladas = 0;
    global.badalo_restam = 0;
    global.badalo_t = 0;

    // Listas de camadas: documentacao viva, devolvidas por lp_camadas() e
    // usadas pelo save (F7). Nao sao consultadas em tempo de execucao.
    global.lp_mundo = [
        "evidence_data", "evidence_prev", "int_found", "c2_found",
        "clues_found", "c2_count", "int_talked",
        "case1_done", "case2_done", "world_tint", "hora", "dia", "tercelho",
        "badalou", "badaladas", "npc_pos_loop"
    ];
    global.lp_memoria = [
        "ev", "ev_order", "ev_links", "ev_log", "ev_trust",
        "tl", "notebook", "ev_props", "mu_pos", "nb_notes", "theory_hipoteses",
        "nb_discovered", "nb_unread"
    ];
    global.lp_permanente = [
        "chase_done", "station_returned", "scarf_found"
    ];
}

function lp_camadas() {
    return {
        mundo: global.lp_mundo,
        memoria: global.lp_memoria,
        permanente: global.lp_permanente
    };
}

// Uma chave do mundo e um DEPOIMENTO (o que um morador diz) ou uma EVIDENCIA
// FISICA (a casa: corpo, janela, relogio, porta, xicara, chao, anomalias)?
// Nasce da categoria declarada em global.ev.
function lp_e_depoimento(_k) {
    return variable_struct_exists(global.ev, _k) && global.ev[$ _k].categoria == "Testemunha";
}

// O que mudou entre o mundo de agora (evidence_data) e o do loop anterior
// (evidence_prev), SEPARADO em depoimento e evidencia fisica. Tambem deixa em
// global.contradiction_key a ultima chave que mudou. Chave que so existe no
// mundo atual NAO e contracao -- e novidade de mundo.
// Devolve { total, depoimentos: [], evidencias: [] }.
function lp_diff() {
    var _dep = [], _evf = [];
    var _keys = ds_map_keys_to_array(global.evidence_data);
    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        if (!ds_map_exists(global.evidence_prev, _k)) continue;
        var _antes = global.evidence_prev[? _k];
        var _agora = global.evidence_data[? _k];
        if (_antes == _agora) continue;
        var _m = { chave: _k, antes: _antes, agora: _agora };
        if (lp_e_depoimento(_k)) array_push(_dep, _m);
        else array_push(_evf, _m);
        global.contradiction_key = _k;
    }
    return { total: array_length(_dep) + array_length(_evf), depoimentos: _dep, evidencias: _evf };
}

// Total de mudancas (compatibilidade com lp_novo e a tela de teoria).
function lp_diffs() {
    return lp_diff().total;
}

// Monta o mundo de um loop: o texto que a cidade diz, independente de o jogador
// ja ter examinado. Casa: int_clues.text (Caso 1) ou c2_texts (Caso 2, so as
// chaves que mudaram). Moradores: o resumo do depoimento daquele loop.
// _loop: qual loop (se omitido, o atual).
function lp_monta_mundo(_loop = -1) {
    if (_loop < 0) _loop = global.loop;
    var _caso2 = global.chase_done;

    for (var i = 0; i < array_length(global.int_clues); i++) {
        var _c = global.int_clues[i];
        var _txt = _c.text;
        if (_caso2 && variable_struct_exists(global.c2_texts, _c.key)) {
            _txt = global.c2_texts[$ _c.key];
        }
        global.evidence_data[? _c.key] = _txt;
    }

    // ATENCAO: se criar morador novo, inclua o id aqui (e em obj_clock/Create,
    // que e onde as instancias nascem).
    var _ids = ["joao", "vizinha", "maria", "pedro", "seuze", "nina", "cosme", "ritinha"];
    for (var j = 0; j < array_length(_ids); j++) {
        var _d = npc_talk_data(_ids[j], _loop);
        global.evidence_data[? _ids[j]] = _d.summary;
    }

    // M14 — mapa de movimentos: posicao de cada morador neste loop
    npc_registra_pos(_loop);
}

// Zera a camada MUNDO. A memoria NAO e tocada.
// O mundo que termina vira o "anterior" -- e com ele que o proximo loop vai
// ser comparado. case1_done e case2_done pertencem ao MUNDO: o caso recomeça
// a cada loop (P5).
function lp_reset_mundo() {
    ds_map_copy(global.evidence_prev, global.evidence_data);
    ds_map_clear(global.evidence_data);

    global.int_found = {};
    global.c2_found = {};
    global.clues_found = 0;
    global.c2_count = 0;
    global.int_talked = false;
    global.case1_done = false;
    global.case2_done = false;
    // M12 — o badalado recomeça a cada loop
    global.badalou = false;
    global.badaladas = 0;
    global.badalo_restam = 0;
    global.badalo_t = 0;

    // M14 — as posicoes por loop recomecam (npc_registra_pos monta o loop)
    global.npc_pos_loop = {};
}

// Fim do dia: snapshot do mundo que termina, reset das pistas do ciclo e da
// camada MUNDO, mundo novo, tint e loop. Registros no caderno, deducoes,
// confianca e timeline continuam. Devolve quantas coisas mudaram (para o recado).
function lp_novo() {
    // 1. o que mudou no mundo que TERMINA (separado em depoimento/evidencia)
    var _d = lp_diff();
    global.theory_contradiction_count += _d.total;

    // 2. snapshot do mundo que termina
    global.L.anterior = {
        loop: global.loop, tint: global.world_tint, dia: global.dia, diff: _d
    };

    // As pistas achadas deixam de estar disponiveis; so a lembranca confirmada
    // do cachecol atravessa o reset.
    ev_loop_novo();
    global.mu_pos = [];
    global.mu_sel = -1;
    global.mu_det = -1;
    global.mu_cmp_a = -1;
    global.mu_cmp_b = -1;
    global.inv_page = 0;
    global.inv_selected = 1;
    global.inv_combine_src = -1;
    global.inv_combine_src_item = undefined;
    global.inv_msg = "O ciclo mudou; reencontre as pistas do caso.";
    global.inv_msg_t = 180;

    // 3. o loop avanca antes de montar o mundo: o mundo novo ja e do proximo
    //    loop (os depoimentos mudam com o numero do loop)
    array_push(global.L.historico, { n: global.loop, tint: global.world_tint });
    global.dia += 1;
    global.loop += 1;
    global.L.n = global.loop;

    // 4. reset da camada MUNDO e mundo novo (registros historicos preservados)
    lp_reset_mundo();
    lp_monta_mundo();

    // 5. hora, tint e mundo atual
    global.hora = 20 * 60 + 30;
    // M15 — o terceiro tempo recomeça junto com o dia
    global.tercelho = { loop: global.loop, min: 0, rotulo: "tempo do loop " + string(global.loop) };
    if (instance_exists(obj_background)) obj_background.set_loop(global.loop);
    global.L.mundo = { loop: global.loop, tint: global.world_tint };

    // 5b. M1 — caderno de loops: registra o ciclo que terminou
    lp_registra_loop(_d);

    // 5c. M8 — bilhetes do detetive: o conteudo muda a cada loop
    nb_notes_monta(global.loop);

    // 5d. M15 — a timeline registra o comeco do terceiro tempo
    tl_add("t_tercelho_" + string(global.loop), global.hora,
           "O terceiro tempo comeca: 0 min do loop " + string(global.loop) + ".",
           "loop", "Lazaros", "tercelho", 5, global.loop, true, "Delegacia");
    if (global.loop >= 1) ev_achar("tercelho", global.loop);   // pista clara

    // 6. recado com a separacao
    if (_d.total > 0) {
        global.msg = "O mundo mudou entre os loops: " + string(array_length(_d.depoimentos))
                   + " depoimento(s) e " + string(array_length(_d.evidencias))
                   + " evidencia(s) fisica(s). (ultima: " + string(global.contradiction_key) + ") "
                   + lp_tercelho_txt();
        global.msg_timer = 300;
    } else {
        global.msg = "Amanheceu de novo. Loop " + string(global.loop) + ": a cidade nao mudou. "
                   + lp_tercelho_txt();
        global.msg_timer = 240;
    }

    // save automatico no fim do dia (o menu habilita "Continuar" se houver save)
    sv_gravar();
    return _d.total;
}

// M15 — leitura do terceiro relogio (para recados e para a timeline)
function lp_tercelho_txt() {
    if (!variable_global_exists("tercelho")) return "";
    return "Terceiro tempo: " + string(global.tercelho.min) + " min do loop "
         + string(global.tercelho.loop) + ".";
}

// Verdadeiro se o texto ja esta no caderno. O caderno e memoria (nao zera com
// o loop), entao sem isto a mesma anotacao entraria duas vezes quando o mundo
// recomeca.
function lp_ja_anotado(_txt) {
    if (!variable_global_exists("notebook")) return false;
    for (var i = 0; i < array_length(global.notebook); i++) {
        if (global.notebook[i] == _txt) return true;
    }
    return false;
}

// M1 — caderno de loops. Registra o ciclo que TERMINOU, com o resumo e as
// mudancas (depoimento e evidencia fisica, separados). Fica em global.nb_loops
// (MEMORIA) e vira paginas do caderno em notebook_build().
function lp_registra_loop(_d) {
    if (!variable_global_exists("nb_loops")) global.nb_loops = [];
    var _mud = [];
    for (var i = 0; i < array_length(_d.depoimentos); i++) array_push(_mud, _d.depoimentos[i]);
    for (var j = 0; j < array_length(_d.evidencias); j++) array_push(_mud, _d.evidencias[j]);
    var _resumo = "Loop " + string(global.L.anterior.loop) + ": "
                + string(array_length(_d.depoimentos)) + " depoimento(s) e "
                + string(array_length(_d.evidencias)) + " evidencia(s) fisica(s) mudaram.";
    array_push(global.nb_loops, {
        loop: global.L.anterior.loop,
        dia: global.L.anterior.dia,
        resumo: _resumo,
        mudancas: _mud
    });
    nb_mark_new(0, "loop_" + string(global.L.anterior.loop));
}
