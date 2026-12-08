// ===== obj_player: EVENTO DRAW =====
// Desenha em posição inteira para os pixels não tremerem
draw_set_font(fnt_jogo_peq);
if (has_sprites) {
    draw_sprite_ext(sprite_index, image_index, floor(x), floor(y), 1, 1, 0, global.world_tint, 1);
} else {
    var _px = floor(x);
    var _py = floor(y);
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_rectangle(_px - 5, _py - 20, _px + 5, _py, false);
    draw_set_color(make_color_rgb(217, 119, 47));
    draw_rectangle(_px - 4, _py - 28, _px + 4, _py - 18, false);
    draw_set_color(c_white);
}

// Dica do bilhete (M8)
if (nb_note_proximo(x, y) >= 0) {
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    draw_text_transformed(floor(x), floor(y) - 40, "E: bilhete", 0.4, 0.4, 0);
    draw_set_halign(fa_left);
}

// Dica ao lado das portas
if (door_hint > 0) {
    draw_set_color(c_white);
    draw_set_halign(fa_center);
    var _dica = "E: trancada";
    if (door_hint == 1) _dica = "E: entrar";
    else if (door_hint == 3) _dica = "E: voltar à delegacia";
    draw_text_transformed(floor(x), floor(y) - 40, _dica, 0.4, 0.4, 0);
    draw_set_halign(fa_left);
}
