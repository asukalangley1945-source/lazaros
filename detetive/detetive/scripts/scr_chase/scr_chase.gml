// ===== scr_chase: cena de perseguição em vista lateral =====
// Começa ao fechar o Caso 1 (scr_interior -> chase_start).
// Controles: seta direita / D = correr, Espaço / seta cima / W = pular.
// Pela história, o assassino SEMPRE escapa pela porta; depois o dia recomeça.
// Quem chama: obj_clock (Create: chase_init, Step: chase_step, Draw GUI: chase_draw).

#macro CH_LEN 1900     // comprimento do corredor (pixels da arte)
#macro CH_DOOR 1800    // posição da porta do fim
#macro CH_FEET 206     // altura dos pés dos personagens na tela (surface 426x240)
#macro CH_U 3          // tamanho do "pixel" dos personagens grandes

function chase_init() {
    global.chase_active = false;
    global.chase_done = false;     // a perseguição do Caso 1 só acontece uma vez
    global.ch_surf = -1;
    global.ch_cx = 0;
    // Obstáculos no chão: x, largura, altura e tipo
    global.ch_obs = [
        { x: 360,  w: 18, h: 18, kind: "cadeira" },
        { x: 620,  w: 22, h: 18, kind: "caixa" },
        { x: 880,  w: 16, h: 20, kind: "vaso" },
        { x: 1130, w: 24, h: 18, kind: "caixa" },
        { x: 1360, w: 18, h: 18, kind: "cadeira" },
        { x: 1580, w: 22, h: 18, kind: "caixa" }
    ];
    chase_init_chars();
}

function chase_start() {
    global.chase_active = true;
    global.ch_state = 0;           // 0 = entrada, 1 = correndo, 2 = resultado, 3 = saída
    global.ch_t = 0;
    global.ch_px = 40;  global.ch_pz = 0;  global.ch_pvz = 0;     // jogador (x, altura, velocidade vertical)
    global.ch_kx = 170; global.ch_kz = 0;  global.ch_kvz = 0;     // assassino
    global.ch_stumble = 0;
    global.ch_shake = 0;
    global.ch_flash = 0;
    global.ch_anim = 0;
    global.ch_perto = false;       // Lazaros estava quase alcançando quando ele escapou?
    global.ch_kvis = true;
    global.ch_som = 0;             // contador de passos da corrida
    global.ch_hit = [];
    for (var i = 0; i < array_length(global.ch_obs); i++) array_push(global.ch_hit, false);
}

function chase_finish() {
    global.chase_active = false;
    global.chase_done = true;
    global.hora = 24 * 60;         // o assassino escapou: o dia recomeça (o obj_clock faz o loop)
}

// ---------- lógica ----------
function chase_play() {
    var _run = keyboard_check(vk_right) || keyboard_check(ord("D"));
    var _jump = keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"));

    // jogador
    var _spd = _run ? 1.7 : 0;
    if (global.ch_stumble > 0) { _spd *= 0.4; global.ch_stumble -= 1; }
    global.ch_px = clamp(global.ch_px + _spd, 0, CH_LEN);
    if (_run) global.ch_anim += 0.22;

    if (_jump && global.ch_pz <= 0 && global.ch_pvz <= 0) { global.ch_pvz = 4; som_toca("snd_pulo_pedra"); }
    if (global.ch_pz > 0 || global.ch_pvz > 0) {
        global.ch_pz += global.ch_pvz;
        global.ch_pvz -= 0.2;
        if (global.ch_pz <= 0) { global.ch_pz = 0; global.ch_pvz = 0; som_toca("snd_pousa_pedra"); }
    }

    // a corrida faz passo a cada tanto
    if (_run) {
        global.ch_som += 1;
        if (global.ch_som >= 22) { global.ch_som = 0; som_toca("snd_corrida"); }
    } else {
        global.ch_som = 0;
    }

    // tropeçar nos obstáculos
    for (var i = 0; i < array_length(global.ch_obs); i++) {
        var _o = global.ch_obs[i];
        if (!global.ch_hit[i] && abs(global.ch_px - _o.x) < _o.w / 2 + 2 && global.ch_pz < _o.h - 4) {
            global.ch_hit[i] = true;
            global.ch_stumble = 40;
            global.ch_shake = 14;
            som_toca_varios(["snd_batida", "snd_queda"]);   // o Lazaros se esbarra
        }
    }

    // assassino: dispara quando Lazaros chega perto, espera um pouco quando ele fica para trás
    var _gap = global.ch_kx - global.ch_px;
    var _kspd = 1.5;
    if (_gap < 55) _kspd = 2.1;
    else if (_gap > 200) _kspd = 1.0;
    global.ch_kx += _kspd;
    for (var j = 0; j < array_length(global.ch_obs); j++) {
        var _d = global.ch_obs[j].x - global.ch_kx;
        if (_d > 0 && _d < 28 && global.ch_kz <= 0 && global.ch_kvz <= 0) global.ch_kvz = 4;
    }
    if (global.ch_kz > 0 || global.ch_kvz > 0) {
        global.ch_kz += global.ch_kvz;
        global.ch_kvz -= 0.2;
        if (global.ch_kz <= 0) { global.ch_kz = 0; global.ch_kvz = 0; }
    }

    // fim: ele chega à porta e escapa
    if (global.ch_kx >= CH_DOOR - 12) {
        global.ch_perto = (global.ch_kx - global.ch_px < 90);
        global.ch_state = 2;
        global.ch_t = 0;
        global.ch_kvis = false;
        global.ch_flash = 40;
        global.ch_shake = 10;
        som_toca("snd_porta_fecha");   // ele escapa pela porta
    }
}

function chase_step() {
    global.ch_t += 1;
    if (global.ch_shake > 0) global.ch_shake -= 1;
    if (global.ch_flash > 0) global.ch_flash -= 1;

    if (global.ch_state == 0) {
        if (global.ch_t >= 80) { global.ch_state = 1; global.ch_t = 0; }
    }
    else if (global.ch_state == 1) {
        chase_play();
    }
    else if (global.ch_state == 2) {
        var _go = keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_space)
               || keyboard_check_pressed(vk_enter) || mouse_check_button_pressed(mb_left);
        if (global.ch_t > 45 && _go) { global.ch_state = 3; global.ch_t = 0; }
    }
    else if (global.ch_state == 3) {
        if (global.ch_t >= 30) chase_finish();
    }
}

// ---------- desenho (surface 426x240, ampliada 3x sem suavizar) ----------
function chase_r(_x0, _y0, _x1, _y1, _col) {
    draw_set_color(_col);
    draw_rectangle(floor(_x0 - global.ch_cx), floor(_y0), floor(_x1 - global.ch_cx) - 1, floor(_y1) - 1, false);
}

// ---------- personagens grandes (cada letra é um bloco de CH_U x CH_U; ponto = vazio) ----------
function chase_init_chars() {
    var _pants = {
        parado: [
            "....CCCPPPCCC.....", ".....pPPPPP.......", ".....pPPPPP.......", ".....ppPPPP.......", "......pPPPP.......",
            "......pPPPP.......", "......pPPPP.......", "......pPPPP.......", "......BBBBBB......", "......BBBBBBB....."],
        passoA: [
            "...CCCCPPPPCC.....", "..CC.pppPPPP......", ".....ppp.PPPP.....", "....ppp...PPPP....", "...ppp.....PPP....",
            "..ppp......PPP....", ".BBp.......PPP....", ".BB........PPP....", "...........BBBB...", "...........BBBBB.."],
        meio: [
            "....CCCPPPCCC.....", "......PPPPP.......", "......PPPpp.......", "......PPPppp......", "......PPP.ppp.....",
            "......PPP..pp.....", "......PPP.ppBB....", "......PPP.BB......", "......BBBB........", "......BBBBB......."],
        passoB: [
            "...CCCCPPPPCC.....", "..CC.PPPpppp......", ".....PPP.pppp.....", "....PPP...pppp....", "...PPP.....ppp....",
            "..PPP......ppp....", ".BBP.......ppp....", ".BB........ppp....", "...........BBBB...", "...........BBBBB.."],
        pulo: [
            "..CCCCCPPPPCC.....", "CCC..ppPPPPPPP....", "....pppPPPPPPPP...", "...ppp.....PPPP...", "..ppp.......PPP...",
            ".BBp.......BBBB...", ".BB........BBBBB..", "..................", "..................", ".................."]
    };
    var _lazaros = [
        "......HHHHHH......", "....HHHHHHHHHH....", "...HHHhhhhHHHHH...", "...HHHHHHHHHHHH...", "...HHHHHHSSSSSS...",
        "...HHHHHSSSSSSS...", "...HHHHHSSSSESS...", "...HHHHsSSSSESSS..", "....HHHsSSSSSSS...", ".....HsSSSSSSSS...",
        "......sssSSSSS....", ".......ssSS.......", ".....CCCCWWW......", "....CCcccCCWTaS...", "...CCCccCCCCTAS...",
        "...CCCccdCCGTaAS..", "...CCCccdCCCCaAS..", "...CCCccdCCCCaAS..", "...CCCCcdCCCCaS...", "...CCCCSSCCCC.....",
        "...CCCCSSCCCC....."];
    var _assassino = [
        "......CCCCC.......", "....CCCCCCCCC.....", "...CCcccCCCCCC....", "..CCccCCCCCCCCC...", "..CCcCCCCKKKKKC...",
        "..CCcCCCKKKKKKC...", "..CCcCCCKKKKEKC...", "..CCCCCCKKKKKKC...", "...CCCCCKKKKKK....", "...CCCCCCKKKK.....",
        "....CCCCCCCC......", ".....RRRRRRR......", "RR..RRRRRRRR......", ".RRRRCccCCCC......", "...CCCccCCCCC.....",
        "...CCCccdCCCC.....", "...CCCccdCCCC.....", "...CCCccdCCCC.....", "...CCCCcdGCCC.....", "...CCCCSSCCCC.....",
        "...CCCCSSCCCC....."];

    global.ch_legs = _pants;
    global.ch_body_laz = _lazaros;
    global.ch_body_kil = _assassino;
    global.ch_pal_laz = {
        H: make_color_rgb(217, 119, 47),  h: make_color_rgb(176, 88, 34),
        S: make_color_rgb(232, 180, 138), s: make_color_rgb(196, 142, 108), E: make_color_rgb(26, 28, 25),
        C: make_color_rgb(44, 46, 44),    c: make_color_rgb(70, 74, 70),    d: make_color_rgb(24, 25, 24),
        A: make_color_rgb(102, 120, 144), a: make_color_rgb(72, 88, 112),
        W: make_color_rgb(217, 227, 184), T: make_color_rgb(18, 18, 16),    G: make_color_rgb(220, 192, 84),
        P: make_color_rgb(46, 46, 70),    p: make_color_rgb(30, 30, 48),    B: make_color_rgb(16, 14, 16)
    };
    global.ch_pal_kil = {
        C: make_color_rgb(54, 40, 78),    c: make_color_rgb(82, 62, 110),   d: make_color_rgb(34, 24, 52),
        K: make_color_rgb(12, 8, 18),     E: make_color_rgb(240, 236, 200), R: make_color_rgb(150, 44, 52),
        S: make_color_rgb(150, 136, 140), G: make_color_rgb(230, 196, 80),
        P: make_color_rgb(34, 28, 46),    p: make_color_rgb(22, 18, 32),    B: make_color_rgb(10, 8, 12)
    };
}

function chase_rows(_rows, _pal, _left, _top) {
    for (var r = 0; r < array_length(_rows); r++) {
        var _line = _rows[r];
        for (var c = 1; c <= string_length(_line); c++) {
            var _ch = string_char_at(_line, c);
            if (_ch == ".") continue;
            draw_set_color(_pal[$ _ch]);
            var _x = _left + (c - 1) * CH_U;
            var _y = _top + r * CH_U;
            draw_rectangle(_x, _y, _x + CH_U - 1, _y + CH_U - 1, false);
        }
    }
}

// _pose: "parado", "passoA", "meio", "passoB" ou "pulo"
function chase_char(_x, _z, _body, _pal, _pose, _sprite = -1) {
    var _sx = floor(_x - global.ch_cx);
    var _sombra = max(8, 18 - _z / 4);
    draw_set_color(c_black);
    draw_set_alpha(0.35);
    draw_ellipse(_sx - _sombra, CH_FEET - 3, _sx + _sombra, CH_FEET + 3, false);
    draw_set_alpha(1);
    var _bob = (_pose == "meio") ? 2 : 0;
    var _left = _sx - 9 * CH_U;
    var _top = floor(CH_FEET - _z) - 31 * CH_U;
    if (_sprite != -1) {
        draw_sprite_ext(_sprite, 0, _sx, _top - _bob, CH_U, CH_U, 0, c_white, 1);
    } else {
        chase_rows(_body, _pal, _left, _top - _bob);
    }
    chase_rows(global.ch_legs[$ _pose], _pal, _left, _top + 21 * CH_U);
}

function chase_pose(_frame) {
    var _poses = ["passoA", "meio", "passoB", "meio"];
    return _poses[_frame mod 4];
}

// ---------- cenário ----------
// Luz suave em volta da lâmpada (soma de cor)
function chase_glow(_x, _y) {
    var _sx = floor(_x - global.ch_cx);
    var _f = 1 + 0.04 * sin(current_time / 130 + _x);
    gpu_set_blendmode(bm_add);
    draw_circle_colour(_sx, _y, 74 * _f, make_color_rgb(70, 66, 14), c_black, false);
    draw_circle_colour(_sx, _y, 30 * _f, make_color_rgb(80, 72, 24), c_black, false);
    gpu_set_blendmode(bm_normal);
}

// ---------- Noite Âmbar nas cenas laterais ----------
// O mundo recebe o tint no tileset (luz_tint); as cenas laterais são desenhadas
// numa surface 426x240 e ampliadas 3x, então o mesmo tint é aplicado na hora de
// ampliar. Por cima, as luminárias ganham poças de luz quente: o âmbar continua
// sendo a cor da cena, contra a noite fria.
function chase_noite_tint() {
    return luz_tint(global.loop);
}

// Poça de luz quente sob uma luminária. _x em coordenadas de arte; _oy é o
// deslocamento vertical da surface na tela (ST_OFF na delegacia, 0 na fuga).
// Três anéis: o halo grande e quase invisível, o meio morno e o núcleo âmbar.
function chase_noite_luz(_x, _oy, _raio) {
    var _sx = floor(_x - global.ch_cx) * 3;
    var _sy = 87 * 3 + _oy;
    if (_sx < -_raio * 3 || _sx > 1278 + _raio * 3) return;
    var _f = 1 + 0.05 * sin(current_time / 170 + _x);
    gpu_set_blendmode(bm_add);
    draw_circle_colour(_sx, _sy, _raio * 3 * _f, make_color_rgb(60, 44, 12), c_black, false);
    draw_circle_colour(_sx, _sy, _raio * 1.75 * _f, make_color_rgb(120, 84, 24), c_black, false);
    draw_circle_colour(_sx, _sy, _raio * 0.85 * _f, make_color_rgb(190, 132, 36), c_black, false);
    gpu_set_blendmode(bm_normal);
}

// Luz fria da rua entrando pela porta fechada (contraste com o ambar de dentro)
function chase_noite_rua(_x, _oy) {
    var _sx = floor(_x - global.ch_cx) * 3;
    if (_sx < -120 || _sx > 1278 + 120) return;
    var _top = 87 * 3 + _oy;      // topo da porta
    var _bot = 194 * 3 + _oy;     // base da porta
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(66, 88, 132));   // noite fria da rua
    for (var i = 0; i < 6; i++) {
        draw_set_alpha(0.10 * (1 - i / 6));
        draw_rectangle(_sx - 84 + i * 6, _top + i * 6, _sx + 84 - i * 6, _bot, false);
    }
    draw_circle_colour(_sx, _bot, 120, make_color_rgb(40, 56, 92), c_black, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

function chase_lamp(_x) {
    chase_r(_x - 6, 102, _x + 6, 117, make_color_rgb(128, 96, 36));
    chase_r(_x - 2, 93, _x + 2, 114, make_color_rgb(212, 166, 50));
    chase_r(_x - 6, 78, _x + 6, 84, make_color_rgb(246, 226, 124));
    chase_r(_x - 9, 84, _x + 9, 93, make_color_rgb(252, 238, 142));
    chase_r(_x - 3, 81, _x + 3, 90, make_color_rgb(255, 250, 196));
    chase_glow(_x, 87);
}

// Quadro de um farol à noite
function chase_painting(_x) {
    chase_r(_x - 39, 51, _x + 39, 105, make_color_rgb(104, 68, 24));
    chase_r(_x - 36, 54, _x + 36, 102, make_color_rgb(196, 144, 48));
    chase_r(_x - 30, 60, _x + 30, 96, make_color_rgb(46, 52, 104));
    chase_r(_x - 21, 63, _x - 12, 72, make_color_rgb(232, 232, 196));
    chase_r(_x - 30, 84, _x + 30, 96, make_color_rgb(34, 84, 112));
    chase_r(_x + 3, 78, _x + 27, 87, make_color_rgb(52, 62, 50));
    chase_r(_x + 12, 66, _x + 18, 78, make_color_rgb(220, 214, 196));
    chase_r(_x + 12, 69, _x + 18, 72, make_color_rgb(168, 60, 56));
    chase_r(_x + 12, 63, _x + 18, 66, make_color_rgb(252, 226, 110));
    chase_r(_x - 18, 87, _x - 6, 89, make_color_rgb(120, 170, 190));
}

// Relógio de pêndulo parado às 21h07
function chase_clock(_x) {
    var _wood = make_color_rgb(92, 54, 34);
    chase_r(_x - 15, 66, _x + 15, 99, _wood);
    chase_r(_x - 11, 99, _x + 11, 194, _wood);
    chase_r(_x - 18, 62, _x + 18, 66, make_color_rgb(126, 78, 46));
    chase_r(_x - 15, 192, _x + 15, 198, make_color_rgb(126, 78, 46));
    chase_r(_x - 11, 70, _x + 11, 93, make_color_rgb(226, 218, 188));
    var _sx = floor(_x - global.ch_cx);
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_line_width(_sx, 82, _sx - 7, 82, 2);     // ponteiro das horas: 9
    draw_line_width(_sx, 82, _sx + 7, 75, 1);     // minutos: 07
    chase_r(_x - 6, 111, _x + 6, 171, make_color_rgb(40, 26, 24));
    chase_r(_x - 1, 111, _x + 1, 150, make_color_rgb(184, 134, 52));
    chase_r(_x - 4, 150, _x + 4, 158, make_color_rgb(224, 180, 70));
}

function chase_door(_x, _aberta) {
    chase_r(_x - 31, 87, _x + 31, 194, make_color_rgb(172, 162, 142));
    chase_r(_x - 25, 93, _x + 25, 194, make_color_rgb(96, 56, 24));
    if (_aberta) {
        chase_r(_x - 22, 96, _x + 22, 194, make_color_rgb(252, 236, 160));
        chase_glow(_x, 144);
        return;
    }
    chase_r(_x - 22, 96, _x + 22, 194, make_color_rgb(160, 90, 28));
    for (var i = 0; i < 2; i++) {
        var _y = 102 + i * 45;
        chase_r(_x - 16, _y, _x + 16, _y + 39, make_color_rgb(190, 118, 40));
        chase_r(_x - 13, _y + 3, _x + 16, _y + 39, make_color_rgb(138, 76, 24));
    }
    chase_r(_x + 13, 141, _x + 19, 147, make_color_rgb(240, 196, 70));
}

// Escada ao fundo
function chase_stairs(_x) {
    for (var i = 0; i < 12; i++) {
        var _sx = _x + i * 9;
        var _y = 104 + i * 7;
        chase_r(_sx, _y, _sx + 12, 194, make_color_rgb(70, 46, 52));
        chase_r(_sx, _y, _sx + 12, _y + 3, make_color_rgb(122, 86, 82));
        if ((i mod 2) == 0) chase_r(_sx + 4, _y - 30, _sx + 7, _y, make_color_rgb(42, 28, 56));
        chase_r(_sx, _y - 33 + 0, _sx + 6, _y - 28, make_color_rgb(172, 126, 82));
        chase_r(_sx + 6, _y - 29, _sx + 12, _y - 24, make_color_rgb(172, 126, 82));
    }
}

function chase_obstacle(_o) {
    var _x0 = _o.x - _o.w * 0.7;       // desenho um pouco maior que a área de colisão
    var _x1 = _o.x + _o.w * 0.7;
    var _top = CH_FEET - _o.h * 1.4;
    if (_o.kind == "caixa") {
        chase_r(_x0, _top, _x1, CH_FEET, make_color_rgb(164, 124, 76));
        chase_r(_x0, _top, _x1, _top + 2, make_color_rgb(190, 150, 96));
        chase_r(_x0, CH_FEET - 3, _x1, CH_FEET, make_color_rgb(120, 86, 52));
        chase_r(_o.x - 1, _top + 2, _o.x + 1, CH_FEET - 3, make_color_rgb(132, 96, 58));
    } else if (_o.kind == "cadeira") {
        var _wood = make_color_rgb(104, 62, 40);
        chase_r(_x0, _top, _x0 + 3, CH_FEET, _wood);
        chase_r(_x0, CH_FEET - 6, _x1, CH_FEET - 3, make_color_rgb(150, 70, 62));
        chase_r(_x1 - 3, CH_FEET - 5, _x1, CH_FEET, _wood);
    } else {
        chase_r(_x0 + 2, CH_FEET - 7, _x1 - 2, CH_FEET, make_color_rgb(150, 82, 56));
        chase_r(_x0, CH_FEET - 9, _x1, CH_FEET - 7, make_color_rgb(176, 100, 66));
        chase_r(_x0 + 3, _top, _x1 - 3, CH_FEET - 9, make_color_rgb(70, 110, 64));
    }
}

function chase_draw() {
    var _wall = make_color_rgb(70, 104, 84);
    var _stripe = make_color_rgb(82, 118, 96);
    var _dia = make_color_rgb(94, 132, 104);

    var _cx = clamp(floor(global.ch_px - 130), 0, CH_LEN - 426);
    var _sh = (global.ch_shake > 0) ? irandom_range(-2, 2) : 0;
    global.ch_cx = _cx + _sh;

    if (!surface_exists(global.ch_surf)) global.ch_surf = surface_create(426, 240);
    surface_set_target(global.ch_surf);
    draw_clear_alpha(c_black, 1);
    draw_set_alpha(1);

    // papel de parede: listras e losangos vazados
    draw_set_color(_wall);
    draw_rectangle(0, 0, 426, 240, false);
    for (var wx = floor(_cx / 24) * 24 - 24; wx < _cx + 460; wx += 24) {
        chase_r(wx, 24, wx + 3, 190, _stripe);
        var _desce = (((wx div 24) mod 2) == 0) ? 0 : 24;
        for (var ry = 48 + _desce; ry <= 168; ry += 48) {
            var _dx = wx + 12;
            chase_r(_dx, ry - 6, _dx + 3, ry - 3, _dia);
            chase_r(_dx - 3, ry - 3, _dx, ry, _dia);
            chase_r(_dx + 3, ry - 3, _dx + 6, ry, _dia);
            chase_r(_dx - 6, ry, _dx - 3, ry + 3, _dia);
            chase_r(_dx + 6, ry, _dx + 9, ry + 3, _dia);
            chase_r(_dx - 3, ry + 3, _dx, ry + 6, _dia);
            chase_r(_dx + 3, ry + 3, _dx + 6, ry + 6, _dia);
            chase_r(_dx, ry + 6, _dx + 3, ry + 9, _dia);
        }
    }
    // forro, rodapé e assoalho
    chase_r(_cx - 8, 24, _cx + 440, 30, make_color_rgb(44, 62, 56));
    chase_r(_cx - 8, 30, _cx + 440, 33, make_color_rgb(110, 122, 92));
    chase_r(_cx - 8, 190, _cx + 440, 196, make_color_rgb(64, 38, 32));
    chase_r(_cx - 8, 196, _cx + 440, 240, make_color_rgb(112, 62, 42));
    chase_r(_cx - 8, 210, _cx + 440, 213, make_color_rgb(150, 104, 54));
    chase_r(_cx - 8, 213, _cx + 440, 240, make_color_rgb(54, 32, 28));
    for (var tx = floor(_cx / 40) * 40 - 40; tx < _cx + 460; tx += 40) chase_r(tx, 196, tx + 2, 210, make_color_rgb(86, 46, 34));

    // móveis e enfeites do corredor (luminárias a cada 230, com um item diferente entre elas)
    chase_stairs(-6);
    chase_painting(265);
    chase_clock(495);
    chase_door(725, false);
    chase_painting(955);
    chase_stairs(1135);
    chase_clock(1420);
    chase_painting(1645);
    for (var lx = 150; lx < CH_LEN - 150; lx += 230) chase_lamp(lx);

    // porta do fim
    chase_lamp(CH_DOOR - 55);
    chase_door(CH_DOOR, !global.ch_kvis);

    // obstáculos
    for (var i = 0; i < array_length(global.ch_obs); i++) {
        var _o = global.ch_obs[i];
        if (_o.x > _cx - 30 && _o.x < _cx + 460) chase_obstacle(_o);
    }

    // personagens
    if (global.ch_kvis) {
        var _kp = "parado";
        if (global.ch_state == 1) _kp = (global.ch_kz > 0) ? "pulo" : chase_pose(floor(global.ch_kx / 9));
        chase_char(global.ch_kx, global.ch_kz, global.ch_body_kil, global.ch_pal_kil, _kp);
    }
    var _pp = "parado";
    if (global.ch_pz > 0) _pp = "pulo";
    else if (global.ch_state == 1 && (keyboard_check(vk_right) || keyboard_check(ord("D")))) _pp = chase_pose(floor(global.ch_anim));
    chase_char(global.ch_px, global.ch_pz, global.ch_body_laz, global.ch_pal_laz, _pp,
        asset_get_index("spr_lazaros_lateral_body"));

    // vinheta nas bordas
    draw_set_color(c_black);
    for (var v = 0; v < 8; v++) {
        draw_set_alpha(0.5 * (1 - v / 8));
        draw_rectangle(v * 4, 0, v * 4 + 3, 240, false);
        draw_rectangle(425 - v * 4 - 3, 0, 425 - v * 4, 240, false);
    }
    draw_set_alpha(1);

    // clarão quando ele atravessa a porta
    if (global.ch_flash > 0) {
        draw_set_color(make_color_rgb(255, 244, 190));
        draw_set_alpha(global.ch_flash / 40);
        draw_rectangle(0, 0, 426, 240, false);
        draw_set_alpha(1);
    }

    // entrada/saída: escurece
    var _fade = 0;
    if (global.ch_state == 0) _fade = max(0, 1 - global.ch_t / 50);
    if (global.ch_state == 3) _fade = global.ch_t / 30;
    if (_fade > 0) {
        draw_set_color(c_black);
        draw_set_alpha(_fade);
        draw_rectangle(0, 0, 426, 240, false);
        draw_set_alpha(1);
    }

    // barras de cinema
    var _bar = (global.ch_state == 0) ? min(24, global.ch_t / 2) : 24;
    draw_set_color(c_black);
    draw_rectangle(0, 0, 426, _bar - 1, false);
    draw_rectangle(0, 240 - _bar, 426, 240, false);

    surface_reset_target();
    gpu_set_texfilter(false);
    draw_surface_ext(global.ch_surf, 0, 0, 3, 3, 0, chase_noite_tint(), 1);

    // Noite Âmbar: cada luminária do corredor ganha uma poça de luz quente
    for (var _luz = 150; _luz < CH_LEN - 150; _luz += 230) chase_noite_luz(_luz, 0, 100);
    chase_noite_luz(CH_DOOR - 55, 0, 90);

    // ---------- interface (texto em resolução normal) ----------
    var _orange = make_color_rgb(217, 119, 47);
    var _pale = make_color_rgb(217, 227, 184);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    if (global.ch_state == 1 || global.ch_state == 0) {
        draw_set_color(_pale);
        draw_text(639, 36, "Seta direita / D: correr      Espaço: pular      Alcance o assassino antes da porta!");
        // barra de progresso: onde está o assassino em relação à porta
        draw_set_color(make_color_rgb(40, 40, 40));
        draw_rectangle(339, 682, 939, 692, false);
        draw_set_color(_orange);
        draw_rectangle(339, 682, 339 + 600 * clamp(global.ch_kx / CH_DOOR, 0, 1), 692, false);
        draw_set_color(_pale);
        var _mx = 339 + 600 * clamp(global.ch_px / CH_DOOR, 0, 1);
        draw_rectangle(_mx - 2, 676, _mx + 2, 698, false);
        draw_text(639, 664, "laranja: assassino indo para a porta      claro: você");
    }
    if (global.ch_state == 0 && global.ch_t < 70) {
        draw_set_color(_orange);
        draw_text_transformed(639, 330, "CORRA!", 4, 4, 0);
    }
    if (global.ch_state >= 2) {
        draw_set_alpha(0.78);
        draw_set_color(make_color_rgb(10, 11, 9));
        draw_rectangle(240, 250, 1038, 470, false);
        draw_set_alpha(1);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        draw_set_color(_orange);
        draw_text(268, 270, global.ch_perto ? "Por um fio" : "Ele escapou");
        draw_set_color(_pale);
        var _txt = global.ch_perto
            ? "Os dedos de Lazaros roçam o cachecol. O assassino sorri por cima do ombro: “Ainda não, detetive.” A porta bate, um clarão, e o corredor fica vazio. Seis da manhã."
            : "Um estrondo, um clarão, e o corredor fica vazio. Lazaros olha para o relógio. Seis da manhã. O dia recomeça.";
        draw_text_ext(268, 310, _txt, 26, 740);
        if (global.ch_t > 45) {
            draw_set_color(_orange);
            draw_set_halign(fa_right);
            draw_text(1014, 438, "E: continuar");
        }
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
    draw_set_alpha(1);
}
