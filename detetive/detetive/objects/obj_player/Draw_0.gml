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

if (_arm_behind) {
    var _ang = global.inv_aim_angle;
    var _sx = floor(x) + 3;
    var _sy = floor(y) - 14;
    var _hx = _sx + lengthdir_x(7, _ang);
    var _hy = _sy + lengthdir_y(7, _ang);
    var _fx = _sx + lengthdir_x(10, _ang);
    var _fy = _sy + lengthdir_y(10, _ang);
    draw_set_color(make_color_rgb(30, 36, 52));
    draw_line_width(_sx, _sy, _hx, _hy, 2);
    draw_set_color(make_color_rgb(198, 148, 122));
    draw_rectangle(round(_hx) - 1, round(_hy) - 1, round(_hx) + 1, round(_hy) + 1, false);
    draw_set_color(make_color_rgb(84, 92, 102));
    draw_line_width(_hx, _hy, _fx, _fy, 2);
    draw_set_color(make_color_rgb(255, 242, 182));
    draw_point(round(_fx), round(_fy));
    draw_set_color(c_white);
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

// Braco e lanterna tatica mirando na direcao do cursor (estilo Hidden Deep)
if (_aiming && !_arm_behind) {
    var _ang = global.inv_aim_angle;
    var _sx = floor(x) + ((facing == "left") ? -3 : ((facing == "right") ? 3 : 3));
    var _sy = floor(y) - 14;
    var _hx = _sx + lengthdir_x(7, _ang);
    var _hy = _sy + lengthdir_y(7, _ang);
    var _fx = _sx + lengthdir_x(10, _ang);
    var _fy = _sy + lengthdir_y(10, _ang);

    draw_set_color(make_color_rgb(30, 36, 52));
    draw_line_width(_sx, _sy, _hx, _hy, 2);
    draw_set_color(make_color_rgb(198, 148, 122));
    draw_rectangle(round(_hx) - 1, round(_hy) - 1, round(_hx) + 1, round(_hy) + 1, false);
    draw_set_color(make_color_rgb(84, 92, 102));
    draw_line_width(_hx, _hy, _fx, _fy, 2);
    draw_set_color(make_color_rgb(255, 242, 182));
    draw_point(round(_fx), round(_fy));
    draw_set_color(c_white);
}
