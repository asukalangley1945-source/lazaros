// ===== scr_3d_anomaly: carregador e renderizador 3D de anomalias temporais =====
// Carrega o buffer binario pre-convertido (futuristic_building.vbuf) e o atlas
// de texturas (futuristic_building_tex.png) em uma surface 426x240 com z-buffer.

function anomaly3d_init() {
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_normal();
    vertex_format_add_texcoord();
    vertex_format_add_colour();
    global.vfmt_3d = vertex_format_end();

    global.anom3d_vbuf = -1;
    global.anom3d_spr = -1;
    global.anom3d_tex = -1;
    global.anom3d_surf = -1;
    global.anom3d_open = false;
    global.anom3d_yaw = 35;
    global.anom3d_pitch = 16;
    global.anom3d_dist = 3.8;
    global.anom3d_drag = false;
    global.anom3d_mx = 0;
    global.anom3d_my = 0;

    if (file_exists("futuristic_building.vbuf")) {
        var _buf = buffer_load("futuristic_building.vbuf");
        if (_buf != -1) {
            global.anom3d_vbuf = vertex_create_buffer_from_buffer(_buf, global.vfmt_3d);
            vertex_freeze(global.anom3d_vbuf);
            buffer_delete(_buf);
        }
    }
    if (file_exists("futuristic_building_tex.png")) {
        global.anom3d_spr = sprite_add("futuristic_building_tex.png", 1, false, false, 0, 0);
        if (global.anom3d_spr != -1) {
            global.anom3d_tex = sprite_get_texture(global.anom3d_spr, 0);
        }
    }
}

function anomaly3d_ready() {
    return (global.anom3d_vbuf != -1 && global.anom3d_tex != -1);
}

function anomaly3d_step() {
    if (!global.anom3d_open) {
        if (variable_global_exists("loop") && global.loop >= 1) {
            global.anom3d_yaw = (global.anom3d_yaw + 0.12) mod 360;
        }
        return;
    }

    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);

    if (mouse_check_button_pressed(mb_left)) {
        global.anom3d_drag = true;
        global.anom3d_mx = _mx;
        global.anom3d_my = _my;
    }
    if (!mouse_check_button(mb_left)) {
        global.anom3d_drag = false;
    }
    if (global.anom3d_drag) {
        global.anom3d_yaw += (_mx - global.anom3d_mx) * 0.45;
        global.anom3d_pitch = clamp(global.anom3d_pitch + (_my - global.anom3d_my) * 0.35, -55, 65);
        global.anom3d_mx = _mx;
        global.anom3d_my = _my;
    }

    if (keyboard_check(vk_left) || keyboard_check(ord("A"))) global.anom3d_yaw -= 1.6;
    if (keyboard_check(vk_right) || keyboard_check(ord("D"))) global.anom3d_yaw += 1.6;
    if (keyboard_check(vk_up) || keyboard_check(ord("W")) || mouse_wheel_up()) {
        global.anom3d_dist = clamp(global.anom3d_dist - 0.18, 2.0, 6.5);
    }
    if (keyboard_check(vk_down) || keyboard_check(ord("S")) || mouse_wheel_down()) {
        global.anom3d_dist = clamp(global.anom3d_dist + 0.18, 2.0, 6.5);
    }

    if (keyboard_check_pressed(ord("V")) || keyboard_check_pressed(vk_escape)) {
        global.anom3d_open = false;
        global.anom3d_drag = false;
        som_toca("snd_caderno_fechar", 0, false, 0.3);
    }
}

function anomaly3d_render_to_surface(_yaw, _pitch, _dist, _bg_alpha) {
    if (!anomaly3d_ready()) return false;
    var _sw = 426;
    var _sh = 240;
    if (!surface_exists(global.anom3d_surf)) {
        global.anom3d_surf = surface_create(_sw, _sh);
    }

    var _old_world = matrix_get(matrix_world);
    var _old_view = matrix_get(matrix_view);
    var _old_proj = matrix_get(matrix_projection);

    surface_set_target(global.anom3d_surf);
    draw_clear_alpha(make_color_rgb(12, 14, 18), _bg_alpha);

    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    gpu_set_cullmode(cull_noculling);

    var _proj = matrix_build_projection_perspective_fov(45, _sw / _sh, 0.1, 40.0);
    var _view = matrix_build_lookat(0, 0, -_dist, 0, 0, 0, 0, 1, 0);
    var _world = matrix_build(0, 0, 0, _pitch, _yaw, 0, 1, 1, 1);

    matrix_set(matrix_projection, _proj);
    matrix_set(matrix_view, _view);
    matrix_set(matrix_world, _world);

    vertex_submit(global.anom3d_vbuf, pr_trianglelist, global.anom3d_tex);

    gpu_set_ztestenable(false);
    gpu_set_zwriteenable(false);
    gpu_set_cullmode(cull_noculling);

    matrix_set(matrix_world, _old_world);
    matrix_set(matrix_view, _old_view);
    matrix_set(matrix_projection, _old_proj);
    surface_reset_target();
    return true;
}

function anomaly3d_draw_bg() {
    if (!variable_global_exists("loop") || global.loop < 1) return;
    if (!anomaly3d_render_to_surface(global.anom3d_yaw, 12, 4.4, 0)) return;
    var _pulse = 0.24 + 0.08 * sin(current_time / 420);
    draw_surface_ext(global.anom3d_surf, 0, 0, 3, 3, 0, make_color_rgb(168, 206, 224), _pulse);
}

function anomaly3d_draw_viewer() {
    if (!global.anom3d_open) return;
    if (!anomaly3d_render_to_surface(global.anom3d_yaw, global.anom3d_pitch, global.anom3d_dist, 0.88)) {
        draw_set_alpha(0.88);
        draw_set_color(make_color_rgb(16, 18, 22));
        draw_rectangle(0, 0, 1278, 720, false);
        draw_set_alpha(1);
        draw_set_font(fnt_jogo);
        draw_set_color(make_color_rgb(217, 227, 184));
        draw_text(40, 40, "Modelo 3D nao encontrado em datafiles/.");
        return;
    }

    gpu_set_texfilter(false);
    draw_surface_ext(global.anom3d_surf, 0, 0, 3, 3, 0, c_white, 1);

    draw_set_font(fnt_jogo_peq);
    draw_set_color(make_color_rgb(217, 119, 47));
    draw_text(24, 18, "ANOMALIA TEMPORAL 3D");
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_text(24, 38, "Arraste com o mouse ou A/D: girar   Scroll ou W/S: zoom   [V / Esc] Fechar");
}
