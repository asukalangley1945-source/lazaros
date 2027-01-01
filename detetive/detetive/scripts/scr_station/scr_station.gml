// ===== scr_station: a delegacia (transição da abertura e retornos, em vista lateral) =====
// Ao chegar da rua, Lazaros anda com A/D ou setas, fala com o policial (E)
// e sai pela porta da esquerda (E) para a praça.
// Reaproveita personagens e móveis do scr_chase (chase_r, chase_lamp, chase_door...).
// Quem chama: obj_clock (Create: station_init + station_start, Step: station_step, Draw GUI: station_draw).
// Três jeitos de chegar aqui (global.st_mode): "inicio" (começo do jogo), "loop" (clarão do 1º loop)
// e "volta" (o Lazaros aperta E na entrada sul da praça, obj_player).

#macro ST_FEET 206     // altura dos pés (mesmo chão do corredor da perseguição)
#macro ST_OFF -150     // a cena sobe na tela para a caixa de diálogo não cobrir os personagens
#macro ST_POL 300      // posição do policial
#macro ST_DOOR 56      // posição da porta da rua
#macro ST_MAXX 236     // limite à direita do Lazaros (fica na frente da mesa)

function station_init() {
    global.station_active = false;
    global.st_surf = -1;
    car_cutscene_init();
    global.st_mode = "inicio";     // "inicio", "loop" ou "volta" (quem chama station_start define depois)
    global.st_brief_loop = -1;     // em que loop o policial já explicou o caso
    global.st_note = "O caso: um homem foi encontrado morto na casa azul, ao lado da praça, ontem às 21h07. O relógio da sala parou na hora exata. Falar com os moradores da praça e examinar a casa.";

    // Policial: mesmo molde do Lazaros (18 colunas), boné e farda azul
    global.st_body_pol = [
        "......KKKKKK......", "....KKKKKKKKKK....", "...KKKkkkkKKKKK...", "...KKKKKKKKKKKK...", "...KKKKKkkkkkkk...",
        "...KKKKKSSSSSSS...", "...KKKKKSSSSESS...", "...KKKKsSSSSESSS..", "....KKKsSSMMMMM...", ".....KsSSSSSSSS...",
        "......sssSSSSS....", ".......ssSS.......", ".....CCCCWWW......", "....CCcccCCWT.....", "...CCCccCCCCT.....",
        "...CCCccdCCGT.....", "...CCCccdCCCC.....", "...CCCccdCCCC.....", "...CCCCcdCCCC.....", "...CCCCSSCCCC.....",
        "...CCCCSSCCCC....."];
    global.st_pal_pol = {
        K: make_color_rgb(30, 38, 74),    k: make_color_rgb(214, 178, 62),
        S: make_color_rgb(214, 164, 124), s: make_color_rgb(184, 134, 100), E: make_color_rgb(26, 28, 25),
        M: make_color_rgb(64, 42, 30),
        C: make_color_rgb(38, 56, 102),   c: make_color_rgb(62, 84, 134),   d: make_color_rgb(26, 36, 68),
        W: make_color_rgb(226, 230, 214), T: make_color_rgb(20, 22, 30),    G: make_color_rgb(232, 198, 84),
        P: make_color_rgb(32, 44, 80),    p: make_color_rgb(22, 28, 54),    B: make_color_rgb(14, 14, 16)
    };
}

function station_start() {
    global.station_active = true;
    global.st_state = 0;           // 0 = entrada, 1 = livre, 2 = saindo
    global.st_t = 0;
    global.st_px = 110;
    global.st_face = 1;
    global.st_anim = 0;
    global.st_moving = false;
    global.st_mode = "inicio";
    global.st_briefed = (global.st_brief_loop == global.loop);   // já ouviu o caso neste loop?
    global.st_in_dlg = false;
    global.st_near_pol = false;
    global.st_near_door = false;
    global.st_hint = "";
    global.st_hint_t = 0;
    global.st_flash_cd = 0;
}

function station_finish() {
    global.station_active = false;
    som_toca("snd_porta_fecha");
    if (global.st_mode == "loop") {
        global.msg = "Já sei disso. Parece que já vivi este momento antes...";
        global.msg_timer = 240;
    } else if (global.st_mode == "volta") {
        global.msg = "Lazaros volta para a praça.";
        global.msg_timer = 240;
    } else {
        car_cutscene_start();
    }
}

// Pode sair pela porta? (depois de ouvir o caso; quem volta no meio do dia sai quando quiser)
function station_can_leave() {
    return global.st_briefed || global.st_mode == "volta";
}

// Já existe essa anotação no caderno?
function station_notebook_has(_txt) {
    for (var n = 0; n < array_length(global.notebook); n++) {
        if (global.notebook[n] == _txt) return true;
    }
    return false;
}

function station_talk() {
    var _lines;
    if (!global.st_briefed) {
        // A chegada depois do prólogo é de manhã; o retorno do loop acontece às
        // 20:30, e a mesma fala não pode dizer "Bom dia" à noite. Usa a mesma
        // régua da luz da cena (st_mode "inicio" + hora < 18:00) para saves
        // antigos que ainda guardavam a delegacia ativa às 20:30.
        var _saudacao = (global.st_mode == "inicio" && global.hora < 18 * 60)
            ? "{emo:neutro}Bom dia, detetive Lazaros. Acabou de chegar um chamado de assassinato numa cidade vizinha."
            : "{emo:neutro}Boa noite, detetive Lazaros. O dia passou; a cidade silenciou, mas temos um assassinato.";
        _lines = [
            _saudacao,
            "{emo:neutro}Um morador foi encontrado morto ontem à noite, numa casa azul ao lado da praça. A vizinha chamou a polícia.",
            "{emo:neutro}O relógio da sala parou às 21h07, a hora exata da morte. Sem arrombamento, sem digitais, sem testemunhas. Tudo limpo demais.",
            "{emo:neutro}Os moradores da praça devem ter visto alguma coisa. Fale com eles e examine a casa. O corpo ainda está lá dentro.",
            "{emo:assustado}E detetive... cuidado. Esse caso tem algo de estranho. Boa sorte."
        ];
    } else {
        var _prog = global.chase_done
            ? "Até agora o senhor achou " + string(global.c2_count) + " de " + string(global.c2_total) + " mudanças na casa."
            : "Até agora o senhor achou " + string(global.clues_found) + " de " + string(global.total_clues) + " pistas.";
        _lines = [
            "{emo:neutro}De volta, detetive? " + _prog,
            "{emo:neutro}A casa azul fica ao lado da praça, é só sair pela porta e seguir em frente.",
            "{emo:neutro}Fale com os moradores e examine tudo. Qualquer detalhe pode ser a chave."
        ];
        // M5 — Ramos tambem guarda uma carta do Lazaros (o espelho do carteiro)
        if (global.loop >= 1) {
            array_push(_lines, "{emo:neutro}E detetive... achei isto no seu escaninho. Parece a sua letra: \"O carteiro guarda o que o loop esquece.\"");
        }
    }
    var _port = asset_get_index("spr_port_policial");
    dialog_start("Policial Ramos", _lines, -1, _port);
    if (_port == -1) global.dlg_port_fn = station_portrait_pol;   // sem o retrato importado, desenha o busto pixelado
}

// Busto do policial para a caixa de diálogo (chamado pelo dialog_draw em x=66, y=516)
function station_portrait_pol(_x, _y) {
    var _px = 9;                                   // tamanho do "pixel" do retrato
    for (var r = 0; r < 16; r++) {                 // 16 linhas: cabeça e ombros
        var _line = global.st_body_pol[r];
        for (var c = 1; c <= string_length(_line); c++) {
            var _ch = string_char_at(_line, c);
            if (_ch == ".") continue;
            draw_set_color(global.st_pal_pol[$ _ch]);
            var _bx = _x + 2 + (c - 1) * _px;
            var _by = _y + 16 + r * _px;           // encosta embaixo da moldura
            draw_rectangle(_bx, _by, _bx + _px - 1, _by + _px - 1, false);
        }
    }
}

// ---------- lógica ----------
function station_step() {
    global.st_t += 1;

    // conversa aberta: só ela responde
    if (global.dlg_open) {
        sfx_passos(false);
        dialog_step();
        global.st_in_dlg = true;
        return;
    }
    if (global.st_in_dlg) {
        global.st_in_dlg = false;
        // só conta como "ouviu o caso" se chegou à última fala (Esc no meio não vale)
        if (!global.st_briefed) {
            if (global.dlg_i >= array_length(global.dlg_lines) - 1) {
                global.st_briefed = true;
                global.st_brief_loop = global.loop;
                if (!station_notebook_has(global.st_note)) {
                    array_push(global.notebook, global.st_note);   // o caso vai para o caderno
                    nb_mark_new(3, "loc_casa_crime");
                    nb_mark_new(0, "caso_briefing");
                }
            } else {
                global.st_hint = "Ouça o policial até o fim.";
                global.st_hint_t = 150;
            }
        }
    }

    if (global.st_hint_t > 0) global.st_hint_t -= 1;
    if (variable_global_exists("st_flash_cd") && global.st_flash_cd > 0) global.st_flash_cd -= 1;

    if (global.st_state == 1 && !global.dlg_open && !global.inv_open
        && variable_global_exists("inv_flashlight") && global.inv_flashlight) {
        var _pol_gx = ST_POL * 3;
        var _pol_gy = (ST_FEET - 40) * 3 + ST_OFF;
        if ((!variable_global_exists("st_flash_cd") || global.st_flash_cd <= 0)
            && point_distance(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _pol_gx, _pol_gy) < 62) {
            global.st_hint = "Policial Ramos: Abaixe essa lanterna dos meus olhos, detetive!";
            global.st_hint_t = 150;
            global.st_flash_cd = 360;
        }
    }

    if (global.st_state == 0) {
        if (global.st_t >= 40) global.st_state = 1;
        return;
    }
    if (global.st_state == 2) {
        if (global.st_t >= 30) station_finish();
        return;
    }

    var _h = global.inv_open ? 0
           : ((keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A"))));
    var _sprint = keyboard_check(vk_shift);
    var _mult = _sprint ? 1.65 : 1;
    global.st_moving = (_h != 0);
    sfx_passos(global.st_moving);
    if (_h != 0) {
        global.st_face = _h;
        global.st_anim += 0.2 * _mult;
    } else if (variable_global_exists("inv_flashlight") && global.inv_flashlight && variable_global_exists("inv_aim_angle")) {
        global.st_face = (lengthdir_x(1, global.inv_aim_angle) >= 0) ? 1 : -1;
    }
    global.st_px = clamp(global.st_px + _h * 1.6 * _mult, 34, ST_MAXX);

    global.st_near_pol = (global.st_px > ST_MAXX - 40);
    global.st_near_door = (global.st_px < ST_DOOR + 34);

    if (!global.inv_open && keyboard_check_pressed(ord("E"))) {
        if (global.st_near_pol) {
            station_talk();
        } else if (global.st_near_door) {
            if (station_can_leave()) {
                global.st_state = 2;
                global.st_t = 0;
                som_toca("snd_porta_abre");          // a porta da delegacia
            } else {
                global.st_hint = "Antes de sair, fale com o policial.";
                global.st_hint_t = 150;
                som_toca("snd_negado");
            }
        }
    }
}

// ---------- desenho (surface 426x240, ampliada 3x sem suavizar) ----------
function station_rows(_rows, _pal, _left, _top, _flip, _columns = 0, _pisca = false) {
    for (var r = 0; r < array_length(_rows); r++) {
        var _line = _rows[r];
        var _n = string_length(_line);
        if (_columns > 0) _n = min(_n, _columns);
        for (var c = 1; c <= _n; c++) {
            var _ch = string_char_at(_line, c);
            if (_ch == ".") continue;
            var _cor_ch = (_pisca && _ch == "E" && variable_struct_exists(_pal, "S")) ? "S" : _ch;
            if (!variable_struct_exists(_pal, _cor_ch)) continue;
            draw_set_color(_pal[$ _cor_ch]);
            var _cc = _flip ? (_n - c + 1) : c;
            var _x = _left + (_cc - 1) * CH_U;
            var _y = _top + r * CH_U;
            draw_rectangle(_x, _y, _x + CH_U - 1, _y + CH_U - 1, false);
        }
    }
}

function station_char(_x, _body, _pal, _pose, _flip, _feet = ST_FEET, _idle = 0, _pisca = false, _pal_luz = undefined, _luz_alpha = 0.5, _sprite = -1, _legs = undefined, _sombra = 0.35) {
    var _sx = floor(_x);
    // sombra de contato: sob os pés, mais escura na casa (o chão é mais claro que o da delegacia)
    draw_set_color(c_black);
    draw_set_alpha(_sombra);
    draw_ellipse(_sx - 18, _feet - 3, _sx + 18, _feet + 3, false);
    draw_set_alpha(1);
    var _bob = ((_pose == "meio") ? 2 : 0) + _idle;      // _idle: respiração (1 pixel)
    var _left = _sx - 9 * CH_U;
    var _top = _feet - 31 * CH_U;
    var _legs_rows = is_undefined(_legs) ? global.ch_legs[$ _pose] : _legs;
    // luz de contorno: cópia laranja somada, deslocada para a direita (lado da janela), por trás do personagem
    if (!is_undefined(_pal_luz)) {
        gpu_set_blendmode(bm_add);
        draw_set_alpha(_luz_alpha);
        if (_sprite != -1) {
            draw_sprite_ext(_sprite, 0, _sx + CH_U, _top - _bob, _flip ? -CH_U : CH_U,
                CH_U, 0, make_color_rgb(255, 176, 96), _luz_alpha);
        } else {
            station_rows(_body, _pal_luz, _left + 2, _top - _bob, _flip);
        }
        station_rows(_legs_rows, _pal_luz, _left + 2, _top + 21 * CH_U, _flip, 18);
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
    }
    if (_sprite != -1) {
        draw_sprite_ext(_sprite, _pisca ? 1 : 0, _sx, _top - _bob,
            _flip ? -CH_U : CH_U, CH_U, 0, c_white, 1);
    } else {
        station_rows(_body, _pal, _left, _top - _bob, _flip, 0, _pisca);
    }
    station_rows(_legs_rows, _pal, _left, _top + 21 * CH_U, _flip, 18);
}

function station_draw() {
    global.ch_cx = 0;     // câmera parada (os móveis do corredor usam ch_cx)
    if (!surface_exists(global.st_surf)) global.st_surf = surface_create(426, 240);
    surface_set_target(global.st_surf);
    draw_clear_alpha(c_black, 1);
    draw_set_alpha(1);

    // parede, faixa de azulejo e chão
    chase_r(0, 0, 426, 240, make_color_rgb(76, 92, 106));
    for (var wx = 0; wx < 426; wx += 28) chase_r(wx, 0, wx + 2, 194, make_color_rgb(88, 104, 118));
    chase_r(0, 150, 426, 194, make_color_rgb(60, 86, 84));
    chase_r(0, 150, 426, 153, make_color_rgb(104, 128, 120));
    for (var tx = 0; tx < 426; tx += 18) chase_r(tx, 153, tx + 1, 194, make_color_rgb(50, 74, 72));
    chase_r(0, 194, 426, 240, make_color_rgb(54, 50, 56));
    for (var fx = 0; fx < 426; fx += 32) chase_r(fx, 194, fx + 1, 240, make_color_rgb(70, 66, 72));
    chase_r(0, 194, 426, 197, make_color_rgb(112, 84, 60));

    // teto de placas com as duas fluorescentes, e objetos de parede
    st_teto_fluor();
    st_objetos_parede();

    // porta da rua e placa de saída
    chase_door(ST_DOOR, false);
    chase_r(ST_DOOR - 18, 68, ST_DOOR + 18, 80, make_color_rgb(30, 120, 70));
    chase_r(ST_DOOR - 12, 73, ST_DOOR + 6, 75, make_color_rgb(226, 240, 220));
    chase_r(ST_DOOR + 2, 71, ST_DOOR + 6, 77, make_color_rgb(226, 240, 220));

    // quadro de pistas (cortiça, papéis e fios vermelhos)
    var _paper = make_color_rgb(228, 220, 190);
    chase_r(96, 64, 196, 134, make_color_rgb(96, 64, 38));
    chase_r(99, 67, 193, 131, make_color_rgb(150, 108, 66));
    chase_r(106, 74, 126, 94, _paper);
    chase_r(134, 72, 152, 86, _paper);
    chase_r(160, 76, 184, 98, make_color_rgb(70, 100, 170));
    chase_r(162, 78, 182, 96, make_color_rgb(226, 240, 250));
    chase_r(108, 104, 130, 124, _paper);
    chase_r(142, 100, 162, 122, _paper);
    chase_r(168, 108, 186, 124, _paper);
    draw_set_color(make_color_rgb(170, 40, 48));
    draw_line_width(116, 84, 143, 79, 1);
    draw_line_width(143, 79, 172, 87, 1);
    draw_line_width(172, 87, 152, 111, 1);
    draw_line_width(152, 111, 119, 114, 1);
    draw_line_width(152, 111, 177, 116, 1);
    chase_r(114, 82, 118, 86, make_color_rgb(200, 40, 48));
    chase_r(141, 77, 145, 81, make_color_rgb(200, 40, 48));
    chase_r(170, 85, 174, 89, make_color_rgb(200, 40, 48));
    chase_r(150, 109, 154, 113, make_color_rgb(200, 40, 48));

    // arquivos
    for (var ai = 0; ai < 3; ai++) {
        var _ay = 118 + ai * 26;
        chase_r(208, _ay, 246, _ay + 24, make_color_rgb(104, 110, 116));
        chase_r(208, _ay, 246, _ay + 2, make_color_rgb(140, 146, 150));
        chase_r(220, _ay + 9, 234, _ay + 12, make_color_rgb(40, 44, 48));
        chase_r(222, _ay + 4, 232, _ay + 7, make_color_rgb(226, 220, 190));
    }

    // planta
    chase_r(386, 176, 402, 194, make_color_rgb(150, 82, 56));
    chase_r(384, 174, 404, 178, make_color_rgb(176, 100, 66));
    chase_r(378, 150, 388, 176, make_color_rgb(54, 110, 66));
    chase_r(392, 140, 400, 176, make_color_rgb(70, 130, 78));
    chase_r(402, 156, 412, 176, make_color_rgb(54, 110, 66));

    var _is_day = (global.st_mode == "inicio" && global.hora < 18 * 60);

    // luminárias
    noir_janela(354, 64, 410, 130, _is_day);   // janela com persiana (dia na chegada, noite nos retornos)

    // policial atrás da mesa (olhando para o Lazaros)
    if (!variable_global_exists("noir_pal_luz_pol")) noir_prepara_paletas();
    station_char(ST_POL, global.st_body_pol, global.st_pal_pol, "parado", true, ST_FEET,
                 (sin(current_time / 620 + 1.3) > 0.35) ? 1 : 0,      // respira
                 ((current_time + 900) mod 3600) < 130,                // pisca
                 global.noir_pal_luz_pol);                             // luz de contorno

    // mesa do policial (na frente do policial)
    chase_r(262, 166, 352, 206, make_color_rgb(92, 58, 34));
    chase_r(258, 162, 356, 168, make_color_rgb(136, 92, 52));
    chase_r(266, 172, 348, 202, make_color_rgb(78, 48, 28));
    chase_r(304, 172, 306, 202, make_color_rgb(60, 36, 22));
    chase_r(284, 182, 296, 186, make_color_rgb(200, 160, 70));
    chase_r(316, 182, 328, 186, make_color_rgb(200, 160, 70));
    chase_r(268, 156, 288, 162, make_color_rgb(228, 220, 190));
    chase_r(272, 153, 290, 157, make_color_rgb(210, 202, 172));
    chase_r(336, 152, 344, 162, make_color_rgb(204, 204, 200));
    chase_r(337, 152, 343, 155, make_color_rgb(60, 36, 24));
    chase_r(296, 162, 312, 166, make_color_rgb(226, 190, 80));
    // cinzeiro com cigarro aceso (a fumaça sai daqui)
    chase_r(316, 158, 326, 162, make_color_rgb(110, 112, 116));
    chase_r(317, 156, 324, 157, make_color_rgb(230, 230, 220));
    chase_r(325, 156, 326, 157, make_color_rgb(236, 80, 44));

    // Lazaros
    var _poses = ["passoA", "meio", "passoB", "meio"];
    var _pose = global.st_moving ? _poses[floor(global.st_anim) mod 4] : "parado";
    st_tom_estacao(_is_day);     // verde-frio da fluorescente: claro de dia, verde-escuro à noite
    noir_sombra_chao(global.st_px, ST_FEET);
    var _laz_pal = _is_day ? global.ch_pal_laz : global.noir_pal_laz;
    station_char(global.st_px, global.ch_body_laz, _laz_pal, _pose, global.st_face < 0, ST_FEET,
                 (!global.st_moving && sin(current_time / 560) > 0.3) ? 1 : 0,   // respira parado
                 (current_time mod 3300) < 120,                                   // pisca
                 global.noir_pal_luz_laz, 0.5, asset_get_index("spr_lazaros_lateral_body"));
    luz_lanterna_braco(global.st_px, ST_FEET, global.st_face < 0, CH_U);

    // luz fluorescente esverdeada no piso, e os efeitos noir (persiana, fumaça, grão)
    st_luz_fluor(120);
    st_luz_fluor(330);
    noir_feixes(340, 70, 240, 7, 17, 7, -150, _is_day ? 0.16 : 0.10);
    noir_neblina(426, 240, _is_day ? 0.015 : 0.025);
    noir_fumaca(322, 156, 7, 0.22);      // cigarro no cinzeiro da mesa
    noir_grao(426, 240, _is_day ? 35 : 70);

    // vinheta
    draw_set_color(c_black);
    for (var v = 0; v < 8; v++) {
        draw_set_alpha(0.45 * (1 - v / 8));
        draw_rectangle(v * 4, 0, v * 4 + 3, 240, false);
        draw_rectangle(425 - v * 4 - 3, 0, 425 - v * 4, 240, false);
    }
    draw_set_alpha(1);

    // entrada e saída: escurece
    var _fade = 0;
    if (global.st_state == 0) _fade = max(0, 1 - global.st_t / 40);
    if (global.st_state == 2) _fade = global.st_t / 30;
    if (_fade > 0) {
        draw_set_color(c_black);
        draw_set_alpha(_fade);
        draw_rectangle(0, 0, 426, 240, false);
        draw_set_alpha(1);
    }
    surface_reset_target();

    draw_set_color(c_black);
    draw_rectangle(0, 0, 1278, 720, false);
    gpu_set_texfilter(false);
    draw_surface_ext(global.st_surf, 0, ST_OFF, 3, 3, 0, chase_noite_tint(), 1);

    // luz fria da rua entrando pela porta (contraste com o verde de dentro)
    chase_noite_rua(ST_DOOR, ST_OFF);

    // ---------- interface (texto em resolução normal) ----------
    var _orange = make_color_rgb(217, 119, 47);
    var _pale = make_color_rgb(217, 227, 184);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    if (!global.dlg_open) {
        // faixa preta embaixo da cena: título, controles e objetivo (não cobre a cena)
        draw_set_font(fnt_jogo_peq);
        draw_set_color(_orange);
        draw_text(24, 596, "DELEGACIA");
        draw_set_color(_pale);
        draw_text(24, 626, "A / D ou setas: andar    E: falar / porta    Tab: caderno");
        draw_text(24, 656, station_can_leave() ? "Objetivo: sair e investigar a casa azul, ao lado da praça." : "Objetivo: falar com o policial.");
        draw_set_font(fnt_jogo);
    }

    if (global.st_state == 1 && !global.dlg_open) {
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        if (global.st_near_pol) draw_text(ST_POL * 3, 150, "E: falar com o policial");
        else if (global.st_near_door) draw_text(ST_DOOR * 3, 90, station_can_leave() ? "E: sair da delegacia" : "E: sair");
        draw_set_halign(fa_left);
    }
    if (global.st_hint_t > 0) {
        draw_set_color(make_color_rgb(26, 28, 25));
        draw_set_alpha(0.9);
        draw_rectangle(300, 504, 978, 564, false);
        draw_set_alpha(1);
        draw_set_color(_pale);
        draw_set_halign(fa_center);
        draw_text(639, 534, global.st_hint);
        draw_set_halign(fa_left);
    }
    if (global.dlg_open) dialog_draw();
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// Clarão do loop: vai a branco e clareia de novo (global.time_loop_flash conta de 60 até 0)
// Chamada no fim do Draw GUI do obj_clock, por cima de tudo.
function loop_flash_draw() {
    var _f = global.time_loop_flash;
    if (_f <= 0) return;
    var _a = (_f > 30) ? (60 - _f) / 30 : _f / 30;
    draw_set_color(c_white);
    draw_set_alpha(clamp(_a, 0, 1));
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);
}

// ============================================================================
// Cutscene de carro: Lazaros sai da delegacia e dirige ate a cidade do crime,
// justificando a passagem do dia ate a noite (20:30).
// ============================================================================
function car_cutscene_init() {
    global.car_active = false;
    global.car_t = 0;
    global.car_dur = 360;
    global.car_hora0 = 8 * 60;
    global.car_surf = -1;
    global.car_snd_id = -1;
}

// Motor/estrada da viagem: toca em loop enquanto a cutscene roda. Fica em uma
// funcao propria porque um save feito no meio da viagem tambem precisa retomar o som.
function car_som_inicia() {
    var _snd = asset_get_index("snd_transito");
    if (_snd == -1) return;
    if (global.car_snd_id != -1 && audio_is_playing(global.car_snd_id)) {
        audio_stop_sound(global.car_snd_id);
    }
    var _vol = variable_global_exists("snd_vol") ? global.snd_vol : 1;
    global.car_snd_id = audio_play_sound(_snd, 8, true, 0.35 * _vol);
}

function car_cutscene_start() {
    global.car_active = true;
    global.car_t = 0;
    global.car_dur = 360;
    global.car_hora0 = max(global.hora, 8 * 60);
    if (global.car_hora0 >= 20 * 60 + 30) global.car_hora0 = 9 * 60;
    // A porta da delegacia ja tocou em station_finish(): nao repetir o som aqui.
    car_som_inicia();
}

function car_portrait_lazaros(_x, _y) {
    var _spr = asset_get_index("spr_lazaros_down");
    if (_spr != -1) {
        draw_sprite_part_ext(_spr, 0, 0, 0, 16, 20, _x + 12, _y + 10, 7.5, 7.5, c_white, 1);
    }
}

function car_cutscene_finish() {
    global.car_active = false;
    if (global.car_snd_id != -1 && audio_is_playing(global.car_snd_id)) {
        audio_stop_sound(global.car_snd_id);
    }
    global.car_snd_id = -1;
    som_toca("snd_porta_abre", 0, false, 0.35);
    global.hora = 20 * 60 + 30;
    dialog_start("Detetive Lazaros", [
        "{emo:neutro}Demorou muito para chegar aqui... A estrada inteira ate esta cidade e ja caiu a noite.",
        "{emo:neutro}A casa azul fica perto da praca. Melhor comecar a investigar logo."
    ], -1, -1);
    global.dlg_port_fn = car_portrait_lazaros;
}

function car_cutscene_step() {
    global.car_t += 1;
    var _p = clamp(global.car_t / global.car_dur, 0, 1);
    // Avanca o relogio ao longo da viagem ate 20:30
    global.hora = lerp(global.car_hora0, 20 * 60 + 30, _p);

    if (global.car_t > 20 && (keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(ord("E")))) {
        car_cutscene_finish();
        return;
    }
    if (global.car_t >= global.car_dur) {
        car_cutscene_finish();
    }
}

function car_cutscene_draw() {
    var _sw = 426;
    var _sh = 240;
    if (!surface_exists(global.car_surf)) {
        global.car_surf = surface_create(_sw, _sh);
    }
    surface_set_target(global.car_surf);

    var _p = clamp(global.car_t / global.car_dur, 0, 1);

    // Ceu muda do dia -> entardecer -> noite
    var _sky_day    = make_color_rgb(138, 162, 176);
    var _sky_dusk   = make_color_rgb(186, 98, 62);
    var _sky_night  = make_color_rgb(16, 20, 34);
    var _sky = (_p < 0.5)
        ? merge_color(_sky_day, _sky_dusk, _p * 2)
        : merge_color(_sky_dusk, _sky_night, (_p - 0.5) * 2);

    draw_clear(_sky);

    // Faixa do horizonte
    var _hor_col = (_p < 0.5)
        ? merge_color(make_color_rgb(198, 202, 184), make_color_rgb(228, 136, 72), _p * 2)
        : merge_color(make_color_rgb(228, 136, 72), make_color_rgb(36, 42, 62), (_p - 0.5) * 2);
    draw_set_color(_hor_col);
    draw_rectangle(0, 95, _sw, 146, false);

    // Estrelas surgindo conforme anoitece
    if (_p > 0.55) {
        draw_set_alpha((_p - 0.55) / 0.45);
        draw_set_color(make_color_rgb(230, 232, 210));
        for (var s = 0; s < 18; s++) {
            var _sx = (s * 67 + 29) mod _sw;
            var _sy = (s * 41 + 11) mod 90;
            draw_point(_sx, _sy);
        }
        draw_set_alpha(1);
    }

    // Silhuetas de arvores e morros em paralaxe
    var _hill_col = merge_color(make_color_rgb(56, 68, 52), make_color_rgb(16, 18, 24), _p);
    draw_set_color(_hill_col);
    var _scroll_far = (global.car_t * 1.4) mod 80;
    for (var i = -1; i < 7; i++) {
        var _hx = i * 80 - _scroll_far;
        draw_triangle(_hx, 146, _hx + 40, 112 + ((i mod 2) * 8), _hx + 85, 146, false);
    }

    // Postes da estrada passando rapido + luzes acendendo ao anoitecer
    var _scroll_pole = (global.car_t * 5.2) mod 140;
    for (var j = -1; j < 5; j++) {
        var _px = j * 140 - _scroll_pole;
        draw_set_color(make_color_rgb(34, 34, 36));
        draw_rectangle(_px, 98, _px + 2, 152, false);
        draw_rectangle(_px - 4, 98, _px + 2, 100, false);
        if (_p > 0.45) {
            draw_set_alpha(0.32 * ((_p - 0.45) / 0.55));
            draw_set_color(make_color_rgb(240, 185, 92));
            draw_triangle(_px - 2, 100, _px - 20, 152, _px + 16, 152, false);
            draw_set_alpha(1);
        }
    }

    // Estrada de asfalto
    draw_set_color(merge_color(make_color_rgb(52, 54, 56), make_color_rgb(20, 22, 26), _p));
    draw_rectangle(0, 146, _sw, _sh, false);

    // Faixa amarela central da estrada
    draw_set_color(make_color_rgb(198, 162, 66));
    var _scroll_lane = (global.car_t * 6.5) mod 48;
    for (var l = -1; l < 11; l++) {
        var _lx = l * 48 - _scroll_lane;
        draw_rectangle(_lx, 184, _lx + 24, 187, false);
    }

    // Viatura policial andando da esquerda para a direita (com leve balanco)
    var _bob = (floor(global.car_t / 6) mod 2);
    var _cx = floor(lerp(90, 185, min(1, _p * 1.2)));
    var _cy = 158 + _bob;

    // Sombra no asfalto
    draw_set_alpha(0.45);
    draw_set_color(c_black);
    draw_rectangle(_cx - 40, 178, _cx + 42, 184, false);
    draw_set_alpha(1);

    // Farois iluminando a estrada conforme escurece
    if (_p > 0.35) {
        draw_set_alpha(0.35 * ((_p - 0.35) / 0.65));
        draw_set_color(make_color_rgb(255, 232, 160));
        draw_triangle(_cx + 40, _cy + 8, _cx + 150, _cy - 6, _cx + 150, _cy + 24, false);
        draw_set_alpha(1);
    }

    // Carroceria da viatura (preta e branca/prata)
    draw_set_color(make_color_rgb(20, 22, 26));
    draw_rectangle(_cx - 38, _cy + 2, _cx + 38, _cy + 16, false);
    draw_set_color(make_color_rgb(214, 218, 222));
    draw_rectangle(_cx - 14, _cy + 2, _cx + 14, _cy + 15, false); // Porta branca
    draw_set_color(make_color_rgb(26, 28, 34));
    draw_rectangle(_cx - 22, _cy - 10, _cx + 18, _cy + 2, false); // Teto/cabine

    // Janela e silhueta do Lazaros dirigindo
    draw_set_color(make_color_rgb(76, 94, 112));
    draw_rectangle(_cx - 18, _cy - 8, _cx + 14, _cy + 1, false);
    draw_set_color(make_color_rgb(18, 20, 24));
    draw_rectangle(_cx - 1, _cy - 6, _cx + 6, _cy + 1, false);

    // Giroflex no teto
    var _sirene = (floor(global.car_t / 8) mod 2 == 0)
        ? make_color_rgb(210, 54, 54)
        : make_color_rgb(64, 128, 224);
    draw_set_color(_sirene);
    draw_rectangle(_cx - 5, _cy - 13, _cx + 3, _cy - 10, false);

    // Rodas girando
    draw_set_color(make_color_rgb(14, 14, 16));
    draw_circle(_cx - 22, _cy + 17, 7, false);
    draw_circle(_cx + 22, _cy + 17, 7, false);
    draw_set_color(make_color_rgb(156, 162, 168));
    draw_circle(_cx - 22, _cy + 17, 3, false);
    draw_circle(_cx + 22, _cy + 17, 3, false);

    // Chuva leve caindo na estrada conforme anoitece
    if (_p > 0.25) {
        draw_set_alpha(0.28 * min(1, (_p - 0.25) / 0.4));
        draw_set_color(make_color_rgb(176, 196, 218));
        for (var r = 0; r < 28; r++) {
            var _rx = ((r * 53 + global.car_t * 3) mod (_sw + 30)) - 15;
            var _ry = ((r * 37 + global.car_t * 7) mod (_sh + 20)) - 10;
            draw_line(_rx, _ry, _rx - 4, _ry + 9);
        }
        draw_set_alpha(1);
    }

    // Relogio discreto no canto superior direito mostrando o tempo passar
    var _hh = floor(global.hora / 60);
    var _mm = floor(global.hora mod 60);
    var _htxt = ((_hh < 10) ? "0" : "") + string(_hh) + ":" + ((_mm < 10) ? "0" : "") + string(_mm);
    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_right);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_text(_sw - 12, 10, _htxt + "   [ESPACO] Pular");
    draw_set_halign(fa_left);

    // Fade de entrada e saida
    var _fade = 0;
    if (global.car_t < 24) _fade = 1 - (global.car_t / 24);
    else if (global.car_t > global.car_dur - 24) _fade = (global.car_t - (global.car_dur - 24)) / 24;
    if (_fade > 0) {
        draw_set_alpha(clamp(_fade, 0, 1));
        draw_set_color(c_black);
        draw_rectangle(0, 0, _sw, _sh, false);
        draw_set_alpha(1);
    }

    surface_reset_target();
    draw_surface_ext(global.car_surf, 0, 0, 3, 3, 0, c_white, 1);
}

// ---- delegacia: fluorescente esverdeada (visual; não muda posições nem hotspots) ----

// Teto de placas e as duas fluorescentes (x 120 e 330, onde a luz cai no piso).
function st_teto_fluor() {
    chase_r(0, 0, 426, 16, make_color_rgb(44, 50, 48));
    for (var _tx = 0; _tx < 426; _tx += 36) chase_r(_tx, 0, _tx + 1, 16, make_color_rgb(30, 34, 33));
    chase_r(0, 16, 426, 18, make_color_rgb(24, 28, 27));
    st_tubo_fluor(120);
    st_tubo_fluor(330);
}

function st_tubo_fluor(_x) {
    chase_r(_x - 30, 9, _x + 30, 14, make_color_rgb(70, 78, 74));       // reator
    chase_r(_x - 28, 10, _x + 28, 12, make_color_rgb(206, 240, 222));   // tubo aceso
    chase_r(_x - 20, 11, _x + 20, 11, make_color_rgb(244, 255, 248));   // núcleo
}

// Relógio, cartaz de procurado, garrafão de água e banco de espera.
function st_objetos_parede() {
    draw_set_color(make_color_rgb(40, 44, 42));
    draw_ellipse(51, 30, 69, 48, false);
    draw_set_color(make_color_rgb(214, 222, 214));
    draw_ellipse(54, 33, 66, 45, false);
    draw_set_color(make_color_rgb(40, 44, 42));
    draw_line(60, 39, 60, 35);
    draw_line(60, 39, 64, 41);

    chase_r(222, 70, 240, 94, make_color_rgb(218, 208, 180));           // cartaz
    chase_r(225, 73, 237, 76, make_color_rgb(186, 176, 150));
    chase_r(227, 78, 235, 86, make_color_rgb(60, 50, 44));              // cabeça
    chase_r(224, 87, 238, 92, make_color_rgb(60, 50, 44));              // ombros
    chase_r(224, 70, 226, 72, make_color_rgb(200, 40, 48));             // alfinetes
    chase_r(237, 70, 239, 72, make_color_rgb(200, 40, 48));

    chase_r(180, 138, 192, 166, make_color_rgb(96, 140, 176));          // garrafão
    chase_r(182, 138, 190, 140, make_color_rgb(150, 190, 214));
    chase_r(182, 166, 190, 194, make_color_rgb(170, 176, 178));         // bebedouro
    chase_r(184, 176, 188, 178, make_color_rgb(200, 60, 50));

    chase_r(76, 176, 110, 181, make_color_rgb(118, 88, 56));            // banco de espera
    chase_r(78, 181, 82, 194, make_color_rgb(86, 64, 40));
    chase_r(104, 181, 108, 194, make_color_rgb(86, 64, 40));
}

// Poça de fluorescente no piso: verde-frio, somada (não escurece).
function st_luz_fluor(_x) {
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(54, 120, 92));
    draw_set_alpha(0.12);
    draw_ellipse(_x - 64, 150, _x + 64, 206, false);
    draw_set_color(make_color_rgb(70, 150, 112));
    draw_set_alpha(0.16);
    draw_ellipse(_x - 36, 164, _x + 36, 198, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

function st_tom_estacao(_dia) {
    if (_dia) {
        draw_set_color(make_color_rgb(222, 240, 230));
        draw_set_alpha(0.07);
    } else {
        draw_set_color(make_color_rgb(16, 30, 28));
        draw_set_alpha(0.30);
    }
    draw_rectangle(0, 0, 426, 240, false);
    draw_set_alpha(1);
}
