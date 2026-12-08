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
#macro CS_SPR 2      // mesma escala do personagem na delegacia
#macro CS_RUA_FIM 1120

// ============================================================================
//  Inicialização
// ============================================================================

function casa_init() {
    global.casa_active = false;

    // --- superfícies ---
    global.cs_surf = -1;

    // --- estado do prólogo (vai para o save em contadores.prologo) ---
    global.prologo = casa_estado_novo();

    // --- relógio da manhã (começa às 6:00 e segue o tempo normal do jogo) ---
    global.cs_t = 0;
    global.cs_hora0 = 6 * 60;

    // --- máquina do despertar ---
    global.cs_fase = 0;            // 0 adormecido | 1 sentar | 2 em pé | 3 livre
    global.cs_luz = 0;             // 0..1 luz da manhã
    global.cs_pe = 0;              // 0 deitado, 1 em pé (a subida do corpo)

    // --- personagem ---
    global.cs_x = 120;             // x em pixels de arte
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

    // --- sprites do Lazaros (16x32, 4 quadros; o jogo usa o 1º em "parado") ---
    global.cs_spr_down  = asset_get_index("spr_lazaros_down");
    global.cs_spr_up    = asset_get_index("spr_lazaros_up");
    global.cs_spr_left  = asset_get_index("spr_lazaros_left");
    global.cs_spr_right = asset_get_index("spr_lazaros_right");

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
        cena: "quarto", feito: false, casaco: false, chave: false, cafe: false,
        rosto: false, cortina: false, correio: false, radio: false, saida: false,
        fase: 0, t: 0, luz: 0, x: 120, cam_x: 0, andou: false,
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

function casa_start(_novo = true) {
    if (_novo) {
        global.prologo = casa_estado_novo();
        global.hora = global.cs_hora0;
    }
    casa_normaliza_estado();
    if (global.prologo.feito) return;

    global.casa_active = true;
    global.cs_troca = 0;       // 0 = sem transição; >0 = contando a passagem de porta
    global.cs_para = "";       // cena de destino da transição
    global.cs_fase = _novo ? 0 : global.prologo.fase;
    global.cs_t = _novo ? 0 : global.prologo.t;
    global.cs_luz = _novo ? 0 : global.prologo.luz;
    global.cs_x = _novo ? 120 : global.prologo.x;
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
    if (instance_exists(obj_player)) {
        obj_player.x = global.spawn_x;
        obj_player.y = global.spawn_y;
        obj_player.depth = -obj_player.y;
    }
    if (global.cs_som_passaro != -1 && audio_is_playing(global.cs_som_passaro)) audio_stop_sound(global.cs_som_passaro);
    if (global.cs_som_transito != -1 && audio_is_playing(global.cs_som_transito)) audio_stop_sound(global.cs_som_transito);
    if (global.cs_som_casa != -1 && audio_is_playing(global.cs_som_casa)) audio_stop_sound(global.cs_som_casa);
    station_start();
    global.st_mode = "inicio";
    sv_gravar();
}

// Copia o estado jogável para o save sem gravar a cada passo de movimento.
function casa_sync_state() {
    if (!variable_global_exists("prologo") || !global.casa_active) return;
    global.prologo.fase = global.cs_fase;
    global.prologo.t = global.cs_t;
    global.prologo.luz = global.cs_luz;
    global.prologo.x = global.cs_x;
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
    global.cs_t += 1;
    var _p = global.prologo;

    // O relógio continua avançando no mesmo ritmo em todas as cenas e transições.
    global.hora += minutos_por_passo;
    global.cs_luz = clamp(global.cs_luz + 0.0016, 0, 1);

    // transição de porta: só ela responde
    if (global.cs_troca > 0) { casa_troca_step(); return; }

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
            _p.msg = "A luz já subiu. A / D ou setas: andar. E: observar.";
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
    var _h = (keyboard_check(vk_right) || keyboard_check(ord("D")))
           - (keyboard_check(vk_left)  || keyboard_check(ord("A")));
    global.cs_moving = (_h != 0);
    if (_h != 0) {
        global.cs_dir = (_h > 0) ? "right" : "left";
        global.cs_anim += 0.22;
        var _max_x = (_p.cena == "rua") ? CS_RUA_FIM : CS_MAX_X;
        global.cs_x = clamp(global.cs_x + _h * 1.4, CS_MIN_X, _max_x);
        if (_p.cena == "rua") {
            global.cs_cam_x = clamp(global.cs_x - 210, 0, CS_RUA_FIM - 360);
        }
        global.cs_andou = true;
    }

    // passos amarrados ao quadro do sprite
    if (global.cs_moving) {
        global.cs_som += 1;
        if (global.cs_som >= 20) {
            global.cs_som = 0;
            som_toca((_p.cena == "rua") ? "snd_passo_concreto" : "snd_passo_chao", 0, false, 0.3);
        }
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
                { nome: "livro", x: 171, w: 14, dito: "O livro está aberto no mesmo parágrafo. A marca de café já faz parte da página." },
                { nome: "relogio", x: 216, w: 14, dito: "O relógio adianta cinco minutos. Nunca acerto os ponteiros." },
                { nome: "foto", x: 251, w: 16, dito: "A foto na beira do rio está torta. Faz tempo que não vejo as duas." },
                { nome: "roupa", x: 282, w: 10, dito: "A camisa de ontem. Amanhã eu junto." },
                { nome: "janela", x: 316, w: 22, dito: "A rua está acordando antes de mim." },
                { nome: "porta_banheiro", x: 396, w: 18 }
            ];
        case "banheiro":
            return [
                { nome: "porta_quarto", x: 28, w: 18 },
                { nome: "espelho", x: 130, w: 20 },
                { nome: "pia", x: 214, w: 24 },
                { nome: "toalha", x: 334, w: 16 },
                { nome: "porta_cozinha", x: 396, w: 18 }
            ];
        case "cozinha":
            return [
                { nome: "porta_banheiro", x: 28, w: 18 },
                { nome: "geladeira", x: 336, w: 22 },
                { nome: "chaleira", x: 236, w: 12 },
                { nome: "cafe", x: 274, w: 12 },
                { nome: "carta", x: 166, w: 14 },
                { nome: "porta_corredor", x: 396, w: 18 }
            ];
        case "corredor":
            return [
                { nome: "porta_cozinha", x: 28, w: 18 },
                { nome: "casaco", x: 126, w: 18 },
                { nome: "chaves", x: 205, w: 18 },
                { nome: "correspondencia", x: 266, w: 22 },
                { nome: "porta_sala", x: 396, w: 18 }
            ];
        case "sala":
            return [
                { nome: "porta_corredor", x: 28, w: 18 },
                { nome: "poltrona", x: 144, w: 22 },
                { nome: "radio", x: 89, w: 16 },
                { nome: "foto_sala", x: 294, w: 18 },
                { nome: "porta_rua", x: 396, w: 20 }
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

    switch (_n) {
        case "porta_banheiro": casa_troca_cena("banheiro"); return;
        case "porta_quarto": casa_troca_cena("quarto"); return;
        case "porta_cozinha": casa_troca_cena("cozinha"); return;
        case "porta_corredor": casa_troca_cena("corredor"); return;
        case "porta_sala": casa_troca_cena("sala"); return;
        case "porta_casa": casa_troca_cena("sala"); return;
        case "porta_rua":
            if (!_p.casaco || !_p.chave) {
                _p.casaco = true;
                _p.chave = true;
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
            _p.msg = _p.cortina ? "A claridade já tomou o quarto." : "O prédio em frente ainda tem as luzes acesas.";
            if (!_p.cortina) { _p.cortina = true; global.cs_luz = 1; som_toca("snd_vidro", 0, false, 0.3); }
            else som_toca("snd_passaro", 0, false, 0.16);
            break;
        case "cama": case "livro": case "relogio": case "foto": case "roupa":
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
        case "geladeira":
            _p.msg = "Leite, mostarda e um pote sem etiqueta. Melhor deixar fechado.";
            som_toca("snd_bau_abre", 0, false, 0.24);
            break;
        case "chaleira": case "cafe":
            if (!_p.cafe) {
                _p.cafe = true;
                _p.msg = "A chaleira chia baixo. Café forte, sem açúcar.";
                som_toca("snd_agua", 0, false, 0.3);
            } else _p.msg = "O café esfriou um pouco. Ainda serve.";
            break;
        case "carta": case "correspondencia":
            _p.correio = true;
            _p.msg = "Uma conta vencida e um envelope sem remetente. Guardo o envelope fechado.";
            som_toca("snd_caderno_abrir", 0, false, 0.24);
            break;
        case "casaco":
            _p.casaco = true;
            _p.msg = "O casaco ainda guarda cheiro de chuva.";
            som_toca("snd_clique_metalico", 0, false, 0.22);
            break;
        case "chaves":
            _p.chave = true;
            _p.msg = "As chaves estão onde deixei ontem.";
            som_toca("snd_clique_metalico", 0, false, 0.22);
            break;
        case "poltrona":
            _p.msg = "A almofada afundou de um lado. A costura continua aberta.";
            break;
        case "radio":
            _p.radio = true;
            _p.msg = "A previsão do tempo termina entre estática e um locutor distante.";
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
        var _ordem = ["quarto", "banheiro", "cozinha", "corredor", "sala", "rua"];
        var _origem = 0, _destino = 0;
        for (var i = 0; i < array_length(_ordem); i++) {
            if (_ordem[i] == global.cs_origem) _origem = i;
            if (_ordem[i] == global.cs_para) _destino = i;
        }
        if (_destino > _origem) global.cs_x = CS_MIN_X + 20;
        else global.cs_x = (global.cs_para == "rua") ? CS_MIN_X + 20 : CS_MAX_X - 20;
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

        switch (global.prologo.cena) {
            case "quarto":
                casa_draw_janela();
                casa_draw_mobilia();
                break;
            case "banheiro": casa_draw_banheiro(); break;
            case "cozinha": casa_draw_cozinha(); break;
            case "corredor": casa_draw_corredor(); break;
            case "sala": casa_draw_sala(); break;
        }
    }

    casa_draw_personagem();

    // Só o quarto começa escuro; a claridade não apaga nos outros cômodos.
    var _esc = (global.prologo.cena == "quarto" && global.cs_fase < 3)
        ? (1 - global.cs_luz) * 0.66 : 0;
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
    draw_surface_ext(global.cs_surf, 0, CS_OFF, CS_Z, CS_Z, 0, c_white, 1);

    if (global.prologo.cena == "quarto") casa_luz_tela();
    casa_draw_ui();
}

function casa_draw_banheiro() {
    draw_set_color(make_color_rgb(156, 162, 146));
    for (var _col = 0; _col < CS_W; _col += 22) {
        draw_rectangle(_col, 34, _col + 1, 188, false);
        draw_rectangle(0, 34 + (_col mod 5) * 18, CS_W, 35 + (_col mod 5) * 18, false);
    }
    // Espelho e pia: o reflexo simples muda ao lavar o rosto.
    draw_set_color(global.cs_mad2);
    draw_rectangle(98, 56, 160, 112, false);
    draw_set_color(make_color_rgb(156, 178, 170));
    draw_rectangle(103, 61, 155, 107, false);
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
    draw_set_color(global.cs_mad);
    draw_rectangle(8, 142, 30, 194, false);
    draw_rectangle(396, 142, 418, 194, false);
}

function casa_draw_cozinha() {
    casa_draw_janela();
    // Armários gastos, bancada e louça usada no café da manhã.
    draw_set_color(global.cs_mad2);
    draw_rectangle(48, 74, 120, 134, false);
    draw_rectangle(132, 74, 202, 134, false);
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
    draw_set_color(global.cs_mad);
    draw_rectangle(8, 142, 30, 194, false);
    draw_rectangle(396, 142, 418, 194, false);
}

function casa_draw_corredor() {
    // Molduras de fotos desbotadas, cabide, chaves e correspondência no aparador.
    draw_set_color(global.cs_mad2);
    draw_rectangle(48, 60, 86, 112, false);
    draw_rectangle(106, 70, 134, 108, false);
    draw_rectangle(170, 70, 188, 118, false);
    draw_set_color(global.cs_papel2);
    draw_rectangle(52, 64, 82, 108, false);
    draw_rectangle(110, 74, 130, 104, false);
    draw_set_color(make_color_rgb(60, 78, 64));
    draw_rectangle(56, 72, 78, 92, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(168, 124, 190, 128, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(146, 128, 210, 194, false);
    // Casaco pendurado.
    draw_set_color(make_color_rgb(58, 60, 54));
    draw_triangle(118, 100, 136, 100, 126, 122, false);
    draw_rectangle(118, 116, 136, 150, false);
    draw_set_color(global.cs_metal);
    draw_rectangle(202, 137, 206, 145, false);
    // Envelope e conta no aparador.
    draw_set_color(global.cs_papel);
    draw_rectangle(246, 164, 286, 174, false);
    draw_set_color(global.cs_orange);
    draw_line(249, 164, 266, 172);
    draw_line(283, 164, 266, 172);
    draw_set_color(global.cs_pale);
    draw_rectangle(302, 162, 320, 168, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(8, 142, 30, 194, false);
    draw_rectangle(396, 142, 418, 194, false);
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
    draw_set_color(global.cs_chao2);
    draw_rectangle(62, 172, 70, 194, false);
    draw_rectangle(198, 172, 206, 194, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(238, 158, 322, 166, false);
    draw_rectangle(244, 166, 250, 194, false);
    draw_rectangle(310, 166, 316, 194, false);
    // Rádio com escala apagada e fotografia de costas para a parede.
    draw_set_color(global.cs_tinta);
    draw_rectangle(70, 94, 112, 130, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(66, 90, 116, 126, false);
    draw_set_color(global.cs_pale);
    draw_rectangle(76, 100, 104, 112, false);
    draw_set_color(global.cs_mad2);
    draw_rectangle(278, 72, 310, 106, false);
    draw_set_color(global.cs_papel2);
    draw_rectangle(282, 76, 306, 102, false);
    draw_set_color(global.cs_mad);
    draw_rectangle(8, 142, 30, 194, false);
    draw_rectangle(396, 142, 418, 194, false);
}

function casa_rua_ret(_x0, _y0, _x1, _y1, _cor) {
    draw_set_color(_cor);
    draw_rectangle(_x0 - global.cs_cam_x, _y0, _x1 - global.cs_cam_x, _y1, false);
}

function casa_draw_rua() {
    var _cam = global.cs_cam_x;
    draw_set_color(make_color_rgb(118, 132, 128));
    draw_rectangle(0, 0, CS_W, 138, false);
    // Fachadas e telhados na escala da praça; a cidade desliza com Lazaros.
    casa_rua_ret(0, 72, 204, 186, make_color_rgb(82, 76, 62));
    casa_rua_ret(14, 52, 188, 76, make_color_rgb(56, 54, 46));
    casa_rua_ret(226, 58, 432, 186, make_color_rgb(106, 84, 62));
    casa_rua_ret(238, 42, 420, 62, make_color_rgb(62, 54, 44));
    casa_rua_ret(470, 80, 670, 186, make_color_rgb(94, 96, 82));
    casa_rua_ret(702, 48, 900, 186, make_color_rgb(88, 76, 62));
    casa_rua_ret(918, 60, 1120, 186, make_color_rgb(72, 78, 72));

    // Janelas com luz de manhã e uma padaria ainda fechada.
    for (var _i = 0; _i < 9; _i++) {
        var _wx = 32 + _i * 42 - _cam;
        draw_set_color((_i mod 3 == 0) ? make_color_rgb(198, 178, 124) : make_color_rgb(52, 62, 60));
        draw_rectangle(_wx, 94 + (_i mod 2) * 12, _wx + 18, 122 + (_i mod 2) * 12, false);
    }
    casa_rua_ret(236, 132, 422, 140, make_color_rgb(42, 34, 26));
    casa_rua_ret(250, 94, 402, 126, make_color_rgb(152, 126, 86));
    casa_rua_ret(260, 100, 390, 118, make_color_rgb(74, 68, 54));
    // Calçada e rua.
    casa_rua_ret(0, 178, CS_RUA_FIM + 40, 196, make_color_rgb(142, 132, 108));
    casa_rua_ret(0, 196, CS_RUA_FIM + 40, CS_H, make_color_rgb(54, 52, 48));
    for (var _m = 0; _m < 12; _m++) {
        var _mx = _m * 110 + 18 - _cam;
        draw_set_color(make_color_rgb(112, 98, 72));
        draw_rectangle(_mx, 214, _mx + 38, 215, false);
    }
    // Poste, caixa postal e ponto de ônibus.
    casa_rua_ret(548, 94, 554, 178, make_color_rgb(46, 44, 38));
    casa_rua_ret(538, 88, 564, 94, make_color_rgb(42, 38, 30));
    casa_rua_ret(596, 150, 616, 177, make_color_rgb(126, 74, 52));
    casa_rua_ret(594, 148, 618, 153, make_color_rgb(172, 122, 78));
    casa_rua_ret(820, 116, 824, 178, make_color_rgb(48, 52, 48));
    casa_rua_ret(794, 114, 862, 120, make_color_rgb(64, 68, 58));
    casa_rua_ret(790, 106, 866, 112, make_color_rgb(166, 152, 118));
    // Um vizinho espera o ônibus; fundo, sem interromper o caminho.
    casa_rua_ret(846, 154, 852, 176, make_color_rgb(42, 42, 38));
    casa_rua_ret(842, 136, 856, 154, make_color_rgb(76, 68, 54));
    casa_rua_ret(1002, 86, 1104, 178, make_color_rgb(78, 84, 76));
    casa_rua_ret(1014, 100, 1092, 178, make_color_rgb(118, 108, 84));
    casa_rua_ret(1032, 128, 1070, 178, make_color_rgb(42, 46, 42));
    // Pequenas irregularidades de calçada: rachaduras e uma folha caída.
    for (var _d = 0; _d < 7; _d++) {
        var _dx = 96 + _d * 147 - _cam;
        draw_set_color(make_color_rgb(86, 80, 66));
        draw_line(_dx, 183, _dx + 8, 187);
    }
    draw_set_color(make_color_rgb(146, 112, 58));
    draw_triangle(436 - _cam, 190, 444 - _cam, 186, 449 - _cam, 192, false);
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

    // ---- relógio de parede ----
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
    var _x = floor(global.cs_x - ((global.prologo.cena == "rua") ? global.cs_cam_x : 0));
    var _y = CS_FEET;

    if (global.cs_fase == 0) {
        // deitado: o cobertor e a cabeça
        draw_set_color(global.cs_tec2);
        draw_rectangle(_x - 18, _y - 24, _x + 18, _y - 8, false);
        draw_set_color(global.cs_tinta);
        draw_rectangle(_x - 14, _y - 29, _x - 4, _y - 19, false);
        return;
    }

    // sombra
    draw_set_color(c_black);
    draw_set_alpha(0.35);
    draw_ellipse(_x - 12, _y - 3, _x + 12, _y + 3, false);
    draw_set_alpha(1);

    // sentado: o corpo sobe dos pés até a altura de pé
    var _h = floor(32 * (0.55 + 0.45 * global.cs_pe));
    var _altura = _h * CS_SPR;
    var _spr = global.cs_spr_down;
    if (global.cs_dir == "left")  _spr = global.cs_spr_left;
    else if (global.cs_dir == "right") _spr = global.cs_spr_right;
    else if (global.cs_dir == "up") _spr = global.cs_spr_up;
    if (_spr == -1) _spr = asset_get_index("spr_lazaros_down");   // -1: o jogo não quebra

    var _img = global.cs_moving ? floor(global.cs_anim) mod 4 : 0;
    draw_sprite_part_ext(_spr, _img, 0, 0, 16, _h,
        _x - 8 * CS_SPR, _y - _altura, CS_SPR, CS_SPR, c_white, 1);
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
    draw_circle(_sx, 196 * CS_Z + CS_OFF, 150, false);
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
        : "A / D ou setas: andar    E: interagir    F9: salvar");

    // Comentário contextual ou próximo passo, sem cobrir a cena.
    draw_set_font(fnt_jogo);
    draw_set_color(global.cs_pale);
    var _linha = _p.msg_t > 0 ? _p.msg
        : (_rua ? "Siga a rua até a delegacia."
                : "Explore a casa no seu ritmo. A porta da sala leva à rua.");
    draw_text_ext(24, 648, _linha, 22, 1220);

    // Dica contextual junto ao personagem.
    if (_p.hint_t > 0 && _p.msg_t <= 0) {
        draw_set_halign(fa_center);
        draw_set_color(c_white);
        draw_set_font(fnt_jogo_peq);
        var _x = (global.cs_x - (_rua ? global.cs_cam_x : 0)) * CS_Z;
        var _altura = (global.cs_fase == 0) ? 21 * CS_Z
            : floor(32 * (0.55 + 0.45 * global.cs_pe)) * CS_SPR * CS_Z;
        var _y = CS_FEET * CS_Z + CS_OFF - _altura - 20;
        draw_text(_x, _y, _p.hint);
        draw_set_halign(fa_left);
    }
    draw_set_color(c_white);
    draw_set_alpha(1);
}
