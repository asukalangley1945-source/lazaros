// ===== scr_timeline: linha do tempo dos acontecimentos =====
// Quem chama: obj_clock (Create: tl_init, tl_seed), scr_evidence/scr_interior/obj_npc
//             (tl_add ao descobrir algo), scr_mural (desenha a aba).
//
// Cada evento: { id, hora (minutos), desc, origem, person, ev, conf, loop, fixo }
// "hora" -1 = horario desconhecido (fica no fim da lista).

function tl_init() {
    global.tl = [];
}

function tl_hora_txt(_min) {
    return ev_hora_txt(_min);
}

// Registra um evento (nao duplica pelo id)
function tl_add(_id, _hora, _desc, _origem, _person, _ev, _conf, _loop = -1, _fixo = false) {
    for (var i = 0; i < array_length(global.tl); i++) {
        if (global.tl[i].id == _id) return;
    }
    array_push(global.tl, {
        id: _id, hora: _hora, desc: _desc, origem: _origem,
        person: _person, ev: _ev, conf: _conf, loop: _loop, fixo: _fixo
    });
}

// Eventos que o Lazaros conhece do caso mesmo sem ter achado a evidencia
function tl_seed() {
    tl_add("t_2030", 20 * 60 + 30, "Maria fecha a banca de paes.", "depoimento", "Maria", "maria", 2);
    tl_add("t_2050", 20 * 60 + 50, "Cozinha da casa acesa, porta entreaberta.", "depoimento", "Cosme", "cosme", 2);
    tl_add("t_2106", 21 * 60 + 6,  "Uma porta bate forte na casa do crime.", "depoimento", "Joao e Vizinha", "vizinha", 3);
    tl_add("t_2107", 21 * 60 + 7,  "Hora da morte. O relogio da sala para.", "exame", "A vitima", "relogio", 5);
    tl_add("t_2110", 21 * 60 + 10, "Ritinha fecha a barraca de flores.", "depoimento", "Ritinha", "ritinha", 1);
}

// Quando uma evidencia e achada, ela entra na linha do tempo
function tl_da_evidencia(_id) {
    if (!ev_achada(_id)) return;
    var _e = global.ev[$ _id];
    if (_e.hora < 0) return;               // sem horario conhecido
    var _origem = (_e.categoria == "Testemunha") ? "depoimento" : "exame";
    tl_add("ev_" + _id, _e.hora, _e.desc, _origem, _e.person, _id, 3, _e.loop);
}

function tl_lista() {
    var _l = [];
    for (var i = 0; i < array_length(global.tl); i++) array_push(_l, global.tl[i]);
    // ordena por horario (desconhecidos por ultimo), mantendo a ordem de insercao em empate
    var _n = array_length(_l);
    for (var i = 0; i < _n - 1; i++) {
        for (var j = 0; j < _n - 1 - i; j++) {
            var _a = _l[j];
            var _b = _l[j + 1];
            var _ha = (_a.hora < 0) ? 99999 : _a.hora;
            var _hb = (_b.hora < 0) ? 99999 : _b.hora;
            if (_ha > _hb) { var _t = _l[j]; _l[j] = _l[j + 1]; _l[j + 1] = _t; }
        }
    }
    return _l;
}

function tl_conf(_c) {
    if (_c >= 5) return "certa";
    if (_c >= 3) return "provavel";
    if (_c >= 1) return "duvidosa";
    return "suposicao";
}
