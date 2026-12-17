// ===== obj_clock: EVENTO STEP =====
ui_update_device();
ui_sync_legacy();

// Componentes que usam a pilha recebem entrada exclusivamente no estado do topo.
if (global.ui.manual_override) {
    ui_dispatch_step();
    exit;
}

// Menu principal: enquanto ele esta aberto, o jogo inteiro espera por ele
if (global.me_open) {
    menu_step();
    exit;
}

// Pausa: so abre durante o jogo livre, sem sobrepor outra tela ou interface.
if (global.pause_open) {
    menu_pause_step();
    exit;
}

// Visor 3D da anomalia temporal (tecla V)
if (variable_global_exists("anom3d_open") && global.anom3d_open) {
    anomaly3d_step();
    exit;
}
anomaly3d_step();

if (!global.inv_open && keyboard_check_pressed(ord("V"))
    && !global.me_open && !global.pause_open && !global.nb_open && !global.mu_open
    && !global.dlg_open && !global.in_open && !global.chase_active && !global.car_active
    && !global.porta_active && !global.int_zoom && !global.cs_zoom && !global.cs_geladeira
    && (instance_exists(obj_theory) == false || global.theory_mode == 0)) {
    global.anom3d_open = true;
    som_toca("snd_item_estranho", 0, false, 0.35);
    exit;
}

// Inventario em tempo real (tecla I ou Select/Back): nao pausa a acao ao redor.
inventory_toast_step();
var _inv_was_open = global.inv_open;
if (global.inv_open) {
    inventory_step();
}

// Lanterna tatica (tecla L na praca) e guia de controles (tecla H)
if (!_inv_was_open && keyboard_check_pressed(ord("H"))
    && !global.me_open && !global.pause_open && !global.dlg_open) {
    global.op_controls_hud = !global.op_controls_hud;
    som_toca("snd_clique");
}
if (!_inv_was_open && (keyboard_check_pressed(ord("L")) || keyboard_check_pressed(ord("F")))
    && inventory_pode_abrir()
    && !global.me_open && !global.pause_open
    && !global.interior && !global.nb_open && !global.mu_open
    && !global.dlg_open && !global.in_open && !global.chase_active && !global.car_active
    && !global.porta_active && !global.int_zoom && !global.cs_zoom && !global.cs_geladeira
    && (!global.casa_active || (global.cs_troca <= 0 && global.cs_entrada <= 0 && global.cs_fase == 3))
    && (!global.station_active || global.st_state == 1)) {
    if (!variable_global_exists("inv_equipped") || global.inv_equipped != "lanterna_tatica") {
        global.inv_flashlight = false;
        var _aviso = "Selecione a lanterna como item principal na jaqueta [I].";
        if (global.casa_active && is_struct(global.prologo)) {
            global.prologo.msg = _aviso;
            global.prologo.msg_t = 160;
        } else if (global.station_active) {
            global.st_hint = _aviso;
            global.st_hint_t = 160;
        } else {
            global.msg = _aviso;
            global.msg_timer = 160;
        }
        som_toca("snd_negado", 0, false, 0.22);
    } else if (global.inv_battery > 0) {
        global.inv_flashlight = !global.inv_flashlight;
        som_toca("snd_clique_metalico", 0, false, 0.28);
    } else {
        global.inv_flashlight = false;
        var _sem_bat = "Bateria da lanterna esgotada. Use pilhas na jaqueta [I].";
        if (global.casa_active && is_struct(global.prologo)) {
            global.prologo.msg = _sem_bat;
            global.prologo.msg_t = 150;
        } else if (global.station_active) {
            global.st_hint = _sem_bat;
            global.st_hint_t = 150;
        } else {
            global.msg = _sem_bat;
            global.msg_timer = 150;
        }
        som_toca("snd_negado", 0, false, 0.22);
    }
}
if (global.inv_flashlight) {
    var _ppos = luz_lanterna_origem_gui();
    if (!is_undefined(_ppos)) {
        global.inv_aim_angle = point_direction(_ppos.x, _ppos.y, device_mouse_x_to_gui(0), device_mouse_y_to_gui(0));
    }
    global.inv_battery = max(0, global.inv_battery - 0.012);
    if (global.inv_battery <= 0) {
        global.inv_flashlight = false;
        global.msg = "A bateria da lanterna acabou.";
        global.msg_timer = 150;
    }
}

// Reacao dos NPCs da praca ao apontar a lanterna no rosto
if (!variable_global_exists("inv_npc_flash_cd")) global.inv_npc_flash_cd = 0;
if (global.inv_npc_flash_cd > 0) global.inv_npc_flash_cd -= 1;
if (global.inv_flashlight && global.inv_npc_flash_cd <= 0
    && !global.casa_active && !global.station_active && !global.interior
    && !global.dlg_open && !global.inv_open && instance_exists(obj_player) && instance_exists(obj_npc)) {
    var _mgx = device_mouse_x_to_gui(0);
    var _mgy = device_mouse_y_to_gui(0);
    var _nn = instance_number(obj_npc);
    for (var ni = 0; ni < _nn; ni++) {
        var _npc = instance_find(obj_npc, ni);
        if (point_distance(obj_player.x, obj_player.y, _npc.x, _npc.y) > 170) continue;
        var _ng = ui_world_to_gui(_npc.x, _npc.y - 16);
        if (point_distance(_mgx, _mgy, _ng.x, _ng.y) < 42) {
            global.msg = _npc.npc_name + ": Ei! Tira essa luz da minha cara!";
            global.msg_timer = 130;
            global.inv_npc_flash_cd = 360;
            break;
        }
    }
}

// Chuva ambiente sutil na praca a noite
if (!variable_global_exists("rain_snd_id")) global.rain_snd_id = -1;
var _in_street_rain = (!global.me_open && !global.pause_open && !global.casa_active
    && !global.station_active && !global.interior && !global.chase_active
    && !global.car_active && !global.porta_active
    && (!variable_global_exists("op_rain") || global.op_rain));
if (_in_street_rain) {
    if (global.rain_snd_id == -1 || !audio_is_playing(global.rain_snd_id)) {
        var _rsnd = asset_get_index("snd_whoosh_vento");
        if (_rsnd != -1) {
            var _vol = variable_global_exists("snd_vol") ? global.snd_vol : 1;
            global.rain_snd_id = audio_play_sound(_rsnd, 2, true, 0.06 * _vol);
        }
    }
} else if (global.rain_snd_id != -1 && audio_is_playing(global.rain_snd_id)) {
    audio_stop_sound(global.rain_snd_id);
    global.rain_snd_id = -1;
}

if (!_inv_was_open && keyboard_check_pressed(vk_escape) && menu_pause_pode_abrir()) {
    menu_pause_abrir();
    exit;
}
if (!_inv_was_open && inventory_toggle_pressed()
    && !global.me_open && !global.pause_open
    && !global.nb_open && !global.mu_open
    && !global.dlg_open && !global.in_open
    && !global.chase_active && !global.car_active && !global.porta_active
    && !global.int_zoom && !global.cs_zoom && !global.cs_geladeira
    && global.time_loop_flash <= 0
    && (!global.casa_active || (global.cs_troca <= 0 && global.cs_entrada <= 0 && !(global.cs_fase == 0 && global.cs_t < 30)))
    && (!global.station_active || global.st_state == 1)
    && (instance_exists(obj_theory) == false || global.theory_mode == 0)) {
    inventory_open();
}

// F9: save manual (MEM + L + contadores + MUNDO)
if (keyboard_check_pressed(vk_f9)) {
    if (global.casa_active) casa_sync_state();
    var _salvou = sv_gravar();
    if (global.casa_active) {
        global.prologo.msg = _salvou ? "Save gravado." : "Nao foi possivel salvar.";
        global.prologo.msg_t = _salvou ? 200 : 240;
    } else if (_salvou) {
        global.msg = "Save gravado.";
        global.msg_timer = 200;
    } else {
        global.msg = "Nao foi possivel salvar.";
        global.msg_timer = 240;
    }
}

// F2/F3: liga e desliga o granulado e as barras cinematograficas (scr_luz)
if (keyboard_check_pressed(vk_f2)) {
    global.op_grain = !global.op_grain;
    global.msg = global.op_grain ? "Granulado: ligado." : "Granulado: desligado.";
    global.msg_timer = 120;
}
if (keyboard_check_pressed(vk_f3)) {
    global.op_letterbox = !global.op_letterbox;
    global.msg = global.op_letterbox ? "Barras cinematograficas: ligadas." : "Barras cinematograficas: desligadas.";
    global.msg_timer = 120;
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

// Prólogo (a casa do Lazaros): só ele responde; o tempo do dia avança dentro dele.
if (global.casa_active) {
    casa_step();
    exit;
}

// Mural de investigação (tecla M): pausa o que estiver rodando
if (global.mu_open) {
    mural_step();
    exit;
}
if (!global.inv_open && keyboard_check_pressed(ord("M"))) {
    mural_open();
    exit;
}

// Cutscene de carro (delegacia -> cidade do crime)
if (global.car_active) {
    car_cutscene_step();
    exit;
}

// Delegacia (início do jogo e retornos): só ela responde; Tab abre o caderno depois que o Lazaros pode andar
if (global.station_active) {
    if (global.nb_open) {
        notebook_step();
        exit;
    }
    if (!global.inv_open && keyboard_check_pressed(vk_tab) && global.st_state == 1 && !global.dlg_open) {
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
if (!global.inv_open && keyboard_check_pressed(vk_tab)) {
    notebook_open();
    exit;
}

// Dentro da casa o tempo para e o mouse controla a tela.
// Se o inventario estava aberto no inicio do frame, a casa nao responde: o Esc
// que fecha a jaqueta nao pode sair da investigacao no mesmo toque.
if (global.interior) {
    if (!_inv_was_open) interior_step();
    exit;
}

// Conversa aberta ou tela de teoria: o tempo para
if (global.dlg_open) {
    if (global.in_open) interrog_step();
    else dialog_step();
    exit;
}
if (!global.inv_open && instance_exists(obj_theory) && keyboard_check_pressed(ord("T"))) {
    if (global.theory_mode == 0) {
        global.theory_mode = 1;
        global.theory_selected = -1;
    } else {
        global.theory_mode = 0;
    }
    exit;
}
if (global.theory_mode != 0) exit;

global.hora += minutos_por_passo;
// M15 — o terceiro tempo (o tempo do loop) avanca junto com o dia
if (variable_global_exists("tercelho")) global.tercelho.min += minutos_por_passo;

// M12 — a badalada das 21h07 (o numero de badaladas muda entre loops)
if (global.badalo_restam > 0) {
    global.badalo_t -= 1;
    if (global.badalo_t <= 0) {
        tl_badalo_som(1);
        global.badalo_restam -= 1;
        global.badalo_t = 40;          // pausa entre uma badalada e outra
    }
} else if (!global.badalou && global.hora >= 21 * 60 + 7) {
    global.badalou = true;
    global.badalo_restam = tl_badalo(global.loop);
    global.badalo_t = 0;
}

if (global.hora >= 24 * 60) {
    // Fim do dia: o dia recomeça (loop temporal)
    
    // Teoria: garantir que instancia existe
    if (!instance_exists(global.theory_obj)) {
        global.theory_obj = instance_create_layer(0, 0, "Instances", obj_theory);
        global.theory_obj.depth = 50;
    }
    
    // O loop muda: zera a camada MUNDO (evidence_data, contadores de pista,
    // caso) e mantem a MEMORIA (caderno, mural, confianca, timeline).
    // lp_novo tambem detecta as contradicoes entre os dois mundos e monta o
    // mundo do proximo loop.
    lp_novo();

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
