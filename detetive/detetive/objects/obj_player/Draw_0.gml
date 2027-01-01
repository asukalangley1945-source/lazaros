// ===== obj_player: EVENTO DRAW =====
// Desenha em posição inteira para os pixels não tremerem
draw_set_font(fnt_jogo_peq);
if (array_length(sprint_dust) > 0) {
    draw_set_color(make_color_rgb(186, 182, 164));
    for (var di = 0; di < array_length(sprint_dust); di++) {
        var _d = sprint_dust[di];
        draw_set_alpha(_d.alpha);
        draw_circle(floor(_d.x), floor(_d.y), _d.r, false);
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
}
var _aiming = (variable_global_exists("inv_flashlight") && global.inv_flashlight
            && variable_global_exists("inv_aim_angle"));
var _arm_behind = (_aiming && facing == "up");
var _arm_spr = asset_get_index("spr_lazaros_arm_lantern");

luz_actor_sombra(x, y);

if (_arm_behind && _arm_spr != -1) {
    var _ang = global.inv_aim_angle;
    var _ys = (lengthdir_x(1, _ang) < 0) ? -0.9 : 0.9;
    draw_sprite_ext(_arm_spr, 0, floor(x) + 2, floor(y) - 14, 0.9, _ys, _ang, c_white, 1);
}

if (has_sprites) {
    draw_sprite_ext(sprite_index, image_index, floor(x), floor(y), 1, 1, 0, global.actor_tint, 1);
} else {
    var _px = floor(x);
    var _py = floor(y);
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_rectangle(_px - 5, _py - 20, _px + 5, _py, false);
    draw_set_color(make_color_rgb(217, 119, 47));
    draw_rectangle(_px - 4, _py - 28, _px + 4, _py - 18, false);
    draw_set_color(c_white);
}

// Braco do sprite e lanterna mirando na direcao do cursor (estilo Hidden Deep)
if (_aiming && !_arm_behind && _arm_spr != -1) {
    var _ang = global.inv_aim_angle;
    var _sx = floor(x) + ((facing == "left") ? 1 : ((facing == "right") ? -1 : 2));
    var _sy = floor(y) - 14;
    var _ys = (lengthdir_x(1, _ang) < 0) ? -0.9 : 0.9;
    draw_sprite_ext(_arm_spr, 0, _sx, _sy, 0.9, _ys, _ang, c_white, 1);
}
