// ===== obj_player: EVENTO STEP =====
// Dentro da casa ou lendo o caderno o jogador fica parado
if (global.interior || global.nb_open || global.dlg_open || global.theory_mode != 0 || global.chase_active || global.station_active) {
    image_speed = 0;
    exit;
}

var _h = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A")));
var _v = (keyboard_check(vk_down)  || keyboard_check(ord("S"))) - (keyboard_check(vk_up)   || keyboard_check(ord("W")));
var _moving = (_h != 0 || _v != 0);

if (_h != 0 && _v != 0) { _h *= 0.7071; _v *= 0.7071; }

// Move um eixo de cada vez, respeitando as colisões do mapa
var _nx = x + _h * spd;
if (world_feet_free(_nx, y)) x = _nx;
var _ny = y + _v * spd;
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
    image_speed = _moving ? 1 : 0;
    if (!_moving) image_index = 0;
}

// Portas das casas (os pés do jogador logo abaixo da porta)
door_hint = 0;
if (abs(x - (11 * 16 + 48)) < 20 && y >= 11 * 16 && y < 11 * 16 + 28) door_hint = 1;        // casa da esquerda: abre
else if (abs(x - (30 * 16 + 48)) < 20 && y >= 11 * 16 && y < 11 * 16 + 28) door_hint = 2;   // casa da direita: trancada

// Examinar / entrar (E)
if (keyboard_check_pressed(ord("E"))) {
    if (door_hint == 1) {
        interior_enter();
    } else if (door_hint == 2) {
        // Conta saída da delegacia após o loop temporal
        if (global.station_returned) {
            global.delegation_exit_count += 1;
        }
        // Primeira saída: mensagem normal, Segunda saída: déjà vu
        if (global.delegation_exit_count >= 2) {
            global.msg = "Já sei disso. Parece que já vivi este momento antes...";
        } else {
            global.msg = "Trancada. Ninguém atende.";
        }
        global.msg_timer = 120;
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