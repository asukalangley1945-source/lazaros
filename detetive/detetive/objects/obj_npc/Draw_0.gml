// ===== obj_npc: EVENTO DRAW =====
var _px = floor(x);
var _py = floor(y);

if (has_sprites) {
    var _spr = spr_d;
    switch (facing) {
        case "up":    _spr = spr_u; break;
        case "left":  _spr = spr_l; break;
        case "right": _spr = spr_r; break;
    }
    draw_sprite_ext(_spr, 0, _px, _py, 1, 1, 0, global.world_tint, 1);
} else {
    // boneco provisório se os sprites não existirem
    draw_set_color(make_color_rgb(70, 70, 122));
    draw_rectangle(_px - 5, _py - 20, _px + 5, _py, false);
    draw_set_color(make_color_rgb(232, 180, 138));
    draw_rectangle(_px - 4, _py - 28, _px + 4, _py - 18, false);
    draw_set_color(c_white);
}

// Dica quando o jogador está perto
if (instance_exists(obj_player) && !global.dlg_open && point_distance(x, y, obj_player.x, obj_player.y) < 28) {
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_text_transformed(_px, _py - 40, "E: falar", 0.4, 0.4, 0);
    draw_set_halign(fa_left);
}
