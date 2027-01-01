// ===== obj_npc: EVENTO DRAW =====
draw_set_font(fnt_jogo_peq);
var _px = floor(x);
var _py = floor(y);
var _a = is_watcher ? watch_alpha : 1;
if (_a <= 0) exit;

luz_actor_sombra(x, y, _a);

if (has_sprites) {
    var _spr = spr_d;
    switch (facing) {
        case "up":    _spr = spr_u; break;
        case "left":  _spr = spr_l; break;
        case "right": _spr = spr_r; break;
    }
    draw_sprite_ext(_spr, 0, _px, _py, 1, 1, 0, global.actor_tint, _a);
} else {
    // boneco provisório se os sprites não existirem
    draw_set_alpha(_a);
    draw_set_color(is_watcher ? make_color_rgb(54, 40, 78) : make_color_rgb(70, 70, 122));
    draw_rectangle(_px - 5, _py - 20, _px + 5, _py, false);
    draw_set_color(make_color_rgb(232, 180, 138));
    draw_rectangle(_px - 4, _py - 28, _px + 4, _py - 18, false);
    draw_set_color(c_white);
    draw_set_alpha(1);
}

// Dica quando o jogador está perto
if (!is_watcher && instance_exists(obj_player) && !global.dlg_open && point_distance(x, y, obj_player.x, obj_player.y) < 28) {
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_text_transformed(_px, _py - 40, "E: falar", 0.4, 0.4, 0);
    draw_set_halign(fa_left);
}
