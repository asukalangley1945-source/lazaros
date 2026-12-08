// ===== scr_interior: investigação dentro da casa (Caso 1: A sala limpa) =====
// Funciona como uma "tela" por cima do jogo: o mouse clica nos objetos da cena.
// Quem chama: obj_player (entrar), obj_clock (Create: interior_init, Step: interior_step, Draw GUI: interior_draw).

#macro INT_OX 20   // deslocamento da cena na tela (GUI 1278x720)
#macro INT_OY 90
#macro INT_PS 3    // tamanho do "pixel" da cena (igual ao zoom 3x do jogo)
#macro INT_ZX 60   // vista de perto (lupa): posição e tamanho na GUI
#macro INT_ZY 110
#macro INT_ZW 680
#macro INT_ZH 440
#macro INT_ZZ 2.5  // quanto a vista de perto amplia a cena

function interior_init() {
    global.interior = false;
    global.int_stage = 0;        // 0 = explorando, 1 = escolher teoria, 2 = final
    global.int_found = {};
    global.int_talked = false;
    global.int_say = "";
    global.int_fb = "";
    global.clues_found = 0;
    global.case1_done = false;

    // Caso 2 (depois da perseguição): a sala foi reescrita
    global.c2_found = {};
    global.c2_count = 0;
    global.c2_total = 4;
    global.case2_done = false;
    global.scarf_found = false;   // João lembrou do cachecol vermelho
    global.c2_texts = {
        relogio: "O relógio agora marca 21h02. Pelo que eu lembro, estava parado às 21h07.",
        porta:   "Há um fio vermelho preso na maçaneta. É do cachecol. Ele passou por aqui.",
        xicara:  "A xícara sumiu. Sobrou só a marca redonda na mesa, como se nunca tivesse existido chá.",
        chao:    "Os riscos no chão sumiram. Ele voltou para limpar o que tinha deixado passar."
    };
    global.int_surf = -1;        // surface pequeno onde a cena é desenhada (pixelada)
    global.int_full = -1;        // surface 800x440 (1:1), usado na vista de perto
    global.int_f = INT_PS;       // fator das helpers de desenho da cena

    // Vista de perto (lupa): clica no objeto, abre o zoom e procura o detalhe
    global.int_zoom = false;
    global.int_zkey = "";
    global.int_zc = undefined;   // o objeto em exame
    global.int_zetapa = 0;       // qual ponto de prova vale agora
    global.int_zcx = 0;          // centro da vista, em coordenadas da cena
    global.int_zcy = 0;

    // Objetos clicáveis: área (x0,y0,x1,y1) em coordenadas da cena (800x440).
    // "pontos" são os detalhes que o jogador precisa achar na vista de perto
    // (x, y, raio); cada ponto é uma etapa. "meio" é a fala entre uma etapa e outra.
    global.int_clues = [
        { key: "corpo",   x0: 196, y0: 318, x1: 422, y1: 434, nome: "O corpo",
          dica: "Lazaros se ajoelha ao lado do contorno de giz. Procurar aqui vai levar tempo.",
          pontos: [ { x: 245, y: 372, r: 13 }, { x: 330, y: 378, r: 13 } ],
          meio: "O relógio de pulso parou às 21h07, no minuto exato. Ele continua o corpo.",
          text: "O corpo não tem sinais de luta. Hora da morte: 21h07, ao minuto. Ninguém lutou, ninguém correu, ninguém gritou." },
        { key: "janela",  x0: 52,  y0: 62,  x1: 238, y1: 228, nome: "A janela",
          dica: "Lazaros examina a janela de perto, cada centímetro do caibro.",
          pontos: [ { x: 145, y: 145, r: 13 }, { x: 190, y: 218, r: 13 } ],
          meio: "O trinco está firme, sem marca de arrombamento. Falta ver o parapeito.",
          text: "Trancada por dentro, sem marca de arrombamento. A poeira do parapeito está intacta." },
        { key: "relogio", x0: 291, y0: 56,  x1: 399, y1: 164, nome: "O relógio",
          dica: "Lazaros chega perto do relógio e olha cada peça.",
          pontos: [ { x: 345, y: 90, r: 13 } ],
          text: "Parado às 21h07, o exato horário da morte. A bateria é nova." },
        { key: "porta",   x0: 592, y0: 52,  x1: 758, y1: 308, nome: "A porta",
          dica: "Lazaros passa a mão na maçaneta e no batente.",
          pontos: [ { x: 722, y: 190, r: 13 }, { x: 660, y: 276, r: 15 } ],
          meio: "A maçaneta está gasta demais para dois anos de casa. Ele olha o piso.",
          text: "Sem arrombamento. A maçaneta está gasta demais para uma casa que o dono comprou há dois anos, e há riscos no piso, como se a porta fosse aberta centenas de vezes." },
        { key: "xicara",  x0: 424, y0: 186, x1: 568, y1: 310, nome: "A xícara",
          dica: "Lazaros levanta a xícara contra a luz.",
          pontos: [ { x: 485, y: 232, r: 13 } ],
          text: "Chá ainda quente na xícara. Mas o bule, na cozinha, está frio. Quem serviu esse chá?" },
        { key: "chao",    x0: 436, y0: 372, x1: 606, y1: 432, nome: "O chão",
          dica: "Lazaros se abaixa e varre o assoalho com os olhos.",
          pontos: [ { x: 520, y: 388, r: 14 } ],
          text: "Nenhuma pegada, nem do assassino, nem da vítima, nem de quem chamou a polícia. Alguém limpou o chão antes de qualquer um chegar." }
    ];

    // Objetos que chamam a atenção mas não guardam pista: examinar dá trabalho e
    // não anota. M9 — a leitura muda com o estado (Caso 2) e com o loop.
    global.int_decor = [
        { key: "quadro",  x0: 430, y0: 70,  x1: 560, y1: 190, nome: "O quadro",
          texto: "Um quadro de paisagem, pendurado torto. Atrás dele, só parede.",
          texto2: "O quadro agora está pendurado direito. Alguém o endireitou — ou nunca o tirou do lugar.",
          por_loop: [
            "O rio da paisagem aparece duas vezes. Um rio não tem pressa.",
            "A paisagem é da praça. A casa do crime está ao fundo.",
            "O quadro está torto de novo. O loop o devolveu."
          ] },
        { key: "estante", x0: 620, y0: 320, x1: 790, y1: 430, nome: "A estante",
          texto: "Livros empoeirados, todos alinhados. Nada fora do lugar.",
          texto2: "Os livros continuam alinhados, mas o pó sumiu de três prateleiras. Alguém folheou.",
          por_loop: [
            "Há uma anotação na margem: 'de novo não'.",
            "Os livros foram trocados de lugar e depois postos de volta.",
            "Uma página marcada fala do rio."
          ] },
        { key: "tapete",  x0: 60,  y0: 330, x1: 180, y1: 430, nome: "O tapete",
          texto: "Um tapete gasto. Debaixo dele, o chão está limpo demais.",
          texto2: "O tapete foi virado. A parte de baixo tem marcas de arrasto.",
          por_loop: [
            "O tapete está no mesmo lugar. Sempre esteve.",
            "Há um vinco novo, como se tivesse sido dobrado à pressa.",
            "O tapete some e volta. O loop o devolve."
          ] }
    ];

    // Caso 2: onde estão os detalhes que mudaram (as outras áreas não têm ponto)
    global.int_pontos2 = {
        relogio: [ { x: 345, y: 90,  r: 13 } ],
        porta:   [ { x: 722, y: 190, r: 13 } ],
        xicara:  [ { x: 485, y: 248, r: 15 } ],
        chao:    [ { x: 520, y: 388, r: 16 } ]
    };

    global.int_neighbor = "Vizinha: “Ouvi uma porta batendo com muita força às 21h06, bem antes da gritaria que não houve. Foi estranho. Eu juro que já tinha ouvido esse mesmo barulho antes, mas não sei de onde.”";

    global.int_theories = [
        { t: "Um ladrão profissional que limpou tudo.", ok: false, f: "Isso não explica o relógio parado na hora exata nem a porta gasta. Um ladrão não repete a mesma cena." },
        { t: "Um crime planejado com muito cuidado, e só.", ok: false, f: "Cuidado explica a limpeza, mas não explica a vizinha ter a sensação de já ter ouvido aquilo." },
        { t: "Alguém está repetindo essa cena até ela ficar perfeita.", ok: true, f: "Os rastros sugerem que este crime não aconteceu uma vez só." }
    ];
}

function interior_enter() {
    global.interior = true;
    global.int_stage = 0;
    global.int_fb = "";
    global.int_zoom = false;
    global.int_say = "Lazaros entra na sala. Tudo está arrumado demais. Vai ter que procurar nos detalhes.";
    if (global.chase_done) global.int_say = "Lazaros entra na sala e para. Não é a mesma sala que ele lembra.";
}

function interior_exit() {
    global.interior = false;
    global.int_zoom = false;
}

function interior_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// ---------- anotação ----------
// Anota a pista no caderno (Caso 1) ou a mudança (Caso 2)
function interior_registra(_c) {
    // memoria do detetive: a evidencia (ou a anomalia do Caso 2) entra no mural
    var _eid = ev_id_do_caso(_c.key);
    ev_achar(_eid, global.loop);
    tl_da_evidencia(_eid);

    if (global.chase_done) {
        if (!variable_struct_exists(global.c2_texts, _c.key)) return;
        var _txt = global.c2_texts[$ _c.key];
        if (!variable_struct_exists(global.c2_found, _c.key)) {
            global.c2_found[$ _c.key] = true;
            global.c2_count += 1;
            sfx(snd_pista);
            // o caderno e memoria (nao zera com o loop): nao anotar duas vezes
            if (!lp_ja_anotado(_txt)) array_push(global.notebook, _txt);
            global.evidence_data[? _c.key] = _txt;
        }
        global.int_say = _txt;
        som_toca_varios(["snd_item", "snd_item_metalico"]);
        return;
    }
    if (!variable_struct_exists(global.int_found, _c.key)) {
        global.int_found[$ _c.key] = true;
        global.clues_found += 1;
        sfx(snd_pista);
        // o caderno e memoria (nao zera com o loop): nao anotar duas vezes
        if (!lp_ja_anotado(_c.text)) array_push(global.notebook, _c.text);
        global.evidence_data[? _c.key] = _c.text;
    }
    global.int_say = _c.text;
    som_toca_varios(["snd_item", "snd_item_metalico"]);
}

// M9 — a leitura do objeto decorativo muda com o estado (Caso 2) e com o loop.
function int_decor_texto(_d) {
    var _t = _d.texto;
    if (global.chase_done && variable_struct_exists(_d, "texto2")) _t = _d.texto2;
    if (global.loop >= 1 && variable_struct_exists(_d, "por_loop")) {
        var _p = _d.por_loop;
        _t += " " + _p[(global.loop - 1) mod array_length(_p)];
    }
    if (lp_diff().total > 0) _t += " (A casa mudou desde o loop anterior.)";
    return _t;
}

// ---------- vista de perto ----------
// Os pontos de prova do Caso 2; as áreas sem ponto não mudaram
function interior_pontos(_c) {
    if (global.chase_done) {
        if (!variable_struct_exists(global.int_pontos2, _c.key)) return [];
        return global.int_pontos2[$ _c.key];
    }
    return _c.pontos;
}

// Qual objeto está sob o ponto da cena (pistas primeiro, depois os decorativos)
function interior_objeto_em(_sx, _sy) {
    for (var i = 0; i < array_length(global.int_clues); i++) {
        var _c = global.int_clues[i];
        if (interior_hit(_sx, _sy, _c.x0, _c.y0, _c.x1, _c.y1)) return _c;
    }
    for (var j = 0; j < array_length(global.int_decor); j++) {
        var _d = global.int_decor[j];
        if (interior_hit(_sx, _sy, _d.x0, _d.y0, _d.x1, _d.y1)) return _d;
    }
    return undefined;
}

// Centro da vista: entre o meio do objeto e o detalhe da etapa, para o detalhe
// sempre aparecer sem ficar colado no centro (a procura é manual)
function interior_zoom_centro(_c, _etapa) {
    var _ox = (_c.x0 + _c.x1) / 2;
    var _oy = (_c.y0 + _c.y1) / 2;
    var _pontos = interior_pontos(_c);
    if (array_length(_pontos) == 0) return [ _ox, _oy ];
    var _a = _pontos[_etapa];
    return [ lerp(_ox, _a.x, 0.5), lerp(_oy, _a.y, 0.5) ];
}

// Abre a vista de perto de um objeto
function interior_zoom_open(_c) {
    if (array_length(interior_pontos(_c)) == 0) {
        global.int_say = "Igual ao que eu lembro. Ele não mexeu aqui.";
        som_toca("snd_clique_tonal");
        return;
    }
    global.int_zoom = true;
    global.int_zkey = _c.key;
    global.int_zc = _c;
    global.int_zetapa = 0;
    var _ct = interior_zoom_centro(_c, 0);
    global.int_zcx = _ct[0];
    global.int_zcy = _ct[1];
    global.int_say = _c.dica;
    som_toca("snd_item");
}

function interior_zoom_close() {
    global.int_zoom = false;
    global.int_zkey = "";
    global.int_zc = undefined;
    global.int_zetapa = 0;
    som_toca("snd_clique_tonal");
}

// Converte o clique da tela para a coordenada da cena dentro da vista de perto
function interior_zoom_cena(_gx, _gy) {
    var _sw = INT_ZW / INT_ZZ;
    var _sh = INT_ZH / INT_ZZ;
    var _sx = clamp(global.int_zcx - _sw / 2, 0, 800 - _sw);
    var _sy = clamp(global.int_zcy - _sh / 2, 0, 440 - _sh);
    return [ _sx + (_gx - INT_ZX) / INT_ZZ, _sy + (_gy - INT_ZY) / INT_ZZ ];
}

// Clique dentro da vista de perto: acertou o detalhe?
function interior_zoom_click(_gx, _gy) {
    var _p = interior_zoom_cena(_gx, _gy);
    var _pontos = interior_pontos(global.int_zc);
    var _alvo = _pontos[global.int_zetapa];
    var _dx = _p[0] - _alvo.x;
    var _dy = _p[1] - _alvo.y;
    if (_dx * _dx + _dy * _dy <= _alvo.r * _alvo.r) {
        if (global.int_zetapa + 1 < array_length(_pontos)) {
            global.int_zetapa += 1;
            var _ct = interior_zoom_centro(global.int_zc, global.int_zetapa);
            global.int_zcx = _ct[0];
            global.int_zcy = _ct[1];
            global.int_say = global.int_zc.meio;
            som_toca("snd_item");
            return;
        }
        var _c = global.int_zc;
        interior_zoom_close();
        interior_registra(_c);
        return;
    }
    global.int_say = "Nada demais aqui.";
    som_toca("snd_clique_tonal");
}

// Chamada todo frame pelo obj_clock enquanto global.interior for true
function interior_step() {
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);
    var _esc = keyboard_check_pressed(vk_escape);

    if (global.int_stage != 0) {
        if (global.int_stage == 1) {
            if (_esc) { global.int_stage = 0; return; }
            if (!_click) return;
            for (var j = 0; j < array_length(global.int_theories); j++) {
                var _y0 = 170 + j * 84;
                if (interior_hit(_gx, _gy, 40, _y0, 800, _y0 + 68)) {
                    var _th = global.int_theories[j];
                    global.int_fb = _th.f;
                    if (_th.ok) { global.int_stage = 2; global.case1_done = true; som_toca_varios(["snd_estrela", "snd_moeda"]); }
                    else som_toca("snd_negado");
                    return;
                }
            }
        } else {
            if (_esc || (_click && interior_hit(_gx, _gy, 40, 440, 340, 490))) {
                interior_exit();
                if (!global.chase_done) chase_start();   // ao fechar o Caso 1 começa a perseguição
            }
        }
        return;
    }

    // Estágio 0: exploração
    if (_esc) {
        if (global.int_zoom) interior_zoom_close();
        else interior_exit();
        return;
    }
    if (!_click) return;
    if (interior_hit(_gx, _gy, 860, 90, 1258, 500)) { notebook_open(); return; }

    // Dentro da vista de perto só ela responde
    if (global.int_zoom) { interior_zoom_click(_gx, _gy); return; }

    // Painel direito
    if (!global.int_talked && global.clues_found >= 3 && interior_hit(_gx, _gy, 860, 540, 1258, 580)) {
        global.int_talked = true;
        global.int_say = global.int_neighbor;
        array_push(global.notebook, global.int_neighbor);
        som_toca("snd_item");
        return;
    }
    if (global.chase_done && global.c2_count >= global.c2_total && !global.case2_done && interior_hit(_gx, _gy, 860, 590, 1258, 630)) {
        global.case2_done = true;
        global.int_stage = 2;
        return;
    }
    if (!global.chase_done && global.clues_found >= 6 && global.int_talked && interior_hit(_gx, _gy, 860, 590, 1258, 630)) {
        global.int_stage = 1;
        global.int_fb = "";
        return;
    }
    if (interior_hit(_gx, _gy, 860, 640, 1258, 680)) { interior_exit(); return; }

    // Cena: o que será que é isso?
    var _obj = interior_objeto_em(_gx - INT_OX, _gy - INT_OY);
    if (is_undefined(_obj)) {
        global.int_say = "Nada aqui além da poeira.";
        som_toca("snd_clique_tonal");
        return;
    }
    if (variable_struct_exists(_obj, "pontos")) {
        var _ja = variable_struct_exists(global.chase_done ? global.c2_found : global.int_found, _obj.key);
        if (_ja) {
            global.int_say = "Já anotado: " + (global.chase_done ? global.c2_texts[$ _obj.key] : _obj.text);
            som_toca("snd_clique_tonal");
            return;
        }
        interior_zoom_open(_obj);
        return;
    }
    global.int_say = int_decor_texto(_obj);   // decorativo: não anota (M9)
    som_toca("snd_clique_tonal");
}

// ---------- desenho ----------
// Os helpers abaixo desenham na superfície atual, dividindo as coordenadas da
// cena por global.int_f (INT_PS na superfície pequena, 1 na grande 1:1).
function interior_rect(_x0, _y0, _x1, _y1, _col) {
    draw_set_color(_col);
    draw_rectangle(round(_x0 / global.int_f), round(_y0 / global.int_f), round(_x1 / global.int_f) - 1, round(_y1 / global.int_f) - 1, false);
}
function interior_line(_x0, _y0, _x1, _y1, _w, _col) {
    draw_set_color(_col);
    draw_line_width(round(_x0 / global.int_f), round(_y0 / global.int_f), round(_x1 / global.int_f), round(_y1 / global.int_f), max(1, round(_w / global.int_f)));
}
function interior_circle(_x, _y, _r, _col) {
    draw_set_color(_col);
    draw_circle(round(_x / global.int_f), round(_y / global.int_f), max(1, round(_r / global.int_f)), false);
}
function interior_frame(_x0, _y0, _x1, _y1, _w, _col) {
    interior_line(_x0, _y0, _x1, _y0, _w, _col);
    interior_line(_x1, _y0, _x1, _y1, _w, _col);
    interior_line(_x1, _y1, _x0, _y1, _w, _col);
    interior_line(_x0, _y1, _x0, _y0, _w, _col);
}
function interior_button(_x0, _y0, _x1, _y1, _label, _col, _txt, _hover) {
    draw_set_alpha(1);
    draw_set_color(_hover ? merge_color(_col, c_white, 0.15) : _col);
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    draw_set_color(_txt);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text((_x0 + _x1) / 2, (_y0 + _y1) / 2, _label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// Pinta a cena nas duas superfícies: a pequena (pixelada, o visual de sempre)
// e a grande 800x440 em 1:1, que alimenta o recorte da vista de perto.
function interior_pinta_cena() {
    var _sw = ceil(800 / INT_PS);
    var _sh = ceil(440 / INT_PS);
    if (!surface_exists(global.int_surf)) global.int_surf = surface_create(_sw, _sh);
    if (!surface_exists(global.int_full)) global.int_full = surface_create(800, 440);

    // Uma surface por vez: surface_set_target() empilha e cada set precisa do
    // seu surface_reset_target() (senão sobra alvo na pilha: "Unbalanced surface stack")
    global.int_f = INT_PS;
    surface_set_target(global.int_surf);
    draw_clear_alpha(c_black, 0);
    interior_pinta_formas();
    surface_reset_target();

    global.int_f = 1;
    surface_set_target(global.int_full);
    draw_clear_alpha(c_black, 0);
    interior_pinta_formas();
    surface_reset_target();

    global.int_f = INT_PS;
}

// As formas da cena (sem destaque de pista: a procura é manual mesmo)
function interior_pinta_formas() {
    var _ink = make_color_rgb(26, 28, 25);
    var _sage = make_color_rgb(127, 146, 114);
    var _slate = make_color_rgb(70, 70, 122);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _brown = make_color_rgb(75, 58, 42);
    var _chalk = make_color_rgb(241, 239, 226);

    interior_rect(0, 0, 800, 440, _sage);
    interior_rect(0, 300, 800, 440, _slate);
    interior_rect(0, 296, 800, 304, _ink);
    // janela
    interior_rect(57, 67, 233, 223, _ink);
    interior_rect(63, 73, 227, 217, _pale);
    interior_line(145, 70, 145, 220, 6, _ink);
    interior_line(60, 145, 230, 145, 6, _ink);
    // relógio
    interior_circle(345, 110, 47, _ink);
    interior_circle(345, 110, 41, _pale);
    if (global.chase_done) {
        interior_line(345, 110, 321, 110, 5, _ink);   // 21h02
        interior_line(345, 110, 352, 77, 5, _ink);
    } else {
        interior_line(345, 110, 345, 78, 5, _ink);
        interior_line(345, 110, 366, 118, 5, _ink);
    }
    // porta
    interior_rect(597, 57, 753, 303, _ink);
    interior_rect(603, 63, 747, 297, _brown);
    interior_circle(722, 190, 9, _orange);
    interior_line(620, 270, 700, 270, 3, _ink);
    interior_line(620, 282, 690, 282, 3, _ink);
    interior_line(620, 258, 710, 258, 3, _ink);
    if (global.chase_done) {   // fio do cachecol na maçaneta
        var _fio = make_color_rgb(190, 46, 52);
        interior_line(722, 190, 714, 216, 6, _fio);
        interior_line(714, 216, 724, 240, 6, _fio);
    }
    // mesa e xícara
    interior_rect(430, 250, 560, 264, _ink);
    interior_rect(445, 264, 455, 310, _ink);
    interior_rect(535, 264, 545, 310, _ink);
    if (!global.chase_done) {
        interior_rect(468, 216, 502, 252, _ink);
        interior_rect(472, 220, 498, 248, _pale);
        interior_line(486, 205, 480, 198, 3, _chalk);
        interior_line(480, 198, 486, 191, 3, _chalk);
        interior_line(494, 205, 488, 198, 3, _chalk);
        interior_line(488, 198, 494, 191, 3, _chalk);
    } else {
        interior_rect(470, 246, 500, 250, _brown);   // marca onde estava a xícara
    }
    // corpo (contorno de giz)
    interior_circle(230, 372, 20, _chalk);
    interior_circle(230, 372, 16, _slate);
    interior_line(250, 372, 330, 360, 4, _chalk);
    interior_line(330, 360, 400, 382, 4, _chalk);
    interior_line(400, 382, 330, 392, 4, _chalk);
    interior_line(330, 392, 255, 384, 4, _chalk);
    interior_line(300, 362, 296, 332, 4, _chalk);
    interior_line(310, 390, 318, 416, 4, _chalk);
    // chão
    if (!global.chase_done) {
        var _marca = make_color_rgb(52, 52, 96);
        interior_line(450, 390, 470, 390, 3, _marca);
        interior_line(480, 400, 500, 400, 3, _marca);
        interior_line(520, 388, 540, 388, 3, _marca);
        interior_line(560, 402, 580, 402, 3, _marca);
    }

    // --- objetos que chamam atenção mas não guardam pista ---
    // quadro de paisagem na parede
    interior_rect(430, 70, 560, 190, _brown);
    interior_rect(437, 77, 553, 183, _pale);
    interior_rect(437, 130, 553, 183, _sage);
    interior_circle(528, 100, 12, _orange);
    // estante de livros
    interior_rect(620, 320, 790, 430, _brown);
    interior_rect(626, 326, 784, 366, _ink);
    interior_rect(626, 372, 784, 412, _ink);
    for (var _b = 0; _b < 10; _b++) {
        var _bx = 630 + _b * 15;
        var _cor = (_b mod 3 == 0) ? _pale : ((_b mod 3 == 1) ? _sage : _orange);
        interior_rect(_bx, 332 + (_b mod 2) * 4, _bx + 10, 362, _cor);
        interior_rect(_bx + 2, 378 + (_b mod 2) * 4, _bx + 12, 408, _cor);
    }
    // tapete gasto
    interior_rect(60, 330, 180, 430, _slate);
    interior_rect(66, 336, 174, 424, _pale);
    interior_rect(72, 342, 168, 418, _slate);
    interior_rect(78, 348, 162, 412, _pale);
}

// Vista de perto: um recorte ampliado da cena (pixelado, como o resto do jogo)
function interior_zoom_draw() {
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _slate = make_color_rgb(70, 70, 122);

    var _sw = INT_ZW / INT_ZZ;
    var _sh = INT_ZH / INT_ZZ;
    var _sx = clamp(global.int_zcx - _sw / 2, 0, 800 - _sw);
    var _sy = clamp(global.int_zcy - _sh / 2, 0, 440 - _sh);

    // escurece o resto da tela
    draw_set_alpha(0.75);
    draw_set_color(c_black);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);

    // moldura
    draw_set_color(_slate);
    draw_rectangle(INT_ZX - 6, INT_ZY - 6, INT_ZX + INT_ZW + 5, INT_ZY - 1, false);
    draw_rectangle(INT_ZX - 6, INT_ZY + INT_ZH + 1, INT_ZX + INT_ZW + 5, INT_ZY + INT_ZH + 6, false);
    draw_rectangle(INT_ZX - 6, INT_ZY - 6, INT_ZX - 1, INT_ZY + INT_ZH + 6, false);
    draw_rectangle(INT_ZX + INT_ZW, INT_ZY - 6, INT_ZX + INT_ZW + 5, INT_ZY + INT_ZH + 6, false);

    // recorte ampliado da cena
    gpu_set_texfilter(false);
    draw_surface_part_ext(global.int_full, _sx, _sy, _sw, _sh,
                          INT_ZX, INT_ZY, INT_ZZ, INT_ZZ, c_white, 1);

    // título e ajuda
    draw_set_color(_orange);
    draw_text(INT_ZX, INT_ZY - 34, "Examinando: " + global.int_zc.nome);
    draw_set_halign(fa_right);
    draw_set_color(_pale);
    draw_text(INT_ZX + INT_ZW, INT_ZY - 34, "Clique no detalhe. Esc: afastar");
    draw_set_halign(fa_left);

    // anel no mouse
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    draw_set_color(_orange);
    draw_circle(_mx, _my, 9, true);
    draw_line(_mx - 14, _my, _mx - 6, _my);
    draw_line(_mx + 6, _my, _mx + 14, _my);
    draw_line(_mx, _my - 14, _mx, _my - 6);
    draw_line(_mx, _my + 6, _mx, _my + 14);
}

// Chamada pelo obj_clock no evento Draw GUI quando global.interior for true
function interior_draw() {
    var _ink = make_color_rgb(26, 28, 25);
    var _sage = make_color_rgb(127, 146, 114);
    var _slate = make_color_rgb(70, 70, 122);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);
    var _brown = make_color_rgb(75, 58, 42);
    var _chalk = make_color_rgb(241, 239, 226);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _sx = _gx - INT_OX;
    var _sy = _gy - INT_OY;

    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(_ink);
    draw_rectangle(0, 0, 1278, 720, false);

    draw_set_color(_orange);
    draw_text(20, 22, global.chase_done ? "Lazaros — Caso 2: A sala reescrita" : "Lazaros — Caso 1: A sala limpa");
    draw_set_color(_pale);
    draw_text(20, 48, global.chase_done
        ? "Compare a sala com o que você lembra (mural: M). Clique no que mudou, e também no lugar do que sumiu."
        : "Clique num objeto para examinar de perto. A pista está num detalhe: varra a vista com o mouse.");

    // --- cena: pintada nas duas superfícies (a pequena, que aparece na tela,
    //     e a grande 1:1, que alimenta a vista de perto) ---
    interior_pinta_cena();
    gpu_set_texfilter(false);   // sem suavizar: cada pixel do surface vira um bloco INT_PS x INT_PS
    draw_surface_ext(global.int_surf, INT_OX, INT_OY, INT_PS, INT_PS, 0, c_white, 1);
    // moldura da cena
    draw_set_color(_sage);
    draw_rectangle(INT_OX - 4, INT_OY - 4, INT_OX + 803, INT_OY - 1, false);
    draw_rectangle(INT_OX - 4, INT_OY + 441, INT_OX + 803, INT_OY + 444, false);
    draw_rectangle(INT_OX - 4, INT_OY - 4, INT_OX - 1, INT_OY + 444, false);
    draw_rectangle(INT_OX + 800, INT_OY - 4, INT_OX + 803, INT_OY + 444, false);

    // Indicador discreto: só diz que ali há algo para examinar (não diz o que é)
    if (global.int_stage == 0 && !global.int_zoom && _gx > INT_OX && _gx < INT_OX + 800 && _gy > INT_OY && _gy < INT_OY + 440) {
        if (!is_undefined(interior_objeto_em(_sx, _sy))) {
            draw_set_color(_pale);
            draw_text(_gx + 12, _gy - 26, "Examinar");
        }
    }

    // --- fala do Lazaros ---
    draw_set_color(make_color_rgb(36, 39, 34));
    draw_rectangle(20, 540, 840, 700, false);
    draw_set_color(_orange);
    draw_rectangle(20, 540, 24, 700, false);
    draw_set_color(_chalk);
    draw_text_ext(38, 552, global.int_say, 20, 790);

    // --- caderno (clique ou Tab para abrir) ---
    var _over = (global.int_stage == 0 && interior_hit(_gx, _gy, 860, 90, 1258, 500));
    draw_set_color(make_color_rgb(36, 39, 34));
    draw_rectangle(860, 90, 1258, 500, false);
    notebook_icon(981, _over ? 142 : 150, 6);
    draw_set_halign(fa_center);
    draw_set_color(_over ? _orange : _chalk);
    draw_text(1059, 400, "Abrir caderno (Tab)");
    draw_set_color(_pale);
    draw_text(1059, 428, "Anotações: " + string(array_length(global.notebook)));
    if (array_length(global.notebook) > global.nb_seen) {
        draw_set_color(_orange);
        draw_text(1059, 456, "Há anotação nova!");
    }
    draw_set_halign(fa_left);
    draw_set_color(_chalk);
    var _conta = "Pistas: " + string(global.clues_found) + " de 6" + (global.int_talked ? "  ·  vizinha ouvida" : "");
    if (global.chase_done) _conta = "Mudanças encontradas: " + string(global.c2_count) + " de " + string(global.c2_total);
    draw_text(860, 508, _conta);

    // --- botões ---
    var _grey = make_color_rgb(85, 85, 85);
    var _can_talk = (!global.int_talked && global.clues_found >= 3);
    var _can_close = (global.clues_found >= 6 && global.int_talked);
    if (global.chase_done) _can_close = (global.c2_count >= global.c2_total && !global.case2_done);
    interior_button(860, 540, 1258, 580, "Falar com a vizinha", _can_talk ? _orange : _grey, _can_talk ? _ink : make_color_rgb(170, 170, 170), _can_talk && interior_hit(_gx, _gy, 860, 540, 1258, 580));
    interior_button(860, 590, 1258, 630, "Fechar o caso", _can_close ? _orange : _grey, _can_close ? _ink : make_color_rgb(170, 170, 170), _can_close && interior_hit(_gx, _gy, 860, 590, 1258, 630));
    interior_button(860, 640, 1258, 680, "Sair da casa (Esc)", _slate, _chalk, interior_hit(_gx, _gy, 860, 640, 1258, 680));

    // --- escolher teoria ---
    if (global.int_stage == 1) {
        draw_set_alpha(0.94);
        draw_set_color(_ink);
        draw_rectangle(20, 90, 820, 530, false);
        draw_set_alpha(1);
        draw_set_color(_orange);
        draw_text(40, 116, "O que explica essa cena?  (Esc: voltar)");
        for (var j = 0; j < array_length(global.int_theories); j++) {
            var _y0 = 170 + j * 84;
            interior_button(40, _y0, 800, _y0 + 68, global.int_theories[j].t, _slate, _chalk, interior_hit(_gx, _gy, 40, _y0, 800, _y0 + 68));
        }
        draw_set_color(_pale);
        draw_text_ext(40, 430, global.int_fb, 20, 760);
    }

    // --- final da demo ---
    if (global.int_stage == 2) {
        draw_set_alpha(0.96);
        draw_set_color(_ink);
        draw_rectangle(20, 90, 820, 530, false);
        draw_set_alpha(1);
        draw_set_color(_orange);
        draw_text(40, 116, global.case2_done ? "Caso 2 resolvido" : "Caso 1 resolvido");
        draw_set_color(_chalk);
        var _fim = global.case2_done
            ? "Lazaros anota no caderno: “Ele não repete o crime. Ele corrige os próprios erros.” Mas esqueceu um fio vermelho. Da próxima vez, vai tentar apagar isso também. O Ato 3 ainda está em desenvolvimento."
            : "Lazaros anota no caderno: “Alguém está refazendo o crime.” Do outro lado da rua, uma porta bate. No relógio da parede, os ponteiros voltam a andar. Lá fora, alguém corre pelo corredor. Lazaros vai atrás.";
        draw_text_ext(40, 160, _fim, 22, 760);
        interior_button(40, 440, 340, 490, "Continuar", _orange, _ink, interior_hit(_gx, _gy, 40, 440, 340, 490));
    }

    // Vista de perto por cima de tudo
    if (global.int_zoom) interior_zoom_draw();

    draw_set_color(c_white);
    draw_set_alpha(1);
}

// ---------- animação da porta (transição ao entrar na casa do crime) ----------
// Desenhada num surface 426x240 ampliado 3x (o mesmo padrão da delegacia e da
// perseguição). Quem chama: obj_player (porta_start), obj_clock (Step: porta_step,
// Draw GUI: porta_draw). A casa do crime é a da esquerda da praça (door_hint == 1).
#macro PORTA_DUR 150      // duração total da transição, em quadros
#macro PORTA_SX  426
#macro PORTA_SY  240
#macro PORTA_VAO_X0 191   // vão da porta no surface
#macro PORTA_VAO_X1 235
#macro PORTA_VAO_Y0 74
#macro PORTA_VAO_Y1 150

function porta_init() {
    global.porta_active = false;
    global.porta_t = 0;
    global.porta_surf = -1;
    global.porta_spr = asset_get_index("spr_lazaros_right");
    global.porta_som = asset_get_index("snd_porta_abre");   // -1 se ainda não importou o som
}

// O jogador apertou E na porta da casa do crime
function porta_start() {
    global.porta_active = true;
    global.porta_t = 0;
    if (global.porta_som != -1) audio_play_sound(global.porta_som, 0, false);
}

function porta_step() {
    global.porta_t += 1;
    if (global.porta_t >= PORTA_DUR) {
        global.porta_active = false;
        interior_enter();
    }
}

// Retângulo em pixels do surface (1 unidade = 3 px na tela)
function porta_rect(_x, _y, _w, _h, _col) {
    draw_set_color(_col);
    draw_rectangle(round(_x), round(_y), round(_x + _w), round(_y + _h), false);
}

function porta_draw() {
    var _t = global.porta_t;
    var _fade_in  = clamp(_t / 18, 0, 1);          // a fachada surge por cima do mundo
    var _abre     = clamp((_t - 10) / 60, 0, 1);   // a folha abrindo
    var _luz      = clamp((_t - 14) / 48, 0, 1);   // a luz de dentro vazando
    var _anda     = clamp((_t - 56) / 56, 0, 1);   // o Lazaros andando até a porta
    var _fade_out = clamp((_t - 116) / 26, 0, 1);  // escurece para a investigação

    var _ink     = make_color_rgb(26, 28, 25);
    var _parede  = make_color_rgb(58, 48, 62);
    var _topo    = make_color_rgb(44, 36, 48);
    var _chao    = make_color_rgb(34, 30, 38);
    var _batente = make_color_rgb(40, 28, 22);
    var _folha   = make_color_rgb(110, 78, 48);
    var _folha2  = make_color_rgb(70, 48, 30);
    var _quente  = make_color_rgb(255, 198, 96);
    var _quente2 = make_color_rgb(224, 106, 38);

    if (!surface_exists(global.porta_surf)) global.porta_surf = surface_create(PORTA_SX, PORTA_SY);
    surface_set_target(global.porta_surf);
    draw_clear_alpha(c_black, 1);

    // parede, rodapé e chão
    porta_rect(0, 0, PORTA_SX, PORTA_SY, _parede);
    porta_rect(0, 0, PORTA_SX, 12, _topo);
    porta_rect(0, PORTA_VAO_Y1, PORTA_SX, PORTA_SY - PORTA_VAO_Y1, _chao);

    // luz derramada no chão (cresce com a porta abrindo)
    var _lg = 24 + 62 * _luz;
    porta_rect(PORTA_VAO_X0 + 22 - _lg, PORTA_VAO_Y1, _lg * 2, 3,
               merge_color(_chao, _quente2, _luz));
    porta_rect(PORTA_VAO_X0 + 22 - _lg * 0.6, PORTA_VAO_Y1 + 3, _lg * 1.2, 3,
               merge_color(_chao, _quente, _luz * 0.8));

    // batente
    porta_rect(PORTA_VAO_X0 - 7, PORTA_VAO_Y0 - 8,
               (PORTA_VAO_X1 - PORTA_VAO_X0) + 14, (PORTA_VAO_Y1 - PORTA_VAO_Y0) + 8, _batente);
    porta_rect(PORTA_VAO_X0 - 7, PORTA_VAO_Y0 - 8,
               (PORTA_VAO_X1 - PORTA_VAO_X0) + 14, 3, _ink);

    // vão (o fundo escuro da casa)
    porta_rect(PORTA_VAO_X0, PORTA_VAO_Y0,
               PORTA_VAO_X1 - PORTA_VAO_X0, PORTA_VAO_Y1 - PORTA_VAO_Y0,
               make_color_rgb(52, 30, 18));

    // a luz de dentro, entrando pelo vão que a folha deixou
    var _folha_w = (PORTA_VAO_X1 - PORTA_VAO_X0) * (1 - _abre) + 7 * _abre;
    var _lx0 = PORTA_VAO_X0 + _folha_w;
    var _lw  = PORTA_VAO_X1 - _lx0;
    if (_lw > 0.5) {
        porta_rect(_lx0, PORTA_VAO_Y0, _lw, PORTA_VAO_Y1 - PORTA_VAO_Y0,
                   merge_color(_quente2, _quente, _luz));
        porta_rect(_lx0 + 1, PORTA_VAO_Y0 + 8, max(1, _lw - 2),
                   (PORTA_VAO_Y1 - PORTA_VAO_Y0) - 16,
                   merge_color(_quente, _quente2, _luz));
    }

    // folha da porta (encolhe para a esquerda: a dobradiça é no lado esquerdo)
    porta_rect(PORTA_VAO_X0, PORTA_VAO_Y0, _folha_w, PORTA_VAO_Y1 - PORTA_VAO_Y0,
               merge_color(_folha, _folha2, _abre));
    porta_rect(PORTA_VAO_X0, PORTA_VAO_Y0, _folha_w, 3,
               merge_color(_folha2, _ink, _abre * 0.6));                       // sombra de cima
    porta_rect(PORTA_VAO_X0 + _folha_w - 2, PORTA_VAO_Y0 + 4, 2,
               (PORTA_VAO_Y1 - PORTA_VAO_Y0) - 8, _ink);                       // lateral da folha
    if (_folha_w > 9) porta_rect(PORTA_VAO_X0 + _folha_w - 6, 116, 3, 3,
                                 make_color_rgb(232, 198, 84));                // maçaneta

    // o Lazaros andando até a porta (some ao entrar)
    if (_anda > 0 && _anda < 1) {
        var _lx = 58 + (214 - 58) * _anda;
        var _alpha = 1;
        if (_anda > 0.9) _alpha = 1 - (_anda - 0.9) / 0.1;   // some ao passar pela porta
        porta_rect(_lx - 14, PORTA_VAO_Y1 - 2, 28, 3, make_color_rgb(22, 20, 26));   // sombra
        if (global.porta_spr != -1) {
            draw_set_alpha(_alpha);
            draw_sprite_ext(global.porta_spr, floor(_t / 7) mod 4,
                            _lx, PORTA_VAO_Y1, 2, 2, 0, c_white, _alpha);
            draw_set_alpha(1);
        }
    }

    surface_reset_target();

    // a fachada por cima do mundo (surge devagar) e o escuro final
    gpu_set_texfilter(false);
    draw_surface_ext(global.porta_surf, 0, 0, 3, 3, 0, c_white, _fade_in);
    draw_set_color(c_black);
    draw_set_alpha(_fade_out);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}
