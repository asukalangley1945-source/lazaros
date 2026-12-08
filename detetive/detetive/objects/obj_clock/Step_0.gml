// ===== obj_clock: EVENTO STEP =====
// Menu principal: enquanto ele esta aberto, o jogo inteiro espera por ele
if (global.me_open) {
    menu_step();
    exit;
}

// Clarão do loop: a tela vai a branco e o Lazaros acorda na delegacia (time_loop_flash: 60 -> 0)
if (global.time_loop_flash > 0) {
    global.time_loop_flash--;
    if (global.time_loop_flash == 30) {
        // auge do clarão: troca a cena por baixo do branco
        station_start();
        global.st_mode = "loop";
        global.st_state = 1;           // sem o escurecer da entrada: o branco some e a delegacia aparece
        if (instance_exists(obj_player)) {
            obj_player.x = global.spawn_x;
            obj_player.y = global.spawn_y;
            obj_player.depth = -obj_player.y;
        }
    }
    exit;
}

// Animação da porta (entrando na casa do crime): só ela responde, o tempo para
if (global.porta_active) {
    porta_step();
    exit;
}

// Mural de investigação (tecla M): pausa o que estiver rodando
if (global.mu_open) {
    mural_step();
    exit;
}
if (keyboard_check_pressed(ord("M"))) {
    mural_open();
    exit;
}

// Delegacia (início do jogo e retornos): só ela responde; Tab abre o caderno depois que o Lazaros pode andar
if (global.station_active) {
    if (global.nb_open) {
        notebook_step();
        exit;
    }
    if (keyboard_check_pressed(vk_tab) && global.st_state == 1 && !global.dlg_open) {
        notebook_open();
        exit;
    }
    station_step();
    exit;
}

// Perseguição: só ela responde
if (global.chase_active) {
    chase_step();
    exit;
}

// Caderno aberto: o tempo para e só o caderno responde
if (global.nb_open) {
    notebook_step();
    exit;
}
if (keyboard_check_pressed(vk_tab)) {
    notebook_open();
    exit;
}

// Dentro da casa o tempo para e o mouse controla a tela
if (global.interior) {
    interior_step();
    exit;
}

// Conversa aberta ou tela de teoria: o tempo para
if (global.dlg_open) {
    if (global.in_open) interrog_step();
    else dialog_step();
    exit;
}
if (global.theory_mode != 0) exit;

global.hora += minutos_por_passo;

if (global.hora >= 24 * 60) {
    // Fim do dia: o dia recomeça (loop temporal)
    
    // Teoria: garantir que instancia existe
    if (!instance_exists(global.theory_obj)) {
        global.theory_obj = instance_create_layer(0, 0, "Instances", obj_theory);
        global.theory_obj.depth = 50;
    }
    
    // === DETECTAR CONTRADIÇÕES ENTRE LOOPS ===
    var _contradiction_count = 0;
    var _keys = ds_map_keys_to_array(global.evidence_data);
    for (var i = 0; i < array_length(_keys); i++) {
        var _key = _keys[i];
        var _current_text = global.evidence_data[? _key];
        // Se esse item já existia no loop anterior com texto diferente: contradição
        if (ds_map_exists(global.evidence_prev, _key)) {
            var _prev_text = global.evidence_prev[? _key];
            if (_current_text != _prev_text) {
                _contradiction_count++;
                global.contradiction_key = _key;
                global.contradiction_old = _prev_text;
                global.contradiction_new = _current_text;
                global.msg = "CONTRADIÇÃO em " + _key + ": a versão mudou entre os loops.";
                global.msg_timer = 300;
            }
        }
    }

    // Acumular total de contradições para a teoria
    global.theory_contradiction_count += _contradiction_count;

    // Guardar o estado atual para comparar no próximo loop
    ds_map_copy(global.evidence_prev, global.evidence_data);
    
    global.dia += 1;
    global.loop += 1;
    global.hora = 6 * 60;
    if (instance_exists(obj_background)) obj_background.set_loop(global.loop);
    // NOVO: Apagar caderno no primeiro loop (as pistas ainda não aconteceram nesse loop)
    if (global.loop == 1) {
        // Resetar tudo para o novo loop: caderno, pistas e vizinha ouvida
        global.notebook = [];
        global.clues_found = 0;
        global.int_talked = false;
    }
    global.msg = "Amanheceu de novo. Loop " + string(global.loop) + ": alguma coisa na cidade mudou.";
    global.msg_timer = 240;
    
    // Primeiro loop (logo depois da perseguição): o clarão leva o Lazaros de volta à delegacia, só uma vez
    if (global.loop == 1 && !global.station_returned) {
        global.station_returned = true;
        global.time_loop_flash = 60;   // 30 quadros escurecendo para branco + 30 clareando (a troca é no Step, no topo)
    }
}
if (global.msg_timer > 0) global.msg_timer--;

// Câmera segue o jogador com suavização (aproxima aos poucos do alvo)
if (instance_exists(obj_player)) {
    var _cx = clamp(obj_player.x - 213, 0, room_width - 426);
    var _cy = clamp(obj_player.y - 130, 0, room_height - 240);
    cam_x += (_cx - cam_x) * 0.22;
    cam_y += (_cy - cam_y) * 0.22;
    // round(): o mundo não pode ser desenhado em posição fracionada (pixel art)
    camera_set_view_pos(cam, round(cam_x), round(cam_y));
}
