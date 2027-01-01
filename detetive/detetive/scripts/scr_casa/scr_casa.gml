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
#macro CS_OFF -150
#macro CS_FEET 206
#macro CS_MAX_X 392
#macro CS_MIN_X 22
#macro CS_ZOOM 2
#macro CS_ZX 319
#macro CS_ZY 150
#macro CS_ZW 640
#macro CS_ZH 360
#macro CS_RUA_FIM 1120

// ============================================================================
//  Inicialização
// ============================================================================

function casa_init() {
    global.casa_active = false;

    // --- superfícies ---
    global.cs_surf = -1;
    global.cs_zoom = false;
    global.cs_geladeira = false;
    global.cs_geladeira_sel = "";
    global.cs_entrada = 0;
    global.cs_zoom_x = 0;
    global.cs_zoom_y = 0;
    global.cs_zoom_nome = "";
    global.cs_zoom_texto = "";

    // --- estado do prólogo (vai para o save em contadores.prologo) ---
    global.prologo = casa_estado_novo();

    // --- relógio da manhã (começa às 6:00 e segue o tempo normal do jogo) ---
    global.cs_t = 0;
    global.cs_hora0 = 6 * 60;

    // --- máquina do despertar ---
    global.cs_fase = 0;            // 0 adormecido | 1 sentar | 2 em pé | 3 livre
    global.cs_luz = 0;             // 0..1 luz da manhã (a cortina do quarto)
    global.cs_janela_coz = 0;      // 0..1 a janela da cozinha (a sua cortina)
    global.cs_pe = 0;              // 0 deitado, 1 em pé (a subida do corpo)

    // --- personagem ---
    global.cs_x = 120;             // x em pixels de arte
    global.cs_y = CS_FEET;
    global.cs_cam_x = 0;
    global.cs_origem = "";
    global.cs_dir = "down";        // down | up | left | right
    global.cs_anim = 0;
    global.cs_moving = false;
    global.cs_som = 0;
    global.cs_som_passaro = -1;
    global.cs_som_transito = -1;
    global.cs_som_casa = -1;
    global.cs_andou = false;
    global.cs_pal_pijama = {
        H: make_color_rgb(217, 119, 47), h: make_color_rgb(176, 88, 34),
        S: make_color_rgb(232, 180, 138), s: make_color_rgb(196, 142, 108),
        E: make_color_rgb(26, 28, 25), J: make_color_rgb(116, 132, 150),
        j: make_color_rgb(74, 88, 108), W: make_color_rgb(217, 227, 184),
        T: make_color_rgb(18, 18, 16), B: make_color_rgb(16, 14, 16)
    };
    global.cs_pijama_body = [
        "......HHHHHH......", "....HHHHHHHHHH....", "...HHHhhhhHHHHH...",
        "...HHHHHHHHHHHH...", "...HHHHHSSSSSS....", "...HHHHHSSSSSSS...",
        "...HHHHHSSSSESS...", "...HHHHsSSSSESSS..", "....HHHsSSSSSSS...",
        ".....HsSSSSSSSS...", "......sssSSSSS....", ".......ssSS.......",
        ".....jjjjjjj......", "....jJJJJJJJj.....", "...jJJJJJJJJJj....",
        "...jJJJJJJJJJj....", "...jJJWWJJJJJj....", "...jJJJJJJJJJj....",
        "....jJJJJJJJj.....", ".....jjjjjjj......", "......jjjjj......."
    ];
    global.cs_pijama_legs = {
        parado: [
            "....jjjJJjjj......", ".....jJJJJj........", ".....jJJJJj........",
            ".....jJJJJj........", ".....jJJJJj........", ".....jJJJJj........",
            ".....jJJJJj........", ".....jJJJJj........", ".....BBBBBB........",
            ".....BBBBBB........"
        ],
        passoA: [
            "...jjjJJJJj........", "..jjjJJJJJj.........", ".....jjJJJJj........",
            "....jj..JJJJj.......", "...jj....JJJj.......", "..jj......JJJj......",
            ".BBj.......JJj......", ".BB........JJj......", "...........BBBB.....",
            "...........BBBBB...."
        ],
        meio: [
            "....jjjJJJJj........", "......jJJJJj.........", "......jJJJj..........",
            "......jJJJjj.........", "......jJJ.JJj.........", "......jJJ..JJj........",
            "......jJJ..BBj........", "......jJJ.BBj.........", "......BBBB............",
            "......BBBBB..........."
        ],
        passoB: [
            "...jjjJJJJj........", "..jjjJJJJJj.........", ".....JJJJjjj........",
            "....JJJJ...jjj......", "...JJJ.....jjj......", "..JJJ......jjj......",
            ".BBJ.......jjj......", ".BB........jjj......", "...........BBBB.....",
            "...........BBBBB...."
        ]
    };

    // --- paleta da manhã (verde-oliva dessaturado, sem âmbar) ---
    casa_paletas();

    // --- relógio de parede do quarto ---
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

function casa_estado_novo() {
    return {
        cena: "quarto", feito: false, casaco: false, chave: false, cafe: false, vestido: false,
        rosto: false, cortina: false, janela_coz: false,
        correio: false, radio: false, saida: false,
        revisita: false, visitas: [], inspecoes: [],
        fase: 0, t: 0, luz: 0, x: 120, y: CS_FEET, cam_x: 0, andou: false,
        msg: "", msg_t: 0, hint: "", hint_t: 0, avisos: 600
    };
}

function casa_normaliza_estado() {
    var _padrao = casa_estado_novo();
    var _nomes = variable_struct_get_names(_padrao);
    for (var i = 0; i < array_length(_nomes); i++) {
        var _nome = _nomes[i];
        if (!variable_struct_exists(global.prologo, _nome)) {
            global.prologo[$ _nome] = _padrao[$ _nome];
        }
    }
    if (!is_real(global.prologo.luz)) global.prologo.luz = _padrao.luz;
    else global.prologo.luz = clamp(global.prologo.luz, 0, 1);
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
    global.cs_artpal = {
        w: global.cs_parede,
        v: global.cs_parede2,
        l: make_color_rgb(134, 126, 100),
        f: global.cs_chao2,
        p: make_color_rgb(174, 164, 136),
        d: global.cs_tinta,
        b: global.cs_mad,
        B: global.cs_mad2,
        t: global.cs_tec,
        T: global.cs_tec2,
        P: global.cs_papel,
        q: global.cs_papel2,
        m: global.cs_metal,
        r: global.cs_orange,
        g: make_color_rgb(88, 104, 78),
        G: make_color_rgb(126, 142, 106),
        s: make_color_rgb(58, 72, 76)
    };
}

function casa_loop_atual() {
    if (!variable_global_exists("loop")) return 0;
    var _loop = global.loop;
    if (!is_real(_loop) || _loop < 0 || _loop != floor(_loop)) return 0;
    return _loop;
}

function casa_variante() {
    return casa_loop_atual() mod 3;
}

// ============================================================================
//  Início / fim
// ============================================================================

// Flags de rotina são POR VISITA. Sem isso a revisita herda o café, o casaco e
// a cortina da manhã anterior e a casa volta "suja" para o save.
function casa_limpa_flags() {
    global.prologo.casaco = false;
    global.prologo.chave = false;
    global.prologo.cafe = false;
    global.prologo.rosto = false;
    global.prologo.cortina = false;
    global.prologo.janela_coz = false;
    global.prologo.luz = 0;
    global.prologo.correio = false;
    global.prologo.radio = false;
    global.prologo.saida = false;
}

function casa_start(_novo = true) {
    if (_novo) {
        global.prologo = casa_estado_novo();
        global.hora = global.cs_hora0;
    }
    casa_normaliza_estado();
    // Só na revisita. O save do meio do PRÓLOGO (feito == false) usa as flags
    // como progresso da manhã — resetar ali apagaria o que já foi feito.
    if (!_novo && global.prologo.revisita) casa_limpa_flags();
    global.prologo.y = CS_FEET;
    if (global.prologo.feito && !global.prologo.revisita) return;

    global.casa_active = true;
    global.cs_zoom = false;
    global.cs_geladeira = false;
    global.cs_entrada = 0;
    global.cs_troca = 0;       // 0 = sem transição; >0 = contando a passagem de porta
    global.cs_para = "";       // cena de destino da transição
    global.cs_fase = _novo ? 0 : global.prologo.fase;
    global.cs_t = _novo ? 0 : global.prologo.t;
    global.cs_luz = _novo ? 0 : global.prologo.luz;
    global.cs_janela_coz = (_novo || !variable_struct_exists(global.prologo, "janela_coz"))
        ? 0 : (global.prologo.janela_coz ? 1 : 0);
    global.cs_x = _novo ? 120 : global.prologo.x;
    global.cs_y = CS_FEET;
    global.cs_cam_x = _novo ? 0 : global.prologo.cam_x;
    global.cs_dir = "down";
    global.cs_anim = 0;
    global.cs_moving = false;
    global.cs_pe = (global.cs_fase == 3) ? 1 : 0;
    global.cs_som = 0;
    global.cs_andou = global.prologo.andou;
    if (_novo) {
        global.prologo.hint = "E ou Espaço: acordar";
        global.prologo.hint_t = 300;
    }

    casa_ambiente(global.prologo.cena == "rua");
    casa_checkpoint();
}

// A porta direita da praça só leva à casa depois que o prólogo foi concluído.
function casa_revisita() {
    casa_normaliza_estado();
    if (casa_loop_atual() < 1 || !global.prologo.feito || global.casa_active) return false;

    // A visita recomeça com a casa limpa (casaco/chave/café/rosto/cortina/saída);
    // vestido fica true abaixo, porque a revisita é já com a farda.
    casa_limpa_flags();
    global.prologo.revisita = true;
    global.prologo.cena = "sala";
    global.prologo.fase = 3;
    global.prologo.t = 0;
    global.prologo.x = 390;
    global.prologo.y = CS_FEET;
    global.prologo.vestido = true;
    global.prologo.luz = 0;
    global.prologo.cam_x = 0;
    global.prologo.msg = "";
    global.prologo.msg_t = 0;

    global.casa_active = true;
    global.cs_zoom = false;
    global.cs_geladeira = false;
    global.cs_entrada = 24;
    global.cs_troca = 0;
    global.cs_para = "";
    global.cs_fase = 3;
    global.cs_t = 0;
    global.cs_x = 390;
    global.cs_y = CS_FEET;
    global.cs_cam_x = 0;
    global.cs_dir = "left";
    global.cs_anim = 0;
    global.cs_moving = false;
    global.cs_pe = 1;
    global.cs_som = 0;
    global.cs_andou = true;
    global.cs_luz = 0;         // a cortina do quarto fecha de novo
    global.cs_janela_coz = 0;  // e a janela da cozinha volta a fechar

    casa_registra_visita();
    casa_ambiente(false);
    casa_checkpoint();
    return true;
}

function casa_ambiente(_rua) {
    if (global.cs_som_passaro != -1 && audio_is_playing(global.cs_som_passaro)) audio_stop_sound(global.cs_som_passaro);
    if (global.cs_som_transito != -1 && audio_is_playing(global.cs_som_transito)) audio_stop_sound(global.cs_som_transito);
    if (global.cs_som_casa != -1 && audio_is_playing(global.cs_som_casa)) audio_stop_sound(global.cs_som_casa);

    global.cs_som_passaro = som_toca("snd_passaro", 0, true, _rua ? 0.22 : 0.08);
    global.cs_som_transito = som_toca("snd_transito", 0, true, _rua ? 0.18 : 0.04);
    global.cs_som_casa = _rua ? -1 : som_toca("snd_tique", 0, true, 0.025);
}

function casa_finish() {
    global.casa_active = false;
    global.prologo.feito = true;
    global.prologo.saida = true;
    global.prologo.cena = "delegacia";
    // A manhã termina na delegacia, ainda de dia. Quem atravessa o dia até as
    // 20:30 é a cutscene de carro (station_finish -> car_cutscene_start).
    // max(): o relógio do prólogo já correu; nunca faz a manhã voltar no tempo.
    global.hora = max(global.hora, 8 * 60);
    if (instance_exists(obj_player)) {
        obj_player.x = global.spawn_x;
        obj_player.y = global.spawn_y;
        obj_player.depth = -obj_player.y;
    }
    if (global.cs_som_passaro != -1 && audio_is_playing(global.cs_som_passaro)) audio_stop_sound(global.cs_som_passaro);
    if (global.cs_som_transito != -1 && audio_is_playing(global.cs_som_transito)) audio_stop_sound(global.cs_som_transito);
    if (global.cs_som_casa != -1 && audio_is_playing(global.cs_som_casa)) audio_stop_sound(global.cs_som_casa);
    som_toca("snd_porta_abre", 0, false, 0.35);
    station_start();
    global.st_mode = "inicio";
    global.st_hint = "Delegacia Central - Manha. Fale com o Policial Ramos.";
    global.st_hint_t = 180;
    sv_gravar();
}

// A visita opcional termina na porta; Lazaros continua na mesma posição da praça.
function casa_revisita_sair() {
    if (!global.prologo.revisita) return;
    som_toca("snd_porta_abre", 0, false, 0.5);
    global.casa_active = false;
    global.cs_zoom = false;
    global.cs_entrada = 0;
    global.prologo.revisita = false;
    global.prologo.cena = "delegacia";
    global.prologo.msg = "";
    global.prologo.msg_t = 0;
    if (global.cs_som_passaro != -1 && audio_is_playing(global.cs_som_passaro)) audio_stop_sound(global.cs_som_passaro);
    if (global.cs_som_transito != -1 && audio_is_playing(global.cs_som_transito)) audio_stop_sound(global.cs_som_transito);
    if (global.cs_som_casa != -1 && audio_is_playing(global.cs_som_casa)) audio_stop_sound(global.cs_som_casa);
    sv_gravar();
}

// Copia o estado jogável para o save sem gravar a cada passo de movimento.
function casa_sync_state() {
    if (!variable_global_exists("prologo") || !global.casa_active) return;
    global.cs_y = CS_FEET;
    global.prologo.fase = global.cs_fase;
    global.prologo.t = global.cs_t;
    global.prologo.luz = global.cs_luz;
    global.prologo.x = global.cs_x;
    global.prologo.y = global.cs_y;
    global.prologo.cam_x = global.cs_cam_x;
    global.prologo.andou = global.cs_andou;
}

function casa_checkpoint() {
    casa_sync_state();
    sv_gravar();
}

// ============================================================================
//  Lógica
// ============================================================================

function casa_step() {
    if (global.cs_geladeira) {
        if (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_enter)
            || keyboard_check_pressed(vk_escape)) {
            global.cs_geladeira = false;
            global.cs_geladeira_sel = "";
        } else if (mouse_check_button_pressed(mb_left)) {
            var _mx = device_mouse_x_to_gui(0) / CS_Z;
            var _my = device_mouse_y_to_gui(0) / CS_Z;
            var _item = casa_geladeira_item_em(_mx, _my);
            if (_item != "") global.cs_geladeira_sel = _item;
        }
        return;
    }

    global.cs_t += 1;
    var _p = global.prologo;
    global.cs_y = CS_FEET;
    if (global.cs_entrada > 0) global.cs_entrada -= 1;

    // O relógio continua avançando no mesmo ritmo em todas as cenas e transições.
    global.hora += minutos_por_passo;
    // A luz do quarto é a cortina: fechada, o quarto fica escuro; aberta, a
    // manhã entra aos poucos. (Antes subia sozinha, e a cortina abria sem E.)
    if (global.prologo.cortina) global.cs_luz = clamp(global.cs_luz + 0.008, 0, 1);
    else global.cs_luz = clamp(global.cs_luz - 0.02, 0, 1);
    // A janela da cozinha tem a mesma regra: a luz de lá é a cortina de lá.
    if (global.prologo.janela_coz) global.cs_janela_coz = clamp(global.cs_janela_coz + 0.008, 0, 1);
    else global.cs_janela_coz = clamp(global.cs_janela_coz - 0.02, 0, 1);

    // transição de porta: só ela responde
    if (global.cs_troca > 0) { casa_troca_step(); return; }
    if (global.cs_zoom) {
        if (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_enter)
            || keyboard_check_pressed(vk_escape)) {
            global.cs_zoom = false;
        }
        casa_tempo();
        return;
    }

    // ---- máquina do despertar ----
    if (global.cs_fase == 0) {
        // Adormecido: o mundo fica quieto enquanto a luz da manhã sobe.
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
            global.cs_pe = 1;
            global.cs_x = 162;
            _p.msg = "Em pé. A / D ou setas: andar. E na janela: abrir a cortina.";
            _p.msg_t = 260;
            casa_checkpoint();
        }
        casa_tempo();
        return;
    }
    if (global.cs_fase == 4) {
        global.cs_pe = 1 - clamp(global.cs_t / 24, 0, 1);
        if (global.cs_t > 24) {
            global.cs_fase = 3;
            global.cs_pe = 0;
            casa_troca_cena("rua");
        }
        casa_tempo();
        return;
    }

    // ---- fase 3: o controle é do jogador ----
    var _h = global.inv_open ? 0
           : ((keyboard_check(vk_right) || keyboard_check(ord("D")))
            - (keyboard_check(vk_left)  || keyboard_check(ord("A"))));
    var _sprint = keyboard_check(vk_shift);
    var _mult = _sprint ? 1.65 : 1;
    global.cs_moving = (_h != 0);
    if (_h != 0) {
        global.cs_dir = (_h > 0) ? "right" : "left";
    } else if (variable_global_exists("inv_flashlight") && global.inv_flashlight && variable_global_exists("inv_aim_angle")) {
        global.cs_dir = (lengthdir_x(1, global.inv_aim_angle) >= 0) ? "right" : "left";
    }
    if (global.cs_moving) {
        global.cs_anim += 0.22 * _mult;
        var _max_x = (_p.cena == "rua") ? CS_RUA_FIM : CS_MAX_X;
        global.cs_x = clamp(global.cs_x + _h * 1.4 * _mult, CS_MIN_X, _max_x);
        if (_p.cena == "rua") {
            global.cs_cam_x = clamp(global.cs_x - 210, 0, CS_RUA_FIM - 360);
        }
        global.cs_andou = true;
    }

    // passos amarrados ao quadro do sprite
    if (global.cs_moving) {
        global.cs_som += _mult;
        if (global.cs_som >= 20) {
            global.cs_som = 0;
            som_toca((_p.cena == "rua") ? "snd_passo_concreto" : "snd_passo_chao", 0, false, 0.3);
        }
    } else global.cs_som = 0;

    if (!global.inv_open) casa_interage();

    // O retorno à casa é exploração livre: não repete as dicas da manhã.
    if (!_p.revisita) {
        _p.avisos -= 1;
        if (_p.avisos <= 0) {
            _p.avisos = 720 + irandom(720);
            casa_aviso();
        }
    }
    casa_tempo();
}

function casa_tecla() {
    return keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_space)
        || keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_up)
        || keyboard_check_pressed(vk_down) || keyboard_check_pressed(vk_left)
        || keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("W"))
        || keyboard_check_pressed(ord("A")) || keyboard_check_pressed(ord("S"))
        || keyboard_check_pressed(ord("D"));
}

// mensagens / dicas
function casa_tempo() {
    var _p = global.prologo;
    if (_p.msg_t > 0) { _p.msg_t -= 1; if (_p.msg_t <= 0) _p.msg = ""; }
    if (_p.hint_t > 0) _p.hint_t -= 1;
}

function casa_itens() {
    switch (global.prologo.cena) {
        case "quarto":
            return [
                { nome: "cama", x: 100, w: 42, dito: "O cobertor ficou pelo avesso. Dormi de roupa outra vez." },
                { nome: "livro", x: 171, w: 14, dito: "O livro está aberto no mesmo parágrafo. A marca de café já faz parte da página.", zoom: true, zx: 171, zy: 155, titulo: "A página marcada" },
                { nome: "relogio", x: 216, w: 14, dito: "O relógio adianta cinco minutos. Nunca acerto os ponteiros." },
                { nome: "marca_parede", x: 235, w: 8, dito: "A tinta ao redor dos pregos perdeu a cor de outro jeito.", zoom: true, zx: 235, zy: 91, titulo: "O retângulo na parede" },
                { nome: "foto", x: 258, w: 16, dito: "A foto na beira do rio está torta. Faz tempo que não vejo as duas.", zoom: true, zx: 258, zy: 94, titulo: "A fotografia do rio" },
                { nome: "guarda_roupa", x: 285, w: 9, dito: "A farda esta no guarda-roupa." },
                { nome: "janela", x: 316, w: 22, dito: "A rua está acordando antes de mim." },
                { nome: "porta_banheiro", x: 375, w: 18, porta: true, base: 188 }
            ];
        case "banheiro":
            return [
                { nome: "porta_quarto", x: 72, w: 18, porta: true, base: 188 },
                { nome: "espelho", x: 130, w: 20 },
                { nome: "pia", x: 214, w: 24 },
                { nome: "rejunte", x: 278, w: 12, dito: "Uma linha escura atravessa o rejunte; o azulejo ao lado está inteiro.", zoom: true, zx: 278, zy: 104, titulo: "O rejunte do azulejo" },
                { nome: "toalha", x: 334, w: 16 },
                { nome: "porta_cozinha", x: 390, w: 18, porta: true, base: 188 }
            ];
        case "cozinha":
            return [
                { nome: "porta_banheiro", x: 32, w: 18, porta: true, base: 188 },
                { nome: "gaveta", x: 102, w: 16, dito: "A gaveta não fecha até o fim. Um papel ficou preso no trilho.", zoom: true, zx: 102, zy: 123, titulo: "A fresta da gaveta" },
                { nome: "janela_coz", x: 308, w: 10, dito: "A janela da cozinha está fechada. Lá fora, o prédio acorda." },
                { nome: "geladeira", x: 340, w: 16 },
                { nome: "chaleira", x: 236, w: 12 },
                { nome: "cafe", x: 274, w: 12 },
                { nome: "carta", x: 166, w: 14, dito: "Uma conta vencida e um envelope sem remetente. Guardo o envelope fechado.", zoom: true, zx: 166, zy: 160, titulo: "O envelope sem remetente" },
                { nome: "porta_corredor", x: 390, w: 18, porta: true, base: 188 }
            ];
        case "corredor":
            return [
                { nome: "porta_cozinha", x: 95, w: 18, porta: true, base: 188 },
                { nome: "casaco", x: 126, w: 18 },
                { nome: "chaves", x: 205, w: 18 },
                { nome: "correspondencia", x: 266, w: 22, dito: "A conta está dobrada no mesmo vinco; o envelope continua fechado.", zoom: true, zx: 266, zy: 166, titulo: "A correspondência" },
                { nome: "porta_sala", x: 350, w: 18, porta: true, base: 188 }
            ];
        case "sala":
            return [
                { nome: "porta_corredor", x: 72, porta_x: 42, w: 18, porta: true, base: 188 },
                { nome: "poltrona", x: 144, w: 22 },
                { nome: "radio", x: 89, w: 16 },
                { nome: "quadro", x: 278, w: 32, dito: "O mapa tem dois alfinetes e uma lista curta presa por baixo.", zoom: true, zx: 292, zy: 78, titulo: "O quadro de trabalho" },
                { nome: "foto_sala", x: 366, w: 14, dito: "A fotografia ficou de frente para quem entra. Ninguém aparece no enquadramento.", zoom: true, zx: 366, zy: 90, titulo: "A fotografia na sala" },
                { nome: "porta_rua", x: 390, w: 20, porta: true, base: 188 }
            ];
        case "rua":
            return [
                { nome: "porta_casa", x: 28, w: 20 },
                { nome: "padaria", x: 276, w: 30 },
                { nome: "caixa_postal", x: 594, w: 24 },
                { nome: "ponto_onibus", x: 828, w: 30 },
                { nome: "delegacia", x: CS_RUA_FIM - 68, w: 30 }
            ];
    }
    return [];
}

function casa_interage() {
    var _p = global.prologo;
    var _px = global.cs_x;
    var _achou = "";
    var _itens = casa_itens();

    for (var i = 0; i < array_length(_itens); i++) {
        var _it = _itens[i];
        var _perto = abs(_px - _it.x) <= _it.w;
        if (_perto) {
            _achou = _it.nome;
            _p.hint = "E: " + casa_verbo(_it.nome);
            if (_it.nome == "janela" && !_p.cortina) _p.hint = "E: abrir a cortina";
            if (_it.nome == "janela_coz" && !_p.janela_coz) _p.hint = "E: abrir a janela";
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
        case "janela_coz": return "abrir a janela";
        case "livro":   return "ver o livro";
        case "relogio": return "olhar o relógio";
        case "foto":    return "olhar a foto";
        case "marca_parede": return "examinar a parede";
        case "guarda_roupa": return "vestir a farda";
        case "rejunte": return "olhar o azulejo";
        case "gaveta": return "olhar a gaveta";
        case "quadro": return "examinar o quadro";
        case "roupa":   return "olhar a roupa";
        case "porta_banheiro": case "porta_cozinha": case "porta_corredor":
        case "porta_sala": case "porta_quarto": return "passar para outro cômodo";
        case "porta_rua": return "sair de casa";
        case "porta_casa": return "voltar para casa";
        case "espelho": case "pia": return "lavar o rosto";
        case "toalha": return "pegar a toalha";
        case "geladeira": return "abrir a geladeira";
        case "chaleira": case "cafe": return "preparar café";
        case "carta": case "correspondencia": return "ler a correspondência";
        case "casaco": return "pegar o casaco";
        case "chaves": return "pegar as chaves";
        case "poltrona": return "olhar a poltrona";
        case "radio": return "ligar o rádio";
        case "foto_sala": return "olhar a fotografia";
        case "padaria": return "observar a padaria";
        case "caixa_postal": return "ver a caixa de correio";
        case "ponto_onibus": return "olhar o ponto";
        case "delegacia": return "entrar na delegacia";
    }
    return "examinar";
}

function casa_usa(_it) {
    var _p = global.prologo;
    var _n = _it.nome;

    if (_p.revisita) {
        casa_usa_revisita(_it);
        return;
    }

    if (variable_struct_exists(_it, "zoom") && _it.zoom) {
        if (_n == "carta" || _n == "correspondencia") _p.correio = true;
        casa_zoom_abrir(_it, _it.dito);
        return;
    }

    if (_n == "geladeira") {
        casa_geladeira_abrir();
        return;
    }

    switch (_n) {
        case "porta_banheiro": casa_troca_cena("banheiro"); return;
        case "porta_quarto": casa_troca_cena("quarto"); return;
        case "porta_cozinha": casa_troca_cena("cozinha"); return;
        case "porta_corredor": casa_troca_cena("corredor"); return;
        case "porta_sala": casa_troca_cena("sala"); return;
        case "porta_casa": casa_troca_cena("sala"); return;
        case "porta_rua":
            if (!_p.vestido) {
                _p.msg = "Volte ao quarto e vista o uniforme antes de sair.";
                _p.msg_t = 220;
                return;
            }
            if (!_p.chave) {
                _p.msg = "Não posso esquecer as chaves de casa no aparador do corredor.";
                _p.msg_t = 220;
                som_toca("snd_negado", 0, false, 0.25);
                return;
            }
            if (!_p.casaco) {
                _p.casaco = true;
                _p.msg = "Casaco no ombro, chaves no bolso. A rotina resolve o resto.";
            } else {
                _p.msg = "Casaco no ombro, chaves no bolso. A cidade já acordou.";
            }
            _p.msg_t = 220;
            global.cs_fase = 4;
            global.cs_t = 0;
            casa_checkpoint();
            return;
        case "delegacia": casa_finish(); return;
        case "janela":
            if (!_p.cortina) {
                _p.cortina = true;
                _p.msg = "A cortina corre. A manhã entra no quarto.";
                _p.msg_t = 220;
                som_toca("snd_vidro", 0, false, 0.3);
            } else {
                _p.msg = "A claridade já tomou o quarto.";
                _p.msg_t = 180;
                som_toca("snd_passaro", 0, false, 0.16);
            }
            break;
        case "janela_coz":
            if (!_p.janela_coz) {
                _p.janela_coz = true;
                _p.msg = "A janela da cozinha abre. O dia entra junto com o cheiro da rua.";
                _p.msg_t = 220;
                som_toca("snd_vidro", 0, false, 0.3);
            } else {
                _p.msg = "A cozinha já está clara.";
                _p.msg_t = 180;
            }
            break;
        case "guarda_roupa":
            if (!_p.vestido) {
                _p.vestido = true;
                _p.msg = "A farda estava no guarda-roupa. Agora posso sair.";
            } else {
                _p.msg = "A farda esta no lugar de sempre.";
            }
            som_toca("snd_clique_metalico", 0, false, 0.22);
            break;
        case "cama": case "livro": case "relogio": case "foto":
            _p.msg = _it.dito;
            som_toca((_n == "relogio") ? "snd_tique" : "snd_clique_metalico", 0, false, 0.22);
            break;
        case "espelho": case "pia":
            if (!_p.rosto) {
                _p.rosto = true;
                _p.msg = "A água fria termina de acordar o rosto. A torneira pinga quando fecho.";
                som_toca("snd_agua", 0, false, 0.35);
            } else _p.msg = "O rosto já está desperto. A torneira ainda pinga.";
            break;
        case "toalha":
            _p.msg = "A toalha seca no mesmo gancho de sempre.";
            som_toca("snd_clique_metalico", 0, false, 0.18);
            break;
        case "chaleira": case "cafe":
            if (!_p.cafe) {
                _p.cafe = true;
                _p.msg = "A chaleira chia baixo. Café forte, sem açúcar.";
                som_toca("snd_agua", 0, false, 0.3);
            } else _p.msg = "O café esfriou um pouco. Ainda serve.";
            break;
        case "carta": case "correspondencia":
            if (_p.revisita) {
                _p.correio = true;
                _p.msg = "A marca do envelope na mesa parece mais funda do que ontem.";
                som_toca("snd_caderno_abrir", 0, false, 0.24);
                break;
            }
            if (!_p.correio) inventory_notify("Envelope fechado");
            _p.correio = true;
            _p.msg = "Uma conta vencida e um envelope sem remetente. Guardo o envelope fechado.";
            som_toca("snd_caderno_abrir", 0, false, 0.24);
            break;
        case "casaco":
            if (!_p.casaco) inventory_notify("Casaco policial");
            _p.casaco = true;
            _p.msg = "O casaco ainda guarda cheiro de chuva.";
            som_toca("snd_clique_metalico", 0, false, 0.22);
            break;
        case "chaves":
            if (!_p.chave) inventory_notify("Chaves de casa");
            _p.chave = true;
            _p.msg = "As chaves estão onde deixei ontem.";
            som_toca("snd_clique_metalico", 0, false, 0.22);
            break;
        case "poltrona":
            _p.msg = "A almofada afundou de um lado. A costura continua aberta.";
            break;
        case "radio":
            _p.radio = true;
            if (_p.revisita || casa_loop_atual() >= 1) {
                _p.msg = "(Estática)... 21h07... o relógio da praça voltou a marcar o mesmo minuto...";
            } else {
                _p.msg = "A previsão do tempo termina entre estática e um locutor distante.";
            }
            som_toca("snd_voz", 0, false, 0.2);
            break;
        case "foto_sala":
            _p.msg = "A fotografia está de frente para quem entra. Ninguém aparece no enquadramento.";
            break;
        case "padaria":
            _p.msg = "O cheiro de pão atravessa a rua. A porta da padaria ainda está fechada.";
            som_toca("snd_cachorro", 0, false, 0.14);
            break;
        case "caixa_postal":
            _p.msg = "A caixa range com o vento. Está vazia.";
            som_toca("snd_batida_rattle", 0, false, 0.2);
            break;
        case "ponto_onibus":
            _p.msg = "O próximo ônibus demora. A delegacia fica a poucos quarteirões.";
            break;
    }
    _p.msg_t = 260;
    casa_checkpoint();
}

function casa_usa_revisita(_it) {
    var _p = global.prologo;
    var _n = _it.nome;

    switch (_n) {
        case "geladeira": casa_geladeira_abrir(); return;
        case "porta_banheiro": casa_troca_cena("banheiro"); return;
        case "porta_quarto": casa_troca_cena("quarto"); return;
        case "porta_cozinha": casa_troca_cena("cozinha"); return;
        case "porta_corredor": casa_troca_cena("corredor"); return;
        case "porta_sala": casa_troca_cena("sala"); return;
        case "porta_casa": casa_troca_cena("sala"); return;
        case "porta_rua": casa_revisita_sair(); return;
    }

    if (variable_struct_exists(_it, "zoom") && _it.zoom) {
        casa_zoom_abrir(_it, casa_texto_loop(_it));
        return;
    }

    switch (_n) {
        case "cama": _p.msg = "O lençol está dobrado do mesmo lado. Lazaros não se lembra de ter arrumado a cama."; break;
        case "janela": _p.msg = "O barulho da rua chega abafado pelo vidro."; break;
        case "relogio": _p.msg = "O relógio continua cinco minutos adiantado."; break;
        case "roupa": _p.msg = "O cabide está vazio."; break;
        case "espelho": _p.msg = "A marca de água secou na borda do espelho."; break;
        case "pia": _p.msg = "A torneira pinga uma vez, depois para."; break;
        case "toalha": _p.msg = "A toalha continua no gancho, com a mesma costura desfeita."; break;
        case "geladeira": _p.msg = "O motor da geladeira liga com um estalo curto."; break;
        case "chaleira": case "cafe": _p.msg = "A chaleira está fria. O café ficou para trás."; break;
        case "casaco": _p.msg = "O casaco ainda guarda o vinco do ombro."; break;
        case "chaves": _p.msg = "As chaves estão no gancho."; break;
        case "poltrona": _p.msg = "A almofada cede no mesmo ponto de antes."; break;
        case "radio": _p.msg = "O rádio chia antes de encontrar uma estação."; break;
        default: _p.msg = _it.dito;
    }
    _p.msg_t = 220;
    casa_checkpoint();
}

function casa_geladeira_abrir() {
    global.cs_geladeira = true;
    global.cs_geladeira_sel = "";
    global.prologo.hint_t = 0;
}

function casa_texto_loop(_it) {
    var _v = casa_variante();
    switch (_it.nome) {
        case "livro":
            if (_v == 0) return "A marca de café secou na mesma página; o livro continua aberto.";
            if (_v == 1) return "A dobra no canto agora aponta para o parágrafo seguinte.";
            return "A mancha atravessa duas linhas. O resto da página ficou limpo.";
        case "marca_parede":
            if (_v == 0) return "A tinta clara termina nos dois furos onde a moldura se apoiava.";
            if (_v == 1) return "A moldura saiu do lugar; a tinta protegida ainda desenha um retângulo pálido.";
            return "Dois furos novos aparecem acima da marca antiga. Nenhum quadro cobre os dois.";
        case "foto":
            if (_v == 0) return "A fotografia está torta. As duas figuras continuam pequenas na beira do rio.";
            if (_v == 1) return "A moldura desceu alguns centímetros; a tinta protegida continua mais clara.";
            return "O vidro tem uma lasca curta no canto. As duas figuras continuam no mesmo lugar.";
        case "rejunte":
            if (_v == 0) return "A linha escura para antes da borda do azulejo.";
            if (_v == 1) return "A linha escura avançou até a borda do azulejo.";
            return "Uma lasca pequena expõe o branco sob o rejunte.";
        case "gaveta":
            if (_v == 0) return "Um canto de papel prende a gaveta antes de ela fechar.";
            if (_v == 1) return "A gaveta está fechada, mas o papel ainda aparece no trilho.";
            return "O papel sumiu. Ficou uma dobra marcada na madeira.";
        case "carta": case "correspondencia":
            if (_v == 0) return "A conta está dobrada no mesmo vinco; o envelope continua fechado.";
            if (_v == 1) return "O envelope mudou de lugar; a conta continua dobrada pelo mesmo vinco.";
            return "A aba do envelope está levantada, sem ter sido aberta.";
        case "quadro":
            if (_v == 0) return "O mapa tem dois alfinetes e uma lista curta presa por baixo.";
            if (_v == 1) return "Um alfinete mudou de rua. A lista de compras continua presa sob o mapa.";
            return "O mapa tem uma dobra nova; o alfinete vermelho mudou para o cruzamento seguinte.";
        case "foto_sala":
            if (_v == 0) return "O vidro está limpo no centro; a poeira se juntou nos cantos da moldura.";
            if (_v == 1) return "A moldura foi deslocada para a direita; o prego antigo deixou um ponto escuro.";
            return "A moldura sumiu. A poeira desenha o lugar onde ficava.";
    }
    return _it.dito;
}

function casa_registra_visita() {
    var _loop = casa_loop_atual();
    for (var i = 0; i < array_length(global.prologo.visitas); i++) {
        if (global.prologo.visitas[i] == _loop) return;
    }
    array_push(global.prologo.visitas, _loop);
}

function casa_inspecao_ja_vista(_nome) {
    var _loop = casa_loop_atual();
    for (var i = 0; i < array_length(global.prologo.inspecoes); i++) {
        var _reg = global.prologo.inspecoes[i];
        if (_reg.loop == _loop && _reg.nome == _nome) return true;
    }
    return false;
}

function casa_zoom_abrir(_it, _texto = "") {
    global.cs_zoom = false;
    var _p = global.prologo;
    _p.msg = (_texto == "") ? _it.dito : _texto;

    if (casa_inspecao_ja_vista(_it.nome)) {
        _p.msg = casa_texto_releitura(_it);
    } else {
        array_push(_p.inspecoes, { loop: casa_loop_atual(), nome: _it.nome });
    }
    _p.msg_t = 260;
    som_toca("snd_item", 0, false, 0.22);
    casa_checkpoint();
}

function casa_texto_releitura(_it) {
    var _v = casa_variante();
    switch (_it.nome) {
        case "livro": return "A dobra continua no mesmo parágrafo. A mancha não avançou.";
        case "marca_parede": return "A borda clara ainda contorna os furos, sem marca nova.";
        case "foto":
            return (_v == 2)
                ? "A lasca do canto continua no vidro; não aumentou."
                : "A fotografia continua torta no mesmo ponto.";
        case "rejunte": return "A rachadura não atravessou o azulejo.";
        case "gaveta":
            return (_v == 2)
                ? "A dobra na madeira continua; o trilho segue sem papel."
                : "O papel continua preso na mesma fresta.";
        case "carta": case "correspondencia": return "O envelope continua fechado; o vinco não mudou.";
        case "quadro": return "Os alfinetes continuam nos mesmos pontos deste loop.";
        case "foto_sala":
            return (_v == 2)
                ? "A poeira continua desenhando a moldura que já não está na parede."
                : "A fotografia continua no mesmo lugar deste loop.";
    }
    return "O detalhe permanece como Lazaros se lembra.";
}

// passagem de porta: escurece, troca a cena no meio, clareia de novo
function casa_troca_cena(_para) {
    global.cs_troca = 1;
    global.cs_para = _para;
    global.cs_origem = global.prologo.cena;
    som_toca("snd_porta_abre", 0, false, 0.5);
}

function casa_troca_step() {
    global.cs_troca += 1;
    if (global.cs_troca == 26) {
        global.prologo.cena = global.cs_para;
        var _entrada = casa_porta_entrada(global.cs_para, global.cs_origem);
        global.cs_x = _entrada[0];
        global.cs_y = _entrada[1];
        global.cs_cam_x = 0;
        if (global.cs_para == "rua" || global.cs_origem == "rua") {
            casa_ambiente(global.cs_para == "rua");
        }
        global.prologo.msg = casa_dito_cena(global.cs_para);
        global.prologo.msg_t = 220;
    }
    if (global.cs_troca >= 52) {
        global.cs_troca = 0;
        casa_checkpoint();
    }
}

function casa_porta_entrada(_cena, _origem) {
    if (_cena == "rua") return [CS_MIN_X + 20, CS_FEET];
    var _nome = "porta_" + _origem;
    var _itens = casa_itens();
    for (var i = 0; i < array_length(_itens); i++) {
        var _it = _itens[i];
        if (_it.nome == _nome && variable_struct_exists(_it, "porta")) {
            return [_it.x, CS_FEET];
        }
    }
    return [CS_MIN_X + 20, CS_FEET];
}

function casa_dito_cena(_cena) {
    switch (_cena) {
        case "quarto":   return "A cama ainda está desfeita.";
        case "banheiro": return "O azulejo está frio sob os pés.";
        case "cozinha":  return "A cozinha guarda o calor da chaleira.";
        case "corredor": return "O corredor é estreito. Tudo tem um lugar, menos a correspondência.";
        case "sala":     return "A casa parece maior quando está vazia.";
        case "rua":      return "O ar da manhã cheira a pedra molhada e pão.";
    }
    return "";
}

function casa_aviso() {
    var _p = global.prologo;
    if (!global.cs_andou) {
        _p.msg = "A / D ou setas: andar. E: examinar.";
        _p.msg_t = 260;
    } else if (_p.cena == "rua") {
        _p.msg = "A delegacia fica adiante. Caminhe no seu ritmo.";
        _p.msg_t = 240;
    } else {
        _p.msg = "As portas levam aos cômodos da casa. Nada precisa ser feito às pressas.";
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

    if (global.prologo.cena == "rua") {
        casa_draw_rua();
        var _e = 2 / 3;
        var _px = floor(global.cs_x - global.cs_cam_x);
        matrix_set(matrix_world, matrix_build(_px * (1 - _e), global.cs_y * (1 - _e), 0, 0, 0, 0, _e, _e, 1));
        casa_draw_personagem();
        matrix_set(matrix_world, matrix_build_identity());
        casa_draw_rua_frente();
    } else {
        var _parede = global.cs_parede;
        if (global.prologo.cena == "banheiro") _parede = make_color_rgb(112, 120, 110);
        else if (global.prologo.cena == "cozinha") _parede = make_color_rgb(126, 112, 82);
        else if (global.prologo.cena == "corredor") _parede = make_color_rgb(86, 78, 64);
        else if (global.prologo.cena == "sala") _parede = make_color_rgb(108, 100, 82);

        draw_set_color(global.cs_teto);
        draw_rectangle(0, 0, CS_W, 26, false);
        draw_set_color(_parede);
        draw_rectangle(0, 26, CS_W, 192, false);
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

        casa_detalhes_cena();
        switch (global.prologo.cena) {
            case "quarto":
                casa_draw_janela(global.cs_luz);
                casa_draw_mobilia();
                break;
            case "banheiro": casa_draw_banheiro(); break;
            case "cozinha": casa_draw_cozinha(); break;
            case "corredor": casa_draw_corredor(); break;
            case "sala": casa_draw_sala(); break;
        }
        casa_draw_portas();
        casa_draw_frentes_porta();
        casa_draw_personagem();
    }

    // Quarto e cozinha escurecem com suas cortinas fechadas; abrir a janela
    // deixa a luz entrar gradualmente.
    var _luz_janela = (global.prologo.cena == "quarto") ? global.cs_luz
                    : ((global.prologo.cena == "cozinha") ? global.cs_janela_coz : 1);
    var _esc = (1 - _luz_janela) * 0.66;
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
    if (global.cs_entrada > 0) {
        draw_set_color(c_black);
        draw_set_alpha(global.cs_entrada / 24);
        draw_rectangle(0, 0, CS_W, CS_H, false);
        draw_set_alpha(1);
    }
    if (global.cs_geladeira) casa_geladeira_pinta();
    surface_reset_target();

    // amplia 3x, sem suavizar
    draw_set_color(c_black);
    draw_rectangle(0, 0, 1278, 720, false);
    gpu_set_texfilter(false);
    if (global.cs_geladeira) {
        draw_surface_ext(global.cs_surf, 0, 0, CS_Z, CS_Z, 0, c_white, 1);
        casa_geladeira_ui();
    } else {
        draw_surface_ext(global.cs_surf, 0, CS_OFF, CS_Z, CS_Z, 0, c_white, 1);
        casa_draw_ui();
        if (global.cs_zoom) casa_zoom_draw();
    }
}

function casa_draw_portas() {
    var _itens = casa_itens();
    for (var i = 0; i < array_length(_itens); i++) {
        var _it = _itens[i];
        if (!variable_struct_exists(_it, "porta")) continue;
        var _x = variable_struct_exists(_it, "porta_x") ? _it.porta_x : _it.x;
        var _base = _it.base;
        var _top = _base - 62;

        draw_set_color(global.cs_mad2);
        draw_rectangle(_x - 20, _top - 4, _x + 20, _base, false);
        draw_set_color(global.cs_tinta);
        draw_rectangle(_x - 15, _top, _x + 15, _base - 2, false);
        draw_set_color(global.cs_mad);
        draw_rectangle(_x - 12, _top + 3, _x + 12, _base - 3, false);
        draw_set_color(global.cs_mad2);
        draw_rectangle(_x - 8, _top + 10, _x + 8, _base - 12, false);
        draw_set_color(global.cs_metal);
        draw_rectangle(_x + 7, _base - 30, _x + 10, _base - 26, false);
        draw_set_color(global.cs_papel2);
        draw_rectangle(_x - 20, _base - 3, _x + 20, _base, false);
    }
}

function casa_draw_frentes_porta() {
    switch (global.prologo.cena) {
        case "banheiro":
            draw_set_color(c_white);
            draw_rectangle(370, 154, 376, 180, false);
            draw_set_color(make_color_rgb(130, 144, 136));
            draw_rectangle(370, 177, 384, 191, false);
            break;
        case "cozinha":
            draw_set_color(global.cs_mad2);
            draw_rectangle(48, 122, 52, 134, false);
            draw_rectangle(40, 136, 52, 156, false);
            draw_set_color(global.cs_mad);
            draw_rectangle(42, 140, 52, 148, false);
            break;
    }
}

// Pequenas marcas feitas em pixel-art autoral; cada uma acompanha um elemento visível.
function casa_detalhes_cena() {
    var _pal = global.cs_artpal;
    var _v = casa_variante();

    switch (global.prologo.cena) {
        case "quarto":
            casa_rows([
                "......................",
                ".....pppppppppppp.....",
                "...pppppppppppppppp...",
                "..pppwwwwwwwwwwwwppp..",
                "..ppwllllllllllllwpp..",
                "..ppwllwwwwwwwwllwpp..",
                "..ppwllw......wllwpp..",
                "..ppwllw......wllwpp..",
                "...ppwllwwwwwwllwpp...",
                "....ppwwwwwwwwwwpp....",
                "......pppppppppp......."
            ], _pal, 222, 76, 1);
            casa_rows([
                "........................",
                ".....f..................",
                "......ff................",
                "........f...............",
                ".........ff.............",
                "............f...........",
                ".............ff.........",
                "...............f........",
                "..................ff....",
                "....................f..."
            ], _pal, 164, 202, 1);
            casa_rows(["d", "d"], _pal, 246, 78, 1);
            casa_rows(["d", "d"], _pal, 264, 78, 1);
            if (_v == 2) {
                casa_rows(["d", "d"], _pal, 230, 72, 1);
                casa_rows(["d", "d"], _pal, 242, 72, 1);
            }
            break;
        case "banheiro":
            casa_rows([
                "..............",
                "...v...........",
                "....vv.........",
                "......v........",
                ".......vv......",
                ".........v....."
            ], _pal, 40, 198, 1);
            break;
        case "corredor":
            casa_rows([
                "...................",
                "...p......p.........",
                "..ppp....ppp........",
                ".ppppp..ppppp.......",
                "..ppp....ppp........",
                "...p......p.........",
                "...................."
            ], _pal, 54, 54, 1);
            casa_rows([
                "........................",
                "......f..................",
                ".......ff................",
                ".........f...............",
                "..........ff.............",
                ".............f............",
                "................ff........"
            ], _pal, 220, 199, 1);
            break;
        case "sala":
            casa_rows([
                "................................",
                "..BBBBBBBBBBBBBBBBBBBBBBBBBB....",
                "..BwwwwwwwwwwwwwwwwwwwwwwwvB....",
                "..Bw..PPPPPP....ss....GG..vB....",
                "..Bw..PqqqP....ssss...Gg..vB....",
                "..Bw..PPPPPP...ss.....GG..vB....",
                "..Bw...........PqP........vB....",
                "..Bw..rr.......PPP....qq...vB....",
                "..BBBBBBBBBBBBBBBBBBBBBBBBBB...."
            ], _pal, 246, 45, 2);
            if (_v == 1) {
                casa_rows(["rr", "r."], _pal, 286, 53, 2);
            } else if (_v == 2) {
                casa_rows(["rr", ".r"], _pal, 296, 50, 2);
            } else {
                casa_rows(["rr", ".r"], _pal, 306, 57, 2);
            }
            casa_rows([
                "......................",
                "..f...................",
                "...ff.................",
                ".....f................",
                "......ff..............",
                "........f............."
            ], _pal, 216, 199, 1);
            break;
    }
}

function casa_draw_banheiro() {
    draw_set_color(make_color_rgb(156, 162, 146));
    for (var _col = 0; _col < CS_W; _col += 22) {
        draw_rectangle(_col, 34, _col + 1, 188, false);
        draw_rectangle(0, 34 + (_col mod 5) * 18, CS_W, 35 + (_col mod 5) * 18, false);
    }
    var _v = casa_variante();
    if (_v == 0) {
        casa_rows([
            "....................",
            "..s.................",
            "...ss...............",
            ".....s..............",
            "......ss............",
            "........s...........",
            ".........ss.........",
            "...........s........"
        ], global.cs_artpal, 264, 82, 1);
    } else if (_v == 1) {
        casa_rows([
            "....................",
            "..s.................",
            "...ss...............",
            ".....s..............",
            "......ss............",
            "........s...........",
            ".........ssssss.....",
            ".............s......"
        ], global.cs_artpal, 264, 82, 1);
    } else {
        casa_rows([
            "....................",
            "..s.................",
            "...ss...............",
            ".....s..............",
            "......ss............",
            "........s......PP...",
            ".........ss...PPP...",
            "...........s..PP....."
        ], global.cs_artpal, 264, 82, 1);
    }
    // Espelho e pia: o reflexo simples muda ao lavar o rosto.
    draw_set_color(global.cs_mad2);
    draw_rectangle(98, 56, 160, 112, false);
    draw_set_color(make_color_rgb(156, 178, 170));
    draw_rectangle(103, 61, 155, 107, false);
    casa_rows([
        "................",
        "..ssss..........",
        "...s...........",
        "....ssss.......",
        "........s......",
        ".........ssss..",
        ".............s.."
    ], global.cs_artpal, 108, 68, 1);
    draw_set_color(global.cs_metal);
    draw_rectangle(170, 132, 252, 144, false);
    draw_set_color(global.cs_tec2);
    draw_rectangle(176, 128, 246, 139, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(204, 119, 208, 130, false);
    // Banheira e toalha dobrada.
    draw_set_color(c_white);
    draw_rectangle(286, 154, 376, 180, false);
    draw_set_color(make_color_rgb(130, 144, 136));
    draw_rectangle(278, 177, 384, 191, false);
    draw_set_color(global.cs_tec);
    draw_rectangle(318, 88, 350, 112, false);
    draw_set_color(global.cs_pale);
    draw_rectangle(321, 91, 347, 109, false);
    casa_rows([
        "..............................",
        "...T.....................T....",
        "....T...................T.....",
        ".....T.................T......",
        "......qqqqqqqqqqqqqqqqq........",
        "........qq........qq............"
    ], global.cs_artpal, 318, 88, 1);
}

function casa_draw_cozinha() {
    casa_draw_janela(global.cs_janela_coz);
    // Armários gastos, bancada e louça usada no café da manhã.
    draw_set_color(global.cs_mad2);
    draw_rectangle(48, 74, 120, 134, false);
    draw_rectangle(132, 74, 202, 134, false);
    casa_rows([
        "...................",
        "..BbbbbbbbbbbbbB...",
        "..b............b...",
        "..b..dddddd....b...",
        "..b..d....d....b...",
        "..b..dddddd....b...",
        "..BbbbbbbbbbbbbB..."
    ], global.cs_artpal, 83, 108, 1);
    var _v = casa_variante();
    if (_v < 2) {
        casa_rows([
            "...........",
            "...PPPP....",
            "..PqqqqP...",
            "..Pq..qP...",
            "...PPPP...."
        ], global.cs_artpal, (_v == 1) ? 96 : 100, (_v == 1) ? 103 : 106, 1);
    } else {
        casa_rows([
            "...........",
            "...v........",
            "....vv......",
            "......v....."
        ], global.cs_artpal, 96, 106, 1);
    }
    draw_set_color(global.cs_mad2);
    draw_rectangle(40, 136, 298, 156, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(42, 140, 294, 148, false);
    draw_set_color(global.cs_tinta);
    draw_rectangle(80, 104, 84, 112, false);
    draw_rectangle(164, 104, 168, 112, false);
    // Fogão, chaleira e caneca.
    draw_set_color(make_color_rgb(74, 74, 68));
    draw_rectangle(216, 112, 278, 138, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(226, 104, 252, 116, false);
    draw_set_color(make_color_rgb(136, 104, 62));
    draw_rectangle(264, 128, 278, 138, false);
    if (global.prologo.cafe) {
        draw_set_alpha(0.35);
        draw_set_color(c_white);
        draw_circle(238, 94, 8 + sin(current_time / 180) * 2, false);
        draw_set_alpha(1);
    }
    // Geladeira e mesa pequena.
    draw_set_color(make_color_rgb(166, 164, 142));
    draw_rectangle(312, 126, 360, 194, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(348, 140, 352, 162, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(116, 164, 220, 172, false);
    draw_rectangle(122, 172, 128, 194, false);
    draw_rectangle(208, 172, 214, 194, false);
    draw_set_color(global.cs_papel);
    draw_rectangle(158, 158, 174, 164, false);
    casa_rows([
        "......................",
        "....PPPPPPPPPPPPPP.....",
        "...PqqqqqqqqqqqqqqP....",
        "...Pq............qP....",
        "...Pq..dddddd....qP....",
        "...Pq...d..d.....qP....",
        "...PqqqqqqqqqqqqqqP....",
        "....PPPPPPPPPPPPPP......"
    ], global.cs_artpal, (_v == 1) ? 148 : 154, (_v == 2) ? 148 : 150, 1);
}

function casa_draw_corredor() {
    // Molduras de fotos desbotadas, cabide, chaves e correspondência no aparador.
    var _v = casa_variante();
    draw_set_color(global.cs_mad2);
    draw_rectangle(48, 60, 86, 112, false);
    draw_rectangle(106, 70, 134, 108, false);
    draw_rectangle(170, 70, 188, 118, false);
    draw_set_color(global.cs_papel2);
    draw_rectangle(52, 64, 82, 108, false);
    draw_rectangle(110, 74, 130, 104, false);
    draw_set_color(make_color_rgb(60, 78, 64));
    draw_rectangle(56, 72, 78, 92, false);
    casa_rows([
        "......................",
        "...GGGGGGGGGGGGGG......",
        "..GggggggggggggggG.....",
        "..Ggg..dd....dd..G.....",
        "..Ggg..dd....dd..G.....",
        "..GggggggggggggggG.....",
        "...GGGGGGGGGGGGGG......"
    ], global.cs_artpal, 55, 70, 1);
    draw_set_color(global.cs_metal);
    draw_rectangle(168, 124, 190, 128, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(146, 128, 210, 194, false);
    // Casaco pendurado.
    draw_set_color(make_color_rgb(58, 60, 54));
    draw_triangle(118, 100, 136, 100, 126, 122, false);
    draw_rectangle(118, 116, 136, 150, false);
    casa_rows([
        "......BBBB......",
        "....BBggggBB....",
        "...BggggggggB...",
        "..BggggggggggB..",
        "..BggGggggGggB..",
        "..BggggggggggB..",
        "..BggggggggggB..",
        "...BggggggggB...",
        "....BggggggB....",
        ".....BggggB.....",
        "......BggB......",
        "......B..B......"
    ], global.cs_artpal, 111, 101, 2);
    if (!global.prologo.chave) {
        var _spr_chaves = asset_get_index("spr_molho_chaves");
        if (_spr_chaves != -1) {
            draw_sprite_ext(_spr_chaves, 0, 204, 141, 0.75, 0.75, 0, c_white, 1);
        } else {
            draw_set_color(global.cs_metal);
            draw_rectangle(202, 137, 206, 145, false);
        }
    }
    // O envelope e a conta mudam de posição, sem deixar a correspondência invisível.
    var _cx = (_v == 0) ? 244 : ((_v == 1) ? 256 : 260);
    if (_v == 2) {
        casa_rows([
            "........................",
            ".....qqqqqqqqqq.........",
            "...qqP........Pqq.......",
            "..P..PPPPPPPPPP..P......",
            ".P...PqqqqqqqqP...P.....",
            ".P...Pq......qP...P.....",
            ".P...PqqqqqqqqP...P.....",
            "..P..PPPPPPPPPP..P......"
        ], global.cs_artpal, _cx, 150, 1);
    } else {
        casa_rows([
            "........................",
            "..PPPPPPPPPPPPPPPPPP....",
            ".PqqqqqqqqqqqqqqqqqqP...",
            ".Pq.................P...",
            ".Pq...dddd..........P...",
            ".PqqqqqqqqqqqqqqqqqqP..."
        ], global.cs_artpal, _cx, (_v == 1) ? 158 : 162, 1);
    }
    draw_set_color(global.cs_pale);
    draw_rectangle(302, 162, 320, 168, false);
}

function casa_draw_sala() {
    // Sofá afundado, mesa de café e rádio antigo: sinais de uso, não decoração nova.
    draw_set_color(global.cs_mad2);
    draw_rectangle(50, 132, 218, 172, false);
    draw_set_color(global.cs_tec);
    draw_rectangle(56, 112, 212, 150, false);
    draw_set_color(global.cs_tec2);
    draw_rectangle(62, 116, 130, 144, false);
    draw_rectangle(136, 116, 204, 144, false);
    casa_rows([
        "..............................",
        "......f.......................",
        ".......ff.....................",
        ".........f....................",
        "...................f...........",
        "....................f..........",
        ".....................ff........."
    ], global.cs_artpal, 68, 120, 1);
    draw_set_color(global.cs_chao2);
    draw_rectangle(62, 172, 70, 194, false);
    draw_rectangle(198, 172, 206, 194, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(238, 158, 322, 166, false);
    draw_rectangle(244, 166, 250, 194, false);
    draw_rectangle(310, 166, 316, 194, false);
    casa_rows([
        "......................",
        "..PPPPPPPPPPPPPPPP....",
        ".PqqqqqqqqqqqqqqqqP...",
        ".Pq..dddd........qP...",
        ".Pq..d..d..rr....qP...",
        ".PqqqqqqqqqqqqqqqqP..."
    ], global.cs_artpal, 248, 149, 1);
    // Rádio com escala apagada e fotografia de costas para a parede.
    draw_set_color(global.cs_tinta);
    draw_rectangle(70, 94, 112, 130, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(66, 90, 116, 126, false);
    draw_set_color(global.cs_pale);
    draw_rectangle(76, 100, 104, 112, false);
    var _v = casa_variante();
    if (_v == 2) {
        casa_rows([
            "................",
            "..pppppppppppp..",
            ".p............p.",
            ".p............p.",
            ".p............p.",
            ".p............p.",
            "..pppppppppppp.."
        ], global.cs_artpal, 356, 74, 1);
    } else {
        if (_v == 1) casa_rows(["d"], global.cs_artpal, 356, 73, 1);
        casa_rows([
            "BBBBBBBBBBBBBBBB",
            "bPPPPPPPPPPPPPPb",
            "bPqqqqqqqqqqqqPb",
            "bPggggggggggggPb",
            "bPggGgGgggGGggPb",
            "bPggggggggggggPb",
            "bPqqqqqqqqqqqqPb",
            "BBBBBBBBBBBBBBBB"
        ], global.cs_artpal, (_v == 1) ? 366 : 356, 74, 1);
    }
}

function casa_rua_ret(_x0, _y0, _x1, _y1, _cor) {
    draw_set_color(_cor);
    draw_rectangle(_x0 - global.cs_cam_x, _y0, _x1 - global.cs_cam_x, _y1, false);
}

// retângulo translúcido; _add = true soma luz
function casa_rua_veu(_x0, _y0, _x1, _y1, _cor, _a, _add) {
    if (_add) gpu_set_blendmode(bm_add);
    draw_set_alpha(_a);
    casa_rua_ret(_x0, _y0, _x1, _y1, _cor);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// letreiro 3x5: cada número é um glifo de 15 bits
function casa_rua_texto(_txt, _cx, _y, _e, _cor) {
    var _abc = "ACDEGIJLOPR";
    var _g = [11245, 14627, 27502, 31143, 14699, 29847, 4714, 18727, 11114, 27556, 27565];
    var _x = _cx - (string_length(_txt) * 4 - 1) * _e / 2;
    for (var i = 1; i <= string_length(_txt); i++) {
        var _n = _g[string_pos(string_char_at(_txt, i), _abc) - 1];
        for (var b = 0; b < 15; b++) {
            if (floor(_n / power(2, 14 - b)) mod 2 == 1) {
                var _px = _x + (b mod 3) * _e;
                var _py = _y + floor(b / 3) * _e;
                casa_rua_ret(_px, _py, _px + _e - 1, _py + _e - 1, _cor);
            }
        }
        _x += 4 * _e;
    }
}

function casa_rua_janela(_x, _y, _acesa) {
    casa_rua_ret(_x - 2, _y - 2, _x + 19, _y + 27, make_color_rgb(36, 28, 28));
    casa_rua_ret(_x, _y, _x + 17, _y + 25, _acesa ? make_color_rgb(214, 152, 78) : make_color_rgb(52, 54, 62));
    if (_acesa) casa_rua_ret(_x + 2, _y + 2, _x + 15, _y + 11, make_color_rgb(236, 184, 104));
    casa_rua_ret(_x + 8, _y, _x + 9, _y + 25, make_color_rgb(48, 34, 30));
    casa_rua_ret(_x, _y + 12, _x + 17, _y + 13, make_color_rgb(48, 34, 30));
    casa_rua_ret(_x - 3, _y + 28, _x + 20, _y + 30, make_color_rgb(128, 104, 88));
    if (_acesa) casa_rua_veu(_x - 5, _y - 5, _x + 22, _y + 30, make_color_rgb(200, 120, 50), 0.10, true);
}

function casa_rua_predio(_x0, _x1, _topo, _cor, _junta) {
    casa_rua_ret(_x0, _topo, _x1, 187, _cor);
    // fiadas de tijolo
    for (var _y = _topo + 6; _y < 180; _y += 6) {
        casa_rua_ret(_x0, _y, _x1, _y, _junta);
        for (var _x = _x0 + ((_y mod 12 == 0) ? 5 : 11); _x < _x1; _x += 13) casa_rua_ret(_x, _y - 5, _x, _y, _junta);
    }
    casa_rua_ret(_x0 - 3, _topo - 4, _x1 + 3, _topo, make_color_rgb(132, 106, 90));
    casa_rua_ret(_x0, _topo + 1, _x1, _topo + 3, make_color_rgb(42, 30, 30));
    casa_rua_ret(_x0, 180, _x1, 187, make_color_rgb(54, 46, 46));
    casa_rua_ret(_x1 - 3, _topo, _x1, 187, make_color_rgb(40, 30, 32));
}

function casa_rua_porta(_cx, _cor) {
    casa_rua_ret(_cx - 15, 118, _cx + 15, 187, make_color_rgb(38, 28, 28));
    casa_rua_ret(_cx - 12, 121, _cx + 12, 187, _cor);
    casa_rua_ret(_cx - 8, 128, _cx + 8, 152, make_color_rgb(196, 136, 72));
    casa_rua_ret(_cx, 128, _cx, 152, _cor);
    casa_rua_ret(_cx + 7, 166, _cx + 9, 168, make_color_rgb(220, 180, 100));
    casa_rua_ret(_cx - 17, 185, _cx + 17, 188, make_color_rgb(112, 100, 92));
}

function casa_rua_toldo(_x0, _x1, _a, _b) {
    for (var _x = _x0; _x < _x1; _x += 10) {
        var _c = (floor((_x - _x0) / 10) mod 2 == 0) ? _a : _b;
        casa_rua_ret(_x, 122, min(_x + 9, _x1), 132, _c);
        casa_rua_ret(_x + 2, 133, min(_x + 7, _x1), 135, _c);
    }
    casa_rua_veu(_x0, 136, _x1, 141, c_black, 0.30, false);
}

function casa_draw_rua() {
    var _cam = global.cs_cam_x;

    // céu de amanhecer chuvoso, em faixas
    for (var _s = 0; _s < 10; _s++) {
        draw_set_color(make_color_rgb(64 + _s * 12, 66 + _s * 7, 86 + _s * 2));
        draw_rectangle(0, _s * 14, CS_W, _s * 14 + 13, false);
    }
    // silhueta distante com parallax
    for (var _k = 0; _k < 16; _k++) {
        var _bx = _k * 58 - _cam * 0.35;
        draw_set_color(make_color_rgb(82, 68, 84));
        draw_rectangle(_bx, 68 + (_k * 29) mod 47, _bx + 50, 187, false);
        draw_set_color(make_color_rgb(190, 142, 100));
        draw_rectangle(_bx + 12, 84 + (_k * 29) mod 47, _bx + 15, 88 + (_k * 29) mod 47, false);
    }

    // casa de Lazaros
    casa_rua_predio(-10, 188, 66, make_color_rgb(112, 82, 66), make_color_rgb(88, 64, 56));
    for (var _i = 0; _i < 4; _i++) casa_rua_janela(22 + _i * 42, 84, _i == 1);
    casa_rua_porta(28, make_color_rgb(70, 78, 66));
    casa_rua_janela(84, 142, false);
    casa_rua_janela(134, 142, true);

    // padaria
    casa_rua_predio(208, 434, 56, make_color_rgb(138, 78, 60), make_color_rgb(108, 62, 52));
    for (var _j = 0; _j < 5; _j++) casa_rua_janela(224 + _j * 44, 68, _j == 3);
    casa_rua_ret(226, 103, 416, 120, make_color_rgb(54, 34, 28));
    casa_rua_texto("PADARIA", 321, 106, 2, make_color_rgb(238, 198, 124));
    casa_rua_ret(224, 140, 356, 180, make_color_rgb(44, 30, 28));
    casa_rua_ret(228, 144, 352, 176, make_color_rgb(190, 128, 66));
    casa_rua_ret(228, 162, 352, 164, make_color_rgb(84, 54, 38));
    for (var _p = 0; _p < 9; _p++) casa_rua_ret(234 + _p * 13, 156, 242 + _p * 13, 161, make_color_rgb(126, 78, 42));
    casa_rua_porta(390, make_color_rgb(104, 60, 44));
    casa_rua_toldo(218, 424, make_color_rgb(150, 66, 52), make_color_rgb(204, 174, 132));

    // relojoaria
    casa_rua_predio(458, 684, 62, make_color_rgb(92, 94, 86), make_color_rgb(74, 76, 74));
    for (var _r = 0; _r < 4; _r++) casa_rua_janela(478 + _r * 52, 70, _r == 2);
    casa_rua_ret(484, 101, 658, 116, make_color_rgb(36, 44, 44));
    casa_rua_texto("RELOJOARIA", 571, 104, 2, make_color_rgb(214, 190, 138));
    casa_rua_ret(480, 142, 548, 178, make_color_rgb(40, 38, 40));
    casa_rua_ret(484, 146, 544, 174, make_color_rgb(92, 90, 86));
    draw_set_color(make_color_rgb(214, 196, 150));
    draw_circle(514 - _cam, 159, 9, false);
    casa_rua_ret(514, 153, 514, 159, c_black);
    casa_rua_ret(514, 159, 519, 159, c_black);
    casa_rua_porta(648, make_color_rgb(62, 68, 66));

    // residências
    casa_rua_predio(708, 908, 62, make_color_rgb(118, 92, 70), make_color_rgb(94, 72, 60));
    for (var _h = 0; _h < 4; _h++) {
        casa_rua_janela(724 + _h * 48, 76, _h == 0);
        casa_rua_janela(724 + _h * 48, 118, _h == 3);
    }

    // delegacia: pedra, colunas e lampiões
    casa_rua_ret(928, 60, 1200, 187, make_color_rgb(104, 104, 104));
    casa_rua_ret(922, 54, 1200, 61, make_color_rgb(146, 138, 126));
    for (var _w = 0; _w < 5; _w++) casa_rua_janela(946 + _w * 48, 70, _w mod 2 == 0);
    casa_rua_ret(988, 99, 1116, 116, make_color_rgb(34, 38, 52));
    casa_rua_texto("DELEGACIA", 1052, 103, 2, make_color_rgb(226, 216, 190));
    for (var _q = 0; _q < 4; _q++) {
        var _cx = 944 + _q * 68 + ((_q > 1) ? 12 : 0);
        casa_rua_ret(_cx, 122, _cx + 10, 187, make_color_rgb(138, 134, 124));
        casa_rua_ret(_cx + 7, 122, _cx + 10, 187, make_color_rgb(88, 86, 86));
        casa_rua_ret(_cx - 3, 118, _cx + 13, 122, make_color_rgb(160, 152, 136));
    }
    casa_rua_porta(1052, make_color_rgb(44, 52, 74));

    // calçada, meio-fio e asfalto molhado
    casa_rua_ret(-10, 188, 1200, 213, make_color_rgb(104, 94, 90));
    for (var _l = 0; _l < 50; _l++) {
        casa_rua_ret(_l * 26, 189, _l * 26, 213, make_color_rgb(78, 70, 70));
    }
    casa_rua_ret(-10, 200, 1200, 200, make_color_rgb(78, 70, 70));
    casa_rua_ret(-10, 214, 1200, 216, make_color_rgb(150, 132, 114));
    casa_rua_ret(-10, 217, 1200, 220, make_color_rgb(34, 28, 32));
    casa_rua_ret(-10, 221, 1200, CS_H, make_color_rgb(42, 40, 52));

    // caixa postal
    casa_rua_ret(598, 174, 614, 200, make_color_rgb(138, 60, 46));
    casa_rua_ret(596, 170, 616, 175, make_color_rgb(178, 92, 64));
    casa_rua_ret(601, 180, 611, 181, make_color_rgb(40, 24, 24));
    // ponto de ônibus com banco e vizinho
    casa_rua_ret(792, 122, 868, 128, make_color_rgb(58, 66, 62));
    casa_rua_ret(796, 128, 798, 200, make_color_rgb(42, 46, 46));
    casa_rua_ret(862, 128, 864, 200, make_color_rgb(42, 46, 46));
    casa_rua_veu(799, 129, 861, 186, make_color_rgb(150, 170, 180), 0.14, false);
    casa_rua_ret(804, 184, 856, 188, make_color_rgb(104, 72, 48));
    casa_rua_ret(836, 154, 854, 184, make_color_rgb(54, 46, 50));
    casa_rua_ret(840, 141, 850, 154, make_color_rgb(176, 132, 104));
    casa_rua_ret(838, 137, 852, 142, make_color_rgb(40, 34, 36));
    casa_rua_ret(839, 184, 851, 200, make_color_rgb(36, 32, 38));

    // postes com luz e reflexo no asfalto
    var _postes = [196, 446, 696, 916, 1110];
    for (var _o = 0; _o < 5; _o++) {
        var _x = _postes[_o];
        casa_rua_ret(_x - 1, 96, _x + 1, 210, make_color_rgb(34, 30, 34));
        casa_rua_ret(_x - 4, 204, _x + 4, 212, make_color_rgb(34, 30, 34));
        casa_rua_ret(_x - 5, 88, _x + 5, 98, make_color_rgb(255, 222, 150));
        casa_rua_ret(_x - 7, 85, _x + 7, 87, make_color_rgb(34, 30, 34));
        gpu_set_blendmode(bm_add);
        draw_set_color(make_color_rgb(255, 160, 70));
        for (var _g = 3; _g >= 1; _g--) {
            draw_set_alpha(0.05);
            draw_circle(_x - _cam, 93, _g * 10, false);
        }
        draw_set_alpha(0.06);
        draw_triangle(_x - _cam, 96, _x - 34 - _cam, 212, _x + 34 - _cam, 212, false);
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
        for (var _t = 0; _t < 5; _t++) {
            casa_rua_veu(_x - 8 + (_t mod 2) * 4, 222 + _t * 4, _x + 6 + (_t mod 2) * 4, 223 + _t * 4, make_color_rgb(255, 170, 80), 0.34 - _t * 0.05, true);
        }
    }
    // reflexos das vitrines
    for (var _v = 0; _v < 8; _v++) {
        casa_rua_veu(234 + _v * 17, 222 + (_v mod 3) * 3, 244 + _v * 17, 238, make_color_rgb(220, 130, 60), 0.14, true);
    }

    // fio, trepadeira, névoa e chuvisco
    draw_set_color(make_color_rgb(30, 24, 30));
    for (var _f = 0; _f < 5; _f++) {
        draw_line(_postes[_f] - _cam, 86, _postes[_f] + 125 - _cam, 78);
        draw_line(_postes[_f] + 125 - _cam, 78, _postes[_f] + 250 - _cam, 86);
    }
    for (var _u = 0; _u < 40; _u++) {
        var _vx = 704 + (_u * 37) mod 70;
        var _vy = 58 + (_u * 23) mod 44;
        casa_rua_ret(_vx, _vy, _vx + 5, _vy + 3, (_u mod 3 == 0) ? make_color_rgb(104, 104, 60) : make_color_rgb(62, 74, 50));
    }
    for (var _n = 0; _n < 4; _n++) {
        casa_rua_veu(-10, 166 + _n * 9, 1200, 214, make_color_rgb(190, 150, 140), 0.035, false);
    }
    draw_set_color(make_color_rgb(190, 196, 214));
    draw_set_alpha(0.28);
    for (var _d = 0; _d < 42; _d++) {
        var _rx = (_d * 83 + floor(current_time / 40)) mod CS_W;
        var _ry = (_d * 47 + floor(current_time / 5)) mod CS_H;
        draw_line(_rx, _ry, _rx - 2, _ry + 7);
    }
    draw_set_alpha(1);
}

// primeiro plano: passa na frente do Lazaros
function casa_rua_carro(_x, _cor) {
    // fica translúcido quando o Lazaros passa atrás
    var _a = (abs(global.cs_x - (_x + 48)) < 70) ? 0.35 : 1;
    var _sx = _x - global.cs_cam_x;
    draw_set_alpha(_a);
    draw_set_color(_cor);
    draw_roundrect(_sx + 20, 188, _sx + 72, 218, false);
    draw_roundrect(_sx, 213, _sx + 96, 232, false);
    draw_set_color(make_color_rgb(96, 108, 128));
    draw_rectangle(_sx + 26, 193, _sx + 44, 210, false);
    draw_rectangle(_sx + 48, 193, _sx + 66, 210, false);
    draw_set_color(make_color_rgb(18, 16, 20));
    draw_circle(_sx + 20, 231, 8, false);
    draw_circle(_sx + 76, 231, 8, false);
    draw_set_color(make_color_rgb(120, 116, 112));
    draw_circle(_sx + 20, 231, 3, false);
    draw_circle(_sx + 76, 231, 3, false);
    draw_set_color(make_color_rgb(255, 214, 140));
    draw_rectangle(_sx + 92, 217, _sx + 96, 221, false);
    draw_set_alpha(1);
}

function casa_draw_rua_frente() {
    casa_rua_carro(118, make_color_rgb(70, 38, 38));
    casa_rua_carro(660, make_color_rgb(38, 50, 58));

    // galhos e fios mais próximos: correm mais rápido que a rua (parallax)
    var _cam = global.cs_cam_x * 1.3;
    for (var _g = 0; _g < 5; _g++) {
        var _x = 60 + _g * 330 - _cam;
        draw_set_color(make_color_rgb(22, 18, 22));
        draw_line_width(_x - 40, 48, _x + 20, 66, 3);
        draw_line_width(_x + 20, 66, _x + 52, 84, 2);
        var _vento = sin(current_time / 900 + _g);
        for (var _f = 0; _f < 34; _f++) {
            var _fx = _x - 34 + (_f * 29) mod 92 + _vento;
            var _fy = 50 + (_f * 29) mod 92 * 0.36 + (_f * 13) mod 15 - 5;
            draw_set_color((_f mod 4 == 0) ? make_color_rgb(48, 52, 36) : make_color_rgb(26, 32, 26));
            draw_rectangle(_fx, _fy, _fx + 5, _fy + 3, false);
        }
    }
    draw_set_color(make_color_rgb(18, 14, 18));
    for (var _w = 0; _w < 6; _w++) {
        var _wx = _w * 300 - _cam;
        draw_line(_wx, 54, _wx + 150, 68);
        draw_line(_wx + 150, 68, _wx + 300, 54);
    }
}

// a janela: a manhã entrando pelo chão
function casa_draw_janela(_aberta) {
    var _l = _aberta;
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
    // cortina: FECHADA com o quarto escuro (luz 0) e corre para as bordas quando
    // a manhã entra (luz 1). As pregas acompanham a dobra. (Antes o caminho era
    // o contrário: escuro = janela limpa.)
    draw_rectangle(_wx - 9, _wy - 9, _wx + _ww + 9, _wy - 5, false);
    var _meia = 3 + (1 - _l) * (_ww / 2 + 6);
    // A cortina e mais escura que o ceu de proposito: no quarto escuro, um
    // tecido claro (cs_tec) ficava da mesma luminancia que o ceu e a janela
    // fechada parecia aberta.
    draw_set_color(global.cs_mad2);
    draw_rectangle(_wx - 9, _wy - 5, _wx - 9 + _meia, _wy + _wh, false);
    draw_rectangle(_wx + _ww + 9 - _meia, _wy - 5, _wx + _ww + 9, _wy + _wh, false);
    draw_set_color(global.cs_mad);
    for (var _p = 1; _p <= 3; _p++) {
        var _f1 = _wx - 9 + _meia * _p / 4;
        var _f2 = _wx + _ww + 9 - _meia + _meia * _p / 4;
        draw_rectangle(_f1, _wy - 5, _f1, _wy + _wh, false);
        draw_rectangle(_f2, _wy - 5, _f2, _wy + _wh, false);
    }
    // facho de luz no chão
    var _fx = _wx + _ww / 2;
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.06 + 0.10 * _l);
    draw_set_color(make_color_rgb(186, 180, 142));
    draw_triangle(_fx - 5, _wy + _wh, _fx + 5, _wy + _wh, _fx + 20, 194, false);
    draw_triangle(_fx - 5, _wy + _wh, _fx - 20, 194, _fx + 20, 194, false);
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
    casa_rows([
        "........................................",
        "....v...................v...............",
        "......vv.............vv.................",
        ".........v...............v..............",
        "............vv.............vv............"
    ], global.cs_artpal, _bx + 2, _by + 8, 1);

    // ---- criado-mudo com o livro ----
    draw_set_color(global.cs_mad);
    draw_rectangle(152, 160, 190, 194, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(155, 164, 187, 178, false);
    draw_set_color(global.cs_papel);
    draw_rectangle(160, 152, 182, 160, false);
    draw_set_color(global.cs_tinta);
    draw_rectangle(166, 154, 176, 158, false);

    // ---- relógio de parede ----
    casa_rows(global.cs_rel, global.cs_rel_pal, 210, 74);

    // ---- fotografia do rio: o quadro muda de lugar, mas a imagem permanece ----
    var _v = casa_variante();
    var _fx = (_v == 2) ? 250 : 244;
    var _fy = (_v == 1) ? 88 : 82;
    casa_rows([
        "BBBBBBBBBBBBBBBBBBBBBB",
        "bPPPPPPPPPPPPPPPPPPPPb",
        "bPqqqqqqqqqqqqqqqqqqPb",
        "bPssssssssssssssssssPb",
        "bPssssssssssssssssssPb",
        "bPggggggggggggggggggPb",
        "bPggGGGGggggGGGGggggPb",
        "bPsssssddssssddsssssPb",
        "bPsssssddssssddsssssPb",
        "bPssssTTTTssssTTTTssPb",
        "bPsssTTTTTTssTTTTTTsPb",
        "bPsssTttttTssTttttTsPb",
        "bPsssTttttTssTttttTsPb",
        "bPqqqqqqqqqqqqqqqqqqPb",
        "bPPPPPPPPPPPPPPPPPPPPb",
        "BBBBBBBBBBBBBBBBBBBBBB"
    ], global.cs_artpal, _fx, _fy, 1);
    if (_v == 2) {
        casa_rows([
            "..d...",
            "...d..",
            "....dd",
            ".....d"
        ], global.cs_artpal, _fx + 13, _fy + 2, 1);
    }

    // ---- guarda-roupa com a farda ----
    draw_set_color(global.cs_mad2);
    draw_rectangle(274, 126, 296, 194, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(277, 129, 293, 191, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(284, 129, 286, 191, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(281, 157, 283, 160, false);
    draw_rectangle(287, 157, 289, 160, false);

}

// O Lazaros usa o mesmo desenho animado da delegacia; antes de se vestir, usa pijama.
function casa_draw_personagem() {
    var _x = floor(global.cs_x - ((global.prologo.cena == "rua") ? global.cs_cam_x : 0));
    var _flip = (global.cs_dir == "left");
    var _feet = global.cs_y;

    if (global.cs_fase == 0) {
        var _cabeca = [
            "......HHHHHH......",
            "....HHHHHHHHHH....",
            "...HHHhhhhHHHHH...",
            "...HHHHHHHHHHHH...",
            "...HHHHHSSSSSS....",
            "...HHHHHSSSSSSS...",
            "...HHHHHSSSSESS...",
            "...HHHHsSSSSESSS..",
            "....HHHsSSSSSSS...",
            ".....HsSSSSSSSS..."
        ];
        var _resp = (sin(current_time / 680) > 0.35) ? 1 : 0;
        station_rows(_cabeca, global.ch_pal_laz, _x - 9 * CH_U, _feet - 58 - _resp, _flip);
        draw_set_color(global.cs_tec2);
        draw_rectangle(_x - 27, _feet - 22 - _resp, _x + 27, _feet + 12, false);
        draw_set_color(global.cs_tec);
        draw_rectangle(_x - 27, _feet - 22 - _resp, _x + 27, _feet - 19 - _resp, false);
        return;
    }

    var _poses = ["passoA", "meio", "passoB", "meio"];
    var _pose = global.cs_moving ? _poses[floor(global.cs_anim) mod 4] : "parado";
    if (!global.prologo.vestido) {
        casa_personagem_pijama(_x, _feet, _pose, _flip);
        if (global.cs_fase == 1) {
            draw_set_color(global.cs_tec2);
            draw_rectangle(_x - 27, _feet - 52, _x + 27, _feet + 12, false);
            draw_set_color(global.cs_tec);
            draw_rectangle(_x - 27, _feet - 52, _x + 27, _feet - 49, false);
        }
        return;
    }

    if (!variable_global_exists("noir_pal_luz_laz")) {
        global.noir_pal_luz_laz = noir_pal_luz(global.ch_pal_laz);
    }
    var _resp = (!global.cs_moving && sin(current_time / 560) > 0.3) ? 1 : 0;
    station_char(_x, global.ch_body_laz, global.ch_pal_laz, _pose, _flip, _feet, _resp,
        (current_time mod 3300) < 120, global.noir_pal_luz_laz, 0.16,
        asset_get_index("spr_lazaros_lateral_body"));
    luz_lanterna_braco(_x, _feet, _flip, CH_U);
}

function casa_personagem_pijama(_x, _feet, _pose, _flip) {
    var _idle = (!global.cs_moving && sin(current_time / 560) > 0.3) ? 1 : 0;
    var _pisca = (current_time mod 3300) < 120;
    if (!variable_global_exists("noir_pal_luz_laz")) {
        global.noir_pal_luz_laz = noir_pal_luz(global.ch_pal_laz);
    }
    if (!variable_global_exists("noir_pal_luz_pijama")) {
        global.noir_pal_luz_pijama = noir_pal_luz(global.cs_pal_pijama);
    }
    station_char(_x, global.cs_pijama_body, global.cs_pal_pijama, _pose, _flip, _feet, _idle,
        _pisca, global.noir_pal_luz_pijama, 0.16,
        asset_get_index("spr_lazaros_pijama_lateral_body"), global.cs_pijama_legs[$ _pose]);
}

// Matrizes de pixel-art em passo configurável, sem flip.
function casa_rows(_rows, _pal, _left, _top, _passo = 2) {
    for (var r = 0; r < array_length(_rows); r++) {
        var _line = _rows[r];
        var _n = string_length(_line);
        for (var c = 1; c <= _n; c++) {
            var _ch = string_char_at(_line, c);
            if (_ch == ".") continue;
            var _cor = _pal[$ _ch];
            if (is_undefined(_cor)) continue;
            draw_set_color(_cor);
            var _x = _left + (c - 1) * _passo;
            var _y = _top + r * _passo;
            draw_rectangle(_x, _y, _x + _passo - 1, _y + _passo - 1, false);
        }
    }
}

function casa_geladeira_pinta() {
    // O interior e um sprite de pixel art (spr_geladeira_int, 426x240), gerado
    // por arte/gerador/gerar_geladeira_pixel.py no lugar do desenho por
    // draw_rectangle. As caixas de clique de casa_geladeira_item_em() batem com
    // os itens do sprite; o realce continua por cima.
    draw_clear_alpha(c_black, 1);
    draw_set_alpha(1);
    draw_sprite(spr_geladeira_int, 0, 0, 0);
    if (global.cs_geladeira_sel != "") casa_geladeira_realce();
}

function casa_geladeira_item_em(_x, _y) {
    if (point_in_rectangle(_x, _y, 116, 54, 156, 92)) return "geleia";
    if (point_in_rectangle(_x, _y, 207, 64, 289, 94)) return "marmita";
    if (point_in_rectangle(_x, _y, 113, 101, 161, 153)) return "leite";
    if (point_in_rectangle(_x, _y, 224, 128, 299, 152)) return "pao";
    if (point_in_rectangle(_x, _y, 137, 179, 207, 203)) return "verduras";
    if (point_in_rectangle(_x, _y, 360, 64, 392, 84)) return "mostarda";
    if (point_in_rectangle(_x, _y, 391, 33, 416, 83)) return "vinho";
    if (point_in_rectangle(_x, _y, 360, 153, 393, 204)) return "azeite";
    return "";
}

function casa_geladeira_realce() {
    var _x1 = 0, _y1 = 0, _x2 = 0, _y2 = 0;
    switch (global.cs_geladeira_sel) {
        case "geleia":   _x1 = 116; _y1 = 54;  _x2 = 156; _y2 = 92;  break;
        case "marmita":  _x1 = 207; _y1 = 64;  _x2 = 289; _y2 = 94;  break;
        case "leite":    _x1 = 113; _y1 = 101; _x2 = 161; _y2 = 153; break;
        case "pao":      _x1 = 224; _y1 = 128; _x2 = 299; _y2 = 152; break;
        case "verduras": _x1 = 137; _y1 = 179; _x2 = 207; _y2 = 203; break;
        case "mostarda": _x1 = 360; _y1 = 64;  _x2 = 392; _y2 = 84;  break;
        case "vinho":    _x1 = 391; _y1 = 33;  _x2 = 416; _y2 = 83;  break;
        case "azeite":   _x1 = 360; _y1 = 153; _x2 = 393; _y2 = 204; break;
        default: return;
    }

    draw_set_color(make_color_rgb(217, 227, 184));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
}

function casa_geladeira_ui() {
    draw_set_color(c_black);
    draw_set_alpha(0.82);
    draw_rectangle(0, 642, 1278, 720, false);
    draw_set_alpha(1);
    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _titulo = "EXAMINE A GELADEIRA";
    var _texto = "Clique em um alimento para saber o que e.";
    switch (global.cs_geladeira_sel) {
        case "geleia":
            _titulo = "GELEIA";
            _texto = "O pote esta quase vazio; a tampa tem uma mancha seca.";
            break;
        case "marmita":
            _titulo = "MARMITA";
            _texto = "Uma porcao guardada para hoje, fechada no pote.";
            break;
        case "leite":
            _titulo = "LEITE";
            _texto = "A caixa esta quase vazia. So resta um pouco no fundo.";
            break;
        case "pao":
            _titulo = "PEDACO DE PAO";
            _texto = "Um pedaco ressecado, deixado sozinho no prato.";
            break;
        case "verduras":
            _titulo = "VERDURAS";
            _texto = "Folhas esquecidas, ja murchas na gaveta.";
            break;
        case "mostarda":
            _titulo = "MOSTARDA";
            _texto = "O vidro pequeno ainda guarda um pouco de molho.";
            break;
        case "vinho":
            _titulo = "VINHO";
            _texto = "Uma garrafa fechada, guardada ha tempo demais.";
            break;
        case "azeite":
            _titulo = "AZEITE";
            _texto = "A garrafa escura esta quase no fim.";
            break;
    }
    draw_set_color(global.cs_orange);
    draw_text(24, 648, _titulo);
    draw_set_color(global.cs_pale);
    draw_text(24, 674, _texto);
    draw_set_halign(fa_right);
    draw_text(1248, 674, "E / Esc: fechar");
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

function casa_zoom_draw() {
    var _sw = CS_ZW / CS_ZOOM;
    var _sh = CS_ZH / CS_ZOOM;
    var _sx = clamp(global.cs_zoom_x - _sw / 2, 0, CS_W - _sw);
    var _sy = clamp(global.cs_zoom_y - _sh / 2, 0, CS_H - _sh);

    draw_set_color(c_black);
    draw_set_alpha(0.84);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);

    draw_set_color(global.cs_mad2);
    draw_rectangle(CS_ZX - 5, CS_ZY - 5, CS_ZX + CS_ZW + 4, CS_ZY + CS_ZH + 4, false);
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_rectangle(CS_ZX, CS_ZY, CS_ZX + CS_ZW - 1, CS_ZY + CS_ZH - 1, false);
    gpu_set_texfilter(false);
    draw_surface_part_ext(global.cs_surf, _sx, _sy, _sw, _sh,
        CS_ZX, CS_ZY, CS_ZOOM, CS_ZOOM, c_white, 1);

    draw_set_font(fnt_jogo_peq);
    draw_set_color(global.cs_orange);
    draw_text(CS_ZX, CS_ZY - 30, "De perto: " + global.cs_zoom_nome);
    draw_set_halign(fa_right);
    draw_set_color(global.cs_pale);
    draw_text(CS_ZX + CS_ZW, CS_ZY - 30, "E / Esc: afastar");
    draw_set_halign(fa_left);
    draw_text_ext(CS_ZX, CS_ZY + CS_ZH + 14, global.cs_zoom_texto, 22, CS_ZW);
    draw_set_color(c_white);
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
        case "rua":      return "RUA";
    }
    return "";
}

// ---------- interface ----------
function casa_draw_ui() {
    var _p = global.prologo;
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);

    var _hora = floor(global.hora / 60);
    var _min = floor(global.hora mod 60);
    var _relogio = ((_hora < 10) ? "0" : "") + string(_hora)
        + ":" + ((_min < 10) ? "0" : "") + string(_min);
    var _rua = (_p.cena == "rua");

    // Faixa inferior e hierarquia iguais às cenas laterais da delegacia.
    draw_set_color(global.cs_tinta);
    draw_set_alpha(0.92);
    draw_rectangle(0, CS_OFF + CS_H * CS_Z, 1278, 720, false);
    draw_set_alpha(1);
    draw_set_font(fnt_jogo_peq);
    draw_set_color(global.cs_orange);
    draw_text(24, 588, casa_nome_cena() + "    " + _relogio);
    draw_set_color(global.cs_pale);
    draw_text(24, 618, _rua
        ? "A / D ou setas: caminhar    E: observar / entrar    F9: salvar"
        : "A / D ou setas: andar    E: examinar / passar");

    // Comentário contextual ou próximo passo, sem cobrir a cena.
    draw_set_font(fnt_jogo);
    draw_set_color(global.cs_pale);
    var _linha = _p.msg_t > 0 ? _p.msg
        : (_rua ? "Siga a rua até a delegacia."
            : (_p.revisita
                ? "A porta à direita retorna à praça. A casa pode esperar."
                : "Explore a casa no seu ritmo. A porta da sala leva à rua."));
    draw_text_ext(24, 648, _linha, 22, 1220);

    // Dica contextual junto ao personagem.
    if (_p.hint_t > 0 && _p.msg_t <= 0) {
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        draw_set_font(fnt_jogo_peq);
        var _x = (global.cs_x - (_rua ? global.cs_cam_x : 0)) * CS_Z;
        var _altura = 31 * CH_U;
        if (global.cs_fase == 0) _altura = 58;
        else if (global.cs_fase == 1) {
            _altura = CS_FEET - lerp(156, CS_FEET - 31 * CH_U, global.cs_pe);
        }
        var _y = max(12, (global.cs_y - _altura) * CS_Z + CS_OFF - 20);
        draw_text(_x, _y, _p.hint);
        draw_set_halign(fa_left);
    }
    draw_set_color(c_white);
    draw_set_alpha(1);
}
