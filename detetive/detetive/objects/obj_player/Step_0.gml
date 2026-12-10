// ===== obj_player: EVENTO STEP =====
// Nas telas especiais, o Lazaros do mapa fica parado; o prólogo controla cena própria.
if (global.me_open || global.pause_open
    || (keyboard_check_pressed(vk_escape) && menu_pause_pode_abrir())
    || global.casa_active || global.interior || global.nb_open || global.inv_open || global.dlg_open
    || global.theory_mode != 0 || global.chase_active || global.car_active || global.station_active || global.porta_active
    || global.ui.blocks_gameplay()) {
    image_speed = 0;
    vel_x = 0;
    vel_y = 0;
    passo_quadro = -1;
    exit;
}

var _h = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A")));
var _v = (keyboard_check(vk_down)  || keyboard_check(ord("S"))) - (keyboard_check(vk_up)   || keyboard_check(ord("W")));
if (global.ui.last_device == "gamepad") {
    var _pad_x = ui_axis_x();
    var _pad_y = ui_axis_y();
    if (abs(_pad_x) > 0.2) _h = _pad_x;
    if (abs(_pad_y) > 0.2) _v = _pad_y;
}
var _moving = (_h != 0 || _v != 0);
var _sprint = keyboard_check(vk_shift);
var _cur_spd = spd * (_sprint ? 1.65 : 1);

// Diagonal não é mais lenta que o lado
if (_h != 0 && _v != 0) { _h *= 0.7071; _v *= 0.7071; }

// Aceleração: chega na velocidade do alvo aos poucos; sem botão, freia mais firme
if (_moving) {
    vel_x += (_h * _cur_spd - vel_x) * acel;
    vel_y += (_v * _cur_spd - vel_y) * acel;
} else {
    vel_x *= freio;
    vel_y *= freio;
    if (abs(vel_x) < 0.02) vel_x = 0;
    if (abs(vel_y) < 0.02) vel_y = 0;
}

// Move um eixo de cada vez, respeitando as colisões do mapa
// (por eixo, para ele deslizar ao longo da parede em vez de parar seco)
var _nx = x + vel_x;
if (world_feet_free(_nx, y)) x = _nx;
var _ny = y + vel_y;
if (world_feet_free(x, _ny)) y = _ny;

depth = -y;   // quem está mais abaixo aparece na frente

// Direção: segue o movimento real (ou a mira da lanterna quando parado)
if (abs(vel_x) > abs(vel_y)) facing = (vel_x > 0) ? "right" : "left";
else if (abs(vel_y) > 0.05)  facing = (vel_y > 0) ? "down" : "up";
else if (variable_global_exists("inv_flashlight") && global.inv_flashlight && variable_global_exists("inv_aim_angle")) {
    var _ang = global.inv_aim_angle;
    if (_ang >= 45 && _ang < 135) facing = "up";
    else if (_ang >= 135 && _ang < 225) facing = "left";
    else if (_ang >= 225 && _ang < 315) facing = "down";
    else facing = "right";
}

if (has_sprites) {
    switch (facing) {
        case "down":  sprite_index = spr_down;  break;
        case "up":    sprite_index = spr_up;    break;
        case "left":  sprite_index = spr_left;  break;
        case "right": sprite_index = spr_right; break;
    }
    // A animação acompanha a velocidade real (não congela no meio do arranque)
    var _rapidez = min(1.65, point_distance(0, 0, vel_x, vel_y) / spd);
    image_speed = _moving ? (0.55 + 0.45 * _rapidez) : 0;
    if (!_moving) image_index = 0;
}

// Passos: amarrados ao quadro do sprite (um pé no quadro 0, outro no 2),
// assim o som sai junto com a animação. Sem sprite, caí no distância.
if (has_sprites && _moving) {
    var _q = floor(image_index) mod 4;
    if (_q != passo_quadro) {
        passo_quadro = _q;
        if (_q == 0 || _q == 2) {
            som_toca(som_passo_nome(), 0);
            if (_sprint) {
                som_toca("snd_poeira", 0, false, 0.12);
                array_push(sprint_dust, {
                    x: x + random_range(-3, 3),
                    y: y + random_range(-2, 1),
                    r: random_range(1.6, 2.6),
                    alpha: 0.55,
                    vx: -vel_x * 0.25,
                    vy: -0.15
                });
            }
        }
    }
} else if (!has_sprites && _moving) {
    passo_dist += point_distance(0, 0, vel_x, vel_y);
    if (passo_dist >= 16) {
        passo_dist = 0;
        som_toca(som_passo_nome(), 0);
    }
} else {
    passo_quadro = -1;
    passo_dist = 0;
}

// Atualiza poeirinha da corrida
for (var di = array_length(sprint_dust) - 1; di >= 0; di--) {
    var _d = sprint_dust[di];
    _d.x += _d.vx;
    _d.y += _d.vy;
    _d.r += 0.05;
    _d.alpha -= 0.035;
    if (_d.alpha <= 0) array_delete(sprint_dust, di, 1);
}

// Portas das casas (os pés do jogador logo abaixo da porta)
door_hint = 0;
if (abs(x - (20 * 16 + 48)) < 20 && y >= 14 * 16 && y < 14 * 16 + 28) door_hint = 1;        // casa da esquerda: abre
else if (abs(x - (42 * 16 + 48)) < 20 && y >= 14 * 16 && y < 14 * 16 + 28) door_hint = 2;   // casa da direita: trancada
else if (point_distance(x, y, global.spawn_x, global.spawn_y) < 22) door_hint = 3;           // entrada sul da praça: volta para a delegacia

// Examinar / entrar (E)
var _interact_pressed = keyboard_check_pressed(ord("E"));
if (!_interact_pressed && global.ui.pad_id >= 0) {
    _interact_pressed = gamepad_button_check_pressed(global.ui.pad_id, gp_face1);
}
if (_interact_pressed) {
    if (door_hint == 1) {
        porta_start();          // animação da porta abrindo antes de entrar na casa
    } else if (door_hint == 2) {
        if (global.loop >= 1 && global.prologo.feito) {
            casa_revisita();
        } else {
            global.msg = "Trancada. Ninguém atende.";
            global.msg_timer = 120;
            som_toca_varios(["snd_trancado", "snd_negado"]);   // porta dura, não abre
        }
    } else if (door_hint == 3) {
        som_toca("snd_porta_abre");
        station_start();               // volta para a delegacia (o tempo para enquanto ele está lá)
        global.st_mode = "volta";
    } else if (instance_exists(obj_npc) && point_distance(x, y, instance_nearest(x, y, obj_npc).x, instance_nearest(x, y, obj_npc).y) < 28) {
        instance_nearest(x, y, obj_npc).talk();
    } else if (nb_note_proximo(x, y) >= 0) {
        nb_note_ler(nb_note_proximo(x, y));   // M8: bilhete do detetive
    } else {
        var _c = instance_nearest(x, y, obj_clue);
        if (_c != noone && point_distance(x, y, _c.x, _c.y) < 24) {
            _c.examine();
        } else {
            global.msg = "Nada de interessante aqui.";
            global.msg_timer = 90;
        }
    }
}