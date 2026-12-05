// ===== obj_npc: EVENTO STEP =====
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
