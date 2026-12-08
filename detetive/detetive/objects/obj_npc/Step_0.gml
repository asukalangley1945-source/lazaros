// ===== obj_npc: EVENTO STEP =====
// A praça fica fora de cena durante o prólogo; não avance eventos fora da tela.
if (global.casa_active) exit;

// Vigia: só existe depois da perseguição, fica atrás de uma árvore e some quando alguém chega perto
if (is_watcher) {
    if (!global.chase_done || watch_gone == global.loop || array_length(watch_trees) == 0) {
        x = -1000;
        y = -1000;
        watch_alpha = 0;
        watch_fading = false;
    } else {
        if (x < 0) {
            var _t = watch_trees[(global.loop * 3 + 1) mod array_length(watch_trees)];
            x = _t.x;
            y = _t.y;
            depth = -y;     // y um pouco acima da base da árvore: ele fica atrás dela
            watch_alpha = 0;
        }
        var _near = instance_exists(obj_player) && point_distance(x, y, obj_player.x, obj_player.y) < 72;
        if (_near && !watch_fading) {
            watch_fading = true;
            global.msg = "Alguém estava ali, atrás da árvore. Sumiu.";
            global.msg_timer = 150;
        }
        if (watch_fading) {
            watch_alpha -= 0.07;
            if (watch_alpha <= 0) { watch_alpha = 0; watch_gone = global.loop; watch_fading = false; }
        } else {
            watch_alpha = min(1, watch_alpha + 0.04);
        }
    }
    exit;
}

// Olha para o jogador quando ele chega perto
if (instance_exists(obj_player)) {
    var _dx = obj_player.x - x;
    var _dy = obj_player.y - y;
    if (point_distance(x, y, obj_player.x, obj_player.y) < 40) {
        if (abs(_dx) > abs(_dy)) facing = (_dx < 0) ? "left" : "right";
        else facing = (_dy < 0) ? "up" : "down";
    } else {
        facing = "down";
    }
}
