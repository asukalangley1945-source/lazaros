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
#macro CS_CAMA_DIR 142     // borda direita da cama (hotspot cama x 100, w 42)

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
        msg: "", msg_t: 0, hint: "", hint_t: 0, avisos: 600,
        ajuda_mover: false, ajuda_acao: false, ajuda_salvar: false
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
        global.prologo.hint = "E ou Espaço: pular o despertar";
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
        global.cs_geladeira_t += 1;
        if (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_enter)
            || keyboard_check_pressed(vk_escape)) {
            global.cs_geladeira = false;
            global.cs_geladeira_sel = "";
            som_toca("snd_porta_fecha_2", 0, false, 0.3);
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

    // ---- despertar por juntas (~2,6 s a 60 fps; ver casa_acorda_pose) ----
    // fase 0: dorme, despertador, vira; 1: senta, esfrega o rosto; 2: levanta em dois tempos.
    // E/Espaço (depois de 20 quadros, para não pegar a tecla do menu) pula direto para a fase 3.
    if (global.cs_fase < 3) {
        if (global.cs_fase == 0 && global.cs_t == 40) som_toca("snd_clique_rattling", 0, false, 0.3);
        if (global.cs_t > 20 && casa_tecla()) { casa_acorda_fim(); casa_tempo(); return; }
        if (global.cs_fase == 0 && global.cs_t >= 70) { global.cs_fase = 1; global.cs_t = 0; }
        else if (global.cs_fase == 1 && global.cs_t >= 55) { global.cs_fase = 2; global.cs_t = 0; }
        else if (global.cs_fase == 2 && global.cs_t >= 31) casa_acorda_fim();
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
    var _andava = global.cs_moving;
    global.cs_moving = (_h != 0);
    // o primeiro passo sai no mesmo quadro em que o Lazaros começa a andar
    if (global.cs_moving && !_andava) global.cs_som = 20;
    if (global.cs_moving) _p.ajuda_mover = true;
    if (_h != 0) {
        global.cs_dir = (_h > 0) ? "right" : "left";
    } else if (variable_global_exists("inv_flashlight") && global.inv_flashlight && variable_global_exists("inv_aim_angle")) {
        global.cs_dir = (lengthdir_x(1, global.inv_aim_angle) >= 0) ? "right" : "left";
    }
    if (global.cs_moving) {
        global.cs_anim += 0.22 * _mult;
        var _max_x = (_p.cena == "rua") ? CS_RUA_FIM : CS_MAX_X;
        var _x_antes = global.cs_x;
        global.cs_x = clamp(global.cs_x + _h * 1.4 * _mult, CS_MIN_X, _max_x);
        // quarto: vindo da direita, o Lazaros para na frente da cama (sem bloquear a saída)
        if (_p.cena == "quarto" && _x_antes >= CS_CAMA_DIR && global.cs_x < CS_CAMA_DIR) global.cs_x = CS_CAMA_DIR;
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
            som_toca((_p.cena == "rua") ? "snd_passo_concreto" : "snd_passo_duro", 0, false, 0.42);
        }
    } else global.cs_som = 0;

    if (keyboard_check_pressed(ord("E"))) _p.ajuda_acao = true;
    if (keyboard_check_pressed(vk_f9)) _p.ajuda_salvar = true;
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
    global.cs_geladeira_t = 0;      // quadros desde que a porta abriu (vapor)
    som_toca("snd_porta_abre_2", 0, false, 0.3);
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
    if (global.cs_troca == 44) som_toca("snd_porta_fecha", 0, false, 0.35);   // a porta de chegada fecha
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
        if (global.prologo.cena == "quarto" || global.prologo.cena == "banheiro"
            || global.prologo.cena == "cozinha" || global.prologo.cena == "sala") {
            casa_base_propria();
        } else {
        var _parede = global.cs_parede;
        if (global.prologo.cena == "banheiro") _parede = make_color_rgb(118, 110, 88);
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

        }
        casa_detalhes_cena();
        switch (global.prologo.cena) {
            case "quarto":
                casa_quarto_chao(global.cs_luz);
                casa_draw_janela(global.cs_luz, true);
                casa_draw_mobilia();
                casa_quarto_feixe(global.cs_luz);
                break;
            case "banheiro": casa_draw_banheiro(); break;
            case "cozinha": casa_draw_cozinha(); break;
            case "corredor": casa_draw_corredor(); break;
            case "sala": casa_draw_sala(); break;
        }
        casa_draw_portas();
        casa_draw_personagem();
    }

    // Quarto e cozinha escurecem com suas cortinas fechadas; abrir a janela
    // deixa a luz entrar gradualmente.
    var _luz_janela = (global.prologo.cena == "quarto") ? global.cs_luz
                    : ((global.prologo.cena == "cozinha") ? global.cs_janela_coz : 1);
    var _esc = (1 - _luz_janela) * 0.5;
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

// Portas da casa. Cada porta é um item com porta: true em casa_itens(). O desenho tem
// batente com profundidade, folha com painéis rebaixados, veio, maçaneta com sombra, soleira,
// sombra de contato e fresta de luz do cômodo do outro lado. A folha gira na troca de cena
// (casa_porta_amp): abre na saída, fecha na chegada.
function casa_draw_portas() {
    var _itens = casa_itens();
    for (var i = 0; i < array_length(_itens); i++) {
        var _it = _itens[i];
        if (!variable_struct_exists(_it, "porta")) continue;
        var _x = variable_struct_exists(_it, "porta_x") ? _it.porta_x : _it.x;
        casa_porta_desenha(_x, _it.base, _it.nome, casa_porta_amp(_it.nome));
    }
}

// Quanto a folha está aberta (0 fechada, 1 aberta). Só durante a troca de cena.
// Quadros 1 a 25: a porta de saída (porta_<destino>) abre. A partir do quadro 26 a cena
// muda e a porta de chegada (porta_<origem>) abre no início e fecha ao fim da troca.
function casa_porta_amp(_nome) {
    var _t = global.cs_troca;
    if (_t <= 0) return 0;
    if (_t < 26 && _nome == "porta_" + global.cs_para) {
        return casa_suaviza(clamp(_t / 14, 0, 1));
    }
    if (_t >= 26 && _nome == "porta_" + global.cs_origem) {
        return 1 - casa_suaviza(clamp((_t - 26) / 18, 0, 1));
    }
    return 0;
}

function casa_suaviza(_v) {
    return _v * _v * (3 - 2 * _v);
}

// Intensidade da luz do cômodo do outro lado (0 apagado, 1 muito claro). Varia com o estado:
// o quarto segue a cortina, a cozinha segue a janela.
function casa_porta_luz_valor(_dest) {
    switch (_dest) {
        case "quarto":   return 0.25 + 0.7 * global.cs_luz;
        case "banheiro": return 0.45;
        case "cozinha":  return 0.35 + 0.45 * global.cs_janela_coz;
        case "corredor": return 0.3;
        case "sala":     return 0.18;
        case "rua":      return 0.85;
    }
    return 0.3;
}

function casa_porta_luz_cor(_dest) {
    switch (_dest) {
        case "quarto":   return make_color_rgb(226, 184, 120);
        case "banheiro": return make_color_rgb(190, 222, 234);
        case "cozinha":  return make_color_rgb(240, 176, 96);
        case "rua":      return make_color_rgb(250, 170, 90);
        case "sala":     return make_color_rgb(160, 130, 90);
    }
    return make_color_rgb(200, 170, 120);
}

// Um painel rebaixado: borda escura em cima e à esquerda, clara embaixo e à direita.
function casa_porta_painel(_x0, _y0, _x1, _y1, _cor) {
    draw_set_color(merge_color(_cor, c_black, 0.45));
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    draw_set_color(merge_color(_cor, c_black, 0.12));
    draw_rectangle(_x0 + 1, _y0 + 1, _x1 - 1, _y1 - 1, false);
    draw_set_color(merge_color(_cor, c_white, 0.16));
    draw_rectangle(_x1, _y0, _x1, _y1, false);
    draw_rectangle(_x0, _y1, _x1, _y1, false);
}

function casa_porta_desenha(_x, _base, _nome, _abre) {
    var _dest = string_delete(_nome, 1, 6);          // "porta_banheiro" -> "banheiro"
    var _rua = (_dest == "rua");
    var _lum = casa_porta_luz_valor(_dest);
    var _luz = casa_porta_luz_cor(_dest);
    var _top = _base - 62;
    var _half = _rua ? 17 : 15;
    var _e = (_rua ? 2 : 0);                          // a porta da rua é mais pesada

    // sombra projetada na parede (para a esquerda, oposta à janela) e de contato no piso
    draw_set_color(c_black);
    draw_set_alpha(0.22);
    draw_triangle(_x - _half, _top, _x - _half, _base, _x - _half - 10, _base, false);
    draw_set_alpha(0.38);
    draw_rectangle(_x - _half - 4, _base + 1, _x + _half + 4, _base + 4, false);
    draw_set_alpha(1);

    // batente com profundidade: quina clara à esquerda, lateral escura à direita
    draw_set_color(global.cs_tinta);
    draw_rectangle(_x - _half - 3 - _e, _top - 4, _x + _half + 3, _base, false);
    draw_set_color(make_color_rgb(118, 92, 62));
    draw_rectangle(_x - _half - 3 - _e, _top - 4, _x - _half - 2 - _e, _base, false);
    draw_rectangle(_x - _half - 3 - _e, _top - 4, _x + _half + 3, _top - 3, false);
    draw_set_color(make_color_rgb(44, 32, 24));
    draw_rectangle(_x + _half + 2, _top - 4, _x + _half + 3, _base, false);

    // vão: escuro quando fechado; quando abre, mostra a luz do outro lado
    draw_set_color(make_color_rgb(20, 16, 14));
    draw_rectangle(_x - _half, _top, _x + _half, _base - 1, false);

    // folha: dobradiça à esquerda, borda livre à direita; a largura encolhe ao girar
    var _lw = floor((2 * _half - 2) * (1 - _abre * 0.82));
    var _lx0 = _x - _half + 1;
    var _lx1 = _lx0 + _lw;
    var _folha = _rua ? make_color_rgb(46, 62, 58) : make_color_rgb(116, 88, 56);
    if (_abre > 0.02) {
        // luz do outro lado no vão aberto
        gpu_set_blendmode(bm_add);
        draw_set_color(_luz);
        draw_set_alpha(_abre * (0.35 + 0.55 * _lum));
        draw_rectangle(_lx1, _top, _x + _half, _base - 1, false);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
    }
    draw_set_color(_folha);
    draw_rectangle(_lx0, _top, _lx1, _base - 1, false);

    if (_lw > 6) {
        // painéis rebaixados (superior e inferior)
        casa_porta_painel(_lx0 + 3, _top + 6, _lx1 - 3, _top + 26, _folha);
        casa_porta_painel(_lx0 + 3, _top + 32, _lx1 - 3, _base - 10, _folha);
        // veio da madeira: três traços finos e irregulares (padrão fixo, sem random)
        draw_set_color(merge_color(_folha, c_black, 0.3));
        draw_set_alpha(0.5);
        draw_line(_lx0 + 2, _top + 14, _lx1 - 4, _top + 12);
        draw_line(_lx0 + 2, _top + 44, _lx1 - 5, _top + 46);
        draw_line(_lx0 + 3, _top + 52, _lx1 - 4, _top + 51);
        draw_set_alpha(1);
        // dobradiças
        draw_set_color(global.cs_tinta);
        draw_rectangle(_lx0, _top + 10, _lx0 + 1, _top + 14, false);
        draw_rectangle(_lx0, _base - 22, _lx0 + 1, _base - 18, false);
        // maçaneta de metal com sombra e rosetas
        var _hx = _lx1 - 4;
        var _hy = _top + 33;
        draw_set_color(c_black);
        draw_set_alpha(0.35);
        draw_rectangle(_hx - 1, _hy + 2, _hx + 3, _hy + 4, false);
        draw_set_alpha(1);
        draw_set_color(global.cs_metal);
        draw_rectangle(_hx - 1, _hy, _hx + 2, _hy + 3, false);
        draw_set_color(make_color_rgb(226, 214, 170));
        draw_rectangle(_hx - 1, _hy, _hx, _hy, false);
        if (_rua) {
            // porta da rua: fechadura, olho mágico e corrente
            draw_set_color(global.cs_metal);
            draw_rectangle(_hx - 3, _hy + 6, _hx + 3, _hy + 11, false);
            draw_set_color(global.cs_tinta);
            draw_rectangle(_hx, _hy + 7, _hx, _hy + 9, false);
            var _mx = floor((_lx0 + _lx1) / 2);
            draw_set_color(c_black);
            draw_ellipse(_mx - 2, _top + 20, _mx + 2, _top + 25, false);
            draw_set_color(make_color_rgb(226, 190, 120));
            draw_rectangle(_mx - 1, _top + 21, _mx, _top + 22, false);
            draw_set_color(make_color_rgb(120, 112, 100));
            for (var _c = 0; _c < 5; _c++) draw_rectangle(_lx0 + 3 + _c * 2, _top + 30 + _c, _lx0 + 4 + _c * 2, _top + 31 + _c, false);
            draw_set_color(make_color_rgb(104, 96, 84));
            draw_rectangle(_lx0 + 3, _base - 9, _lx1 - 3, _base - 7, false);   // placa de chute
        }
    }

    // fresta de luz: por baixo (porta fechada) e pela borda livre (dos dois lados quando abre)
    gpu_set_blendmode(bm_add);
    draw_set_color(_luz);
    draw_set_alpha(0.55 * _lum * (1 - _abre * 0.5));
    draw_rectangle(_x - _half + 2, _base - 2, _x + _half - 2, _base - 1, false);
    draw_set_alpha(0.7 * _lum);
    draw_rectangle(_lx1, _top + 2, _lx1, _base - 3, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);

    // soleira: uma faixa de madeira clara, com a quina iluminada
    draw_set_color(make_color_rgb(150, 124, 92));
    draw_rectangle(_x - _half - 3 - _e, _base, _x + _half + 3, _base + 2, false);
    draw_set_color(make_color_rgb(186, 158, 118));
    draw_rectangle(_x - _half - 3 - _e, _base, _x + _half + 3, _base, false);
    draw_set_color(c_white);
    draw_set_alpha(1);
}


// Pequenas marcas feitas em pixel-art autoral; cada uma acompanha um elemento visível.
function casa_detalhes_cena() {
    var _pal = global.cs_artpal;
    var _v = casa_variante();

    switch (global.prologo.cena) {
        case "quarto":
            break;   // o quarto é desenhado em casa_quarto_base / casa_draw_mobilia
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
    }
}


// Banheira de louça vista de frente. (x, y) é o canto superior esquerdo do aro.
function casa_draw_banheira(_x, _y) {
    draw_set_color(make_color_rgb(40, 38, 34));
    draw_rectangle(_x - 2, _y - 2, _x + 94, _y + 34, false);        // contorno
    draw_set_color(make_color_rgb(206, 200, 184));
    draw_rectangle(_x, _y, _x + 92, _y + 4, false);                 // aro (luz no topo)
    draw_set_color(make_color_rgb(160, 154, 140));
    draw_rectangle(_x, _y + 5, _x + 92, _y + 7, false);
    draw_set_color(make_color_rgb(128, 124, 114));
    draw_rectangle(_x + 2, _y + 8, _x + 90, _y + 32, false);        // corpo
    draw_set_color(make_color_rgb(98, 112, 108));
    draw_rectangle(_x + 4, _y + 10, _x + 88, _y + 14, false);       // água parada
    draw_set_color(make_color_rgb(70, 66, 60));
    draw_rectangle(_x + 2, _y + 26, _x + 90, _y + 32, false);       // sombra da base
    draw_set_color(global.cs_metal);
    draw_rectangle(_x + 78, _y + 4, _x + 82, _y + 10, false);       // torneira
    draw_set_color(global.cs_tinta);
    draw_rectangle(_x + 6, _y + 34, _x + 10, _y + 38, false);       // pés
    draw_rectangle(_x + 82, _y + 34, _x + 86, _y + 38, false);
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


function casa_rua_ret(_x0, _y0, _x1, _y1, _cor) {
    draw_set_color(_cor);
    draw_rectangle(_x0 - global.cs_cam_x, _y0, _x1 - global.cs_cam_x, _y1, false);
}

// a janela: a manhã entrando pelo chão
function casa_draw_janela(_aberta, _fria = false) {
    var _l = _aberta;
    var _wx = 294, _wy = 56, _ww = 44, _wh = 58;

    draw_set_color(global.cs_mad2);
    draw_rectangle(_wx - 4, _wy - 4, _wx + _ww + 4, _wy + _wh + 4, false);
    // lá fora: o céu clareia, a rua é uma silhueta
    // manhã fria no quarto (azulado); a cozinha mantém o céu quente
    var _ceu = _fria ? make_color_rgb(140 + 70 * _l, 160 + 72 * _l, 172 + 72 * _l)
                     : make_color_rgb(150 + 92 * _l, 152 + 88 * _l, 146 + 60 * _l);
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

// Relevo de móvel: faixa clara no topo (a luz pega a quina) e sombra na base
// (o móvel assenta no chão). Deixa o objeto legível sem acender a cena.
function casa_relevo(_x0, _y0, _x1, _y1) {
    draw_set_color(global.cs_tec2);
    draw_set_alpha(0.22);
    draw_rectangle(_x0, _y0, _x1, _y0 + 1, false);
    draw_set_color(c_black);
    draw_set_alpha(0.3);
    draw_rectangle(_x0, _y1 - 2, _x1, _y1, false);
    draw_set_alpha(1);
}

// ---------- quarto (prólogo) ----------
// Manhã fria entrando pela janela contra a casa; o cômodo é frio e quase sem
// cor, e a madeira quente fica só no chão e nos móveis. Todas as coordenadas
// são da arte 426x240; os hotspots de casa_itens() não mudam.

// Parede, teto, rodapé e tábuas do chão.
function casa_quarto_base() {
    // teto e sanca
    draw_set_color(make_color_rgb(50, 54, 52));
    draw_rectangle(0, 0, CS_W - 1, 22, false);
    draw_set_color(make_color_rgb(72, 76, 70));
    draw_rectangle(0, 23, CS_W - 1, 25, false);

    // papel de parede: listras verticais e um motivo pequeno
    draw_set_color(make_color_rgb(90, 98, 92));
    draw_rectangle(0, 26, CS_W - 1, 186, false);
    draw_set_color(make_color_rgb(80, 88, 82));
    for (var _x = 0; _x < CS_W; _x += 12) draw_rectangle(_x, 26, _x + 1, 186, false);
    draw_set_color(make_color_rgb(106, 114, 106));
    for (var _y = 34; _y < 180; _y += 24) {
        for (var _dx = 6; _dx < CS_W; _dx += 12) draw_rectangle(_dx, _y, _dx + 1, _y + 1, false);
    }

    // manchas de umidade no canto do teto
    draw_set_color(make_color_rgb(58, 66, 60));
    draw_set_alpha(0.35);
    draw_ellipse(28, 30, 84, 58, false);
    draw_ellipse(70, 44, 112, 70, false);
    draw_set_alpha(0.25);
    draw_ellipse(14, 60, 40, 74, false);
    draw_set_alpha(1);

    // rodapé de madeira escura com a quina clara
    draw_set_color(make_color_rgb(70, 56, 40));
    draw_rectangle(0, 180, CS_W - 1, 193, false);
    draw_set_color(make_color_rgb(110, 92, 70));
    draw_rectangle(0, 180, CS_W - 1, 181, false);
    draw_set_color(make_color_rgb(40, 34, 28));
    draw_rectangle(0, 192, CS_W - 1, 193, false);

    // tábuas do chão: tons alternados, juntas e veio
    for (var _bx = 0; _bx < CS_W; _bx += 28) {
        var _tom = ((_bx / 28) mod 2 == 0) ? make_color_rgb(104, 74, 46) : make_color_rgb(94, 66, 40);
        draw_set_color(_tom);
        draw_rectangle(_bx, 194, _bx + 27, CS_H - 1, false);
        draw_set_color(make_color_rgb(60, 42, 26));
        draw_rectangle(_bx + 27, 194, _bx + 27, CS_H - 1, false);
        draw_set_color(make_color_rgb(84, 58, 36));
        for (var _k = 0; _k < 3; _k++) {
            var _gy = 200 + ((_bx * 7 + _k * 13) mod 30);
            draw_rectangle(_bx + 4 + _k * 3, _gy, _bx + 16 + _k * 3, _gy, false);
        }
    }
    // junta transversal, escalonada (tábuas de comprimentos diferentes)
    draw_set_color(make_color_rgb(60, 42, 26));
    for (var _jx = 14; _jx < CS_W; _jx += 56) draw_rectangle(_jx, 216, _jx, CS_H - 1, false);
    draw_set_alpha(1);
}

// Tapete e sombras no chão (antes da mobília, para ficarem por baixo dela).
function casa_quarto_chao(_l) {
    draw_set_color(make_color_rgb(112, 58, 44));
    draw_ellipse(118, 208, 300, 236, false);
    draw_set_color(make_color_rgb(136, 74, 54));
    draw_ellipse(130, 211, 288, 233, false);
    draw_set_color(make_color_rgb(100, 52, 40));
    draw_ellipse(150, 215, 268, 229, false);
    draw_set_color(make_color_rgb(140, 84, 60));
    draw_rectangle(162, 221, 256, 222, false);

    // sombras projetadas para a esquerda (a janela fica à direita); ficam mais
    // fortes quando a luz da manhã entra
    draw_set_color(make_color_rgb(18, 14, 12));
    draw_set_alpha(0.10 + 0.16 * _l);
    draw_triangle(58, 194, 146, 194, 30, 212, false);
    draw_triangle(146, 194, 118, 212, 30, 212, false);
    draw_triangle(274, 194, 296, 194, 234, 214, false);
    draw_triangle(296, 194, 256, 214, 234, 214, false);
    draw_triangle(226, 194, 252, 194, 210, 206, false);
    draw_triangle(252, 194, 234, 206, 210, 206, false);
    draw_triangle(152, 194, 190, 194, 130, 208, false);
    draw_triangle(190, 194, 150, 208, 130, 208, false);
    // sombra de contato sob cada peça (com ou sem luz)
    draw_set_alpha(0.30);
    draw_rectangle(56, 192, 148, 195, false);
    draw_rectangle(272, 192, 298, 195, false);
    draw_rectangle(224, 192, 254, 195, false);
    draw_rectangle(150, 192, 192, 195, false);
    draw_set_alpha(1);
}

// Mobília e objetos. Os hotspots (cama 100, livro 171, relógio 216, marca 235,
// foto 258, guarda-roupa 285) continuam nas mesmas posições.
function casa_draw_mobilia() {
    var _v = casa_variante();

    // ---- cama desfeita ----
    draw_set_color(make_color_rgb(84, 58, 36));
    draw_rectangle(56, 146, 62, 194, false);            // cabeceira
    draw_set_color(make_color_rgb(112, 80, 50));
    draw_rectangle(56, 146, 57, 194, false);            // quina iluminada
    draw_set_color(make_color_rgb(76, 52, 32));
    draw_rectangle(58, 184, 146, 194, false);           // estrado
    draw_set_color(make_color_rgb(84, 58, 36));
    draw_rectangle(142, 168, 148, 194, false);          // pé do lado do rodapé
    draw_set_color(make_color_rgb(198, 196, 186));
    draw_rectangle(62, 170, 146, 184, false);           // colchão com lençol frio
    draw_set_color(make_color_rgb(226, 224, 214));
    draw_rectangle(62, 170, 146, 171, false);           // borda alta
    draw_set_color(make_color_rgb(168, 166, 156));      // lençol amassado
    draw_line(70, 178, 80, 174);
    draw_line(98, 181, 112, 175);
    draw_line(120, 180, 128, 176);
    draw_line(84, 183, 92, 181);
    draw_set_color(make_color_rgb(226, 222, 210));      // travesseiro
    draw_ellipse(66, 160, 94, 172, false);
    draw_set_color(make_color_rgb(186, 182, 170));
    draw_rectangle(86, 164, 94, 171, false);
    draw_set_color(make_color_rgb(150, 146, 136));
    draw_line(72, 168, 78, 166);
    draw_set_color(make_color_rgb(88, 102, 118));       // cobertor jogado para o lado
    draw_rectangle(96, 164, 140, 183, false);
    draw_set_color(make_color_rgb(116, 130, 146));
    draw_rectangle(96, 164, 140, 165, false);
    draw_line(104, 168, 118, 176);
    draw_line(124, 172, 138, 166);
    draw_set_color(make_color_rgb(70, 82, 96));         // ponta caindo da cama
    draw_rectangle(132, 184, 140, 190, false);
    draw_rectangle(134, 190, 138, 193, false);

    // ---- criado-mudo: livro aberto, relógio, copo d'água ----
    draw_set_color(make_color_rgb(104, 74, 44));
    draw_rectangle(152, 158, 190, 194, false);
    draw_set_color(make_color_rgb(128, 94, 60));
    draw_rectangle(152, 152, 190, 158, false);          // tampo
    draw_set_color(make_color_rgb(150, 114, 74));
    draw_rectangle(152, 152, 190, 152, false);          // aresta iluminada
    draw_set_color(make_color_rgb(70, 50, 30));
    draw_rectangle(152, 170, 190, 170, false);          // gaveta
    draw_set_color(global.cs_metal);
    draw_rectangle(170, 174, 172, 176, false);          // puxador
    draw_set_color(make_color_rgb(226, 220, 204));      // livro aberto
    draw_rectangle(158, 143, 169, 151, false);
    draw_set_color(make_color_rgb(212, 204, 186));
    draw_rectangle(171, 143, 182, 151, false);
    draw_set_color(make_color_rgb(70, 60, 50));
    draw_rectangle(170, 143, 171, 151, false);          // lombada
    draw_set_color(make_color_rgb(36, 34, 30));
    draw_rectangle(161, 146, 167, 146, false);
    draw_rectangle(161, 149, 167, 149, false);
    draw_rectangle(174, 146, 180, 146, false);
    draw_set_color(global.cs_metal);                    // despertador
    draw_rectangle(185, 142, 190, 151, false);
    draw_set_color(make_color_rgb(226, 220, 200));
    draw_rectangle(186, 143, 189, 150, false);
    draw_set_color(global.cs_tinta);
    draw_rectangle(187, 144, 188, 145, false);
    draw_set_color(make_color_rgb(150, 182, 196));      // copo d'água
    draw_rectangle(152, 141, 156, 151, false);
    draw_set_color(make_color_rgb(104, 140, 160));
    draw_rectangle(152, 147, 156, 151, false);
    draw_set_color(make_color_rgb(226, 240, 244));
    draw_rectangle(153, 142, 153, 146, false);

    // ---- relógio de parede (hotspot "relogio") ----
    casa_rows(global.cs_rel, global.cs_rel_pal, 210, 74);

    // ---- marca da moldura retirada: a parede ali é mais clara ----
    draw_set_color(make_color_rgb(150, 162, 152));
    draw_set_alpha(0.28);
    draw_rectangle(226, 70, 243, 88, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(40, 40, 36));
    draw_rectangle(246, 78, 246, 79, false);            // pregos
    draw_rectangle(264, 78, 264, 79, false);
    if (_v == 2) {
        draw_rectangle(230, 72, 230, 73, false);
        draw_rectangle(242, 72, 242, 73, false);
    }

    // ---- fotografia do rio (o quadro muda de lugar por loop) ----
    var _fx = (_v == 2) ? 250 : 244;
    var _fy = (_v == 1) ? 88 : 82;
    draw_set_color(make_color_rgb(72, 52, 32));
    draw_rectangle(_fx - 1, _fy - 1, _fx + 22, _fy + 24, false);    // moldura
    draw_set_color(make_color_rgb(226, 220, 204));
    draw_rectangle(_fx + 1, _fy + 1, _fx + 20, _fy + 22, false);    // passe-partout
    draw_set_color(make_color_rgb(150, 176, 190));
    draw_rectangle(_fx + 3, _fy + 3, _fx + 18, _fy + 10, false);    // céu
    draw_set_color(make_color_rgb(84, 104, 110));
    draw_rectangle(_fx + 3, _fy + 11, _fx + 18, _fy + 14, false);   // rio
    draw_set_color(make_color_rgb(64, 78, 60));
    draw_rectangle(_fx + 3, _fy + 15, _fx + 18, _fy + 20, false);   // margem
    draw_set_color(make_color_rgb(40, 40, 36));
    draw_rectangle(_fx + 9, _fy + 12, _fx + 10, _fy + 14, false);   // duas pessoas ao longe
    draw_rectangle(_fx + 12, _fy + 12, _fx + 13, _fy + 14, false);

    // ---- guarda-roupa com a farda (36 px de largura, duas portas) ----
    draw_set_color(make_color_rgb(104, 76, 46));
    draw_rectangle(262, 122, 302, 126, false);          // cornija
    draw_set_color(make_color_rgb(86, 62, 38));
    draw_rectangle(264, 126, 300, 193, false);
    draw_set_color(make_color_rgb(110, 84, 54));
    draw_rectangle(264, 126, 265, 193, false);          // quina iluminada
    draw_set_color(make_color_rgb(100, 72, 44));
    draw_rectangle(267, 130, 280, 190, false);          // painéis da porta esquerda
    draw_rectangle(286, 130, 297, 190, false);          // painéis da porta direita
    draw_set_color(make_color_rgb(66, 46, 28));
    draw_rectangle(282, 126, 283, 193, false);          // junta das portas
    draw_set_color(global.cs_metal);
    draw_rectangle(279, 156, 280, 160, false);          // puxadores
    draw_rectangle(285, 156, 286, 160, false);
    draw_set_color(make_color_rgb(40, 32, 22));
    draw_rectangle(264, 192, 300, 193, false);

    // ---- cadeira com a roupa de ontem ----
    draw_set_color(make_color_rgb(116, 82, 50));
    draw_rectangle(226, 170, 252, 176, false);          // assento
    draw_set_color(make_color_rgb(92, 62, 38));
    draw_rectangle(227, 176, 229, 194, false);          // pernas
    draw_rectangle(249, 176, 251, 194, false);
    draw_rectangle(226, 146, 228, 170, false);          // encosto
    draw_rectangle(250, 146, 252, 170, false);
    draw_rectangle(226, 146, 252, 149, false);
    draw_set_color(make_color_rgb(58, 66, 62));
    draw_rectangle(231, 170, 247, 171, false);          // sombra da roupa no assento
    draw_set_color(make_color_rgb(74, 84, 80));         // camisola cinza-verde no encosto
    draw_rectangle(229, 138, 249, 158, false);
    draw_rectangle(226, 156, 230, 174, false);          // manga caindo
    draw_set_color(make_color_rgb(98, 110, 104));
    draw_line(234, 142, 240, 152);
    draw_line(240, 144, 246, 150);

    // ---- sapatos largados no chão ----
    casa_sapato(204, 211, make_color_rgb(58, 42, 30));
    casa_sapato(222, 213, make_color_rgb(44, 34, 26));
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// Luz da manhã: entra pela janela em diagonal, pousa no chão e na cama. Sem
// cortina aberta (cs_luz 0) o feixe some; a penumbra do canto oposto fica
// sempre, para o quarto escuro não virar preto chapado.
function casa_quarto_feixe(_l) {
    // penumbra do canto da esquerda: camadas finas e pouco opacas
    draw_set_color(make_color_rgb(20, 26, 30));
    for (var _i = 0; _i < 6; _i++) {
        draw_set_alpha(0.07);
        draw_rectangle(0, 26, 70 - _i * 12, CS_H - 1, false);
    }
    draw_set_alpha(1);

    if (_l > 0.01) {
        gpu_set_blendmode(bm_add);
        draw_set_color(make_color_rgb(120, 158, 184));
        draw_set_alpha(0.10 * _l);
        draw_triangle(296, 118, 338, 118, 130, 196, false);
        draw_triangle(296, 118, 130, 196, 66, 196, false);
        draw_set_color(make_color_rgb(170, 200, 218));
        draw_set_alpha(0.07 * _l);
        draw_triangle(306, 118, 328, 118, 170, 196, false);
        // poça no chão e na cama onde o feixe pousa
        draw_set_color(make_color_rgb(150, 186, 206));
        draw_set_alpha(0.12 * _l);
        draw_ellipse(72, 200, 142, 216, false);
        draw_set_alpha(0.16 * _l);
        draw_ellipse(92, 171, 140, 181, false);
        gpu_set_blendmode(bm_normal);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}


// O Lazaros usa o mesmo desenho animado da delegacia; antes de se vestir, usa pijama.
function casa_draw_personagem() {
    var _x = floor(global.cs_x - ((global.prologo.cena == "rua") ? global.cs_cam_x : 0));
    var _flip = (global.cs_dir == "left");
    var _feet = global.cs_y;

    if (global.cs_fase < 3) {
        casa_acorda_desenha(casa_acorda_T());
        return;
    }

    var _poses = ["passoA", "meio", "passoB", "meio"];
    var _pose = global.cs_moving ? _poses[floor(global.cs_anim) mod 4] : "parado";
    if (!global.prologo.vestido) {
        casa_personagem_pijama(_x, _feet, _pose, _flip);
        return;
    }

    if (!variable_global_exists("noir_pal_luz_laz")) {
        global.noir_pal_luz_laz = noir_pal_luz(global.ch_pal_laz);
    }
    var _resp = (!global.cs_moving && sin(current_time / 900) > 0.2) ? 1 : 0;
    station_char(_x, global.ch_body_laz, global.ch_pal_laz, _pose, _flip, _feet, _resp,
        (current_time mod 3300) < 120, global.noir_pal_luz_laz, 0.16,
        asset_get_index("spr_lazaros_lateral_body"), undefined, 0.6);
    luz_lanterna_braco(_x, _feet, _flip, CH_U);
}

function casa_personagem_pijama(_x, _feet, _pose, _flip) {
    var _idle = (!global.cs_moving && sin(current_time / 900) > 0.2) ? 1 : 0;
    var _pisca = (current_time mod 3300) < 120;
    if (!variable_global_exists("noir_pal_luz_laz")) {
        global.noir_pal_luz_laz = noir_pal_luz(global.ch_pal_laz);
    }
    if (!variable_global_exists("noir_pal_luz_pijama")) {
        global.noir_pal_luz_pijama = noir_pal_luz(global.cs_pal_pijama);
    }
    station_char(_x, global.cs_pijama_body, global.cs_pal_pijama, _pose, _flip, _feet, _idle,
        _pisca, global.noir_pal_luz_pijama, 0.16,
        asset_get_index("spr_lazaros_pijama_lateral_body"), global.cs_pijama_legs[$ _pose], 0.6);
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
    // Interior da geladeira desenhado na própria surface (426x240), sem sprite chapado.
    // As caixas de clique de casa_geladeira_item_em() continuam batendo com os itens:
    // geleia, marmita, leite, pão, verduras, mostarda, vinho e azeite.
    draw_clear_alpha(c_black, 1);
    draw_set_alpha(1);
    casa_geladeira_cozinha();
    casa_geladeira_corpo();
    casa_geladeira_itens();
    casa_geladeira_porta();
    casa_geladeira_luz();
    casa_geladeira_vapor();
    if (global.cs_geladeira_sel != "") casa_geladeira_realce();
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// Cozinha à esquerda da geladeira: parede ocre e ladrilho, com a luz fria da geladeira no piso.
function casa_geladeira_cozinha() {
    draw_set_color(make_color_rgb(150, 118, 78));
    draw_rectangle(0, 0, 54, 176, false);
    draw_set_color(make_color_rgb(136, 106, 70));
    for (var _wx = 0; _wx < 54; _wx += 36) draw_rectangle(_wx, 0, _wx, 176, false);
    draw_set_color(make_color_rgb(80, 60, 40));
    draw_rectangle(0, 174, 54, 177, false);
    for (var _cy = 0; _cy < 4; _cy++) {
        for (var _cx = 0; _cx < 4; _cx++) {
            draw_set_color(((_cx + _cy) mod 2) ? make_color_rgb(116, 86, 58) : make_color_rgb(102, 74, 50));
            draw_rectangle(_cx * 16, 178 + _cy * 16, _cx * 16 + 15, 193 + _cy * 16, false);
        }
    }
    draw_set_color(make_color_rgb(200, 184, 150));
    draw_rectangle(0, 178, 54, 178, false);
}

// Corpo da geladeira: carcaça metálica, gaxeta de borracha, freezer com gelo, prateleiras de vidro e gaveta.
function casa_geladeira_corpo() {
    draw_set_color(make_color_rgb(178, 186, 188));
    draw_rectangle(56, 14, 362, 228, false);
    draw_set_color(make_color_rgb(226, 232, 232));
    draw_rectangle(56, 14, 362, 15, false);
    // gaxeta de borracha ao redor da abertura (ranhuras)
    draw_set_color(make_color_rgb(48, 54, 56));
    draw_rectangle(60, 18, 358, 224, false);
    draw_set_color(make_color_rgb(72, 80, 84));
    for (var _g = 0; _g < 3; _g++) draw_rectangle(60 + _g, 18 + _g, 358 - _g, 18 + _g, false);
    // fundo interior: branco-frio, com faixas verticais suaves
    draw_set_color(make_color_rgb(204, 218, 222));
    draw_rectangle(66, 22, 354, 220, false);
    draw_set_color(make_color_rgb(192, 208, 214));
    for (var _fx = 66; _fx < 354; _fx += 24) draw_rectangle(_fx, 50, _fx, 220, false);
    // freezer no alto: gelo acumulado nas bordas e pingos
    draw_set_color(make_color_rgb(196, 216, 226));
    draw_rectangle(66, 22, 354, 46, false);
    draw_set_color(make_color_rgb(236, 246, 250));
    draw_ellipse(66, 22, 116, 36, false);
    draw_ellipse(300, 22, 354, 38, false);
    draw_ellipse(150, 22, 176, 28, false);
    draw_set_color(make_color_rgb(214, 232, 240));
    for (var _ic = 0; _ic < 6; _ic++) {
        var _ix = 74 + _ic * 7;
        draw_rectangle(_ix, 36, _ix + 1, 36 + (_ic mod 3) * 3 + 2, false);
    }
    draw_set_color(make_color_rgb(150, 170, 180));
    draw_rectangle(66, 46, 354, 48, false);                                   // divisória do freezer
    // prateleiras de vidro (linha clara em cima, reflexo embaixo)
    for (var _sh = 0; _sh < 2; _sh++) {
        var _y = (_sh == 0) ? 94 : 152;
        draw_set_color(make_color_rgb(168, 202, 214));
        draw_rectangle(66, _y, 354, _y + 2, false);
        draw_set_color(make_color_rgb(236, 248, 252));
        draw_rectangle(66, _y, 354, _y, false);
        draw_set_alpha(0.35);
        draw_set_color(make_color_rgb(200, 232, 240));
        draw_rectangle(66, _y + 3, 354, _y + 6, false);
        draw_set_alpha(1);
    }
    // gaveta de legumes
    draw_set_color(make_color_rgb(150, 160, 164));
    draw_rectangle(124, 164, 346, 212, false);
    draw_set_color(make_color_rgb(132, 142, 146));
    draw_rectangle(128, 168, 342, 208, false);
    draw_set_color(make_color_rgb(172, 182, 186));
    draw_rectangle(128, 168, 342, 169, false);
    draw_set_color(make_color_rgb(76, 84, 88));
    draw_rectangle(228, 184, 240, 187, false);                                // puxador da gaveta
    draw_set_color(make_color_rgb(84, 90, 92));
    draw_rectangle(56, 224, 362, 228, false);
}

// Itens. Cada um fica dentro da caixa de clique que já existia; os sem caixa são só cenário.
function casa_geladeira_itens() {
    // geleia (caixa 116..156, 54..92): pote de vidro com tampa metálica e rótulo branco
    draw_set_color(make_color_rgb(110, 26, 50));
    draw_rectangle(120, 66, 152, 92, false);
    draw_set_color(make_color_rgb(150, 44, 70));
    draw_rectangle(121, 67, 123, 91, false);
    draw_set_color(make_color_rgb(196, 170, 90));
    draw_rectangle(122, 60, 150, 66, false);
    draw_set_color(make_color_rgb(236, 230, 214));
    draw_rectangle(124, 74, 148, 84, false);
    draw_set_color(make_color_rgb(120, 70, 70));
    draw_rectangle(126, 78, 146, 79, false);

    // marmita (caixa 207..289, 64..94): pote plástico translúcido com arroz e feijão
    draw_set_color(make_color_rgb(216, 226, 232));
    draw_rectangle(210, 74, 286, 94, false);
    draw_set_color(make_color_rgb(226, 170, 96));
    draw_rectangle(212, 82, 284, 92, false);
    draw_set_color(make_color_rgb(136, 84, 52));
    draw_rectangle(214, 86, 246, 91, false);
    draw_set_color(make_color_rgb(238, 244, 246));
    draw_rectangle(210, 74, 286, 76, false);
    draw_set_color(make_color_rgb(186, 200, 206));
    draw_rectangle(210, 93, 286, 94, false);

    // pote de feijão de ontem (sem caixa): tampa com etiqueta já riscada
    draw_set_color(make_color_rgb(236, 234, 224));
    draw_rectangle(298, 70, 338, 94, false);
    draw_set_color(make_color_rgb(72, 70, 66));
    draw_rectangle(298, 68, 338, 71, false);
    draw_set_color(make_color_rgb(84, 48, 38));
    draw_rectangle(302, 74, 334, 79, false);
    draw_set_color(make_color_rgb(226, 212, 190));
    draw_rectangle(318, 82, 330, 88, false);
    draw_set_color(make_color_rgb(120, 110, 100));
    draw_rectangle(320, 85, 328, 85, false);

    // leite (caixa 113..161, 101..153): caixa de cartão com o topo azul
    draw_set_color(make_color_rgb(238, 240, 238));
    draw_rectangle(118, 110, 156, 152, false);
    draw_set_color(make_color_rgb(70, 120, 170));
    draw_rectangle(118, 108, 156, 114, false);
    draw_set_color(make_color_rgb(84, 136, 190));
    draw_rectangle(118, 128, 156, 132, false);
    draw_set_color(make_color_rgb(190, 196, 198));
    draw_rectangle(156, 110, 156, 152, false);

    // queijo (sem caixa): cunha amarela com furos
    draw_set_color(make_color_rgb(232, 196, 96));
    draw_triangle(170, 152, 200, 152, 200, 138, false);
    draw_set_color(make_color_rgb(200, 164, 70));
    draw_rectangle(186, 144, 188, 146, false);
    draw_rectangle(192, 148, 194, 150, false);

    // pão (caixa 224..299, 128..152): pedaço no prato com a casca e o corte
    draw_set_color(make_color_rgb(226, 222, 210));
    draw_ellipse(222, 146, 300, 156, false);
    draw_set_color(make_color_rgb(176, 120, 60));
    draw_rectangle(232, 132, 290, 148, false);
    draw_set_color(make_color_rgb(204, 150, 84));
    draw_rectangle(232, 132, 290, 134, false);
    draw_set_color(make_color_rgb(120, 78, 40));
    draw_rectangle(244, 136, 278, 136, false);

    // ovos (sem caixa): bandeja de papelão com seis ovos
    draw_set_color(make_color_rgb(186, 188, 186));
    draw_rectangle(306, 146, 352, 152, false);
    draw_set_color(make_color_rgb(236, 230, 216));
    for (var _o = 0; _o < 6; _o++) {
        var _ox = 308 + _o * 7;
        draw_ellipse(_ox, 138, _ox + 6, 150, false);
    }

    // verduras (caixa 137..207, 179..203): folhas e cenoura na gaveta
    draw_set_color(make_color_rgb(70, 120, 66));
    draw_ellipse(136, 180, 174, 202, false);
    draw_set_color(make_color_rgb(98, 146, 80));
    draw_ellipse(160, 178, 200, 200, false);
    draw_set_color(make_color_rgb(186, 84, 40));
    draw_line(146, 196, 190, 190);
    draw_set_color(make_color_rgb(214, 124, 56));
    draw_line(146, 195, 190, 189);

    // algo esquecido no fundo, à esquerda (sem caixa): lata estufada, tampa inchada, crosta amarelada
    draw_set_color(make_color_rgb(150, 150, 124));
    draw_ellipse(72, 182, 108, 212, false);
    draw_set_color(make_color_rgb(176, 176, 150));
    draw_ellipse(74, 178, 106, 188, false);
    draw_set_color(make_color_rgb(186, 170, 84));
    draw_rectangle(80, 196, 100, 202, false);
    draw_set_color(make_color_rgb(112, 112, 96));
    draw_rectangle(72, 206, 108, 207, false);
}

// Porta aberta: folha com profundidade, gaxeta, prateleiras na porta com garrafas e potes.
function casa_geladeira_porta() {
    // espessura da folha (lateral escura) e a folha
    draw_set_color(make_color_rgb(70, 78, 82));
    draw_rectangle(358, 14, 364, 228, false);
    draw_set_color(make_color_rgb(220, 226, 228));
    draw_rectangle(364, 14, 424, 228, false);
    draw_set_color(make_color_rgb(236, 242, 244));
    draw_rectangle(364, 14, 424, 15, false);
    // gaxeta da porta (borracha com ranhuras)
    draw_set_color(make_color_rgb(54, 60, 62));
    draw_rectangle(362, 18, 366, 224, false);
    draw_set_color(make_color_rgb(84, 92, 96));
    for (var _gy = 24; _gy < 224; _gy += 10) draw_rectangle(362, _gy, 366, _gy, false);
    // prateleiras da porta (vidro)
    for (var _dy = 0; _dy < 3; _dy++) {
        var _py = (_dy == 0) ? 86 : ((_dy == 1) ? 132 : 206);
        draw_set_color(make_color_rgb(168, 202, 214));
        draw_rectangle(370, _py, 420, _py + 2, false);
        draw_set_alpha(0.35);
        draw_set_color(make_color_rgb(200, 232, 240));
        draw_rectangle(370, _py + 3, 420, _py + 5, false);
        draw_set_alpha(1);
    }
    // pote de maionese (sem caixa) na prateleira do meio
    draw_set_color(make_color_rgb(236, 226, 190));
    draw_rectangle(374, 110, 398, 132, false);
    draw_set_color(make_color_rgb(200, 60, 50));
    draw_rectangle(374, 106, 398, 110, false);
    // mostarda (caixa 360..392, 64..84): vidro pequeno com tampa amarela
    draw_set_color(make_color_rgb(200, 150, 50));
    draw_rectangle(372, 66, 388, 86, false);
    draw_set_color(make_color_rgb(236, 206, 90));
    draw_rectangle(372, 64, 388, 67, false);
    draw_set_color(make_color_rgb(226, 190, 70));
    draw_rectangle(374, 72, 376, 84, false);
    // vinho (caixa 391..416, 33..83): garrafa escura com gargalo
    draw_set_color(make_color_rgb(50, 26, 36));
    draw_rectangle(398, 50, 412, 86, false);
    draw_rectangle(403, 34, 407, 50, false);
    draw_set_color(make_color_rgb(96, 60, 70));
    draw_rectangle(400, 56, 401, 82, false);
    draw_set_color(make_color_rgb(160, 120, 60));
    draw_rectangle(402, 70, 408, 76, false);
    // azeite (caixa 360..393, 153..204): garrafa escura de azeite em pé
    draw_set_color(make_color_rgb(52, 60, 30));
    draw_rectangle(372, 162, 388, 204, false);
    draw_rectangle(377, 150, 383, 162, false);
    draw_set_color(make_color_rgb(120, 140, 60));
    draw_rectangle(374, 176, 386, 186, false);
    // puxador vertical da porta
    draw_set_color(make_color_rgb(72, 78, 82));
    draw_rectangle(414, 98, 420, 160, false);
    draw_set_color(make_color_rgb(176, 184, 188));
    draw_rectangle(415, 99, 416, 159, false);
    // sombra da folha sobre a carcaça
    draw_set_color(c_black);
    draw_set_alpha(0.22);
    draw_rectangle(350, 14, 358, 228, false);
    draw_set_alpha(1);
}

// Luz interna: a tira de LED no teto do freezer e o brilho frio que sai pela abertura.
function casa_geladeira_luz() {
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(110, 160, 180));
    draw_set_alpha(0.18);
    draw_ellipse(80, 12, 340, 70, false);
    draw_set_alpha(0.08);
    draw_ellipse(66, 60, 354, 220, false);
    draw_set_color(make_color_rgb(236, 252, 255));
    draw_set_alpha(0.9);
    draw_rectangle(110, 24, 310, 26, false);                                  // tira de LED
    // brilho frio no piso da cozinha (à esquerda) e na parede ocre
    draw_set_color(make_color_rgb(96, 140, 160));
    draw_set_alpha(0.16);
    draw_ellipse(-20, 176, 110, 232, false);
    draw_set_alpha(0.08);
    draw_rectangle(0, 20, 54, 170, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// Vapor frio ao abrir: bolhas que sobem e somem em ~110 quadros (sem random: a fase vem da contagem).
function casa_geladeira_vapor() {
    var _t = global.cs_geladeira_t;
    if (_t > 130) return;
    draw_set_color(make_color_rgb(226, 240, 246));
    for (var _i = 0; _i < 6; _i++) {
        var _age = _t - _i * 14;
        if (_age < 0 || _age > 110) continue;
        var _px = 96 + _i * 36 + sin(_age / 9 + _i) * 6;
        var _py = 214 - _age * 0.9;
        var _r = 5 + _age * 0.05;
        draw_set_alpha((1 - _age / 110) * 0.3);
        draw_ellipse(_px - _r, _py - _r * 0.6, _px + _r, _py + _r * 0.6, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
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

    // Texto da linha: o comentário contextual ou o próximo passo.
    var _linha = _p.msg_t > 0 ? _p.msg
        : (_rua ? "Siga a rua até a delegacia."
            : (_p.revisita
                ? "A porta à direita retorna à praça. A casa pode esperar."
                : "Explore a casa no seu ritmo. A porta da sala leva à rua."));

    // Controles: cada ação some do painel depois do primeiro uso.
    var _ajuda = "";
    if (!_p.ajuda_mover) _ajuda += (_rua ? "A / D ou setas: caminhar" : "A / D ou setas: andar") + "    ";
    if (!_p.ajuda_acao) _ajuda += (_rua ? "E: observar / entrar" : "E: examinar / passar") + "    ";
    if (!_p.ajuda_salvar) _ajuda += "F9: salvar";

    // Altura proporcional: cresce com o texto e com a linha de controles.
    var _fonte_txt = fnt_menu;
    draw_set_font(_fonte_txt);
    var _lh = string_height("A");
    var _txt_h = string_height_ext(_linha, _lh + 6, 1180);
    var _h = 18 + 18 + 8 + _txt_h + 18 + (_ajuda != "" ? 26 : 0);
    var _y0 = 720 - _h;

    // Faixa inferior da casa (mesma hierarquia das cenas da delegacia).
    draw_set_color(global.cs_tinta);
    draw_set_alpha(0.92);
    draw_rectangle(0, _y0, 1278, 720, false);
    draw_set_alpha(1);

    // Local e relógio.
    draw_set_font(fnt_jogo_peq);
    draw_set_color(global.cs_orange);
    draw_text(24, _y0 + 14, casa_nome_cena() + "    " + _relogio);

    // Comentário ou próximo passo, em fonte maior.
    draw_set_font(_fonte_txt);
    draw_set_color(global.cs_pale);
    draw_text_ext(24, _y0 + 40, _linha, _lh + 6, 1180);

    // Controles pendentes (só os que ainda não foram usados).
    if (_ajuda != "") {
        draw_set_font(fnt_jogo_peq);
        draw_set_color(make_color_rgb(150, 158, 148));
        draw_text(24, 720 - 26, _ajuda);
    }

    // Dica contextual junto ao personagem.
    if (_p.hint_t > 0 && _p.msg_t <= 0) {
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        draw_set_font(fnt_jogo_peq);
        var _x = (global.cs_x - (_rua ? global.cs_cam_x : 0)) * CS_Z;
        var _altura = 31 * CH_U;
        if (global.cs_fase < 3) _altura = CS_FEET - (casa_acorda_pose(casa_acorda_T())[1] - 14);
        var _y = max(12, (global.cs_y - _altura) * CS_Z + CS_OFF - 20);
        draw_text(_x, _y, _p.hint);
        draw_set_halign(fa_left);
    }
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// ---------- lote 1: banheiro, cozinha, sala e rua (mesmo padrão do quarto) ----------

// Base de cada cômodo (parede, teto, rodapé, piso). Chamada em casa_draw.
function casa_base_propria() {
    switch (global.prologo.cena) {
        case "quarto":   casa_quarto_base();   break;
        case "banheiro": casa_banheiro_base(); break;
        case "cozinha":  casa_cozinha_base();  break;
        case "sala":     casa_sala_base();     break;
    }
}

// Um sapato largado: sola, cabedal, bico e cadarço (8x4 px de arte por pé).
function casa_sapato(_x, _y, _cor) {
    draw_set_color(make_color_rgb(14, 11, 10));
    draw_rectangle(_x, _y + 8, _x + 15, _y + 9, false);               // sola
    draw_set_color(_cor);
    draw_rectangle(_x, _y + 1, _x + 10, _y + 7, false);               // cabedal
    draw_ellipse(_x + 7, _y + 3, _x + 16, _y + 9, false);             // bico
    draw_set_color(make_color_rgb(96, 74, 52));
    draw_line(_x + 3, _y + 2, _x + 6, _y + 4);                       // cadarço
    draw_line(_x + 5, _y + 2, _x + 8, _y + 4);
}

// ---- banheiro: azulejo frio, luz alta de manhã ----
function casa_banheiro_base() {
    // teto frio e a sanca
    draw_set_color(make_color_rgb(66, 74, 76));
    draw_rectangle(0, 0, CS_W - 1, 22, false);
    draw_set_color(make_color_rgb(104, 114, 116));
    draw_rectangle(0, 23, CS_W - 1, 25, false);
    // azulejos brancos-azulados com rejunte
    draw_set_color(make_color_rgb(176, 188, 188));
    draw_rectangle(0, 26, CS_W - 1, 192, false);
    draw_set_color(make_color_rgb(116, 128, 128));
    for (var _ry = 26; _ry < 192; _ry += 18) draw_rectangle(0, _ry, CS_W - 1, _ry, false);
    for (var _rx = 0; _rx < CS_W; _rx += 22) draw_rectangle(_rx, 26, _rx, 192, false);
    // faixa de azulejo azul com motivo
    draw_set_color(make_color_rgb(84, 128, 136));
    draw_rectangle(0, 122, CS_W - 1, 127, false);
    draw_set_color(make_color_rgb(186, 214, 218));
    for (var _mx = 5; _mx < CS_W; _mx += 22) draw_rectangle(_mx, 124, _mx + 2, 125, false);
    // mancha de umidade, no azulejo, abaixo da faixa
    draw_set_color(make_color_rgb(104, 118, 116));
    draw_set_alpha(0.35);
    draw_ellipse(18, 140, 70, 164, false);
    draw_ellipse(48, 150, 84, 172, false);
    draw_set_alpha(1);
    // rodapé e piso de ladrilho
    draw_set_color(make_color_rgb(70, 78, 78));
    draw_rectangle(0, 186, CS_W - 1, 193, false);
    draw_set_color(make_color_rgb(98, 108, 106));
    draw_rectangle(0, 194, CS_W - 1, CS_H - 1, false);
    draw_set_color(make_color_rgb(122, 132, 130));
    for (var _fy = 200; _fy < CS_H; _fy += 16) draw_rectangle(0, _fy, CS_W - 1, _fy, false);
    for (var _fx = 0; _fx < CS_W; _fx += 24) draw_rectangle(_fx, 194, _fx, CS_H - 1, false);
    // ralo
    draw_set_color(make_color_rgb(54, 60, 60));
    draw_ellipse(314, 222, 326, 228, false);
}

function casa_draw_banheiro() {
    var _cold = make_color_rgb(198, 226, 236);
    // janela alta, fosca, de luz fria
    draw_set_color(make_color_rgb(70, 78, 80));
    draw_rectangle(284, 28, 334, 54, false);
    draw_set_color(_cold);
    draw_rectangle(287, 31, 331, 51, false);
    draw_set_color(make_color_rgb(150, 176, 186));
    for (var _bx = 295; _bx < 331; _bx += 9) draw_rectangle(_bx, 31, _bx, 51, false);

    // tapete de banho e ralo à frente da banheira
    draw_set_color(make_color_rgb(70, 96, 98));
    draw_ellipse(226, 206, 372, 234, false);
    draw_set_color(make_color_rgb(98, 124, 124));
    draw_ellipse(236, 209, 362, 231, false);

    // ---- banheira de louça: aro, água e torneira ----
    draw_set_color(make_color_rgb(224, 230, 228));
    draw_rectangle(252, 150, 364, 154, false);                    // aro
    draw_set_color(make_color_rgb(150, 166, 168));
    draw_rectangle(256, 154, 360, 164, false);                    // parede interna
    draw_set_color(make_color_rgb(96, 148, 170));
    draw_rectangle(257, 160, 359, 164, false);                    // água
    draw_set_color(make_color_rgb(178, 212, 226));
    draw_rectangle(262, 161, 300, 161, false);                    // reflexo na água
    draw_set_color(make_color_rgb(206, 214, 212));
    draw_rectangle(252, 164, 364, 194, false);                    // frente esmaltada
    draw_set_color(make_color_rgb(168, 178, 176));
    draw_rectangle(252, 176, 364, 177, false);                    // friso
    draw_rectangle(252, 190, 364, 194, false);                    // sombra da base
    draw_set_color(make_color_rgb(60, 62, 62));
    draw_rectangle(256, 194, 260, 196, false);                    // pés
    draw_rectangle(356, 194, 360, 196, false);
    draw_set_color(make_color_rgb(196, 200, 200));
    draw_rectangle(298, 142, 303, 150, false);                    // torneira
    draw_rectangle(288, 146, 303, 148, false);                    // bico
    // gota caindo (pisca na mesma cadência; sem random)
    var _gota = 150 + ((current_time div 90) mod 10);
    draw_set_color(make_color_rgb(150, 206, 232));
    draw_rectangle(292, _gota, 293, _gota + 2, false);
    if (_gota > 156) {
        draw_set_color(make_color_rgb(178, 218, 236));
        draw_rectangle(288, 160, 296, 160, false);                // respingo
    }

    // ---- espelho embaçado + armário de remédios (hotspot espelho, x 130) ----
    draw_set_color(make_color_rgb(200, 208, 206));
    draw_rectangle(104, 52, 156, 108, false);                     // caixa
    draw_set_color(make_color_rgb(150, 164, 164));
    draw_rectangle(108, 56, 152, 104, false);                     // vidro
    draw_set_color(make_color_rgb(226, 232, 232));
    draw_set_alpha(0.55);
    draw_rectangle(110, 58, 150, 102, false);                     // vapor do banho
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(150, 164, 164));
    draw_rectangle(118, 66, 126, 70, false);                      // uma faixa limpa, de dedo
    draw_rectangle(126, 72, 132, 74, false);
    draw_set_color(make_color_rgb(120, 132, 132));
    draw_rectangle(130, 52, 130, 108, false);                     // junta das portas
    draw_set_color(make_color_rgb(226, 226, 220));
    draw_rectangle(127, 84, 128, 90, false);                      // puxadores
    draw_rectangle(132, 84, 133, 90, false);
    // prateleira com frascos
    draw_set_color(make_color_rgb(168, 178, 178));
    draw_rectangle(104, 108, 156, 110, false);
    draw_set_color(make_color_rgb(196, 118, 56));
    draw_rectangle(110, 100, 113, 108, false);                    // frasco âmbar
    draw_set_color(make_color_rgb(232, 232, 226));
    draw_rectangle(120, 102, 124, 108, false);                    // caixa branca
    draw_set_color(make_color_rgb(84, 120, 170));
    draw_rectangle(142, 103, 146, 108, false);                    // tubo azul

    // ---- pia com bancada, sabonete e escova ----
    draw_set_color(make_color_rgb(128, 140, 142));
    draw_rectangle(186, 162, 240, 194, false);                    // armário
    draw_set_color(make_color_rgb(104, 116, 118));
    draw_rectangle(212, 164, 213, 194, false);                    // junta
    draw_set_color(global.cs_metal);
    draw_rectangle(222, 180, 223, 184, false);                    // puxadores
    draw_rectangle(202, 180, 203, 184, false);
    draw_set_color(make_color_rgb(226, 230, 230));
    draw_rectangle(184, 158, 242, 162, false);                    // tampo de louça
    draw_set_color(make_color_rgb(200, 210, 210));
    draw_ellipse(194, 148, 232, 160, false);                      // cuba
    draw_set_color(make_color_rgb(140, 156, 160));
    draw_ellipse(198, 150, 228, 158, false);                      // fundo da cuba
    draw_set_color(global.cs_metal);
    draw_rectangle(211, 134, 215, 146, false);                    // torneira da pia
    draw_rectangle(204, 134, 215, 136, false);
    draw_set_color(make_color_rgb(236, 230, 218));
    draw_rectangle(222, 152, 228, 158, false);                    // sabonete
    draw_set_color(make_color_rgb(84, 120, 178));
    draw_rectangle(190, 150, 193, 158, false);                    // escova (copo azul)

    // ---- roupão no gancho ----
    draw_set_color(global.cs_metal);
    draw_rectangle(168, 116, 171, 118, false);                    // gancho
    draw_set_color(make_color_rgb(92, 102, 110));
    draw_rectangle(162, 120, 178, 160, false);                    // roupão
    draw_set_color(make_color_rgb(132, 144, 152));
    draw_line(170, 120, 170, 140);                                // lapela
    draw_line(170, 120, 164, 128);
    draw_line(170, 120, 176, 128);
    draw_set_color(make_color_rgb(70, 78, 86));
    draw_rectangle(162, 146, 178, 147, false);                    // cinto

    // ---- toalha pendurada na barra ----
    draw_set_color(global.cs_metal);
    draw_rectangle(300, 98, 362, 100, false);                     // barra
    draw_set_color(make_color_rgb(204, 212, 216));
    draw_rectangle(322, 101, 340, 130, false);                    // toalha
    draw_set_color(make_color_rgb(150, 172, 182));
    draw_rectangle(322, 110, 340, 111, false);
    draw_rectangle(322, 120, 340, 121, false);
    draw_set_color(make_color_rgb(176, 196, 204));
    draw_rectangle(322, 101, 323, 130, false);

    // ---- sombra projetada (para a esquerda, da luz alta) e de contato ----
    draw_set_color(make_color_rgb(20, 26, 28));
    draw_set_alpha(0.14);
    draw_triangle(252, 194, 364, 194, 214, 212, false);
    draw_triangle(364, 194, 310, 212, 214, 212, false);
    draw_set_alpha(0.3);
    draw_rectangle(250, 192, 366, 195, false);
    draw_rectangle(184, 192, 242, 195, false);
    draw_set_alpha(1);

    // ---- luz fria da janela: feixe diagonal e poça no piso ----
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(120, 162, 186));
    draw_set_alpha(0.10);
    draw_triangle(286, 54, 332, 54, 270, 194, false);
    draw_triangle(286, 54, 270, 194, 232, 194, false);
    draw_set_color(make_color_rgb(150, 196, 216));
    draw_set_alpha(0.12);
    draw_ellipse(236, 198, 318, 212, false);
    gpu_set_blendmode(bm_normal);

    // penumbra do canto da porta (esquerda)
    draw_set_color(make_color_rgb(20, 26, 30));
    for (var _pi = 0; _pi < 5; _pi++) {
        draw_set_alpha(0.08);
        draw_rectangle(0, 26, 50 - _pi * 9, CS_H - 1, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// ---- cozinha: calor de fogão e janela quente ----
function casa_cozinha_base() {
    draw_set_color(make_color_rgb(84, 70, 54));
    draw_rectangle(0, 0, CS_W - 1, 22, false);
    draw_set_color(make_color_rgb(116, 96, 70));
    draw_rectangle(0, 23, CS_W - 1, 25, false);
    // parede de ocre, com tábuas de cozinha em baixo
    draw_set_color(make_color_rgb(150, 118, 78));
    draw_rectangle(0, 26, CS_W - 1, 192, false);
    draw_set_color(make_color_rgb(136, 106, 70));
    for (var _wx = 0; _wx < CS_W; _wx += 36) draw_rectangle(_wx, 26, _wx, 192, false);
    // azulejo do respaldo do fogão e da pia (creme, com rejunte)
    draw_set_color(make_color_rgb(206, 196, 170));
    draw_rectangle(36, 96, 300, 134, false);
    draw_set_color(make_color_rgb(170, 158, 134));
    for (var _ty = 96; _ty <= 134; _ty += 9) draw_rectangle(36, _ty, 300, _ty, false);
    for (var _tx = 36; _tx <= 300; _tx += 12) draw_rectangle(_tx, 96, _tx, 134, false);
    // relógio de parede
    draw_set_color(make_color_rgb(236, 226, 206));
    draw_ellipse(150, 34, 166, 50, false);
    draw_set_color(global.cs_tinta);
    draw_line(158, 42, 158, 36);
    draw_line(158, 42, 163, 44);
    // rodapé e piso de linóleo xadrez
    draw_set_color(make_color_rgb(80, 60, 40));
    draw_rectangle(0, 186, CS_W - 1, 193, false);
    for (var _cy = 0; _cy < 3; _cy++) {
        for (var _cx = 0; _cx < 27; _cx++) {
            var _quad = (_cx + _cy) mod 2;
            draw_set_color(_quad ? make_color_rgb(116, 86, 58) : make_color_rgb(102, 74, 50));
            draw_rectangle(_cx * 16, 194 + _cy * 16, _cx * 16 + 15, 209 + _cy * 16, false);
        }
    }
    draw_set_color(make_color_rgb(200, 184, 150));
    draw_rectangle(0, 194, CS_W - 1, 194, false);
}

function casa_draw_cozinha() {
    // janela quente (hotspot janela_coz); peitoril com uma planta
    casa_draw_janela(global.cs_janela_coz);
    draw_set_color(make_color_rgb(206, 196, 170));
    draw_rectangle(290, 114, 342, 118, false);
    draw_set_color(make_color_rgb(150, 92, 60));
    draw_rectangle(300, 110, 310, 116, false);
    draw_set_color(make_color_rgb(84, 130, 70));
    draw_rectangle(296, 100, 313, 110, false);
    draw_set_color(make_color_rgb(110, 160, 90));
    draw_rectangle(302, 96, 306, 100, false);

    // armários de cima, com portas e puxadores
    draw_set_color(make_color_rgb(104, 76, 50));
    draw_rectangle(48, 74, 120, 134, false);
    draw_rectangle(132, 74, 202, 134, false);
    draw_set_color(make_color_rgb(124, 92, 60));
    draw_rectangle(52, 78, 84, 130, false);
    draw_rectangle(88, 78, 116, 130, false);
    draw_rectangle(136, 78, 166, 130, false);
    draw_rectangle(170, 78, 198, 130, false);
    draw_set_color(make_color_rgb(84, 60, 38));
    draw_rectangle(84, 78, 85, 130, false);
    draw_rectangle(166, 78, 167, 130, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(80, 104, 82, 106, false);                      // gaveta (hotspot, x 102)
    draw_rectangle(92, 104, 94, 106, false);
    draw_rectangle(162, 104, 164, 106, false);
    draw_rectangle(174, 104, 176, 106, false);

    // bancada e as coisas do café
    draw_set_color(make_color_rgb(150, 112, 70));
    draw_rectangle(40, 136, 298, 138, false);                     // tampo
    draw_set_color(make_color_rgb(104, 76, 50));
    draw_rectangle(40, 139, 298, 156, false);                     // frente
    draw_set_color(make_color_rgb(84, 60, 38));
    draw_rectangle(40, 156, 298, 157, false);
    draw_set_color(make_color_rgb(236, 230, 218));                // pratos na escorredeira
    draw_ellipse(56, 126, 78, 136, false);
    draw_set_color(make_color_rgb(220, 214, 200));
    draw_ellipse(58, 124, 76, 130, false);
    draw_set_color(make_color_rgb(190, 120, 80));                 // tigela
    draw_ellipse(88, 128, 104, 136, false);
    draw_set_color(make_color_rgb(226, 218, 200));                // carta (hotspot carta, x 166)
    draw_rectangle(158, 128, 172, 135, false);
    draw_set_color(make_color_rgb(168, 60, 48));
    draw_rectangle(164, 130, 166, 132, false);
    draw_set_color(make_color_rgb(196, 120, 70));                 // caneca (hotspot cafe, x 274)
    draw_rectangle(264, 124, 276, 136, false);
    draw_set_color(make_color_rgb(150, 84, 50));
    draw_rectangle(276, 127, 279, 131, false);
    draw_set_color(make_color_rgb(100, 60, 36));
    draw_rectangle(264, 124, 276, 125, false);

    // fogão: cooktop, forno de vidro e chaleira (hotspot chaleira, x 236)
    draw_set_color(make_color_rgb(68, 68, 64));
    draw_rectangle(216, 110, 278, 138, false);
    draw_set_color(make_color_rgb(30, 30, 28));
    draw_rectangle(216, 110, 278, 112, false);
    draw_set_color(make_color_rgb(54, 52, 48));
    draw_ellipse(224, 106, 234, 112, false);
    draw_ellipse(262, 106, 272, 112, false);
    draw_set_color(make_color_rgb(46, 46, 44));
    draw_rectangle(220, 120, 274, 136, false);
    draw_set_color(make_color_rgb(92, 88, 80));
    draw_rectangle(224, 124, 270, 132, false);
    draw_set_color(make_color_rgb(180, 176, 168));
    draw_rectangle(220, 118, 274, 119, false);
    draw_set_color(make_color_rgb(168, 170, 174));                // chaleira
    draw_ellipse(226, 96, 248, 110, false);
    draw_set_color(make_color_rgb(140, 142, 146));
    draw_ellipse(231, 92, 243, 97, false);
    draw_rectangle(218, 100, 226, 102, false);                    // bico
    draw_rectangle(232, 90, 242, 91, false);                      // alça
    draw_set_color(make_color_rgb(200, 90, 60));
    draw_rectangle(234, 103, 240, 105, false);                    // faixa vermelha

    // geladeira com ímãs, bilhetes e a porta
    draw_set_color(make_color_rgb(200, 198, 186));
    draw_rectangle(312, 126, 360, 194, false);
    draw_set_color(make_color_rgb(226, 224, 214));
    draw_rectangle(312, 126, 360, 128, false);
    draw_set_color(make_color_rgb(170, 168, 156));
    draw_rectangle(354, 130, 360, 194, false);
    draw_set_color(make_color_rgb(150, 148, 138));
    draw_rectangle(312, 150, 353, 150, false);                    // junta
    draw_set_color(global.cs_metal);
    draw_rectangle(348, 140, 352, 162, false);                    // puxador (hotspot geladeira, x 340)
    draw_set_color(make_color_rgb(236, 232, 220));
    draw_rectangle(318, 134, 330, 146, false);                    // bilhete
    draw_set_color(make_color_rgb(110, 110, 104));
    draw_rectangle(320, 138, 327, 138, false);
    draw_rectangle(320, 141, 326, 141, false);
    draw_set_color(make_color_rgb(200, 60, 50));
    draw_rectangle(324, 156, 327, 159, false);                    // ímãs
    draw_set_color(make_color_rgb(60, 120, 170));
    draw_rectangle(336, 164, 339, 167, false);
    draw_set_color(make_color_rgb(230, 190, 70));
    draw_rectangle(330, 172, 333, 175, false);

    // mesa posta pra um: prato, xícara, talheres
    draw_set_color(make_color_rgb(130, 92, 56));
    draw_rectangle(116, 164, 220, 170, false);
    draw_set_color(make_color_rgb(96, 64, 40));
    draw_rectangle(122, 170, 128, 194, false);
    draw_rectangle(208, 170, 214, 194, false);
    draw_set_color(make_color_rgb(236, 234, 224));
    draw_ellipse(150, 158, 174, 167, false);
    draw_set_color(make_color_rgb(210, 206, 194));
    draw_ellipse(156, 160, 168, 164, false);
    draw_set_color(make_color_rgb(226, 220, 204));
    draw_rectangle(186, 154, 192, 163, false);                    // xícara
    draw_set_color(make_color_rgb(140, 140, 138));
    draw_rectangle(142, 158, 143, 167, false);                    // garfo
    draw_rectangle(178, 157, 179, 167, false);                    // faca

    // lixeira
    draw_set_color(make_color_rgb(120, 124, 124));
    draw_rectangle(282, 164, 302, 168, false);
    draw_set_color(make_color_rgb(98, 102, 102));
    draw_rectangle(284, 168, 300, 194, false);
    draw_set_color(make_color_rgb(78, 82, 82));
    draw_rectangle(286, 176, 298, 176, false);
    draw_rectangle(286, 184, 298, 184, false);

    // sombras para a esquerda e de contato
    draw_set_color(make_color_rgb(20, 16, 12));
    draw_set_alpha(0.12);
    draw_triangle(216, 194, 278, 194, 180, 208, false);
    draw_triangle(278, 194, 232, 208, 180, 208, false);
    draw_triangle(284, 194, 302, 194, 262, 206, false);
    draw_set_alpha(0.3);
    draw_rectangle(120, 192, 218, 195, false);
    draw_rectangle(284, 192, 302, 195, false);
    draw_rectangle(312, 192, 360, 195, false);
    draw_set_alpha(1);

    // luz quente da janela: feixe, poça na bancada e no piso
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(255, 190, 110));
    draw_set_alpha(0.11 * global.cs_janela_coz);
    draw_triangle(296, 118, 338, 118, 240, 196, false);
    draw_triangle(296, 118, 240, 196, 200, 196, false);
    draw_set_alpha(0.16 * global.cs_janela_coz);
    draw_ellipse(262, 132, 300, 142, false);
    draw_set_alpha(0.12 * global.cs_janela_coz);
    draw_ellipse(220, 198, 270, 210, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// ---- sala: penumbra, com a fresta da porta da rua ----
function casa_sala_base() {
    draw_set_color(make_color_rgb(36, 34, 32));
    draw_rectangle(0, 0, CS_W - 1, 22, false);
    draw_set_color(make_color_rgb(54, 48, 42));
    draw_rectangle(0, 23, CS_W - 1, 25, false);
    // parede de tom escuro e painel de madeira em baixo
    draw_set_color(make_color_rgb(84, 72, 58));
    draw_rectangle(0, 26, CS_W - 1, 140, false);
    draw_set_color(make_color_rgb(68, 56, 44));
    draw_rectangle(0, 140, CS_W - 1, 192, false);
    draw_set_color(make_color_rgb(54, 44, 34));
    for (var _px = 0; _px < CS_W; _px += 42) draw_rectangle(_px, 140, _px, 192, false);
    // manchas de tinta antiga na parede
    draw_set_color(make_color_rgb(72, 62, 50));
    draw_set_alpha(0.5);
    draw_ellipse(8, 60, 70, 100, false);
    draw_ellipse(296, 30, 344, 52, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(50, 42, 34));
    draw_rectangle(0, 186, CS_W - 1, 193, false);
    // piso de tábuas escuras
    draw_set_color(make_color_rgb(74, 52, 34));
    draw_rectangle(0, 194, CS_W - 1, CS_H - 1, false);
    for (var _sx = 0; _sx < CS_W; _sx += 30) {
        draw_set_color((((_sx / 30) mod 2) == 0) ? make_color_rgb(82, 58, 38) : make_color_rgb(70, 49, 32));
        draw_rectangle(_sx, 194, _sx + 29, CS_H - 1, false);
        draw_set_color(make_color_rgb(54, 38, 26));
        draw_rectangle(_sx + 29, 194, _sx + 29, CS_H - 1, false);
    }
    // penumbra geral: a sala é um cômodo com pouca luz
    draw_set_color(make_color_rgb(18, 16, 16));
    draw_set_alpha(0.32);
    draw_rectangle(0, 26, CS_W - 1, CS_H - 1, false);
    draw_set_alpha(1);
}

function casa_draw_sala() {
    // estante de parede acima do sofá, com livros de lombadas variadas
    draw_set_color(make_color_rgb(78, 54, 34));
    draw_rectangle(56, 62, 212, 100, false);
    draw_set_color(make_color_rgb(98, 70, 46));
    draw_rectangle(58, 64, 210, 98, false);
    draw_set_color(make_color_rgb(70, 48, 30));
    draw_rectangle(58, 82, 210, 83, false);
    for (var _lb = 0; _lb < 16; _lb++) {
        var _lx = 62 + _lb * 9;
        var _lc = (_lb mod 4 == 0) ? make_color_rgb(120, 60, 50)
                : ((_lb mod 4 == 1) ? make_color_rgb(60, 80, 96)
                : ((_lb mod 4 == 2) ? make_color_rgb(150, 120, 70) : make_color_rgb(88, 100, 70)));
        draw_set_color(_lc);
        draw_rectangle(_lx, 68, _lx + 6, 80, false);
    }
    for (var _lb2 = 0; _lb2 < 12; _lb2++) {
        var _lx2 = 64 + _lb2 * 12;
        draw_set_color((_lb2 mod 2 == 0) ? make_color_rgb(110, 96, 70) : make_color_rgb(140, 60, 48));
        draw_rectangle(_lx2, 86, _lx2 + 8, 96, false);
    }

    // quadro (hotspot quadro, x 278): paisagem de campo, moldura escura
    draw_set_color(make_color_rgb(54, 40, 28));
    draw_rectangle(252, 60, 306, 108, false);
    draw_set_color(make_color_rgb(128, 112, 88));
    draw_rectangle(255, 63, 303, 105, false);
    draw_set_color(make_color_rgb(104, 118, 112));
    draw_rectangle(255, 63, 303, 82, false);                      // céu
    draw_set_color(make_color_rgb(84, 90, 66));
    draw_rectangle(255, 83, 303, 105, false);                     // campo
    draw_set_color(make_color_rgb(60, 70, 60));
    draw_triangle(262, 90, 276, 78, 290, 90, false);              // árvore

    // sofá gasto: encosto, braços, assento e uma manta
    draw_set_color(make_color_rgb(92, 68, 44));
    draw_rectangle(50, 112, 218, 140, false);                     // encosto
    draw_set_color(make_color_rgb(116, 86, 56));
    draw_rectangle(52, 114, 216, 118, false);
    draw_set_color(make_color_rgb(72, 52, 34));
    draw_rectangle(48, 120, 60, 170, false);                      // braços
    draw_rectangle(208, 120, 220, 170, false);
    draw_set_color(make_color_rgb(104, 78, 50));
    draw_rectangle(62, 138, 206, 168, false);                     // assento
    draw_set_color(make_color_rgb(84, 62, 40));
    draw_rectangle(62, 138, 206, 139, false);
    draw_rectangle(134, 140, 135, 168, false);                    // costura das almofadas
    draw_rectangle(178, 140, 179, 168, false);
    draw_set_color(make_color_rgb(140, 116, 84));                 // desgaste nos braços
    draw_rectangle(52, 122, 56, 130, false);
    draw_rectangle(212, 122, 216, 130, false);
    draw_set_color(make_color_rgb(96, 108, 120));                 // manta sobre o encosto
    draw_rectangle(120, 110, 150, 128, false);
    draw_set_color(make_color_rgb(116, 128, 140));
    draw_rectangle(120, 110, 150, 111, false);
    draw_set_color(make_color_rgb(74, 84, 96));
    draw_line(126, 116, 134, 124);
    draw_line(140, 114, 146, 122);
    draw_set_color(make_color_rgb(60, 44, 30));                   // pés
    draw_rectangle(60, 170, 64, 174, false);
    draw_rectangle(204, 170, 208, 174, false);

    // rádio antigo numa mesinha (hotspot radio, x 89)
    draw_set_color(make_color_rgb(96, 72, 46));
    draw_rectangle(72, 142, 106, 146, false);
    draw_rectangle(74, 146, 78, 194, false);
    draw_rectangle(100, 146, 104, 194, false);
    draw_set_color(make_color_rgb(104, 80, 52));
    draw_rectangle(74, 116, 104, 136, false);
    draw_set_color(make_color_rgb(54, 44, 34));
    draw_rectangle(76, 120, 90, 132, false);                      // grade do alto-falante
    draw_set_color(make_color_rgb(140, 100, 60));
    draw_rectangle(94, 120, 102, 124, false);
    draw_set_color(make_color_rgb(226, 150, 70));                 // escala acesa
    draw_rectangle(94, 128, 102, 129, false);

    // mesa de café: cartas, jornal e um abajur
    draw_set_color(make_color_rgb(98, 68, 42));
    draw_rectangle(232, 156, 316, 160, false);
    draw_rectangle(240, 160, 244, 194, false);
    draw_rectangle(304, 160, 308, 194, false);
    draw_set_color(make_color_rgb(226, 220, 204));                // cartas em leque
    draw_rectangle(246, 148, 258, 156, false);
    draw_set_color(make_color_rgb(160, 60, 50));
    draw_rectangle(250, 150, 252, 152, false);
    draw_set_color(make_color_rgb(34, 32, 30));
    draw_rectangle(256, 150, 258, 152, false);
    draw_set_color(make_color_rgb(200, 196, 184));                // jornal dobrado
    draw_rectangle(276, 150, 296, 155, false);
    draw_set_color(make_color_rgb(120, 116, 106));
    draw_rectangle(278, 152, 294, 152, false);
    draw_set_color(make_color_rgb(54, 44, 34));                   // abajur
    draw_rectangle(270, 138, 282, 146, false);
    draw_set_color(make_color_rgb(226, 170, 90));
    draw_rectangle(272, 134, 280, 138, false);
    draw_set_color(make_color_rgb(54, 44, 34));
    draw_rectangle(275, 146, 277, 156, false);

    // cabideiro com o casaco do Lazaros
    draw_set_color(make_color_rgb(60, 52, 42));
    draw_rectangle(322, 188, 336, 194, false);
    draw_rectangle(327, 92, 329, 190, false);
    draw_set_color(make_color_rgb(58, 60, 54));                   // casaco
    draw_triangle(314, 102, 340, 102, 327, 120, false);
    draw_rectangle(316, 116, 338, 152, false);
    draw_set_color(make_color_rgb(44, 46, 42));
    draw_rectangle(327, 118, 327, 150, false);

    // foto de família (hotspot foto_sala, x 366)
    draw_set_color(make_color_rgb(72, 52, 32));
    draw_rectangle(358, 96, 374, 112, false);
    draw_set_color(make_color_rgb(220, 212, 190));
    draw_rectangle(360, 98, 372, 110, false);
    draw_set_color(make_color_rgb(120, 110, 90));
    draw_rectangle(362, 102, 370, 108, false);

    // sombra projetada e de contato
    draw_set_color(make_color_rgb(10, 8, 8));
    draw_set_alpha(0.3);
    draw_rectangle(48, 170, 222, 174, false);
    draw_rectangle(232, 192, 316, 195, false);
    draw_rectangle(322, 192, 336, 195, false);
    draw_set_alpha(1);

    // fresta de luz pela porta da rua (hotspot porta_rua, x 390): uma faixa quente
    // pela junta e uma poça no piso
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(226, 160, 84));
    draw_set_alpha(0.55);
    draw_rectangle(368, 126, 369, 188, false);
    draw_set_alpha(0.35);
    draw_rectangle(370, 188, 410, 191, false);
    draw_set_alpha(0.14);
    draw_ellipse(360, 196, 420, 212, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);

    // lâmpada do abajur: um halo pequeno sobre a mesa
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(226, 150, 70));
    draw_set_alpha(0.10);
    draw_ellipse(250, 136, 302, 164, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_color(c_white);
}

// ---- rua: a cidade de manhã, com o poste e a neblina baixa ----
function casa_rua_veu(_x0, _y0, _x1, _y1, _cor, _a, _add) {
    if (_add) gpu_set_blendmode(bm_add);
    draw_set_alpha(_a);
    casa_rua_ret(_x0, _y0, _x1, _y1, _cor);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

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
    casa_rua_ret(_cx - 15, 130, _cx + 15, 187, make_color_rgb(38, 28, 28));
    casa_rua_ret(_cx - 12, 133, _cx + 12, 187, _cor);
    casa_rua_ret(_cx - 8, 138, _cx + 8, 158, make_color_rgb(196, 136, 72));
    casa_rua_ret(_cx, 138, _cx, 158, _cor);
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

// ---------- despertar: sequência de 156 quadros, desenhada por juntas ----------
// Juntas (coordenadas de arte, y para baixo): [cabeça x,y, ombro x,y, quadril x,y,
// cotovelo x,y, mão x,y, joelho x,y, pé x,y]. Entre duas poses, smoothstep.
function casa_acorda_kf(_i) {
    switch (_i) {
        case 0: return [78, 164, 94, 168, 120, 170, 104, 176, 116, 176, 136, 168, 146, 170];   // deitado de costas
        case 1: return [84, 158, 98, 164, 120, 172, 110, 182, 124, 184, 132, 178, 140, 186];   // virado de lado
        case 2: return [138, 124, 138, 142, 138, 170, 150, 150, 146, 128, 160, 182, 162, 206]; // sentado na beira, mão no rosto
        case 3: return [138, 132, 138, 146, 138, 170, 148, 158, 142, 136, 160, 182, 162, 206]; // cabeça baixa
        case 4: return [152, 120, 152, 140, 148, 164, 158, 158, 150, 172, 164, 188, 164, 206]; // mão no colchão, quadril sobe
        default: return [162, 128, 162, 146, 162, 176, 162, 166, 162, 184, 162, 191, 162, 206]; // em pé, ao lado da cama
    }
}

// Tempo global do despertar: a fase soma o que já passou (0, 70 e 125 quadros).
function casa_acorda_T() {
    var _off = (global.cs_fase == 1) ? 70 : ((global.cs_fase == 2) ? 125 : 0);
    return _off + global.cs_t;
}

// Pose interpolada no tempo _T (0..156). Cada trecho tem smoothstep, então não há troca seca.
function casa_acorda_pose(_T) {
    var _a = 0;
    var _b = 0;
    var _s = 0;
    if (_T < 40) { _a = 0; _b = 0; _s = 0; }
    else if (_T < 70) { _a = 0; _b = 1; _s = (_T - 40) / 30; }
    else if (_T < 105) { _a = 1; _b = 2; _s = (_T - 70) / 35; }
    else if (_T < 125) { _a = 2; _b = 3; _s = (_T - 105) / 20; }
    else if (_T < 140) { _a = 3; _b = 4; _s = (_T - 125) / 15; }
    else { _a = 4; _b = 5; _s = (_T - 140) / 16; }
    _s = clamp(_s, 0, 1);
    _s = _s * _s * (3 - 2 * _s);
    var _ka = casa_acorda_kf(_a);
    var _kb = casa_acorda_kf(_b);
    var _out = array_create(14, 0);
    for (var _i = 0; _i < 14; _i++) _out[_i] = lerp(_ka[_i], _kb[_i], _s);
    return _out;
}

// Retângulo do cobertor: cobre o corpo, escorrega para a beira e fica como a cama desfeita.
function casa_acorda_cobertor(_T, _br) {
    var _s0 = [96, 156 - _br, 146, 170];
    var _m = [90, 164, 140, 182];
    var _f = [96, 164, 140, 183];
    var _a = _s0;
    var _b = _s0;
    var _s = 0;
    if (_T >= 70) { _a = _m; _b = _f; _s = clamp((_T - 70) / 35, 0, 1); }
    else if (_T >= 40) { _a = _s0; _b = _m; _s = (_T - 40) / 30; }
    _s = _s * _s * (3 - 2 * _s);
    var _out = array_create(4, 0);
    for (var _i = 0; _i < 4; _i++) _out[_i] = lerp(_a[_i], _b[_i], _s);
    return _out;
}

// Um membro ou tronco: linha de blocos de CH_U px, alinhada à grade (pixel-art).
function casa_acorda_linha(_x0, _y0, _x1, _y1, _w, _cor) {
    draw_set_color(_cor);
    var _n = max(1, ceil(max(abs(_x1 - _x0), abs(_y1 - _y0)) / CH_U));
    var _off = -floor(_w / 2) * CH_U;
    for (var _i = 0; _i <= _n; _i++) {
        var _px = floor(lerp(_x0, _x1, _i / _n) / CH_U) * CH_U + _off;
        var _py = floor(lerp(_y0, _y1, _i / _n) / CH_U) * CH_U + _off;
        draw_rectangle(_px, _py, _px + _w * CH_U - 1, _py + _w * CH_U - 1, false);
    }
}

// Cabeça: a mesma matriz do quadro em pé (centro em hx), para o rosto ficar igual.
function casa_cabeca_rows() {
    return [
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
}

// Desenho completo do despertar: sombra de contato, membros, tronco, cabeça, cobertor e despertador.
function casa_acorda_desenha(_T) {
    var _k = casa_acorda_pose(_T);
    var _br = (_T < 40 && sin(current_time / 1100) > 0.3) ? CH_U : 0;   // respiração: o peito sobe um bloco
    _k[1] -= _br;
    _k[2] -= _br;
    var _pal = global.cs_pal_pijama;
    var _sub = clamp((_T - 125) / 31, 0, 1);                           // 0 = na cama, 1 = em pé

    // sombras de contato: sob o quadril enquanto está no colchão; sob o pé quando ele toca o chão
    draw_set_color(c_black);
    if (_sub < 1) {
        draw_set_alpha(0.32 * (1 - _sub));
        draw_ellipse(_k[4] - 26, 169, _k[4] + 26, 175, false);
    }
    if (_k[13] > 190) {
        draw_set_alpha(0.38);
        draw_ellipse(_k[12] - 12, _k[13] - 3, _k[12] + 12, _k[13] + 3, false);
    }
    draw_set_alpha(1);

    // membros e tronco (pernas, braços, tronco)
    casa_acorda_linha(_k[4], _k[5], _k[10], _k[11], 2, _pal.j);
    casa_acorda_linha(_k[10], _k[11], _k[12], _k[13], 2, _pal.j);
    casa_acorda_linha(_k[2], _k[3], _k[6], _k[7], 2, _pal.J);
    casa_acorda_linha(_k[6], _k[7], _k[8], _k[9], 2, _pal.J);
    casa_acorda_linha(_k[2], _k[3], _k[4], _k[5], 3, _pal.J);
    draw_set_color(_pal.S);
    draw_rectangle(floor(_k[8] / CH_U) * CH_U, floor(_k[9] / CH_U) * CH_U,
        floor(_k[8] / CH_U) * CH_U + CH_U - 1, floor(_k[9] / CH_U) * CH_U + CH_U - 1, false);   // mão

    // cabeça (matriz do quadro em pé)
    station_rows(casa_cabeca_rows(), _pal, floor(_k[0]) - 9 * CH_U, floor(_k[1]) - 15, false);

    // cobertor sobre o corpo; depois escorrega para a cama (igual ao cobertor da mobília)
    if (_T < 105) {
        var _c = casa_acorda_cobertor(_T, _br);
        draw_set_color(make_color_rgb(88, 102, 118));
        draw_rectangle(_c[0], _c[1], _c[2], _c[3], false);
        draw_set_color(make_color_rgb(116, 130, 146));
        draw_rectangle(_c[0], _c[1], _c[2], _c[1] + 1, false);
    }

    // despertador tocando (quadros 40 a 70): marcas piscando em volta do relógio
    if (_T >= 40 && _T < 70 && (current_time div 140) mod 2 == 0) {
        draw_set_color(make_color_rgb(226, 220, 200));
        draw_line(182, 138, 180, 135);
        draw_line(193, 138, 195, 135);
        draw_line(196, 146, 199, 146);
    }
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// Fim do despertar: o controle passa ao jogador, em pé, ao lado da cama.
function casa_acorda_fim() {
    var _p = global.prologo;
    global.cs_fase = 3;
    global.cs_t = 0;
    global.cs_pe = 1;
    global.cs_x = 162;
    global.cs_y = CS_FEET;
    _p.msg = "Em pé. A / D ou setas: andar. E na janela: abrir a cortina.";
    _p.msg_t = 260;
    casa_checkpoint();
}
