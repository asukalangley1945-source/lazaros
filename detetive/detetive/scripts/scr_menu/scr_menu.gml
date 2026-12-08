// ===== scr_menu: menu principal do jogo =====
// Quem chama: obj_clock (Create: menu_init; Step: menu_step; Draw GUI: menu_draw).
// O jogo abre no menu; "Novo Jogo" desemboca na delegacia (station_start).
// Tudo desenhado por codigo, no mesmo estilo do mural (madeira, tinta e papel).

function menu_init() {
    global.me_open = false;
    global.me_tela = 0;      // 0 = menu, 1 = como jogar
    global.me_sel = 0;       // opcao marcada
    global.me_t = 0;         // relogio da animacao (brilho do titulo)
}

// As opcoes do menu, de cima para baixo
function menu_opcoes() {
    return ["Novo Jogo", "Continuar", "Como Jogar", "Sair"];
}

// "Continuar" so existe se houver save; arquivo corrompido tambem desabilita
function menu_op_off(_i) {
    return (menu_opcoes()[_i] == "Continuar") && !sv_existe();
}

// Navegacao que pula as opcoes desabilitadas
function menu_nav(_delta) {
    var _ops = menu_opcoes();
    var _n = array_length(_ops);
    var _i = global.me_sel;
    for (var k = 0; k < _n; k++) {
        _i = (_i + _delta + _n) mod _n;
        if (!menu_op_off(_i)) break;
    }
    global.me_sel = _i;
}

// Abre o menu (e para o jogo enquanto ele estiver aberto)
function menu_start() {
    global.me_open = true;
    global.me_tela = 0;
    global.me_sel = 0;
}

function menu_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// Retangulo da opcao _i (as quatro tem o mesmo tamanho, uma embaixo da outra)
function menu_op_rect(_i) {
    return [ 409, 366 + _i * 54, 409 + 460, 366 + _i * 54 + 48 ];
}

// "Novo Jogo": fecha o menu e comeca o dia na delegacia
function menu_novo_jogo() {
    global.me_open = false;
    station_start();
    global.msg = "Lazaros chega a delegacia. Mais um dia de servico.";
    global.msg_timer = 200;
}

// "Continuar": carrega o save (MEM + L + contadores + MUNDO) e volta ao jogo
function menu_continuar() {
    if (!sv_existe()) { global.msg = "Nenhum save encontrado."; global.msg_timer = 240; return; }
    if (!sv_carregar()) { global.msg = "O save esta corrompido."; global.msg_timer = 240; return; }
    global.me_open = false;
    global.msg = "Save carregado. Loop " + string(global.loop) + ".";
    global.msg_timer = 240;
    // a posicao do jogador foi restaurada por sv_carregar()
}

// ---------- passo ----------
function menu_step() {
    global.me_t++;
    var _ops = menu_opcoes();
    var _n = array_length(_ops);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);

    // --- tela de ajuda: qualquer tecla ou clique fora volta ---
    if (global.me_tela == 1) {
        if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)
            || keyboard_check_pressed(vk_escape)) {
            global.me_tela = 0;
            som_toca("snd_clique_tonal");
            return;
        }
        if (_click && !menu_hit(_gx, _gy, 326, 126, 952, 594)) {
            global.me_tela = 0;
            som_toca("snd_clique_tonal");
        }
        return;
    }

    // --- navegar ---
    if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
        menu_nav(-1);
        som_toca("snd_clique");
    }
    if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
        menu_nav(1);
        som_toca("snd_clique");
    }

    var _escolha = -1;
    if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
        _escolha = global.me_sel;
    } else if (_click) {
        for (var i = 0; i < _n; i++) {
            var _r = menu_op_rect(i);
            if (menu_hit(_gx, _gy, _r[0], _r[1], _r[2], _r[3])) { _escolha = i; break; }
        }
    }
    if (_escolha < 0 || menu_op_off(_escolha)) return;

    som_toca("snd_item");
    switch (_ops[_escolha]) {
        case "Novo Jogo":  menu_novo_jogo(); break;
        case "Continuar":  menu_continuar(); break;
        case "Como Jogar": global.me_tela = 1; global.me_sel = 0; break;
        case "Sair":       game_end(); break;
    }
}

// ---------- desenho ----------
function menu_draw() {
    var _ink    = make_color_rgb(26, 28, 25);
    var _pale   = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _chalk  = make_color_rgb(241, 239, 226);
    var _sage   = make_color_rgb(127, 146, 114);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);

    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // escuro por cima do mundo (a praca continua la, esperando)
    draw_set_color(c_black);
    draw_set_alpha(0.80);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);

    if (global.me_tela == 1) { menu_draw_ajuda(_ink, _pale, _orange, _chalk); return; }

    // moldura de madeira
    draw_set_color(make_color_rgb(58, 46, 38));
    draw_rectangle(318, 118, 960, 602, false);
    draw_set_color(_ink);
    draw_rectangle(326, 126, 952, 594, false);

    // titulo (escala 4: a fonte do jogo tem 16px)
    var _es = 4;
    var _tit = "L A Z A R O S";
    var _tw = string_width(_tit) * _es;
    var _tx = 639 - _tw / 2;
    draw_set_font(fnt_jogo);
    draw_set_color(c_black);
    draw_text_transformed(_tx + 4, 158, _tit, _es, _es, 0);
    draw_set_color(_orange);
    draw_text_transformed(_tx, 154, _tit, _es, _es, 0);

    // subtitulo
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_pale);
    var _sub = "Um detetive. Uma praca. Um loop.";
    draw_text(639 - string_width(_sub) / 2, 226, _sub);

    // o Lazaros, em pixel art, embaixo do titulo
    // (origem do sprite e a base centrada: em y=352 ele ocupa 256..352, sem
    //  cobrir o titulo nem o subtitulo)
    draw_set_color(c_black);
    draw_set_alpha(0.35);
    draw_ellipse(639 - 26, 352, 639 + 26, 364, false);
    draw_set_alpha(1);
    draw_sprite_ext(spr_lazaros_down, 0, 639, 352, 3, 3, 0, c_white, 1);

    // opcoes
    var _ops = menu_opcoes();
    for (var i = 0; i < array_length(_ops); i++) {
        var _r = menu_op_rect(i);
        var _x0 = _r[0]; var _y0 = _r[1]; var _x1 = _r[2]; var _y1 = _r[3];
        var _sel = (i == global.me_sel);
        var _over = menu_hit(_gx, _gy, _x0, _y0, _x1, _y1);
        var _off = menu_op_off(i);
        draw_set_color(_ink);
        draw_rectangle(_x0, _y0, _x1, _y1, false);
        draw_set_color(_sel && !_off ? _orange : _sage);
        draw_rectangle(_x0, _y0, _x0 + 6, _y1, false);
        draw_set_font(fnt_jogo_peq);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        if (_off) draw_set_color(make_color_rgb(120, 120, 120));
        else draw_set_color((_sel || _over) ? _chalk : _pale);
        draw_text((_x0 + _x1) / 2, (_y0 + _y1) / 2 + 1, _ops[i]);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }

    // rodape
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_sage);
    var _rod = "W/S ou setas: escolher   Enter: confirmar   F9: salvar";
    draw_text(639 - string_width(_rod) / 2, 582, _rod);
}

// Tela "Como Jogar"
function menu_draw_ajuda(_ink, _pale, _orange, _chalk) {
    draw_set_color(make_color_rgb(58, 46, 38));
    draw_rectangle(318, 118, 960, 602, false);
    draw_set_color(_ink);
    draw_rectangle(326, 126, 952, 594, false);

    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    draw_text(356, 150, "C O M O   J O G A R");

    var _linhas = [
        "WASD ou setas ....... andar",
        "E ................... examinar, falar, entrar",
        "Tab ................. caderno de anotacoes",
        "M ................... mural de investigacao",
        "Q ................... apresentar evidencia (numa conversa)",
        "T ................... teoria / acusar",
        "Mouse ............... varrer a casa em busca de pistas",
        "F9 .................. salvar (o menu tem Continuar)",
        "Esc ................. voltar / fechar"
    ];
    draw_set_font(fnt_jogo_peq);
    for (var i = 0; i < array_length(_linhas); i++) {
        draw_set_color((i % 2 == 0) ? _pale : _chalk);
        draw_text(356, 208 + i * 30, _linhas[i]);
    }

    draw_set_color(_sage);
    var _volta = "Enter ou Esc volta";
    draw_text(639 - string_width(_volta) / 2, 500, _volta);
}
