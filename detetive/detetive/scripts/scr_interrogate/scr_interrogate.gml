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
    global.ev_trust = {};     // npc -> confianca (-5 a 5)
}

function interrog_open() {
    if (array_length(ev_lista()) == 0) return;
    global.in_open = true;
    global.in_sel = 0;
    global.in_msg = "";
    som_toca("snd_item");
}

function interrog_close() {
    global.in_open = false;
    som_toca("snd_clique_tonal");
}

// Confianca do NPC com o detetive (comeca em 0)
function ev_trust(_npc) {
    if (!variable_struct_exists(global.ev_trust, _npc)) return 0;
    return global.ev_trust[$ _npc];
}

function ev_confia(_npc, _delta) {
    var _v = ev_trust(_npc) + _delta;
    global.ev_trust[$ _npc] = clamp(_v, -5, 5);
}

function interrog_step() {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);
    var _lista = ev_lista();

    if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(ord("Q"))) { interrog_close(); return; }

    if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
        global.in_sel = (global.in_sel + 1) mod array_length(_lista);
        som_toca("snd_clique");
    }
    if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
        global.in_sel = (global.in_sel - 1 + array_length(_lista)) mod array_length(_lista);
        som_toca("snd_clique");
    }
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(ord("E"))) { interrog_apresenta(); return; }

    if (!_click) return;
    // lista de evidencias (x 60..560, y 200..560, uma linha por 34)
    for (var i = 0; i < array_length(_lista); i++) {
        var _y0 = 200 + i * 34;
        if (interior_hit(_gx, _gy, 60, _y0, 560, _y0 + 30)) {
            global.in_sel = i;
            som_toca("snd_clique");
            return;
        }
    }
    if (interior_hit(_gx, _gy, 60, 590, 300, 630)) { interrog_apresenta(); return; }
    if (interior_hit(_gx, _gy, 320, 590, 560, 630)) { interrog_close(); return; }
}

function interrog_apresenta() {
    var _lista = ev_lista();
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

    // registra: caderno, log do mural, memoria de confianca
    array_push(global.notebook, _npc + " (confrontado com " + ev_nome(_id) + "): " + _r.resumo);
    ev_log(_npc, _id, _r.resumo);
    if (variable_struct_exists(_r, "confia")) ev_confia(_npc, _r.confia);
    if (variable_struct_exists(_r, "flag")) global[$ _r.flag] = true;

    dialog_start(_npc, _r.lines, global.dlg_spr, global.dlg_port_spr, true);
}

function interrog_draw() {
    var _ink = make_color_rgb(26, 28, 25);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _slate = make_color_rgb(70, 70, 122);
    var _chalk = make_color_rgb(241, 239, 226);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _lista = ev_lista();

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
    draw_text(60, 208 - 16, global.dlg_name + "  -  confianca " + string(ev_trust(global.dlg_name)));

    for (var i = 0; i < array_length(_lista); i++) {
        var _y0 = 200 + i * 34;
        var _e = global.ev[$ _lista[i]];
        var _sel = (i == global.in_sel);
        var _over = interior_hit(_gx, _gy, 60, _y0, 560, _y0 + 30);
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
    }

    interrog_botao(60, 590, 300, 630, "Apresentar (E)", _orange, _ink);
    interrog_botao(320, 590, 560, 630, "Voltar", _slate, _chalk);
}

function interrog_botao(_x0, _y0, _x1, _y1, _label, _col, _txt) {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _over = interior_hit(_gx, _gy, _x0, _y0, _x1, _y1);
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
            resumo: "Joao confirma que usou o relogio da barraca: 21h06.", confia: 1 };
        if (_ev == "nina") return {
            lines: ["{emo:surpreso}A Nina viu o cachecol? Entao... entao nao era sonho meu.", "{emo:assustado}Eu lembro do cachecol vermelho. Eu juro que lembro."],
            resumo: "Joao, confrontado com o relato da Nina, confirma o cachecol vermelho.", confia: 2, flag: "scarf_found" };
        if (_ev == "maria") return {
            lines: ["{emo:raiva}A Maria? Ela fecha a banca e vai embora. Eu fiquei aqui.", "{emo:neutro}Mas... as vezes eu cochilo no banco. Nao vi nada de mais."],
            resumo: "Joao admite que cochila no banco; a afirmacao de Maria nao fecha.", confia: -1 };
    }
    if (_npc == "Vizinha") {
        if (_ev == "porta") return {
            lines: ["{emo:neutro}A porta da casa do crime? Eu ouvi ela bater, sim.", "{emo:assustado}Mas tinha outra coisa: bateu como quem fecha e torna a fechar."],
            resumo: "A vizinha confirma a porta, mas diz que o barulho parecia repetido.", confia: 1 };
        if (_ev == "relogio") return {
            lines: ["{emo:triste}Relogio nenhum eu vi, detetive. So ouvi.", "{emo:surpreso}Mas o senhor esta dizendo que ele marcou a hora? Entao alguem mandou parar."],
            resumo: "A vizinha nao viu o relogio, mas aceita que ele marcou a hora.", confia: 1 };
    }
    if (_npc == "Maria") {
        if (_ev == "joao") return {
            lines: ["{emo:neutro}O Joao? Estava sentado, sim. Eu vi da minha banca.", "{emo:triste}Por que a pergunta? Ele e gente boa."],
            resumo: "Maria mantem que João estava na praça.", confia: 0 };
    }
    if (_npc == "Pedro") {
        if (_ev == "relogio") return {
            lines: ["{emo:raiva}Eu troquei a bateria, sim. O dono achou que ia parar.", "{emo:neutro}Se ela estava nova, o relogio nao parou por causa dela. Foi alguem."],
            resumo: "Pedro confirma a bateria nova: alguem parou o relogio de proposito.", confia: 1 };
        if (_ev == "corpo") return {
            lines: ["{emo:assustado}Eu so conserto coisa, detetive. Nao mexo com defunto.", "{emo:neutro}Mas a gente ouve coisa nessa rua. Eu ouvi a porta duas vezes."],
            resumo: "Pedro nega mexer no corpo, mas confirma ter ouvido a porta duas vezes.", confia: 0 };
    }
    if (_npc == "Seu Zé") {
        if (_ev == "xicara") return {
            lines: ["{emo:raiva}Cha quente? Eu nao vi ninguem entrar, detetive.", "{emo:assustado}Mas... se alguem serviu cha, essa pessoa estava lá dentro. Com ele."],
            resumo: "Seu Ze se contradiz: ninguem entrou, mas alguem serviu cha.", confia: -2 };
        if (_ev == "nina") return {
            lines: ["{emo:surpreso}A menina do cachecol? Eu vi um vulto, sim. Pensei que fosse capa de chuva.", "{emo:triste}Naquela noite eu bebi muito. Pode ter sido qualquer coisa."],
            resumo: "Seu Ze admite ter visto um vulto, mas a memoria e fragil.", confia: -1 };
    }
    if (_npc == "Nina") {
        if (_ev == "cachecol") return {
            lines: ["{emo:assustado}Era vermelho, sim. Eu tenho certeza. Era comprido.", "{emo:triste}Por que todo mundo fala como se eu tivesse inventado?"],
            resumo: "Nina reafirma o cachecol vermelho quando confrontada.", confia: 1 };
        if (_ev == "fio") return {
            lines: ["{emo:surpreso}Entao o fio era dele. Eu sabia. Eu sabia que nao era gato.", "{emo:raiva}E ainda dizem que eu sonhei."],
            resumo: "O fio vermelho confirma o que Nina viu: o cachecol existiu.", confia: 2 };
    }
    if (_npc == "Cosme") {
        if (_ev == "xicara") return {
            lines: ["{emo:neutro}A cozinha estava acesa as 20h50, eu disse.", "{emo:surpreso}Entao alguem ja estava la dentro, servindo cha. Antes de tudo."],
            resumo: "Cosme aceita que alguem estava na casa antes do crime.", confia: 1 };
    }
    if (_npc == "Dona Ritinha") {
        if (_ev == "relogio") return {
            lines: ["{emo:triste}Era 21h07, eu olhei o relogio da praca.", "{emo:assustado}Sempre achei que aquela casa tinha dois relogios. Um badalava, o outro nao."],
            resumo: "Ritinha reafirma o badalado das 21h07.", confia: 0 };
        if (_ev == "relogio2") return {
            lines: ["{emo:surpreso}21h02? Nao... eu juro que ouvi as 21h07.", "{emo:triste}Entao o tempo mudou de verdade. Entao nao era a minha cabeca."],
            resumo: "Ritinha se convence de que o tempo mudou entre os loops.", confia: 2 };
    }
    return undefined;
}
