// ===== scr_save: save / continuar =====
// Quem chama: scr_menu (Continuar / menu_op_off), obj_clock (Step: F9 grava;
//             lp_novo grava no fim do dia).
//
// Grava MEM (evidencias, caderno, mural, timeline, confianca) + L (loop,
// historico, anterior, mundo) + contadores + MUNDO em JSON
// ("lazaros_save.json"). O menu habilita "Continuar" só se sv_existe(); arquivo
// corrompido faz sv_carregar devolver false e o Continuar é ignorado.
//
// Cuidado: json_parse devolve map/lista; este script converte tudo de volta
// para struct (sv_de), menos evidence_data/evidence_prev, que voltam a ser
// ds_map (o resto do jogo usa ds_map_exists com eles).

function sv_existe() {
    return file_exists("lazaros_save.json");
}

// ---------- ida: deixa tudo JSON-safe (struct/array, nunca ds_map/ds_list) ----------
function sv_limpo(_v) {
    if (is_undefined(_v)) return 0;          // undefined não serializa
    if (is_real(_v) && ds_exists(_v, ds_type_map)) {
        var _s = {};
        var _k = ds_map_keys_to_array(_v);
        for (var i = 0; i < array_length(_k); i++) _s[$ _k[i]] = sv_limpo(_v[? _k[i]]);
        return _s;
    }
    if (is_real(_v) && ds_exists(_v, ds_type_list)) {
        var _a = [];
        for (var i = 0; i < ds_list_size(_v); i++) array_push(_a, sv_limpo(_v[| i]));
        return _a;
    }
    if (is_array(_v)) {
        var _a2 = [];
        for (var i2 = 0; i2 < array_length(_v); i2++) array_push(_a2, sv_limpo(_v[i2]));
        return _a2;
    }
    if (is_struct(_v)) {
        var _s2 = {};
        var _k2 = variable_struct_get_names(_v);
        for (var i3 = 0; i3 < array_length(_k2); i3++) _s2[$ _k2[i3]] = sv_limpo(_v[$ _k2[i3]]);
        return _s2;
    }
    return _v;
}

// ---------- volta: map/lista -> struct/array ----------
function sv_de(_v) {
    if (is_real(_v) && ds_exists(_v, ds_type_map)) {
        var _s = {};
        var _k = ds_map_keys_to_array(_v);
        for (var i = 0; i < array_length(_k); i++) _s[$ _k[i]] = sv_de(_v[? _k[i]]);
        return _s;
    }
    if (is_array(_v)) {
        var _a = [];
        for (var i2 = 0; i2 < array_length(_v); i2++) array_push(_a, sv_de(_v[i2]));
        return _a;
    }
    if (is_struct(_v)) {
        var _s2 = {};
        var _k2 = variable_struct_get_names(_v);
        for (var i3 = 0; i3 < array_length(_k2); i3++) _s2[$ _k2[i3]] = sv_de(_v[$ _k2[i3]]);
        return _s2;
    }
    return _v;
}

// struct -> ds_map (para evidence_data / evidence_prev)
function sv_para_map(_s) {
    var _m = ds_map_create();
    var _k = variable_struct_get_names(_s);
    for (var i = 0; i < array_length(_k); i++) _m[? _k[i]] = _s[$ _k[i]];
    return _m;
}

function sv_gravar() {
    if (variable_global_exists("casa_active") && global.casa_active) casa_sync_state();
    var _raiz = {
        ver: 1,
        mem: {
            ev:        sv_limpo(global.ev),
            ev_order:  sv_limpo(global.ev_order),
            ev_links:  sv_limpo(global.ev_links),
            ev_log:    sv_limpo(global.ev_log),
            ev_trust:  sv_limpo(global.ev_trust),
            tl:        sv_limpo(global.tl),
            notebook:  sv_limpo(global.notebook),
            ev_props:  sv_limpo(global.ev_props),
            mu_pos:    sv_limpo(global.mu_pos),
            nb_loops:  variable_global_exists("nb_loops") ? sv_limpo(global.nb_loops) : [],
            nb_notes:  variable_global_exists("nb_notes") ? sv_limpo(global.nb_notes) : [],
            nb_discovered: variable_global_exists("nb_discovered") ? sv_limpo(global.nb_discovered) : {},
            nb_unread: variable_global_exists("nb_unread") ? sv_limpo(global.nb_unread) : {},
            theory_hipoteses: variable_global_exists("theory_hipoteses") ? sv_limpo(global.theory_hipoteses) : [],
            // Itens combinados na jaqueta (ex.: envelope aberto com as chaves)
            inv_crafted: variable_global_exists("inv_crafted") ? sv_limpo(global.inv_crafted) : {}
        },
        L: sv_limpo(global.L),
        contadores: {
            loop: global.loop, dia: global.dia, hora: global.hora,
            clues_found: global.clues_found, c2_count: global.c2_count,
            int_talked: global.int_talked,
            case1_done: global.case1_done, case2_done: global.case2_done,
            chase_done: global.chase_done,
            station_returned: global.station_returned,
            scarf_found: global.scarf_found,
            theory_contradiction_count: global.theory_contradiction_count,
            total_clues: global.total_clues,
            station_active: global.station_active,
            st_mode: variable_global_exists("st_mode") ? global.st_mode : "inicio",
            st_brief_loop: variable_global_exists("st_brief_loop") ? global.st_brief_loop : -1,
            // Cutscene de carro: um save no meio da viagem precisa retomar a cena
            // e o relógio (senão o jogo volta de dia, sem delegacia nem carro).
            car_active: variable_global_exists("car_active") ? global.car_active : false,
            car_t: variable_global_exists("car_t") ? global.car_t : 0,
            car_dur: variable_global_exists("car_dur") ? global.car_dur : 360,
            car_hora0: variable_global_exists("car_hora0") ? global.car_hora0 : 8 * 60,
            casa_active: variable_global_exists("casa_active") ? global.casa_active : false,
            interior: global.interior, chase_active: global.chase_active,
            dlg_open: global.dlg_open, nb_open: global.nb_open,
            theory_mode: global.theory_mode, mu_open: global.mu_open,
            time_loop_flash: global.time_loop_flash,
            porta_active: global.porta_active,
            spawn_x: global.spawn_x, spawn_y: global.spawn_y,
            px: instance_exists(obj_player) ? obj_player.x : -1,
            py: instance_exists(obj_player) ? obj_player.y : -1,
            inv_equipped: variable_global_exists("inv_equipped") ? global.inv_equipped : "",
            inv_battery: variable_global_exists("inv_battery") ? global.inv_battery : 60,
            inv_has_batteries: variable_global_exists("inv_has_batteries") ? global.inv_has_batteries : true,
            inv_flashlight: variable_global_exists("inv_flashlight") ? global.inv_flashlight : false,
            // Prólogo: o que ele já fez na manhã (para não repetir o prólogo)
            prologo: variable_global_exists("prologo") ? sv_limpo(global.prologo) : {}
        },
        mundo: {
            evidence_data:  sv_limpo(global.evidence_data),
            evidence_prev: sv_limpo(global.evidence_prev),
            int_found:      sv_limpo(global.int_found),
            c2_found:       sv_limpo(global.c2_found),
            tercelho:       variable_global_exists("tercelho") ? sv_limpo(global.tercelho) : 0,
            npc_pos_loop:   variable_global_exists("npc_pos_loop") ? sv_limpo(global.npc_pos_loop) : 0
        }
    };

    var _txt = json_stringify(_raiz);
    if (is_undefined(_txt) || _txt == "") return false;
    var _f = file_text_open_write("lazaros_save.json");
    if (_f < 0) return false;
    file_text_write_string(_f, _txt);
    file_text_close(_f);
    return true;
}

function sv_carregar() {
    if (!sv_existe()) return false;
    var _f = file_text_open_read("lazaros_save.json");
    if (_f < 0) return false;
    var _txt = "";
    while (!file_text_eof(_f)) {
        _txt += file_text_read_string(_f);
        file_text_readln(_f);
    }
    file_text_close(_f);
    if (_txt == "") return false;

    var _raiz = json_parse(_txt);
    if (is_undefined(_raiz)) return false;
    if (!is_struct(_raiz) && (!is_real(_raiz) || !ds_exists(_raiz, ds_type_map))) return false;
    _raiz = sv_de(_raiz);
    if (!variable_struct_exists(_raiz, "mem") || !variable_struct_exists(_raiz, "L")
        || !variable_struct_exists(_raiz, "contadores")) return false;
    var _c = _raiz.contadores;
    if (!is_struct(_c) || !variable_struct_exists(_c, "loop")) return false;
    var _loop = _c.loop;
    if (!is_real(_loop) || _loop < 0 || _loop != floor(_loop)) return false;

    // MEM
    var _mem = _raiz.mem;
    global.ev = _mem.ev;
    global.ev_order = _mem.ev_order;
    // Migração de save anterior à observação ambiental da fotografia.
    ev_registra("foto", "A fotografia", "Tres pessoas na moldura. O rosto do meio foi raspado com uma lamina.",
                "exame na sala", "Casa do crime", -1, "A vitima", "Objeto", 2);
    global.ev_links = _mem.ev_links;
    global.ev_log = _mem.ev_log;
    global.ev_trust = _mem.ev_trust;
    global.tl = _mem.tl;
    global.notebook = _mem.notebook;
    global.ev_props = _mem.ev_props;
    global.mu_pos = _mem.mu_pos;
    // M1 — caderno de loops (save antigo nao tem esta chave)
    if (variable_struct_exists(_mem, "nb_loops")) global.nb_loops = _mem.nb_loops;
    else global.nb_loops = [];
    // M8 — bilhetes do detetive (save antigo nao tem esta chave)
    if (variable_struct_exists(_mem, "nb_notes")) global.nb_notes = _mem.nb_notes;
    else global.nb_notes = [];
    // Memoria permanente de descobertas do caderno (reconstroi de saves antigos se faltar)
    if (variable_struct_exists(_mem, "nb_discovered") && is_struct(_mem.nb_discovered)) {
        global.nb_discovered = _mem.nb_discovered;
    } else {
        global.nb_discovered = {};
    }
    if (variable_struct_exists(_mem, "nb_unread") && is_struct(_mem.nb_unread)) {
        global.nb_unread = _mem.nb_unread;
    } else {
        global.nb_unread = {};
    }
    // M7 — hipoteses concorrentes (save antigo nao tem esta chave)
    if (variable_struct_exists(_mem, "theory_hipoteses")) global.theory_hipoteses = _mem.theory_hipoteses;
    else global.theory_hipoteses = [];
    if (!variable_global_exists("theory_suspects")) global.theory_suspects = th_suspects();
    if (array_length(global.theory_hipoteses) == 0) th_monta();
    // Itens combinados na jaqueta (save antigo nao tem esta chave)
    if (variable_struct_exists(_mem, "inv_crafted") && is_struct(_mem.inv_crafted)) global.inv_crafted = _mem.inv_crafted;
    else global.inv_crafted = {};

    // L
    global.L = _raiz.L;

    // contadores / estado
    global.loop = _c.loop;
    global.dia = _c.dia;
    global.hora = _c.hora;
    global.clues_found = _c.clues_found;
    global.c2_count = _c.c2_count;
    global.int_talked = _c.int_talked;
    global.case1_done = _c.case1_done;
    global.case2_done = _c.case2_done;
    global.chase_done = _c.chase_done;
    global.station_returned = _c.station_returned;
    global.scarf_found = _c.scarf_found;
    global.theory_contradiction_count = _c.theory_contradiction_count;
    global.total_clues = _c.total_clues;
    global.station_active = _c.station_active;
    global.st_mode = variable_struct_exists(_c, "st_mode") ? _c.st_mode : "inicio";
    global.st_brief_loop = variable_struct_exists(_c, "st_brief_loop") ? _c.st_brief_loop : -1;
    // Cutscene de carro (save antigo nao tem estas chaves)
    global.car_active = variable_struct_exists(_c, "car_active") ? _c.car_active : false;
    global.car_t = variable_struct_exists(_c, "car_t") ? _c.car_t : 0;
    global.car_dur = variable_struct_exists(_c, "car_dur") ? _c.car_dur : 360;
    global.car_hora0 = variable_struct_exists(_c, "car_hora0") ? _c.car_hora0 : 8 * 60;
    if (global.car_active) car_som_inicia();
    global.casa_active = variable_struct_exists(_c, "casa_active") ? _c.casa_active : false;
    global.interior = _c.interior;
    global.chase_active = _c.chase_active;
    // Interfaces transitórias (diálogo, caderno, mural e teoria) não são
    // retomadas: as falas/páginas/animação não vão para o save e restaurar o
    // estado aberto lia dados vazios. "Continuar" volta para a exploração
    // limpa; o caderno e o mural reabrem com Tab/M.
    global.dlg_open = false;
    global.nb_open = false;
    global.theory_mode = 0;
    global.mu_open = false;
    global.time_loop_flash = _c.time_loop_flash;
    global.porta_active = _c.porta_active;
    global.spawn_x = _c.spawn_x;
    global.spawn_y = _c.spawn_y;

    // MUNDO (volta a ser ds_map)
    var _w = _raiz.mundo;
    global.evidence_data = sv_para_map(_w.evidence_data);
    global.evidence_prev = sv_para_map(_w.evidence_prev);
    global.int_found = _w.int_found;
    global.c2_found = _w.c2_found;
    // M15 — terceiro relogio (save antigo nao tem esta chave)
    if (variable_struct_exists(_w, "tercelho") && is_struct(_w.tercelho)) global.tercelho = _w.tercelho;
    else global.tercelho = { loop: _c.loop, min: 0, rotulo: "tempo do loop " + string(_c.loop) };
    // M14 — mapa de movimentos (save antigo nao tem esta chave)
    if (variable_struct_exists(_w, "npc_pos_loop") && is_struct(_w.npc_pos_loop)) global.npc_pos_loop = _w.npc_pos_loop;
    else global.npc_pos_loop = {};

    if (instance_exists(obj_player) && _c.px >= 0) {
        obj_player.x = _c.px;
        obj_player.y = _c.py;
    }
    if (variable_struct_exists(_c, "inv_equipped")) global.inv_equipped = _c.inv_equipped;
    if (variable_struct_exists(_c, "inv_battery")) global.inv_battery = _c.inv_battery;
    if (variable_struct_exists(_c, "inv_has_batteries")) global.inv_has_batteries = _c.inv_has_batteries;
    if (variable_struct_exists(_c, "inv_flashlight")) global.inv_flashlight = _c.inv_flashlight;

    // Prólogo: save antigo não tem esta chave
    if (variable_struct_exists(_c, "prologo") && is_struct(_c.prologo)
        && variable_struct_exists(_c.prologo, "feito")) {
        global.prologo = _c.prologo;
    } else {
        // Saves antigos já estavam no jogo antes da abertura na casa.
        global.prologo.feito = true;
        global.prologo.saida = true;
    }
    nb_sync_discovered();
    return true;
}
