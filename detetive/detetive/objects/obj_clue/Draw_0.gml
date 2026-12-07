// ===== obj_clue: EVENTO DRAW =====
// Usa o sprite spr_pista (64x64) reduzido para caber num tile; se não existir, desenha um círculo.
draw_set_font(fnt_jogo_peq);
var _spr = asset_get_index("spr_pista");
var _cor = found ? make_color_rgb(110, 112, 104) : c_white;

if (_spr != -1) {
    // origem do sprite é o canto de cima à esquerda: centraliza o desenho em volta do ponto da pista
    var _s = 0.3;
    draw_sprite_ext(_spr, 0, floor(x - 32 * _s), floor(y - 8 - 32 * _s), _s, _s, 0, _cor, 1);
} else {
    draw_set_color(found ? make_color_rgb(110, 112, 104) : make_color_rgb(217, 119, 47));
    draw_circle(floor(x), floor(y) - 6, 3 + sin(current_time / 250), false);
}

if (instance_exists(obj_player) && point_distance(x, y, obj_player.x, obj_player.y) < 24) {
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_text_transformed(floor(x), floor(y) - 28, "E", 0.5, 0.5, 0);
    draw_set_halign(fa_left);
}
draw_set_color(c_white);
