// ===== obj_player: EVENTO STEP =====
// Dentro da casa ou lendo o caderno o jogador fica parado
if (global.interior || global.nb_open || global.dlg_open || global.theory_mode != 0 || global.chase_active || global.station_active || global.porta_active) {
    image_speed = 0;
    vel_x = 0;
    vel_y = 0;
    exit;
}

var _h = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A")));
var _v = (keyboard_check(vk_down)  || keyboard_check(ord("S"))) - (keyboard_check(vk_up)   || keyboard_check(ord("W")));
var _moving = (_h != 0 || _v != 0);

if (_h != 0 && _v != 0) { _h *= 0.7071; _v *= 0.7071; }

// Aceleração: a velocidade se aproxima do alvo aos poucos (não arranca nem para de repente)
vel_x += (_h * spd - vel_x) * 0.22;
vel_y += (_v * spd - vel_y) * 0.22;
if (abs(vel_x) < 0.03) vel_x = 0;
if (abs(vel_y) < 0.03) vel_y = 0;

// Move um eixo de cada vez, respeitando as colisões do mapa
var _nx = x + vel_x;
if (world_feet_free(_nx, y)) x = _nx;
var _ny = y + vel_y;
if (world_feet_free(x, _ny)) y = _ny;

depth = -y;   // quem está mais abaixo aparece na frente

// Direção
if (_v > 0) facing = "down";
else if (_v < 0) facing = "up";
else if (_h < 0) facing = "left";
else if (_h > 0) facing = "right";

if (has_sprites) {
    switch (facing) {
        case "down":  sprite_index = spr_down;  break;
        case "up":    sprite_index = spr_up;    break;
        case "left":  sprite_index = spr_left;  break;
        case "right": sprite_index = spr_right; break;
    }
    // A animação acompanha a velocidade real (não congela no meio do arranque)
    var _rapidez = min(1, point_distance(0, 0, vel_x, vel_y) / spd);
    image_speed = _moving ? (0.35 + 0.65 * _rapidez) : 0;
    if (!_moving) image_index = 0;
}

// Passos: um som a cada ~14 px andados, mudando com o chão (grama, pedra, terra)
if (_moving) {
    passo_dist += point_distance(0, 0, vel_x, vel_y);
    if (passo_dist >= 14) {
        passo_dist = 0;
        som_toca(som_passo_nome(), 0);
    }
} else {
    passo_dist = 0;
}

// Portas das casas (os pés do jogador logo abaixo da porta)
door_hint = 0;
if (abs(x - (20 * 16 + 48)) < 20 && y >= 14 * 16 && y < 14 * 16 + 28) door_hint = 1;        // casa da esquerda: abre
else if (abs(x - (42 * 16 + 48)) < 20 && y >= 14 * 16 && y < 14 * 16 + 28) door_hint = 2;   // casa da direita: trancada
else if (point_distance(x, y, global.spawn_x, global.spawn_y) < 22) door_hint = 3;           // entrada sul da praça: volta para a delegacia

// Examinar / entrar (E)
if (keyboard_check_pressed(ord("E"))) {
    if (door_hint == 1) {
        porta_start();          // animação da porta abrindo antes de entrar na casa
    } else if (door_hint == 2) {
        global.msg = "Trancada. Ninguém atende.";
        global.msg_timer = 120;
        som_toca_varios(["snd_trancado", "snd_negado"]);   // porta dura, não abre
    } else if (door_hint == 3) {
        som_toca("snd_porta_abre");
        station_start();               // volta para a delegacia (o tempo para enquanto ele está lá)
        global.st_mode = "volta";
    } else if (instance_exists(obj_npc) && point_distance(x, y, instance_nearest(x, y, obj_npc).x, instance_nearest(x, y, obj_npc).y) < 28) {
        instance_nearest(x, y, obj_npc).talk();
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