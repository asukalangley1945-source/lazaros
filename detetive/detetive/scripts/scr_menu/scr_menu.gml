// ===== scr_menu: menu principal do jogo =====
// Quem chama: obj_clock (Create: menu_init; Step: menu_step; Draw GUI: menu_draw).
// O jogo abre no menu; "Novo Jogo" desemboca no prólogo, na casa do Lazaros
// (casa_start); ao fim do percurso a rua leva à delegacia (station_start).
//
// A capa e uma cena noir desenhada por codigo, com a mesma luz da "Noite
// Ambar": ceu em gradiente, predios em silhueta com janelas acesas, um poste
// com halo, rua molhada com reflexos, chuva, vinheta e o Lazaros sob o poste.
// A cena estatica mora numa surface (global.me_surf); por cima dela desenhamos
// a chuva (que se move), o titulo serifado e as opcoes.

function menu_init() {
    global.me_open = false;
    global.me_tela = 0;      // 0 = menu, 1 = como jogar
    global.me_sel = 0;       // opcao marcada
    global.pause_open = false;
    global.pause_sel = 0;
    global.pause_msg = "";
    global.pause_tela = 0;   // 0 = pausa, 1 = opcoes
    global.pause_opt = 0;    // linha marcada nas opcoes
    global.me_t = 0;         // relogio da animacao
    global.me_surf = -1;     // a cena estatica (criada na primeira draw)
    global.me_chuva = [];
    for (var i = 0; i < 80; i++) {
        array_push(global.me_chuva, {
            x: random_range(0, 1278), y: random_range(0, 720),
            l: 8 + random_range(0, 16), v: 2.5 + (i mod 4)
        });
    }
}

// As opcoes do menu, de cima para baixo
function menu_opcoes() {
    return ["Novo Jogo", "Continuar", "Como Jogar", "Sair"];
}

// "Continuar" so existe se houver save; arquivo corrompido tambem desabilita
function menu_op_off(_i) {
    var _ops = menu_opcoes();
    return (_ops[_i] == "Continuar") && !sv_existe();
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
    global.pause_open = false;
    global.me_open = true;
    global.me_tela = 0;
    global.me_sel = 0;
    // Voltar ao menu encerra uma viagem de carro em andamento e para o motor.
    if (variable_global_exists("car_snd_id") && global.car_snd_id != -1
        && audio_is_playing(global.car_snd_id)) {
        audio_stop_sound(global.car_snd_id);
    }
    if (variable_global_exists("car_snd_id")) global.car_snd_id = -1;
    if (variable_global_exists("car_active")) global.car_active = false;
}

function menu_pause_pode_abrir() {
    return !global.me_open && !global.pause_open && !global.dlg_open
        && !global.in_open && !global.nb_open && !global.mu_open
        && !global.porta_active && !global.int_zoom && !global.cs_zoom
        && global.theory_mode == 0 && global.time_loop_flash <= 0;
}

function menu_pause_abrir() {
    global.pause_open = true;
    global.pause_sel = 0;
    global.pause_msg = "";
    global.pause_tela = 0;
    global.pause_opt = 0;
}

function menu_pause_opcoes() {
    return ["Continuar", "Salvar", "Opções", "Voltar ao menu principal"];
}

function menu_pause_op_rect(_i) {
    var _y = 314 + _i * 52;
    return [382, _y - 8, 896, _y + 42];
}

function menu_pause_step() {
    if (global.pause_tela == 1) {
        menu_options_step();
        return;
    }
    if (ui_action_pressed("cancel")) {
        global.pause_open = false;
        return;
    }

    var _ops = menu_pause_opcoes();
    var _n = array_length(_ops);
    if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) {
        global.pause_sel = (global.pause_sel - 1 + _n) mod _n;
        som_toca("snd_clique");
    }
    if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) {
        global.pause_sel = (global.pause_sel + 1) mod _n;
        som_toca("snd_clique");
    }

    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _escolha = -1;
    if (ui_action_pressed("confirm")) {
        _escolha = global.pause_sel;
    } else if (mouse_check_button_pressed(mb_left)) {
        for (var i = 0; i < _n; i++) {
            var _r = menu_pause_op_rect(i);
            if (menu_hit(_gx, _gy, _r[0], _r[1], _r[2], _r[3])) {
                _escolha = i;
                break;
            }
        }
    }

    if (_escolha < 0) return;
    som_toca("snd_item");
    switch (_escolha) {
        case 0:
            global.pause_open = false;
            break;
        case 1:
            global.pause_msg = sv_gravar() ? "Save gravado." : "Nao foi possivel salvar.";
            break;
        case 2:
            global.pause_tela = 1;
            global.pause_opt = 0;
            global.pause_msg = "";
            break;
        case 3:
            global.pause_open = false;
            menu_start();
            break;
    }
}

// ---------- opcoes (acessibilidade) ----------
// Valores persistidos em ui_options.json por ui_options_save(); o jogo le
// text_scale/typewriter_cps/panel_alpha/ui_volume em todos os desenhos de UI.
function menu_opt_defs() {
    return [
        { key: "text_scale",     label: "Tamanho do texto",     min: 0.8,  max: 1.5, step: 0.05 },
        { key: "typewriter_cps", label: "Velocidade do texto",  min: 20,   max: 90,  step: 4 },
        { key: "panel_alpha",    label: "Opacidade do painel",  min: 0.55, max: 1,   step: 0.05 },
        { key: "ui_volume",      label: "Volume da interface",  min: 0,    max: 1,   step: 0.1 }
    ];
}

function menu_opt_rect(_i) {
    var _y = 320 + _i * 44;
    return [382, _y, 896, _y + 38];
}

function menu_opt_value_text(_def) {
    var _v = global.ui.options[$ _def.key];
    if (_def.key == "typewriter_cps") return string(round(_v)) + " letras/s";
    return string(round(_v * 100)) + "%";
}

function menu_opt_apply(_def, _dir) {
    var _v = global.ui.options[$ _def.key];
    var _passo = _def.step * _dir;
    var _novo = clamp(_v + _passo, _def.min, _def.max);
    // encaixa no passo para nao acumular erro de ponto flutuante
    _novo = _def.min + round((_novo - _def.min) / _def.step) * _def.step;
    global.ui.options[$ _def.key] = clamp(_novo, _def.min, _def.max);
    som_toca("snd_clique", 0, false, global.ui.options.ui_volume);
}

function menu_options_close() {
    global.pause_tela = 0;
    if (ui_options_save()) global.pause_msg = "Opções salvas.";
    else global.pause_msg = global.ui.options_error;
    som_toca("snd_clique_tonal");
}

function menu_options_step() {
    var _defs = menu_opt_defs();
    var _n = array_length(_defs);
    if (ui_action_pressed("cancel")) {
        menu_options_close();
        return;
    }

    var _cima = keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"));
    var _baixo = keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"));
    if (global.ui.pad_id >= 0) {
        _cima = _cima || gamepad_button_check_pressed(global.ui.pad_id, gp_padu);
        _baixo = _baixo || gamepad_button_check_pressed(global.ui.pad_id, gp_padd);
    }
    if (_cima) {
        global.pause_opt = (global.pause_opt - 1 + _n) mod _n;
        som_toca("snd_selecao");
    }
    if (_baixo) {
        global.pause_opt = (global.pause_opt + 1) mod _n;
        som_toca("snd_selecao");
    }

    var _menos = keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"));
    var _mais = keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"));
    if (global.ui.pad_id >= 0) {
        _menos = _menos || gamepad_button_check_pressed(global.ui.pad_id, gp_padl);
        _mais = _mais || gamepad_button_check_pressed(global.ui.pad_id, gp_padr);
    }
    if (_menos) menu_opt_apply(_defs[global.pause_opt], -1);
    if (_mais) menu_opt_apply(_defs[global.pause_opt], 1);

    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    for (var i = 0; i < _n; i++) {
        var _r = menu_opt_rect(i);
        if (!menu_hit(_gx, _gy, _r[0], _r[1], _r[2], _r[3])) continue;
        global.pause_opt = i;
        if (mouse_check_button_pressed(mb_left)) menu_opt_apply(_defs[i], 1);
        break;
    }
}

function menu_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// Retangulo da opcao _i (a area clicavel; o texto comeca em x 92)
function menu_op_rect(_i) {
    var _y = 322 + _i * 48;
    return [64, _y - 8, 540, _y + 38];
}

// "Novo Jogo": fecha o menu e comeca o dia — pelo prólogo, na casa do Lazaros
function menu_novo_jogo() {
    global.me_open = false;
    casa_start();          // o dia começa em casa: despertar -> rotina -> rua
}

// "Continuar": carrega o save (MEM + L + contadores + MUNDO) e volta ao jogo
function menu_continuar() {
    if (!sv_existe()) { global.msg = "Nenhum save encontrado."; global.msg_timer = 240; return; }
    if (!sv_carregar()) { global.msg = "O save esta corrompido."; global.msg_timer = 240; return; }
    global.me_open = false;
    if (!global.prologo.feito
        || (variable_struct_exists(global.prologo, "revisita") && global.prologo.revisita)) {
        casa_start(false);
        return;
    }
    if (global.station_active) {
        var _modo = global.st_mode;
        station_start();
        global.st_mode = _modo;
    }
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
        if (_click && !menu_hit(_gx, _gy, 318, 118, 960, 602)) {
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

// ---------- a cena da capa ----------
// Predios em silhueta, com algumas janelas acesas.
function menu_predio(_x0, _y0, _x1, _y1, _cor, _acesas, _quadro) {
    draw_set_color(_cor);
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    for (var jy = _y0 + 14; jy < _y1 - 10; jy += _quadro + 12) {
        for (var jx = _x0 + 12; jx < _x1 - 10; jx += _quadro + 14) {
            var aco = jy * 7 + jx * 13;
            if (aco mod 100 < _acesas) {
                // tres tons de lampada, para nao ficar uniforme
                var tom = (aco div 100) mod 3;
                draw_set_color((tom == 0) ? make_color_rgb(238, 200, 132)
                           : ((tom == 1) ? make_color_rgb(226, 178, 100)
                                          : make_color_rgb(246, 220, 170)));
            } else {
                draw_set_color(make_color_rgb(10, 8, 5));
            }
            draw_rectangle(jx, jy, jx + _quadro - 8, jy + _quadro - 6, false);
        }
    }
}

// O poste: poste, lamparina e o halo aditivo no ar
function menu_poste(_px) {
    draw_set_color(make_color_rgb(12, 9, 6));
    draw_rectangle(_px - 3, 268, _px + 3, 560, false);
    draw_rectangle(_px - 26, 258, _px + 26, 268, false);
    draw_set_color(make_color_rgb(30, 22, 12));
    draw_ellipse(_px - 14, 246, _px + 14, 272, false);
    draw_set_color(make_color_rgb(240, 208, 150));
    draw_ellipse(_px - 9, 250, _px + 9, 268, false);

    // halo: aneis concentricos em aditivo (o unico gradiente que da para fazer)
    gpu_set_blendmode(bm_add);
    for (var r = 190; r > 6; r -= 6) {
        var a = 0.04 * power(1 - r / 190, 1.6);
        draw_set_alpha(a);
        draw_set_color(make_color_rgb(196, 148, 62));
        draw_ellipse(_px - r, 258 - r * 0.75, _px + r, 258 + r * 0.75, false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

// A cena estatica inteira, uma unica vez, numa surface 1278x720
function menu_cena() {
    if (surface_exists(global.me_surf)) return;
    global.me_surf = surface_create(1278, 720);
    surface_set_target(global.me_surf);
    draw_clear_alpha(c_black, 1);
    draw_set_alpha(1);

    // ceu (gradiente de 470 linhas)
    for (var _sky_y = 0; _sky_y < 470; _sky_y++) {
        var _sky_t = _sky_y / 470;
        draw_set_color(make_color_rgb(round(20 + 132 * _sky_t),
                                     round(14 + 88 * _sky_t),
                                     round(9 + 41 * _sky_t)));
        draw_rectangle(0, _sky_y, 1278, _sky_y + 1, false);
    }

    // skyline longe, em silhueta
    var _sky_x = -20;
    var _sky_k = 0;
    while (_sky_x < 1278) {
        var _sky_bw = 70 + ((_sky_k * 37) mod 100);
        var _sky_bh = 120 + ((_sky_k * 53) mod 140);
        draw_set_color(make_color_rgb(20, 14, 9));
        draw_rectangle(_sky_x, 470 - _sky_bh, _sky_x + _sky_bw, 470, false);
        for (var _win_y = 470 - _sky_bh + 12; _win_y < 460; _win_y += 22) {
            for (var _win_x = _sky_x + 10; _win_x < _sky_x + _sky_bw - 12; _win_x += 20) {
                if (((_win_y * 3 + _win_x * 5) mod 100) < 10) {
                    draw_set_color(make_color_rgb(232, 194, 122));
                    draw_rectangle(_win_x, _win_y, _win_x + 7, _win_y + 9, false);
                }
            }
        }
        _sky_x += _sky_bw + 6 + ((_sky_k * 29) mod 20);
        _sky_k++;
    }

    // predios grandes a direita
    menu_predio(800, 88, 1278, 560, make_color_rgb(84, 60, 34), 74, 74);
    menu_predio(640, 210, 800, 560, make_color_rgb(52, 36, 20), 34, 34);

    menu_poste(980);

    // rua molhada
    draw_set_color(make_color_rgb(80, 56, 28));
    draw_rectangle(0, 560, 1278, 720, false);
    for (var i = 0; i < 180; i++) {
        var ry = 560 + ((i * 37) mod 150);
        var rx = (i * 61) mod 1278;
        var rw = 20 + ((i * 17) mod 100);
        draw_set_color(make_color_rgb(70 + ((i * 7) mod 50),
                                     46 + ((i * 5) mod 34),
                                     18 + ((i * 3) mod 16)));
        draw_rectangle(rx, ry, rx + rw, ry + 1, false);
    }
    // reflexo do poste no chao
    for (var i2 = 0; i2 < 80; i2++) {
        var t2 = i2 / 80;
        var rw2 = 150 * (1 - t2) + 20;
        draw_set_color(make_color_rgb(round(150 + 100 * (1 - t2)),
                                     round(104 + 70 * (1 - t2)),
                                     round(36 + 24 * (1 - t2))));
        draw_rectangle(980 - rw2 / 2, 566 + i2 * 2, 980 + rw2 / 2, 567 + i2 * 2, false);
    }

    // o Lazaros sob o poste (silhueta) e o reflexo dele
    draw_set_alpha(0.92);
    // a origem do sprite e a base centralizada: (936, 560) sao os pes
    draw_sprite_ext(spr_lazaros_down, 0, 936, 560, 4, 4, 0, make_color_rgb(10, 8, 6), 1);
    draw_set_alpha(0.35);
    draw_sprite_ext(spr_assassino_down, 0, 936, 562, 4, -4, 0, make_color_rgb(60, 45, 25), 1);
    draw_set_alpha(1);

    // vinheta: as bordas afundam
    draw_set_color(c_black);
    for (var v = 0; v < 26; v++) {
        draw_set_alpha(0.035 * (1 - v / 26));
        draw_rectangle(0, v * 4, 1278, v * 4 + 3, false);
        draw_rectangle(0, 720 - v * 4 - 3, 1278, 720 - v * 4, false);
        draw_rectangle(v * 4, 0, v * 4 + 3, 720, false);
        draw_rectangle(1278 - v * 4 - 3, 0, 1278 - v * 4, 720, false);
    }
    draw_set_alpha(1);

    surface_reset_target();
}

// A chuva, que se move por cima da cena
function menu_chuva() {
    draw_set_color(make_color_rgb(150, 130, 100));
    draw_set_alpha(0.22);
    for (var i = 0; i < array_length(global.me_chuva); i++) {
        var g = global.me_chuva[i];
        draw_line(g.x, g.y, g.x - 2, g.y + g.l);
        g.y += g.v;
        g.x -= 0.6;
        if (g.y > 720) { g.y = -20; g.x = random_range(0, 1278); }
    }
    draw_set_alpha(1);
}

// Texto com tracking (espaco entre letras), como a capa pede.
// Devolve o x onde a proxima letra cairia.
function menu_texto(_fonte, _txt, _x, _y, _cor, _esp, _sombra) {
    draw_set_font(_fonte);
    var _px = _x;
    for (var i = 1; i <= string_length(_txt); i++) {
        var ch = string_char_at(_txt, i);
        if (_sombra != undefined) {
            draw_set_color(_sombra);
            draw_text(_px + 2, _y + 3, ch);
        }
        draw_set_color(_cor);
        draw_text(_px, _y, ch);
        _px += string_width(ch) + _esp;
    }
    return _px;
}

// ---------- desenho ----------
function menu_draw() {
    var _ink    = make_color_rgb(26, 28, 25);
    var _pale   = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _chalk  = make_color_rgb(241, 239, 226);
    var _texto  = make_color_rgb(216, 201, 168);
    var _fraco  = make_color_rgb(150, 135, 110);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);

    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // a capa: a cena pronta + a chuva que se move
    menu_cena();
    draw_set_alpha(1);
    draw_surface(global.me_surf, 0, 0);
    menu_chuva();

    if (global.me_tela == 1) { menu_draw_ajuda(_ink, _pale, _orange, _chalk); return; }

    // ---------- titulo ----------
    menu_texto(fnt_titulo, "LAZAROS", 84, 78, make_color_rgb(245, 239, 226), 6,
               make_color_rgb(8, 6, 3));

    // regua do titulo, com losango
    draw_set_color(make_color_rgb(90, 66, 40));
    draw_rectangle(88, 200, 556, 202, false);
    draw_set_color(_orange);
    draw_rectangle(88, 200, 250, 202, false);
    draw_triangle(566, 201, 578, 195, 578, 207, false);
    draw_triangle(578, 195, 578, 207, 590, 201, false);

    // subtitulo
    menu_texto(fnt_menu, "Um detetive. Uma praça. Um loop.", 90, 222, _texto, 2,
               make_color_rgb(8, 6, 3));

    // ---------- opcoes ----------
    var _ops = menu_opcoes();
    for (var i = 0; i < array_length(_ops); i++) {
        var _r = menu_op_rect(i);
        var _y = _r[1] + 8;
        var _sel = (i == global.me_sel);
        var _over = menu_hit(_gx, _gy, _r[0], _r[1], _r[2], _r[3]);
        var _off = menu_op_off(i);
        if (_sel && !_off) {
            draw_set_color(_orange);
            draw_rectangle(72, _y + 4, 75, _y + 26, false);
            draw_set_color(make_color_rgb(70, 54, 34));
            draw_rectangle(118, _y + 14, 520, _y + 15, false);
        }
        var _cor = _off ? make_color_rgb(120, 112, 96)
                : ((_sel || _over) ? make_color_rgb(245, 239, 226) : _texto);
        menu_texto(fnt_menu, string_upper(_ops[i]), 92, _y, _cor, 2,
                   _sel ? make_color_rgb(8, 6, 3) : undefined);
    }

    // ---------- rodape ----------
    draw_set_font(fnt_jogo_peq);
    draw_set_color(_fraco);
    var _rod = "W/S ou setas: escolher    Enter: confirmar    F9: salvar";
    draw_set_halign(fa_center);
    draw_text(639, 660, _rod);
    draw_set_halign(fa_left);
}

// Tela "Como Jogar"
function menu_draw_ajuda(_ink, _pale, _orange, _chalk) {
    // painel escuro por cima da cena (a cena continua la, atras)
    draw_set_color(make_color_rgb(20, 15, 10));
    draw_set_alpha(0.92);
    draw_rectangle(318, 118, 960, 602, false);
    draw_set_alpha(1);
    draw_set_color(_ink);
    draw_rectangle(326, 126, 952, 594, false);
    draw_set_color(make_color_rgb(90, 66, 40));
    draw_rectangle(326, 126, 952, 128, false);
    draw_set_color(_orange);
    draw_rectangle(326, 126, 470, 128, false);

    menu_texto(fnt_menu, "COMO JOGAR", 356, 158, _orange, 3);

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
    draw_set_font(fnt_menu);
    for (var i = 0; i < array_length(_linhas); i++) {
        draw_set_color((i % 2 == 0) ? _pale : _chalk);
        draw_text(356, 214 + i * 30, _linhas[i]);
    }

    draw_set_color(make_color_rgb(150, 135, 110));
    var _volta = "Enter ou Esc volta";
    draw_set_halign(fa_center);
    draw_text(639, 520, _volta);
    draw_set_halign(fa_left);
}

function menu_options_draw() {
    var _chalk = make_color_rgb(241, 239, 226);
    var _texto = make_color_rgb(216, 201, 168);
    var _orange = make_color_rgb(217, 119, 47);
    var _defs = menu_opt_defs();
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);

    draw_set_font(fnt_jogo);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    for (var i = 0; i < array_length(_defs); i++) {
        var _r = menu_opt_rect(i);
        var _sel = (i == global.pause_opt);
        var _over = menu_hit(_gx, _gy, _r[0], _r[1], _r[2], _r[3]);
        if (_sel || _over) {
            draw_set_color(make_color_rgb(70, 54, 34));
            draw_rectangle(430, _r[1] + 19, 848, _r[1] + 20, false);
        }
        if (_sel) {
            draw_set_color(_orange);
            draw_rectangle(402, _r[1] + 8, 406, _r[1] + 30, false);
        }
        draw_set_color((_sel || _over) ? _chalk : _texto);
        draw_text(420, _r[1] + 19, _defs[i].label);
        draw_set_halign(fa_right);
        draw_text(858, _r[1] + 19, menu_opt_value_text(_defs[i]));
        draw_set_halign(fa_left);
    }

    draw_set_font(fnt_jogo_peq);
    draw_set_color(make_color_rgb(150, 135, 110));
    draw_set_halign(fa_center);
    draw_text(639, 508, "Setas: ajustar    Esc: voltar");
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

function menu_pause_draw() {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _ops = menu_pause_opcoes();
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _orange = make_color_rgb(217, 119, 47);
    var _chalk = make_color_rgb(241, 239, 226);
    var _texto = make_color_rgb(216, 201, 168);

    draw_set_alpha(0.78);
    draw_set_color(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);

    draw_set_color(make_color_rgb(20, 15, 10));
    draw_rectangle(350, 190, 928, 554, false);
    draw_set_color(make_color_rgb(90, 66, 40));
    draw_rectangle(358, 198, 920, 200, false);
    draw_set_color(_orange);
    draw_rectangle(358, 198, 504, 200, false);

    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_font(fnt_menu);
    var _titulo = (global.pause_tela == 1) ? "OPCOES" : "PAUSADO";
    var _titulo_w = string_width(_titulo) + 3 * (string_length(_titulo) - 1);
    menu_texto(fnt_menu, _titulo, (_gw - _titulo_w) / 2, 230, _orange, 3);

    if (global.pause_tela == 1) {
        menu_options_draw();
        return;
    }

    for (var i = 0; i < array_length(_ops); i++) {
        var _r = menu_pause_op_rect(i);
        var _sel = (i == global.pause_sel);
        var _over = menu_hit(_gx, _gy, _r[0], _r[1], _r[2], _r[3]);
        var _label = string_upper(_ops[i]);
        var _label_w = string_width(_label) + 2 * (string_length(_label) - 1);
        if (_sel) {
            draw_set_color(_orange);
            draw_rectangle(402, _r[1] + 8, 406, _r[1] + 30, false);
            draw_set_color(make_color_rgb(70, 54, 34));
            draw_rectangle(430, _r[1] + 19, 848, _r[1] + 20, false);
        }
        menu_texto(fnt_menu, _label, (_gw - _label_w) / 2, _r[1] + 6,
                   (_sel || _over) ? _chalk : _texto, 2);
    }

    draw_set_font(fnt_jogo_peq);
    draw_set_color(make_color_rgb(150, 135, 110));
    draw_set_halign(fa_center);
    draw_text(639, 528, global.pause_msg != "" ? global.pause_msg : "Esc: continuar");
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

function menu_cursor_draw() {
    if (global.time_loop_flash > 0) return;
    if (global.ui.last_device == "gamepad") return;

    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    if (_mx < 0 || _my < 0 || _mx >= display_get_gui_width()
        || _my >= display_get_gui_height()) return;

    var _ink = make_color_rgb(26, 28, 25);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);

    // Reticula tatica quando a lanterna esta ligada e mirando livremente
    if (variable_global_exists("inv_flashlight") && global.inv_flashlight
        && !global.inv_open && !global.pause_open && !global.me_open
        && !global.nb_open && !global.mu_open && !global.dlg_open) {
        var _r = 10;
        draw_set_alpha(0.85);
        draw_set_color(make_color_rgb(255, 236, 178));
        draw_circle(_mx, _my, _r, true);
        draw_line(_mx - _r - 4, _my, _mx - _r + 2, _my);
        draw_line(_mx + _r - 2, _my, _mx + _r + 4, _my);
        draw_line(_mx, _my - _r - 4, _mx, _my - _r + 2);
        draw_line(_mx, _my + _r - 2, _mx, _my + _r + 4);
        draw_set_color(_orange);
        draw_rectangle(_mx - 1, _my - 1, _mx + 1, _my + 1, false);
        draw_set_alpha(1);
        draw_set_color(c_white);
        return;
    }

    var _head = [1, 3, 5, 7, 9, 11, 11, 9, 7];
    var _offset = [0, 0, 0, 0, 0, 0, 0, 1, 2];

    draw_set_alpha(1);
    draw_set_color(_ink);
    for (var i = 0; i < array_length(_head); i++) {
        draw_rectangle(_mx + _offset[i], _my + i,
                       _mx + _offset[i] + _head[i] - 1, _my + i, false);
    }

    for (var i = 1; i < array_length(_head); i++) {
        draw_set_color(_pale);
        draw_rectangle(_mx + _offset[i] + 1, _my + i,
                       _mx + _offset[i] + _head[i] - 2, _my + i, false);
    }

    draw_set_color(_ink);
    draw_rectangle(_mx + 3, _my + 3, _mx + 6, _my + 6, false);
    draw_set_color(_orange);
    draw_rectangle(_mx + 4, _my + 4, _mx + 5, _my + 5, false);

    draw_set_color(_ink);
    draw_rectangle(_mx + 6, _my + 8, _mx + 8, _my + 9, false);
    draw_rectangle(_mx + 7, _my + 10, _mx + 9, _my + 11, false);
    draw_rectangle(_mx + 8, _my + 12, _mx + 10, _my + 13, false);
    draw_rectangle(_mx + 9, _my + 14, _mx + 11, _my + 15, false);
    draw_set_color(_pale);
    draw_rectangle(_mx + 7, _my + 9, _mx + 7, _my + 9, false);
    draw_rectangle(_mx + 8, _my + 11, _mx + 8, _my + 11, false);
    draw_rectangle(_mx + 9, _my + 13, _mx + 9, _my + 13, false);
    draw_set_color(c_white);
    draw_set_alpha(1);
}
