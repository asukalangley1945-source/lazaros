// ============================================================================
//  scr_casa.gml — Prólogo: a casa de Lazaros (cenas laterais)
//  Quarto -> banheiro -> cozinha -> corredor -> sala -> rua
//  Mesmo molde da delegacia: cena lateral numa surface 426x240 ampliada 3x.
//  Quem chama: obj_clock (Create: casa_init, Step: casa_step, Draw GUI: casa_draw).
//  Estado: global.casa_active / global.cs_* / global.prologo
//
//  A casa da manhã NÃO usa o tint da Noite Âmbar (o tint é noturno e deixaria
//  o quarto escuro demais). A luz da manhã é desenhada por cima da cena.
// ============================================================================

#macro CS_W 426
#macro CS_H 240
#macro CS_Z 3
#macro CS_FEET 206
#macro CS_MAX_X 392
#macro CS_MIN_X 22
#macro CS_SPR 3      // ampliação do sprite 16x32

// ============================================================================
//  Inicialização
// ============================================================================

function casa_init() {
    global.casa_active = false;

    // --- superfícies ---
    global.cs_surf = -1;

    // --- estado do prólogo (vai para o save em contadores.prologo) ---
    global.prologo = {
        cena: "quarto",      // quarto | banheiro | cozinha | corredor | sala
        feito: false,        // já viveu o prólogo neste save?
        casaco: false,
        chave: false,
        porta: false,        // destrancou a porta da rua
        cafe: false,
        rosto: false,
        cortina: false,
        saida: false,        // terminou o percurso
        msg: "",             // fala / comentário interno
        msg_t: 0,
        hint: "",            // dica de ação ("E: ...")
        hint_t: 0,
        avisos: 0
    };

    // --- relógio da manhã (o tempo do prólogo corre devagar: 6:00 -> 6:20) ---
    global.cs_t = 0;
    global.cs_hora0 = 6 * 60;
    global.cs_hora1 = 6 * 60 + 20;

    // --- máquina do despertar ---
    global.cs_fase = 0;            // 0 adormecido | 1 sentar | 2 em pé | 3 livre
    global.cs_luz = 0;             // 0..1 luz da manhã
    global.cs_pe = 0;              // 0 deitado, 1 em pé (a subida do corpo)

    // --- personagem ---
    global.cs_x = 120;             // x em pixels de arte
    global.cs_face = 1;
    global.cs_dir = "down";        // down | up | left | right
    global.cs_anim = 0;
    global.cs_moving = false;
    global.cs_som = 0;
    global.cs_andou = false;

    // --- sprites do Lazaros (16x32, 4 quadros; o jogo usa o 1º em "parado") ---
    global.cs_spr_down  = asset_get_index("spr_lazaros_down");
    global.cs_spr_up    = asset_get_index("spr_lazaros_up");
    global.cs_spr_left  = asset_get_index("spr_lazaros_left");
    global.cs_spr_right = asset_get_index("spr_lazaros_right");

    // --- itens do quarto (x = centro em pixels de arte; w = meia-largura) ---
    global.cs_itens = [
        { nome: "cama",    x: 100, w: 44, dito: ["Dormi pouco. O cobertor tá todo jogado, do jeito que eu saí.", "A cama de solteiro. O colchão afunda do lado esquerdo."] },
        { nome: "janela",  x: 316, w: 26, dito: ["A rua ainda tá vazia. Só o caminhão do pão lá embaixo.", "A luz entra primeiro pelo chão, depois sobe. Sempre foi assim."] },
        { nome: "livro",   x: 171, w: 12, dito: ["O mesmo livro de sempre, aberto de cabeça pra baixo. Marca a página onde o sono ganhou."] },
        { nome: "relogio", x: 216, w: 12, dito: ["Parado às 21h07. Há um mês parado. Ninguém vem consertar."] },
        { nome: "foto",    x: 251, w: 12, dito: ["Moldura torta. Uma mulher e uma menina, na beira do rio. Não vou desendireitar agora."] },
        { nome: "roupa",   x: 282, w: 12, dito: ["A camisa de ontem no chão. Amanhã eu junto. Talvez."] },
        { nome: "porta",   x: 401, w: 10, dito: ["O banheiro é frio de manhã. A casa inteira é."] }
    ];

    // --- paleta da manhã (verde-oliva dessaturado, sem âmbar) ---
    casa_paletas();

    // --- relógio de parede do quarto (parado às 21h07) ---
    global.cs_rel = [
        ".....WWWWW.....",
        "....WWWWWWW....",
        "...WWWWWWWWW...",
        "...WW.....WW...",
        "...WW..N..WW...",
        "...WW.....WW...",
        "...WW.....WW...",
        "...WWWWWWWWW...",
        "....WWWWWWW....",
        ".....WWWWW....."];
    global.cs_rel_pal = { W: make_color_rgb(228, 222, 208), N: make_color_rgb(26, 28, 25) };
}

function casa_paletas() {
    global.cs_teto   = make_color_rgb(60, 58, 50);
    global.cs_parede = make_color_rgb(104, 98, 76);
    global.cs_parede2= make_color_rgb(86, 82, 64);
    global.cs_chao   = make_color_rgb(98, 78, 54);
    global.cs_chao2  = make_color_rgb(76, 60, 40);
    global.cs_mad    = make_color_rgb(122, 96, 62);
    global.cs_mad2   = make_color_rgb(92, 70, 44);
    global.cs_tec    = make_color_rgb(150, 140, 120);
    global.cs_tec2   = make_color_rgb(190, 182, 158);
    global.cs_papel  = make_color_rgb(216, 210, 186);
    global.cs_papel2 = make_color_rgb(186, 178, 150);
    global.cs_metal  = make_color_rgb(170, 162, 140);
    global.cs_tinta  = make_color_rgb(26, 28, 25);
    global.cs_pale   = make_color_rgb(217, 227, 184);
    global.cs_orange = make_color_rgb(217, 119, 47);
}

// ============================================================================
//  Início / fim
// ============================================================================

function casa_start() {
    global.casa_active = true;
    global.prologo.cena = "quarto";
    global.cs_troca = 0;       // 0 = sem transição; >0 = contando a passagem de porta
    global.cs_para = "";       // cena de destino da transição
    global.prologo.msg = "";
    global.prologo.msg_t = 0;
    global.prologo.hint = "";
    global.prologo.hint_t = 0;
    global.prologo.avisos = 600;

    global.cs_fase = 0;
    global.cs_t = 0;
    global.cs_luz = 0;
    global.cs_x = 120;
    global.cs_face = 1;
    global.cs_dir = "down";
    global.cs_anim = 0;
    global.cs_moving = false;
    global.cs_pe = 0;
    global.cs_som = 0;
    global.cs_andou = false;

    // a casa acorda: pássaros lá fora, a rua ainda parada
    som_toca("snd_passaro", 0, false, 0.22);
    som_toca("snd_transito", 0, true, 0.06);
}

function casa_finish() {
    global.casa_active = false;
    global.prologo.feito = true;
    // o tempo do dia segue da manhã que ele viveu em casa
    global.hora = global.cs_hora0 + floor((global.cs_t / 1800) * 20);
}

// ============================================================================
//  Lógica
// ============================================================================

function casa_step() {
    global.cs_t += 1;
    var _p = global.prologo;

    // transição de porta: só ela responde
    if (global.cs_troca > 0) { casa_troca_step(); return; }

    // a luz da manhã sobe devagar (o despertar é a própria luz)
    global.cs_luz = clamp(global.cs_luz + 0.0016, 0, 1);

    // a hora do prólogo: 6:00 -> 6:20 ao longo da manhã
    global.hora = global.cs_hora0 + floor((global.cs_t / 1800) * 20);

    // ---- máquina do despertar ----
    if (global.cs_fase == 0) {
        // adormecido: o mundo parado, a luz sobe; qualquer tecla acelera
        if (casa_tecla()) { global.cs_fase = 1; global.cs_t = 0; }
        else if (global.cs_t > 150) { global.cs_fase = 1; global.cs_t = 0; }
        casa_tempo();
        return;
    }
    if (global.cs_fase == 1) {
        // sentar: o corpo sobe devagar, os pés encontram o chão
        global.cs_pe = clamp(global.cs_t / 40, 0, 1);
        if (global.cs_t > 40) { global.cs_fase = 2; global.cs_t = 0; }
        casa_tempo();
        return;
    }
    if (global.cs_fase == 2) {
        if (global.cs_t > 36) {
            global.cs_fase = 3;
            global.cs_pe = 0;
            _p.msg = "A luz já subiu. Hora de levantar.";
            _p.msg_t = 260;
        }
        casa_tempo();
        return;
    }

    // ---- fase 3: o controle é do jogador ----
    var _h = (keyboard_check(vk_right) || keyboard_check(ord("D")))
           - (keyboard_check(vk_left)  || keyboard_check(ord("A")));
    global.cs_moving = (_h != 0);
    if (_h != 0) {
        global.cs_face = _h;
        global.cs_dir = (_h > 0) ? "right" : "left";
        global.cs_anim += 0.22;
        global.cs_x = clamp(global.cs_x + _h * 1.4, CS_MIN_X, CS_MAX_X);
        global.cs_andou = true;
    }

    // passos amarrados ao quadro do sprite
    if (global.cs_moving) {
        global.cs_som += 1;
        if (global.cs_som >= 20) { global.cs_som = 0; som_toca("snd_passo_chao", 0, false, 0.3); }
    } else global.cs_som = 0;

    casa_interage();

    // avisos ocasionais (nunca bloqueiam)
    _p.avisos -= 1;
    if (_p.avisos <= 0) {
        _p.avisos = 720 + irandom(720);
        casa_aviso();
    }
    casa_tempo();
}

function casa_tecla() {
    return keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_space)
        || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_up)
        || keyboard_check_pressed(vk_down) || keyboard_check_pressed(vk_left)
        || keyboard_check_pressed(vk_right);
}

// mensagens / dicas
function casa_tempo() {
    var _p = global.prologo;
    if (_p.msg_t > 0) { _p.msg_t -= 1; if (_p.msg_t <= 0) _p.msg = ""; }
    if (_p.hint_t > 0) _p.hint_t -= 1;
}

function casa_interage() {
    var _p = global.prologo;
    var _px = global.cs_x;
    var _achou = "";

    for (var i = 0; i < array_length(global.cs_itens); i++) {
        var _it = global.cs_itens[i];
        if (abs(_px - _it.x) <= _it.w) {
            _achou = _it.nome;
            _p.hint = "E: " + casa_verbo(_it.nome);
            _p.hint_t = 4;
            if (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_enter)) casa_usa(_it);
            break;
        }
    }
    if (_achou == "") _p.hint = "";
}

function casa_verbo(_nome) {
    switch (_nome) {
        case "cama":    return "lembrar da noite";
        case "janela":  return "olhar a rua";
        case "livro":   return "ver o livro";
        case "relogio": return "olhar o relógio";
        case "foto":    return "olhar a foto";
        case "roupa":   return "olhar a roupa";
        case "porta":   return "ir ao banheiro";
    }
    return "examinar";
}

function casa_usa(_it) {
    var _p = global.prologo;
    var _n = _it.nome;

    if (_n == "porta") { casa_vai_banheiro(); return; }

    _p.msg = _it.dito[irandom(array_length(_it.dito) - 1)];
    _p.msg_t = 300;

    if (_n == "janela") {
        // abrir a janela: a luz sobe de uma vez (mudança de estado)
        if (!_p.cortina) {
            _p.cortina = true;
            global.cs_luz = 1;
            som_toca("snd_vidro", 0, false, 0.3);
        }
    } else if (_n == "relogio") {
        som_toca("snd_tique", 0, false, 0.18);
    } else {
        som_toca("snd_clique_metalico", 0, false, 0.22);
    }
}

// porta do quarto: transição de porta (o molde da casa do crime)
function casa_vai_banheiro() {
    casa_troca_cena("banheiro");
}

// passagem de porta: escurece, troca a cena no meio, clareia de novo
function casa_troca_cena(_para) {
    global.cs_troca = 1;
    global.cs_para = _para;
    som_toca("snd_porta_abre", 0, false, 0.5);
}

function casa_troca_step() {
    global.cs_troca += 1;
    if (global.cs_troca == 26) {
        global.prologo.cena = global.cs_para;
        global.cs_x = CS_MIN_X + 16;
        global.prologo.msg = casa_dito_cena(global.cs_para);
        global.prologo.msg_t = 220;
    }
    if (global.cs_troca >= 52) global.cs_troca = 0;
}

function casa_dito_cena(_cena) {
    switch (_cena) {
        case "banheiro": return "O banheiro é frio de manhã.";
        case "quarto":   return "De volta ao quarto.";
    }
    return "";
}

function casa_aviso() {
    var _p = global.prologo;
    if (!global.cs_andou) {
        _p.msg = "A / D ou setas: andar. E: examinar.";
        _p.msg_t = 260;
    } else {
        _p.msg = "A porta do banheiro é à direita.";
        _p.msg_t = 240;
    }
}

// ============================================================================
//  Desenho
// ============================================================================

function casa_draw() {
    if (!surface_exists(global.cs_surf)) global.cs_surf = surface_create(CS_W, CS_H);
    surface_set_target(global.cs_surf);
    draw_clear_alpha(c_black, 1);
    draw_set_alpha(1);

    // teto, parede, rodapé, chão
    draw_set_color(global.cs_teto);
    draw_rectangle(0, 0, CS_W, 26, false);
    draw_set_color(global.cs_parede);
    draw_rectangle(0, 26, CS_W, 192, false);
    // papel de parede discreto: uma fiada de losangos
    draw_set_color(global.cs_parede2);
    for (var wx = 0; wx < CS_W; wx += 32) {
        draw_rectangle(wx + 6, 150, wx + 9, 153, false);
        draw_rectangle(wx + 6, 158, wx + 9, 161, false);
    }
    draw_rectangle(0, 188, CS_W, 194, false);
    draw_set_color(global.cs_chao);
    draw_rectangle(0, 194, CS_W, CS_H, false);
    draw_set_color(global.cs_chao2);
    for (var tx = 0; tx < CS_W; tx += 32) draw_rectangle(tx, 194, tx + 1, CS_H, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(0, 194, CS_W, 197, false);
    for (var t2 = 8; t2 < CS_W; t2 += 64) {
        draw_set_color(global.cs_chao2);
        draw_rectangle(t2, 200, t2 + 1, CS_H, false);
    }

    casa_draw_janela();
    casa_draw_mobilia();
    casa_draw_personagem();

    // o quarto escurece enquanto a manhã não sobe
    var _esc = (1 - global.cs_luz) * 0.66;
    if (_esc > 0.01) {
        draw_set_color(c_black);
        draw_set_alpha(_esc);
        draw_rectangle(0, 0, CS_W, CS_H, false);
        draw_set_alpha(1);
    }

    // vinheta
    draw_set_color(c_black);
    for (var v = 0; v < 7; v++) {
        draw_set_alpha(0.45 * (1 - v / 7));
        draw_rectangle(v * 4, 0, v * 4 + 3, CS_H, false);
        draw_rectangle(CS_W - v * 4 - 3, 0, CS_W - v * 4, CS_H, false);
    }
    draw_set_alpha(1);

    // entrada: escurece nos primeiros quadros
    if (global.cs_t < 30 && global.cs_fase == 0) {
        draw_set_color(c_black);
        draw_set_alpha(1 - global.cs_t / 30);
        draw_rectangle(0, 0, CS_W, CS_H, false);
        draw_set_alpha(1);
    }
    // transição de porta: escurece, troca no meio, clareia
    if (global.cs_troca > 0) {
        var _f = (global.cs_troca <= 26) ? global.cs_troca / 26 : (52 - global.cs_troca) / 26;
        draw_set_color(c_black);
        draw_set_alpha(clamp(_f, 0, 1));
        draw_rectangle(0, 0, CS_W, CS_H, false);
        draw_set_alpha(1);
    }
    surface_reset_target();

    // amplia 3x, sem suavizar
    draw_set_color(c_black);
    draw_rectangle(0, 0, 1278, 720, false);
    gpu_set_texfilter(false);
    draw_surface_ext(global.cs_surf, 0, 0, CS_Z, CS_Z, 0, c_white, 1);

    casa_luz_tela();
    casa_draw_ui();
}

// a janela: a manhã entrando pelo chão
function casa_draw_janela() {
    var _l = global.cs_luz;
    var _wx = 294, _wy = 56, _ww = 44, _wh = 58;

    draw_set_color(global.cs_mad2);
    draw_rectangle(_wx - 4, _wy - 4, _wx + _ww + 4, _wy + _wh + 4, false);
    // lá fora: o céu clareia, a rua é uma silhueta
    var _ceu = make_color_rgb(150 + 92 * _l, 152 + 88 * _l, 146 + 60 * _l);
    draw_set_color(_ceu);
    draw_rectangle(_wx, _wy, _wx + _ww, _wy + _wh, false);
    draw_set_color(make_color_rgb(64 + 44 * _l, 68 + 42 * _l, 62 + 36 * _l));
    draw_rectangle(_wx + 4, _wy + 32, _wx + 16, _wy + _wh, false);
    draw_rectangle(_wx + 24, _wy + 40, _wx + 36, _wy + _wh, false);
    // gradil
    draw_set_color(global.cs_mad);
    draw_rectangle(_wx + _ww / 2 - 1, _wy, _wx + _ww / 2, _wy + _wh, false);
    draw_rectangle(_wx, _wy + _wh / 2 - 1, _wx + _ww, _wy + _wh / 2, false);
    // cortina: abre com a luz
    var _ab = 11 * _l;
    draw_set_color(global.cs_tec);
    draw_rectangle(_wx - 9, _wy - 9, _wx + _ww + 9, _wy - 5, false);
    draw_rectangle(_wx - 9, _wy - 5, _wx - 9 + _ab, _wy + _wh, false);
    draw_rectangle(_wx + _ww + 9 - _ab, _wy - 5, _wx + _ww + 9, _wy + _wh, false);
    // facho de luz no chão
    var _fx = _wx + _ww / 2;
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.16 + 0.26 * _l);
    draw_set_color(make_color_rgb(186, 180, 142));
    draw_triangle(_fx - 8, _wy + _wh, _fx + 8, _wy + _wh, _fx + 30, 194, false);
    draw_triangle(_fx - 8, _wy + _wh, _fx - 22, 194, _fx + 30, 194, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

function casa_draw_mobilia() {
    // ---- cama ----
    var _bx = 58, _by = 178;
    draw_set_color(global.cs_mad2);
    draw_rectangle(_bx - 3, _by - 6, _bx + 82, _by + 2, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(_bx, _by + 2, _bx + 88, _by + 20, false);
    draw_set_color(global.cs_chao2);
    draw_rectangle(_bx, _by + 20, _bx + 88, 194, false);
    draw_set_color(global.cs_tec);
    draw_rectangle(_bx + 4, _by - 4, _bx + 28, _by + 8, false);
    draw_set_color(global.cs_tec2);
    draw_rectangle(_bx + 2, _by + 6, _bx + 86, _by + 20, false);
    draw_set_color(global.cs_tec);
    draw_rectangle(_bx + 2, _by + 6, _bx + 42, _by + 14, false);
    draw_set_alpha(0.22);
    draw_set_color(c_black);
    draw_rectangle(_bx + 46, _by + 8, _bx + 82, _by + 18, false);
    draw_set_alpha(1);

    // ---- criado-mudo com o livro ----
    draw_set_color(global.cs_mad);
    draw_rectangle(152, 160, 190, 194, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(155, 164, 187, 178, false);
    draw_set_color(global.cs_papel);
    draw_rectangle(160, 152, 182, 160, false);
    draw_set_color(global.cs_tinta);
    draw_rectangle(166, 154, 176, 158, false);

    // ---- relógio de parede (parado às 21h07) ----
    casa_rows(global.cs_rel, global.cs_rel_pal, 210, 74);

    // ---- foto na parede (torta) ----
    draw_set_color(global.cs_mad);
    draw_rectangle(244, 82, 266, 106, false);
    draw_set_color(global.cs_papel2);
    draw_rectangle(247, 85, 263, 103, false);
    draw_set_color(global.cs_tinta);
    draw_rectangle(250, 94, 254, 101, false);
    draw_rectangle(256, 92, 260, 101, false);

    // ---- roupa no chão ----
    draw_set_color(make_color_rgb(142, 130, 104));
    draw_rectangle(274, 188, 294, 194, false);
    draw_set_color(make_color_rgb(112, 102, 84));
    draw_rectangle(278, 186, 290, 190, false);

    // ---- porta do banheiro ----
    draw_set_color(global.cs_mad);
    draw_rectangle(392, 144, 412, 194, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(395, 148, 409, 192, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(405, 168, 409, 172, false);
}

// o Lazaros (sprite 16x32, 4 quadros)
function casa_draw_personagem() {
    var _x = floor(global.cs_x);
    var _y = CS_FEET;

    if (global.cs_fase == 0) {
        // deitado: o cobertor e a cabeça
        draw_set_color(global.cs_tec2);
        draw_rectangle(_x - 18, _y - 12, _x + 18, _y + 4, false);
        draw_set_color(global.cs_tinta);
        draw_rectangle(_x - 14, _y - 16, _x - 4, _y - 8, false);
        return;
    }

    // sombra
    draw_set_color(c_black);
    draw_set_alpha(0.35);
    draw_ellipse(_x - 12, _y - 3, _x + 12, _y + 3, false);
    draw_set_alpha(1);

    // sentado: o corpo sobe dos pés até a altura de pé
    var _h = floor(32 * (0.55 + 0.45 * global.cs_pe));
    var _spr = global.cs_spr_down;
    if (global.cs_dir == "left")  _spr = global.cs_spr_left;
    else if (global.cs_dir == "right") _spr = global.cs_spr_right;
    else if (global.cs_dir == "up") _spr = global.cs_spr_up;
    if (_spr == -1) _spr = asset_get_index("spr_lazaros_down");   // -1: o jogo não quebra

    var _img = global.cs_moving ? floor(global.cs_anim) mod 4 : 0;
    draw_sprite_part_ext(_spr, _img, 0, 0, 16, _h, _x - 8, _y - _h, 1, 1, c_white, 1);
}

// grade de "pixels" 2x2 (como station_rows, sem flip)
function casa_rows(_rows, _pal, _left, _top) {
    for (var r = 0; r < array_length(_rows); r++) {
        var _line = _rows[r];
        var _n = string_length(_line);
        for (var c = 1; c <= _n; c++) {
            var _ch = string_char_at(_line, c);
            if (_ch == ".") continue;
            var _cor = _pal[$ _ch];
            if (is_undefined(_cor)) continue;
            draw_set_color(_cor);
            var _x = _left + (c - 1) * 2;
            var _y = _top + r * 2;
            draw_rectangle(_x, _y, _x + 1, _y + 1, false);
        }
    }
}

// a luz da manhã na tela (por cima da cena ampliada)
function casa_luz_tela() {
    var _l = global.cs_luz;
    var _sx = (294 + 22) * CS_Z;
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.06 + 0.14 * _l);
    draw_set_color(make_color_rgb(196, 190, 152));
    draw_circle(_sx, 196 * CS_Z, 150, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

// nome da cena, em caixa alta (como "DELEGACIA" na delegacia)
function casa_nome_cena() {
    switch (global.prologo.cena) {
        case "quarto":   return "QUARTO";
        case "banheiro": return "BANHEIRO";
        case "cozinha":  return "COZINHA";
        case "corredor": return "CORREDOR";
        case "sala":     return "SALA";
    }
    return "";
}

// ---------- interface ----------
function casa_draw_ui() {
    var _p = global.prologo;
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    // relógio da manhã (o tempo do prólogo corre devagar)
    var _min = floor((global.cs_t / 1800) * 20);
    draw_set_font(fnt_jogo_peq);
    draw_set_alpha(0.55);
    draw_set_color(global.cs_pale);
    draw_text(24, 16, "6:" + ((_min < 10) ? "0" : "") + string(_min));
    draw_set_alpha(0.35);
    draw_text(24, 32, casa_nome_cena());
    draw_set_alpha(1);

    // fala / comentário interno
    if (_p.msg_t > 0) {
        draw_set_color(global.cs_tinta);
        draw_set_alpha(0.85);
        draw_rectangle(40, 596, 1238, 678, false);
        draw_set_alpha(1);
        draw_set_color(global.cs_pale);
        draw_set_font(fnt_jogo);
        draw_text_ext(56, 608, _p.msg, 22, 1180);
    }

    // dica de ação
    if (_p.hint_t > 0 && _p.msg_t <= 0) {
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        draw_set_font(fnt_jogo_peq);
        draw_text(639, 556, _p.hint);
        draw_set_halign(fa_left);
    }
    draw_set_color(c_white);
    draw_set_alpha(1);
}
