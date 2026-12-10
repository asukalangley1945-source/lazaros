// ===== scr_interrogate: confrontar personagens com evidencias =====
// Quem chama: scr_dialog (tecla Q abre), obj_clock (Step/Draw GUI), scr_mural.
//
// O jogador so pode apresentar evidencias ja descobertas. A resposta e definida
// pelos dados (npc_ev_data), e a reacao usa as mesmas etiquetas {emo} dos retratos.

function interrog_init() {
    global.in_open = false;
    global.in_npc = "";
    global.in_sel = -1;
    global.in_msg = "";
    global.ev_trust = {};     // M10: npc -> { medo, respeito, cumplicidade } (-5 a 5)
}

function interrog_lista() {
    var _l = ev_lista();
    if (variable_global_exists("inv_crafted")
        && variable_struct_exists(global.inv_crafted, "bilhete_envelope")
        && global.inv_crafted.bilhete_envelope) {
        array_push(_l, "bilhete_envelope");
    }
    return _l;
}

function interrog_open() {
    if (array_length(interrog_lista()) == 0) {
        // P14: antes o interrogatorio abria em silêncio, sem nenhum aviso
        global.msg = "Ainda nao ha evidencias para apresentar.";
        global.msg_timer = 240;
        return;
    }
    global.in_open = true;
    global.in_sel = 0;
    global.in_msg = "";
    som_toca("snd_item");
}

function interrog_close() {
    global.in_open = false;
    som_toca("snd_clique_tonal");
}

// Hit-test local (P10: antes o interrogatorio usava interior_hit, de
// scr_interior, o que acoplava os dois sistemas)
function interrog_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// M10 — confianca em 3 eixos. O NPC teme, respeita e/ou cumula com o detetive.
// Save antigo guardava um numero unico: ev_trust() converte na leitura.
function ev_trust(_npc) {
    if (!variable_struct_exists(global.ev_trust, _npc)) {
        return { medo: 0, respeito: 0, cumplicidade: 0 };
    }
    var _v = global.ev_trust[$ _npc];
    if (is_struct(_v)) return _v;
    var _n = is_undefined(_v) ? 0 : _v;   // migracao: numero antigo vira respeito
    return { medo: 0, respeito: _n, cumplicidade: 0 };
}

function ev_eixo(_npc, _eixo) {
    var _t = ev_trust(_npc);
    if (!variable_struct_exists(_t, _eixo)) return 0;
    return _t[$ _eixo];
}

// Move UM eixo. _eixo: "medo", "respeito" ou "cumplicidade".
function ev_confia(_npc, _delta, _eixo = "respeito") {
    var _t = ev_trust(_npc);
    var _v = _t[$ _eixo] + _delta;
    _t[$ _eixo] = clamp(_v, -5, 5);
    global.ev_trust[$ _npc] = _t;
}

// id da evidencia do proprio NPC (para comparar com as regras do caso)
function interrog_npc_ev(_npc) {
    switch (_npc) {
        case "João": return "joao";
        case "Vizinha": return "vizinha";
        case "Maria": return "maria";
        case "Pedro": return "pedro";
        case "Seu Zé": return "seuze";
        case "Nina": return "nina";
        case "Cosme": return "cosme";
        case "Dona Ritinha": return "ritinha";
    }
    return "";
}

// A evidencia contradiz o que o NPC disse?
// Nasce dos dados: regra CONTRADIZ entre a evidencia e o relato do NPC, ou o
// campo "contradiz" da propria resposta. Nada de texto solto.
function contradiz(_npc, _ev) {
    var _ne = interrog_npc_ev(_npc);
    if (_ne != "" && ev_relacao_declarada(_ev, _ne) == "CONTRADIZ") return true;
    var _r = npc_ev_data(_npc, _ev);
    if (!is_undefined(_r) && variable_struct_exists(_r, "contradiz")) return _r.contradiz;
    return false;
}

// A confianca do NPC ja e suficiente para liberar esta fala?
// M10: checa um eixo (padrao "respeito", que e a confianca classica).
function requer_conf(_npc, _nivel, _eixo = "respeito") {
    return ev_eixo(_npc, _eixo) >= _nivel;
}

function interrog_step() {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);
    var _lista = interrog_lista();

    if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(ord("Q"))) { interrog_close(); return; }

    if (array_length(_lista) > 0) {
        if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
            global.in_sel = (global.in_sel + 1) mod array_length(_lista);
            som_toca("snd_clique");
        }
        if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
            global.in_sel = (global.in_sel - 1 + array_length(_lista)) mod array_length(_lista);
            som_toca("snd_clique");
        }
    }
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(ord("E"))) { interrog_apresenta(); return; }
    // M10: abordagens que movem os eixos (além de apresentar evidência)
    if (keyboard_check_pressed(ord("P"))) { interrog_aborda(1); return; }
    if (keyboard_check_pressed(ord("A"))) { interrog_aborda(2); return; }

    if (!_click) return;
    // lista de evidencias (x 60..560, y 200..560, uma linha por 34)
    for (var i = 0; i < array_length(_lista); i++) {
        var _y0 = 200 + i * 34;
        if (interrog_hit(_gx, _gy, 60, _y0, 560, _y0 + 30)) {
            global.in_sel = i;
            som_toca("snd_clique");
            return;
        }
    }
    for (var b = 0; b < 4; b++) {
        var _br = interrog_btn(b);
        if (interrog_hit(_gx, _gy, _br[0], _br[1], _br[2], _br[3])) {
            if (b == 0) interrog_apresenta();
            else if (b == 1) interrog_aborda(1);
            else if (b == 2) interrog_aborda(2);
            else interrog_close();
            return;
        }
    }
}

// M10: os 4 botoes do interrogatorio (0 apresentar, 1 prometer, 2 pressionar,
// 3 voltar). Unica fonte de geometria (desenho e hit-test).
function interrog_btn(_i) {
    var _x0 = [60, 200, 340, 480];
    var _x1 = [190, 330, 470, 560];
    return [ _x0[_i], 590, _x1[_i], 630 ];
}

// M10: abordagem sem evidencia. Prometer move cumplicidade (e tira medo);
// pressionar move medo (e tira respeito). Cada eixo ganha uma fala.
function interrog_aborda(_modo) {
    var _npc = global.dlg_name;
    interrog_close();
    if (_modo == 1) {
        ev_confia(_npc, 1, "cumplicidade");
        ev_confia(_npc, -1, "medo");
        global.in_msg = "Voce promete protecao. Cumplicidade sobe, medo desce.";
        dialog_start(_npc, ["{emo:neutro}Entao a gente pode conversar direito, detetive."],
                     global.dlg_spr, global.dlg_port_spr, true);
    } else {
        ev_confia(_npc, 1, "medo");
        ev_confia(_npc, -1, "respeito");
        global.in_msg = "Voce pressiona. O medo sobe, o respeito desce.";
        dialog_start(_npc, ["{emo:assustado}Nao precisa gritar, detetive. Eu digo o que eu sei."],
                     global.dlg_spr, global.dlg_port_spr, true);
    }
    som_toca("snd_clique");
}

function interrog_apresenta() {
    var _lista = interrog_lista();
    if (global.in_sel < 0 || global.in_sel >= array_length(_lista)) return;
    var _id = _lista[global.in_sel];
    var _npc = global.dlg_name;
    var _r = npc_ev_data(_npc, _id);
    interrog_close();

    if (is_undefined(_r)) {
        global.in_msg = "";
        dialog_start(_npc, ["{emo:neutro}Nao sei o que isso prova, detetive."], global.dlg_spr, global.dlg_port_spr, true);
        return;
    }

    // fala que exige confianca: enquanto o NPC nao confia, ele se recusa
    if (variable_struct_exists(_r, "req") && !requer_conf(_npc, _r.req)) {
        global.in_msg = "Ele ainda nao confia em voce (respeito " + string(ev_eixo(_npc, "respeito"))
                      + ", esta fala pede " + string(_r.req) + ").";
        dialog_start(_npc, ["{emo:raiva}Voce chega com isso e acha que eu vou abrir o jogo?",
                            "{emo:neutro}Primeiro ganhe a minha confianca, detetive."],
                     global.dlg_spr, global.dlg_port_spr, true);
        return;
    }

    // M11 — silencio como resposta (gatilho declarado)
    var _calado = false;
    if (variable_struct_exists(_r, "silencio") && _r.silencio) {
        _calado = true;
        if (variable_struct_exists(_r, "gatilho") && _r.gatilho == "baixa_confianca") {
            _calado = ev_eixo(_npc, "respeito") < 1;
        }
    }
    if (_calado) {
        array_push(global.notebook, _npc + " (confrontado com " + ev_nome(_id) + "): silencio.");
        ev_log(_npc, _id, "Silencio de " + _npc + " ao ver " + ev_nome(_id) + ".");
        global.in_msg = _npc + " se recusa a falar. (gatilho: " + _r.gatilho + ")";
        dialog_start(_npc, _r.lines, global.dlg_spr, global.dlg_port_spr, true);
        return;
    }
    // era resposta de silencio, mas o gatilho nao disparou: usa a fala 2
    var _resumo = _r.resumo;
    var _lines = _r.lines;
    if (variable_struct_exists(_r, "silencio") && _r.silencio) {
        if (variable_struct_exists(_r, "resumo2")) _resumo = _r.resumo2;
        if (variable_struct_exists(_r, "lines2")) _lines = _r.lines2;
    }

    // registra: caderno, log do mural, memoria de confianca
    array_push(global.notebook, _npc + " (confrontado com " + ev_nome(_id) + "): " + _resumo);
    ev_log(_npc, _id, _resumo);
    if (variable_struct_exists(_r, "confia")) {
        var _eixo = variable_struct_exists(_r, "eixo") ? _r.eixo : "respeito";
        ev_confia(_npc, _r.confia, _eixo);
    }
    if (variable_struct_exists(_r, "flag")) global[$ _r.flag] = true;

    dialog_start(_npc, _lines, global.dlg_spr, global.dlg_port_spr, true);
}

function interrog_draw() {
    var _ink = make_color_rgb(26, 28, 25);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _slate = make_color_rgb(70, 70, 122);
    var _chalk = make_color_rgb(241, 239, 226);
    var _red = make_color_rgb(190, 46, 52);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _lista = interrog_lista();

    // painel por cima da caixa de diálogo
    draw_set_alpha(0.96);
    draw_set_color(_ink);
    draw_rectangle(40, 170, 580, 660, false);
    draw_set_alpha(1);
    draw_set_color(_slate);
    draw_rectangle(40, 170, 580, 172, false);
    draw_rectangle(40, 658, 580, 660, false);
    draw_rectangle(40, 170, 42, 660, false);
    draw_rectangle(578, 170, 580, 660, false);

    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    draw_text(60, 182, "APRESENTAR EVIDENCIA");
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_pale);
    // M10: os 3 eixos da confianca
    var _tr = ev_trust(global.dlg_name);
    draw_text(60, 208 - 16, global.dlg_name + "  -  medo " + string(_tr.medo)
              + "  respeito " + string(_tr.respeito) + "  cumplicidade " + string(_tr.cumplicidade));

    for (var i = 0; i < array_length(_lista); i++) {
        var _y0 = 200 + i * 34;
        var _id = _lista[i];
        var _e = (_id == "bilhete_envelope")
            ? { nome: "Bilhete do envelope", hora: -1, hora_txt: "" }
            : global.ev[$ _id];
        var _sel = (i == global.in_sel);
        var _over = interrog_hit(_gx, _gy, 60, _y0, 560, _y0 + 30);
        if (_sel || _over) {
            draw_set_color(_sel ? _orange : _slate);
            draw_rectangle(60, _y0, 560, _y0 + 30, false);
        }
        draw_set_color(_sel ? _ink : _chalk);
        draw_text(70, _y0 + 8, _e.nome);
        if (_e.hora >= 0) {
            draw_set_halign(fa_right);
            draw_set_color(_sel ? _ink : _pale);
            draw_text(552, _y0 + 8, _e.hora_txt);
            draw_set_halign(fa_left);
        }
        // evidencia que contradiz o relato deste NPC
        if (contradiz(global.dlg_name, _lista[i])) {
            draw_set_color(_red);
            draw_text(500, _y0 + 8, "!");
        }
    }

    // recado (ex.: falta de confianca para liberar uma fala)
    if (global.in_msg != "") {
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_chalk);
        var _mt = global.in_msg;
        if (string_width(_mt) > 480) _mt = string_copy(_mt, 1, 80) + "...";
        draw_text(60, 638, _mt);
    }

    // M10: 4 botoes (Apresentar / Prometer / Pressionar / Voltar)
    var _b0 = interrog_btn(0), _b1 = interrog_btn(1), _b2 = interrog_btn(2), _b3 = interrog_btn(3);
    interrog_botao(_b0[0], _b0[1], _b0[2], _b0[3], "Apresentar (E)", _orange, _ink);
    interrog_botao(_b1[0], _b1[1], _b1[2], _b1[3], "Prometer (P)", _slate, _chalk);
    interrog_botao(_b2[0], _b2[1], _b2[2], _b2[3], "Pressionar (A)", _slate, _chalk);
    interrog_botao(_b3[0], _b3[1], _b3[2], _b3[3], "Voltar", _slate, _chalk);
}

function interrog_botao(_x0, _y0, _x1, _y1, _label, _col, _txt) {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _over = interrog_hit(_gx, _gy, _x0, _y0, _x1, _y1);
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

// ---------- as respostas ----------
// Retorna { lines, resumo, confia, flag } ou undefined. So vale para evidencias
// que aquele NPC realmente tem algo a dizer.
function npc_ev_data(_npc, _ev) {
    if (_npc == "João") {
        if (_ev == "relogio") return {
            lines: ["{emo:assustado}O relogio? Eu so sei que olhei o relogio da barraca quando ouvi a porta.", "{emo:triste}21h06, detetive. Eu juro pelo que eu tenho."],
            resumo: "Joao confirma que usou o relogio da barraca: 21h06.", confia: 1, eixo: "respeito" };
        if (_ev == "nina") return {
            lines: ["{emo:surpreso}A Nina viu o cachecol? Entao... entao nao era sonho meu.", "{emo:assustado}Eu lembro do cachecol vermelho. Eu juro que lembro."],
            resumo: "Joao, confrontado com o relato da Nina, confirma o cachecol vermelho.", confia: 2, eixo: "cumplicidade", flag: "scarf_found", req: 1 };
        if (_ev == "maria") return {
            lines: ["{emo:raiva}A Maria? Ela fecha a banca e vai embora. Eu fiquei aqui.", "{emo:neutro}Mas... as vezes eu cochilo no banco. Nao vi nada de mais."],
            resumo: "Joao admite que cochila no banco; a afirmacao de Maria nao fecha.", confia: -1 };
        if (_ev == "bilhete_envelope") return {
            lines: ["{emo:assustado}Nao confie no relogio da praca? Eu... eu juro que nao mexi nos ponteiros, detetive!", "{emo:triste}Mas ja vi alguem rondando o coreto antes da hora."],
            resumo: "Joao se assusta com o bilhete sobre o relogio da praca.", confia: 1, eixo: "medo" };
    }
    if (_npc == "Vizinha") {
        if (_ev == "porta") return {
            lines: ["{emo:neutro}A porta da casa do crime? Eu ouvi ela bater, sim.", "{emo:assustado}Mas tinha outra coisa: bateu como quem fecha e torna a fechar."],
            resumo: "A vizinha confirma a porta, mas diz que o barulho parecia repetido.", confia: 1 };
        if (_ev == "relogio") return {
            lines: ["{emo:triste}Relogio nenhum eu vi, detetive. So ouvi.", "{emo:surpreso}Mas o senhor esta dizendo que ele marcou a hora? Entao alguem mandou parar."],
            resumo: "A vizinha nao viu o relogio, mas aceita que ele marcou a hora.", confia: 1 };
        if (_ev == "bilhete_envelope") return {
            lines: ["{emo:assustado}Um bilhete sem remetente falando das 21h07? Isso da calafrio, detetive.", "{emo:neutro}Alguem sabia o que ia acontecer antes mesmo do crime."],
            resumo: "A vizinha estranha quem enviou o bilhete avisando sobre as 21h07.", confia: 1, eixo: "respeito" };
    }
    if (_npc == "Maria") {
        if (_ev == "joao") return {
            lines: ["{emo:neutro}O Joao? Estava sentado, sim. Eu vi da minha banca.", "{emo:triste}Por que a pergunta? Ele e gente boa."],
            resumo: "Maria mantem que João estava na praça.", confia: 0 };
        if (_ev == "fio") return {
            lines: ["{emo:raiva}Vermelho? Eu nao sei de nada. Pergunte a outra pessoa."],
            resumo: "Maria se recusa a falar do fio vermelho.",
            silencio: true, gatilho: "evidencia", confia: 0 };
    }
    if (_npc == "Pedro") {
        if (_ev == "relogio") return {
            lines: ["{emo:raiva}Eu troquei a bateria, sim. O dono achou que ia parar.", "{emo:neutro}Se ela estava nova, o relogio nao parou por causa dela. Foi alguem."],
            resumo: "Pedro confirma a bateria nova: alguem parou o relogio de proposito.", confia: 1, eixo: "respeito" };
        if (_ev == "corpo") return {
            lines: ["{emo:assustado}Eu so conserto coisa, detetive. Nao mexo com defunto.", "{emo:neutro}Mas a gente ouve coisa nessa rua. Eu ouvi a porta duas vezes."],
            resumo: "Pedro nega mexer no corpo, mas confirma ter ouvido a porta duas vezes.", confia: 0, eixo: "medo", req: 1 };
    }
    if (_npc == "Seu Zé") {
        if (_ev == "xicara") return {
            lines: ["{emo:raiva}Cha quente? Eu nao vi ninguem entrar, detetive.", "{emo:assustado}Mas... se alguem serviu cha, essa pessoa estava lá dentro. Com ele."],
            resumo: "Seu Ze se contradiz: ninguem entrou, mas alguem serviu cha.", confia: -2, eixo: "medo" };
        if (_ev == "nina") return {
            lines: ["{emo:surpreso}A menina do cachecol? Eu vi um vulto, sim. Pensei que fosse capa de chuva.", "{emo:triste}Naquela noite eu bebi muito. Pode ter sido qualquer coisa."],
            resumo: "Seu Ze admite ter visto um vulto, mas a memoria e fragil.", confia: -1 };
        if (_ev == "cachecol") return {
            lines: ["{emo:assustado}Eu nao vi nada, detetive. Me deixe em paz."],
            resumo: "Seu Ze se recusa a falar do cachecol.",
            silencio: true, gatilho: "baixa_confianca",
            resumo2: "Seu Ze acaba falando do vulto vermelho.",
            lines2: ["{emo:assustado}Foi so um vulto... com algo vermelho. Eu juro."],
            confia: -1 };
    }
    if (_npc == "Nina") {
        if (_ev == "cachecol") return {
            lines: ["{emo:assustado}Era vermelho, sim. Eu tenho certeza. Era comprido.", "{emo:triste}Por que todo mundo fala como se eu tivesse inventado?"],
            resumo: "Nina reafirma o cachecol vermelho quando confrontada.", confia: 1 };
        if (_ev == "fio") return {
            lines: ["{emo:surpreso}Entao o fio era dele. Eu sabia. Eu sabia que nao era gato.", "{emo:raiva}E ainda dizem que eu sonhei."],
            resumo: "O fio vermelho confirma o que Nina viu: o cachecol existiu.", confia: 2, eixo: "cumplicidade", req: 1 };
        if (_ev == "corpo") return {
            lines: ["{emo:triste}Eu nao quero falar disso. Eu vi o corpo, mas nao vou falar."],
            resumo: "Nina se recusa a falar do corpo.",
            silencio: true, gatilho: "evidencia", confia: 0 };
    }
    if (_npc == "Cosme") {
        if (_ev == "xicara") return {
            lines: ["{emo:neutro}A cozinha estava acesa as 20h50, eu disse.", "{emo:surpreso}Entao alguem ja estava la dentro, servindo cha. Antes de tudo."],
            resumo: "Cosme aceita que alguem estava na casa antes do crime.", confia: 1, eixo: "respeito" };
    }
    if (_npc == "Dona Ritinha") {
        if (_ev == "relogio") return {
            lines: ["{emo:triste}Era 21h07, eu olhei o relogio da praca.", "{emo:assustado}Sempre achei que aquela casa tinha dois relogios. Um badalava, o outro nao."],
            resumo: "Ritinha reafirma o badalado das 21h07.", confia: 0 };
        if (_ev == "relogio2") return {
            lines: ["{emo:surpreso}21h02? Nao... eu juro que ouvi as 21h07.", "{emo:triste}Entao o tempo mudou de verdade. Entao nao era a minha cabeca."],
            resumo: "Ritinha se convence de que o tempo mudou entre os loops.", confia: 2, eixo: "respeito" };
        if (_ev == "bilhete_envelope") return {
            lines: ["{emo:surpreso}Eu sempre disse que aquele relogio enganava! Quem mandou esse bilhete sabia de alguma coisa."],
            resumo: "Ritinha reforca que o relogio da praca nao e confiavel.", confia: 1, eixo: "respeito" };
    }
    return undefined;
}
