// ===== scr_timeline: linha do tempo dos acontecimentos =====
// Quem chama: obj_clock (Create: tl_init, tl_seed), scr_interior/obj_npc/obj_clue
//             (tl_da_evidencia ao descobrir algo), scr_mural (desenha a aba).
//
// Cada evento tem 7 campos: hora, local, person, ev, origem, loop e conf.
// "hora" -1 = horario desconhecido (fica no fim da lista).
// A lista e mantida ordenada na insercao (busca binaria + array_insert), entao
// tl_lista() nao ordena por frame (antes era bubble sort O(n^2) a cada frame).

function tl_init() {
    global.tl = [];
}

function tl_hora_txt(_min) {
    return ev_hora_txt(_min);
}

// Registra um evento (nao duplica pelo id). Fica ja na posicao ordenada.
function tl_add(_id, _hora, _desc, _origem, _person, _ev, _conf, _loop = -1, _fixo = false, _local = "") {
    for (var i = 0; i < array_length(global.tl); i++) {
        if (global.tl[i].id == _id) return;
    }
    var _h = (_hora < 0) ? 99999 : _hora;
    // busca binaria pelo primeiro evento com horario maior (empate: depois dos
    // ja inseridos, mantendo a ordem de insercao)
    var _lo = 0, _hi = array_length(global.tl);
    while (_lo < _hi) {
        var _mid = (_lo + _hi) div 2;
        var _hm = (global.tl[_mid].hora < 0) ? 99999 : global.tl[_mid].hora;
        if (_hm <= _h) _lo = _mid + 1; else _hi = _mid;
    }
    array_insert(global.tl, _lo, {
        id: _id, hora: _hora, desc: _desc, origem: _origem,
        person: _person, ev: _ev, conf: _conf, loop: _loop, fixo: _fixo,
        local: _local
    });
}

// Eventos que o Lazaros conhece do caso mesmo sem ter achado a evidencia
function tl_seed() {
    tl_add("t_2030", 20 * 60 + 30, "Maria fecha a banca de paes.", "depoimento", "Maria", "maria", 2, -1, false, "Praca");
    tl_add("t_2050", 20 * 60 + 50, "Cozinha da casa acesa, porta entreaberta.", "depoimento", "Cosme", "cosme", 2, -1, false, "Casa do crime");
    tl_add("t_2106", 21 * 60 + 6,  "Uma porta bate forte na casa do crime.", "depoimento", "Joao e Vizinha", "vizinha", 3, -1, false, "Casa do crime");
    tl_add("t_2107", 21 * 60 + 7,  "Hora da morte. O relogio da sala para.", "exame", "A vitima", "relogio", 5, -1, false, "Casa do crime");
    tl_add("t_2110", 21 * 60 + 10, "Ritinha fecha a barraca de flores.", "depoimento", "Ritinha", "ritinha", 1, -1, false, "Praca");
}

// Quando uma evidencia e achada, ela entra na linha do tempo
function tl_da_evidencia(_id) {
    if (!ev_achada(_id)) return;
    var _e = global.ev[$ _id];
    if (_e.hora < 0) return;               // sem horario conhecido
    var _origem = (_e.categoria == "Testemunha") ? "depoimento" : "exame";
    tl_add("ev_" + _id, _e.hora, _e.desc, _origem, _e.person, _id, 3, _e.loop, false, _e.local);
}

// A lista ja esta ordenada por horario (desconhecidos por ultimo).
// Devolve o array do jogo: quem chamar nao deve modifica-lo.
function tl_lista() {
    return global.tl;
}

// Filtra por personagem, local e loop. "" (ou -1) = todos.
function tl_filtra(_person = "", _local = "", _loop = -1) {
    var _r = [];
    for (var i = 0; i < array_length(global.tl); i++) {
        var _e = global.tl[i];
        if (_person != "" && _e.person != _person) continue;
        if (_local != "" && _e.local != _local) continue;
        if (_loop >= 0 && _e.loop != _loop) continue;
        array_push(_r, _e);
    }
    return _r;
}

// Valores distintos de personagem e de local (para os seletores do mural)
function tl_persons() {
    var _r = [];
    for (var i = 0; i < array_length(global.tl); i++) {
        var _p = global.tl[i].person;
        var _ja = false;
        for (var j = 0; j < array_length(_r); j++) if (_r[j] == _p) { _ja = true; break; }
        if (!_ja) array_push(_r, _p);
    }
    return _r;
}

function tl_locals() {
    var _r = [];
    for (var i = 0; i < array_length(global.tl); i++) {
        var _l = global.tl[i].local;
        if (_l == "") continue;
        var _ja = false;
        for (var j = 0; j < array_length(_r); j++) if (_r[j] == _l) { _ja = true; break; }
        if (!_ja) array_push(_r, _l);
    }
    return _r;
}

// M6: agenda por pessoa — agrupa os eventos de cada personagem em todos os
// loops (com local e versao). Respeita o filtro de local; o filtro de loop e
// ignorado de proposito (a agenda e justamente a visao dos dois lados do loop).
function tl_agenda_pessoa(_person = "", _local = "") {
    var _f = tl_filtra(_person, _local, -1);
    var _r = [];
    for (var i = 0; i < array_length(_f); i++) {
        var _e = _f[i];
        var _p = (_e.person == "") ? "sem persona" : _e.person;
        var _g = -1;
        for (var j = 0; j < array_length(_r); j++) if (_r[j].person == _p) { _g = j; break; }
        if (_g < 0) { array_push(_r, { person: _p, eventos: [] }); _g = array_length(_r) - 1; }
        array_push(_r[_g].eventos, _e);
    }
    return _r;
}

// M12 — o badalado: o relogio da casa soa as 21h07; o numero de badaladas
// muda entre loops (1 a 3). Registra na timeline e devolve a contagem.
function tl_badalo(_loop = -1) {
    if (_loop < 0) _loop = global.loop;
    var _n = 1 + (_loop mod 3);
    global.badaladas = _n;
    tl_add("t_badalo_" + string(_loop), 21 * 60 + 7,
           "O relogio badalou " + string(_n) + " vez(es) as 21h07.",
           "exame", "Ritinha", "ritinha", 4, _loop, false, "Casa do crime");
    return _n;
}

// Toca uma badalada (o som snd_badalo; se faltar, nao toca nada)
function tl_badalo_som(_n = 1) {
    var _s = asset_get_index("snd_badalo");
    if (_s == -1) return -1;
    var _r = -1;
    for (var i = 0; i < _n; i++) _r = audio_play_sound(_s, 0, false);
    return _r;
}

function tl_conf(_c) {
    if (_c >= 5) return "certa";
    if (_c >= 3) return "provavel";
    if (_c >= 1) return "duvidosa";
    return "suposicao";
}
