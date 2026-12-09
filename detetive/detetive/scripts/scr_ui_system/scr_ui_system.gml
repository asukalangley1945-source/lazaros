// Gerenciador de estado, entrada e coordenadas da interface.
// O obj_clock e o dono real do Draw GUI; o sistema espelha nele as telas legadas.

function ui_options_defaults() {
    return {
        locale: "pt-BR",
        text_scale: 1,
        typewriter_cps: 48,
        panel_alpha: 0.97,
        ui_volume: 1,
        bindings: {
            confirm: vk_enter,
            cancel: vk_escape,
            up: vk_up,
            down: vk_down
        }
    };
}

function ui_options_load() {
    global.ui.options = ui_options_defaults();
    global.ui.options_error = "";
    if (!file_exists("ui_options.json")) return true;

    var _file = file_text_open_read("ui_options.json");
    if (_file < 0) {
        global.ui.options_error = "Não foi possível ler ui_options.json.";
        return false;
    }

    var _text = "";
    while (!file_text_eof(_file)) {
        _text += file_text_read_string(_file);
        file_text_readln(_file);
    }
    file_text_close(_file);
    if (_text == "") {
        global.ui.options_error = "ui_options.json está vazio.";
        return false;
    }

    var _parsed = json_parse(_text);
    if (is_undefined(_parsed)
        || (!is_struct(_parsed) && (!is_real(_parsed) || !ds_exists(_parsed, ds_type_map)))) {
        global.ui.options_error = "ui_options.json contém dados inválidos.";
        return false;
    }
    var _data = sv_de(_parsed);
    if (!is_struct(_data)) {
        global.ui.options_error = "ui_options.json precisa conter um objeto JSON.";
        return false;
    }

    if (variable_struct_exists(_data, "locale")
        && (_data.locale == "pt-BR" || _data.locale == "en")) global.ui.options.locale = _data.locale;
    if (variable_struct_exists(_data, "text_scale") && is_real(_data.text_scale)) {
        global.ui.options.text_scale = clamp(_data.text_scale, 0.8, 1.5);
    }
    if (variable_struct_exists(_data, "typewriter_cps") && is_real(_data.typewriter_cps)) {
        global.ui.options.typewriter_cps = clamp(_data.typewriter_cps, 5, 120);
    }
    if (variable_struct_exists(_data, "panel_alpha") && is_real(_data.panel_alpha)) {
        global.ui.options.panel_alpha = clamp(_data.panel_alpha, 0.35, 1);
    }
    if (variable_struct_exists(_data, "ui_volume") && is_real(_data.ui_volume)) {
        global.ui.options.ui_volume = clamp(_data.ui_volume, 0, 1);
    }
    if (variable_struct_exists(_data, "bindings") && is_struct(_data.bindings)) {
        var _keys = ["confirm", "cancel", "up", "down"];
        for (var i = 0; i < array_length(_keys); i++) {
            var _key = _keys[i];
            if (variable_struct_exists(_data.bindings, _key)
                && is_real(_data.bindings[$ _key])) {
                global.ui.options.bindings[$ _key] = _data.bindings[$ _key];
            }
        }
    }
    return true;
}

function ui_options_save() {
    var _text = json_stringify(global.ui.options);
    if (is_undefined(_text) || _text == "") {
        global.ui.options_error = "As opções não puderam ser serializadas.";
        return false;
    }
    var _file = file_text_open_write("ui_options.json");
    if (_file < 0) {
        global.ui.options_error = "Não foi possível gravar ui_options.json.";
        return false;
    }
    file_text_write_string(_file, _text);
    file_text_close(_file);
    global.ui.options_error = "";
    return true;
}

function ui_init() {
    global.ui = {
        stack: [{ state: "EXPLORATION", payload: { scene: "exploration" } }],
        legacy_sync: true,
        manual_override: false,
        last_device: "keyboard_mouse",
        pad_id: -1,
        pointer_x: 0,
        pointer_y: 0,
        pointer_prev_x: 0,
        pointer_prev_y: 0,
        gameplay_lock_steps: 0,
        logical_width: 1278,
        logical_height: 720,
        strings: {
            pt_BR: {
                confirm: "Confirmar",
                back: "Voltar",
                continue: "Continuar",
                locked: "Bloqueada",
                history: "Histórico",
                enter_house: "Entrar",
                locked_door: "Trancada",
                return_station: "Voltar à delegacia",
                advance: "Avançar"
            },
            en: {
                confirm: "Confirm",
                back: "Back",
                continue: "Continue",
                locked: "Locked",
                history: "History",
                enter_house: "Enter",
                locked_door: "Locked",
                return_station: "Return to station",
                advance: "Continue"
            }
        },
        blocks_gameplay: function() {
            if (global.ui.gameplay_lock_steps > 0) return true;
            if (array_length(global.ui.stack) > 1) return true;
            return global.ui.stack[0].payload.scene != "exploration";
        }
    };
    global.ui.pointer_x = device_mouse_x_to_gui(0);
    global.ui.pointer_y = device_mouse_y_to_gui(0);
    global.ui.pointer_prev_x = global.ui.pointer_x;
    global.ui.pointer_prev_y = global.ui.pointer_y;
    if (!ui_options_load()) {
        global.msg = global.ui.options_error;
        global.msg_timer = 240;
    }
}

function ui_gui_configure(_width = 1278, _height = 720) {
    global.ui.logical_width = max(1, _width);
    global.ui.logical_height = max(1, _height);
    display_set_gui_size(global.ui.logical_width, global.ui.logical_height);
}

function ui_update_device() {
    if (global.ui.gameplay_lock_steps > 0) global.ui.gameplay_lock_steps--;

    global.ui.pointer_x = device_mouse_x_to_gui(0);
    global.ui.pointer_y = device_mouse_y_to_gui(0);
    var _mouse_moved = (global.ui.pointer_x != global.ui.pointer_prev_x)
                    || (global.ui.pointer_y != global.ui.pointer_prev_y);
    if (_mouse_moved || mouse_check_button_pressed(mb_left)
        || mouse_check_button_pressed(mb_right)) {
        global.ui.last_device = "keyboard_mouse";
    } else if (keyboard_check_pressed(vk_anykey)) {
        global.ui.last_device = "keyboard_mouse";
    }
    global.ui.pointer_prev_x = global.ui.pointer_x;
    global.ui.pointer_prev_y = global.ui.pointer_y;

    global.ui.pad_id = -1;
    var _count = gamepad_get_device_count();
    for (var i = 0; i < _count; i++) {
        if (!gamepad_is_connected(i)) continue;
        if (global.ui.pad_id < 0) global.ui.pad_id = i;
        var _active = gamepad_button_check_pressed(i, gp_face1)
                   || gamepad_button_check_pressed(i, gp_face2)
                   || gamepad_button_check_pressed(i, gp_padu)
                   || gamepad_button_check_pressed(i, gp_padd)
                   || abs(gamepad_axis_value(i, gp_axislh)) > 0.25
                   || abs(gamepad_axis_value(i, gp_axislv)) > 0.25;
        if (_active) {
            global.ui.pad_id = i;
            global.ui.last_device = "gamepad";
        }
    }
}

function ui_axis_x() {
    if (global.ui.pad_id < 0) return 0;
    return clamp(gamepad_axis_value(global.ui.pad_id, gp_axislh), -1, 1);
}

function ui_axis_y() {
    if (global.ui.pad_id < 0) return 0;
    return clamp(gamepad_axis_value(global.ui.pad_id, gp_axislv), -1, 1);
}

function ui_action_pressed(_action) {
    var _binding = global.ui.options.bindings[$ _action];
    if (keyboard_check_pressed(_binding)) return true;
    if (_action == "confirm"
        && (keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_space))) return true;
    // W/S acompanham as setas na navegacao vertical (menus, dialogos e listas).
    if (_action == "up" && keyboard_check_pressed(ord("W"))) return true;
    if (_action == "down" && keyboard_check_pressed(ord("S"))) return true;

    var _count = gamepad_get_device_count();
    for (var i = 0; i < _count; i++) {
        if (!gamepad_is_connected(i)) continue;
        if (_action == "confirm" && gamepad_button_check_pressed(i, gp_face1)) return true;
        if (_action == "cancel" && gamepad_button_check_pressed(i, gp_face2)) return true;
        if (_action == "up" && gamepad_button_check_pressed(i, gp_padu)) return true;
        if (_action == "down" && gamepad_button_check_pressed(i, gp_padd)) return true;
    }
    return false;
}

function ui_pointer_pressed() {
    return mouse_check_button_pressed(mb_left);
}

function ui_push(_state, _payload = undefined) {
    array_push(global.ui.stack, { state: _state, payload: _payload });
    global.ui.manual_override = true;
}

function ui_pop() {
    if (array_length(global.ui.stack) <= 1) return false;
    array_pop(global.ui.stack);
    if (array_length(global.ui.stack) <= 1) {
        global.ui.manual_override = false;
        global.ui.gameplay_lock_steps = max(global.ui.gameplay_lock_steps, 2);
    }
    return true;
}

function ui_top_state() {
    return global.ui.stack[array_length(global.ui.stack) - 1].state;
}

function ui_dispatch_step() {
    var _top = global.ui.stack[array_length(global.ui.stack) - 1];
    if (_top.state == "DIALOGUE" && global.crpg_dialogue.active) {
        dialogue_step();
    } else if (is_struct(_top.payload)
        && variable_struct_exists(_top.payload, "step")
        && is_callable(_top.payload.step)) {
        _top.payload.step();
    }
}

function ui_dispatch_draw() {
    var _top = global.ui.stack[array_length(global.ui.stack) - 1];
    if (_top.state == "DIALOGUE" && global.crpg_dialogue.active) {
        dialogue_draw();
    } else if (is_struct(_top.payload)
        && variable_struct_exists(_top.payload, "draw")
        && is_callable(_top.payload.draw)) {
        _top.payload.draw();
    }
}

function ui_sync_legacy() {
    if (global.ui.manual_override) return;

    var _scene = "exploration";
    if (global.time_loop_flash > 0 || global.porta_active) _scene = "transition";
    else if (global.casa_active) _scene = "prologue";
    else if (global.station_active) _scene = "station";
    else if (global.chase_active) _scene = "chase";
    else if (global.interior) _scene = "inspection";

    var _stack = [{ state: "EXPLORATION", payload: { scene: _scene } }];
    if (global.interior) array_push(_stack, { state: "INSPECTION_VIEWER", payload: undefined });
    if (global.mu_open) array_push(_stack, { state: "MODAL_CLUES", payload: undefined });
    if (global.nb_open) array_push(_stack, { state: "MODAL_INVENTORY", payload: undefined });
    if (global.inv_open) array_push(_stack, { state: "MODAL_INVENTORY", payload: undefined });
    if (global.dlg_open || global.crpg_dialogue.active) {
        array_push(_stack, { state: "DIALOGUE", payload: undefined });
    }
    if (global.theory_mode != 0) array_push(_stack, { state: "PUZZLE", payload: undefined });
    if (global.pause_open || global.me_open) {
        array_push(_stack, { state: "PAUSE_MENU", payload: undefined });
    }

    var _old = global.ui.stack;
    var _old_blocked = array_length(_old) > 1
                    || _old[0].payload.scene != "exploration";
    var _new_blocked = array_length(_stack) > 1
                    || _stack[0].payload.scene != "exploration";
    global.ui.stack = _stack;
    if (_old_blocked && !_new_blocked) {
        global.ui.gameplay_lock_steps = max(global.ui.gameplay_lock_steps, 2);
    }
}

function ui_world_to_gui(_world_x, _world_y, _camera = -1) {
    var _cam = (_camera < 0) ? view_camera[0] : _camera;
    var _vw = max(1, camera_get_view_width(_cam));
    var _vh = max(1, camera_get_view_height(_cam));
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _gx = (_world_x - camera_get_view_x(_cam)) * _gw / _vw;
    var _gy = (_world_y - camera_get_view_y(_cam)) * _gh / _vh;
    return { x: _gx, y: _gy };
}

function ui_context_hint_draw() {
    if (!instance_exists(obj_player) || obj_player.door_hint <= 0
        || ui_top_state() != "EXPLORATION") return;

    var _label = ui_text("enter_house");
    if (obj_player.door_hint == 2) _label = ui_text("locked_door");
    if (obj_player.door_hint == 3) _label = ui_text("return_station");
    var _button = (global.ui.last_device == "gamepad") ? "A" : "E";
    var _text = _button + ": " + _label;
    var _point = ui_world_to_gui(obj_player.x, obj_player.y - 42);
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _x = clamp(_point.x, 100, _gw - 100);
    var _y = clamp(_point.y, 36, _gh - 36);

    draw_set_alpha(global.ui.options.panel_alpha);
    draw_set_color(make_color_rgb(18, 20, 18));
    draw_rectangle(_x - 94, _y - 18, _x + 94, _y + 18, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_rectangle(_x - 94, _y - 18, _x + 94, _y - 16, false);
    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_x, _y, _text);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

function ui_text(_key, _fallback = "") {
    var _locale = global.ui.options.locale;
    var _locale_key = (_locale == "pt-BR") ? "pt_BR" : "en";
    if (variable_struct_exists(global.ui.strings, _locale_key)
        && variable_struct_exists(global.ui.strings[$ _locale_key], _key)) {
        return global.ui.strings[$ _locale_key][$ _key];
    }
    return (_fallback == "") ? _key : _fallback;
}

function ui_options_warning_draw() {
    if (global.ui.options_error == "") return;
    var _gw = display_get_gui_width();
    draw_set_alpha(0.94);
    draw_set_color(make_color_rgb(18, 20, 18));
    draw_rectangle(28, 24, _gw - 28, 58, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(240, 160, 60));
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    draw_text(40, 41, global.ui.options_error);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}
