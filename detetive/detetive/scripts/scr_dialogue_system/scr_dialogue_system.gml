// Diálogo CRPG em grafo: os nós e condições são structs/funções GML do conteúdo.
// O desenho pertence ao Draw GUI do obj_clock; não cria um objeto de cena novo.

function dialogue_init() {
    global.crpg_dialogue = {
        active: false,
        graph: undefined,
        node_id: "",
        char_count: 0,
        char_accum: 0,
        option_index: 0,
        option_scroll: 0,
        history: [],
        history_open: false,
        history_scroll: 0,
        input_lock: 0,
        portrait: -1,
        last_mouse_x: -1,
        last_mouse_y: -1
    };
}

function dialogue_graph_valid(_graph) {
    if (!is_struct(_graph)) return false;
    var _nodes = variable_struct_get_names(_graph);
    if (array_length(_nodes) == 0) return false;
    for (var n = 0; n < array_length(_nodes); n++) {
        var _node = _graph[$ _nodes[n]];
        if (!is_struct(_node)
            || (!variable_struct_exists(_node, "text")
                && !variable_struct_exists(_node, "text_key"))) return false;
        if (variable_struct_exists(_node, "text") && !is_string(_node.text)) return false;
        if (variable_struct_exists(_node, "text_key") && !is_string(_node.text_key)) return false;
        if (variable_struct_exists(_node, "speaker") && !is_string(_node.speaker)) return false;
        if (variable_struct_exists(_node, "speaker_key") && !is_string(_node.speaker_key)) return false;
        if (variable_struct_exists(_node, "options")) {
            if (!is_array(_node.options)) return false;
            for (var i = 0; i < array_length(_node.options); i++) {
                var _option = _node.options[i];
                if (!is_struct(_option)
                    || (!variable_struct_exists(_option, "text")
                        && !variable_struct_exists(_option, "text_key"))) return false;
                if (variable_struct_exists(_option, "text") && !is_string(_option.text)) return false;
                if (variable_struct_exists(_option, "text_key") && !is_string(_option.text_key)) return false;
                if (variable_struct_exists(_option, "locked_text")
                    && !is_string(_option.locked_text)) return false;
                if (variable_struct_exists(_option, "condition")
                    && !is_callable(_option.condition)) return false;
                if (variable_struct_exists(_option, "next")
                    && (!is_string(_option.next)
                        || !variable_struct_exists(_graph, _option.next))) return false;
            }
        }
        if (variable_struct_exists(_node, "next")
            && (!is_string(_node.next) || !variable_struct_exists(_graph, _node.next))) return false;
    }
    return true;
}

function dialogue_start(_graph, _entry = "start", _portrait = -1) {
    if (!is_string(_entry) || !dialogue_graph_valid(_graph)
        || !variable_struct_exists(_graph, _entry)) return false;
    var _node = _graph[$ _entry];
    if (!is_struct(_node) || (!variable_struct_exists(_node, "text")
        && !variable_struct_exists(_node, "text_key"))) return false;

    global.crpg_dialogue.active = true;
    global.crpg_dialogue.graph = _graph;
    global.crpg_dialogue.node_id = _entry;
    global.crpg_dialogue.char_count = 0;
    global.crpg_dialogue.char_accum = 0;
    global.crpg_dialogue.option_index = 0;
    global.crpg_dialogue.option_scroll = 0;
    global.crpg_dialogue.history = [];
    global.crpg_dialogue.history_open = false;
    global.crpg_dialogue.history_scroll = 0;
    global.crpg_dialogue.input_lock = 1;
    global.crpg_dialogue.portrait = is_string(_portrait) ? asset_get_index(_portrait) : _portrait;
    ui_push("DIALOGUE", { graph: true });
    dialogue_history_record();
    som_toca("snd_dialogo", 10, false, 0.3 * global.ui.options.ui_volume);
    return true;
}

function dialogue_node() {
    if (!global.crpg_dialogue.active) return undefined;
    var _graph = global.crpg_dialogue.graph;
    if (!is_struct(_graph) || !variable_struct_exists(_graph, global.crpg_dialogue.node_id)) {
        return undefined;
    }
    return _graph[$ global.crpg_dialogue.node_id];
}

function dialogue_node_text(_node) {
    if (variable_struct_exists(_node, "text_key")) {
        return ui_text(_node.text_key, variable_struct_exists(_node, "text") ? _node.text : _node.text_key);
    }
    return _node.text;
}

function dialogue_node_speaker(_node) {
    if (variable_struct_exists(_node, "speaker_key")) {
        return ui_text(_node.speaker_key, variable_struct_exists(_node, "speaker") ? _node.speaker : "");
    }
    return variable_struct_exists(_node, "speaker") ? _node.speaker : "";
}

function dialogue_options(_node) {
    return variable_struct_exists(_node, "options") && is_array(_node.options) ? _node.options : [];
}

function dialogue_option_unlocked(_option) {
    if (!variable_struct_exists(_option, "condition")) return true;
    if (!is_callable(_option.condition)) return false;
    return _option.condition();
}

function dialogue_option_text(_option) {
    if (variable_struct_exists(_option, "text_key")) {
        return ui_text(_option.text_key, variable_struct_exists(_option, "text") ? _option.text : _option.text_key);
    }
    return variable_struct_exists(_option, "text") ? _option.text : "";
}

function dialogue_history_record() {
    var _node = dialogue_node();
    if (!is_struct(_node)) return;
    array_push(global.crpg_dialogue.history, {
        speaker: dialogue_node_speaker(_node),
        text: dialogue_node_text(_node)
    });
    global.crpg_dialogue.history_open = false;
}

function dialogue_close() {
    if (!global.crpg_dialogue.active) return;
    global.crpg_dialogue.active = false;
    global.crpg_dialogue.graph = undefined;
    ui_pop();
    som_toca("snd_clique_tonal", 10, false, global.ui.options.ui_volume);
}

function dialogue_goto(_node_id) {
    if (is_undefined(_node_id) || _node_id == ""
        || !variable_struct_exists(global.crpg_dialogue.graph, _node_id)) {
        dialogue_close();
        return false;
    }
    global.crpg_dialogue.node_id = _node_id;
    global.crpg_dialogue.char_count = 0;
    global.crpg_dialogue.char_accum = 0;
    global.crpg_dialogue.option_index = 0;
    global.crpg_dialogue.option_scroll = 0;
    global.crpg_dialogue.input_lock = 1;
    dialogue_history_record();
    return true;
}

function dialogue_option_rect(_visible_index) {
    var _y = 594 + _visible_index * 23;
    return [256, _y - 2, 1214, _y + 21];
}

function dialogue_wrap_lines(_text, _max_width, _scale) {
    var _lines = [];
    var _line = "";
    var _words = string_split(_text, " ");
    for (var i = 0; i < array_length(_words); i++) {
        var _try = (_line == "") ? _words[i] : _line + " " + _words[i];
        if (_line != "" && string_width(_try) * _scale > _max_width) {
            array_push(_lines, _line);
            _line = _words[i];
        } else {
            _line = _try;
        }
    }
    if (_line != "") array_push(_lines, _line);
    return _lines;
}

function dialogue_step() {
    if (!global.crpg_dialogue.active) return;
    var _node = dialogue_node();
    if (!is_struct(_node)) {
        dialogue_close();
        return;
    }

    if (global.crpg_dialogue.input_lock > 0) {
        global.crpg_dialogue.input_lock--;
        return;
    }
    if (ui_action_pressed("cancel")) {
        if (global.crpg_dialogue.history_open) global.crpg_dialogue.history_open = false;
        else dialogue_close();
        return;
    }
    if (keyboard_check_pressed(ord("H"))) {
        global.crpg_dialogue.history_open = !global.crpg_dialogue.history_open;
        global.crpg_dialogue.history_scroll = 0;
        return;
    }
    if (global.crpg_dialogue.history_open) {
        if (ui_action_pressed("up")) {
            global.crpg_dialogue.history_scroll = max(0, global.crpg_dialogue.history_scroll - 1);
        }
        if (ui_action_pressed("down")) {
            global.crpg_dialogue.history_scroll = min(
                max(0, array_length(global.crpg_dialogue.history) - 5),
                global.crpg_dialogue.history_scroll + 1
            );
        }
        return;
    }

    var _text = dialogue_node_text(_node);
    var _length = string_length(_text);
    if (global.crpg_dialogue.char_count < _length) {
        global.crpg_dialogue.char_accum += global.ui.options.typewriter_cps * delta_time / 1000000;
        global.crpg_dialogue.char_count = min(_length, floor(global.crpg_dialogue.char_accum));
    }

    var _full = global.crpg_dialogue.char_count >= _length;
    var _options = dialogue_options(_node);
    if (_full && array_length(_options) > 0) {
        // Setas/W-S/D-Pad: navega na lista; cada mudanca tem clique proprio.
        if (ui_action_pressed("up")) {
            global.crpg_dialogue.option_index =
                (global.crpg_dialogue.option_index - 1 + array_length(_options)) mod array_length(_options);
            som_toca("snd_selecao", 10, false, global.ui.options.ui_volume);
        }
        if (ui_action_pressed("down")) {
            global.crpg_dialogue.option_index =
                (global.crpg_dialogue.option_index + 1) mod array_length(_options);
            som_toca("snd_selecao", 10, false, global.ui.options.ui_volume);
        }
        global.crpg_dialogue.option_scroll = clamp(
            global.crpg_dialogue.option_scroll,
            max(0, global.crpg_dialogue.option_index - 3),
            min(global.crpg_dialogue.option_index, max(0, array_length(_options) - 4))
        );

        // Mouse: o ponteiro escolhe a opcao visivel sem exigir clique.
        if (global.ui.last_device == "keyboard_mouse") {
            var _mx = device_mouse_x_to_gui(0);
            var _my = device_mouse_y_to_gui(0);
            var _visible = min(4, array_length(_options) - global.crpg_dialogue.option_scroll);
            for (var i = 0; i < _visible; i++) {
                var _hover_index = global.crpg_dialogue.option_scroll + i;
                var _hover_rect = dialogue_option_rect(i);
                if (_mx >= _hover_rect[0] && _mx <= _hover_rect[2]
                    && _my >= _hover_rect[1] && _my <= _hover_rect[3]) {
                    if (global.crpg_dialogue.option_index != _hover_index) {
                        global.crpg_dialogue.option_index = _hover_index;
                        som_toca("snd_selecao", 10, false, global.ui.options.ui_volume);
                    }
                    break;
                }
            }
        }

        // Teclas 1-9: escolhem pelo numero impresso na opcao, mesmo fora da
        // janela visivel (o numero e absoluto na lista, nao a posicao na tela).
        for (var n = 0; n < min(9, array_length(_options)); n++) {
            if (!keyboard_check_pressed(ord(string(n + 1)))) continue;
            if (dialogue_option_unlocked(_options[n])) {
                som_toca("snd_clique_tonal", 10, false, global.ui.options.ui_volume);
                dialogue_goto(_options[n].next);
            } else {
                som_toca("snd_negado", 10, false, global.ui.options.ui_volume);
            }
            return;
        }

        if (ui_pointer_pressed()) {
            var _mx2 = device_mouse_x_to_gui(0);
            var _my2 = device_mouse_y_to_gui(0);
            for (var j = 0; j < min(4, array_length(_options)); j++) {
                var _option_index = global.crpg_dialogue.option_scroll + j;
                var _rect = dialogue_option_rect(j);
                if (_mx2 >= _rect[0] && _mx2 <= _rect[2] && _my2 >= _rect[1] && _my2 <= _rect[3]) {
                    global.crpg_dialogue.option_index = _option_index;
                    if (dialogue_option_unlocked(_options[_option_index])) {
                        som_toca("snd_clique_tonal", 10, false, global.ui.options.ui_volume);
                        dialogue_goto(_options[_option_index].next);
                    } else {
                        som_toca("snd_negado", 10, false, global.ui.options.ui_volume);
                    }
                    return;
                }
            }
        }
        if (ui_action_pressed("confirm")) {
            var _selected = _options[global.crpg_dialogue.option_index];
            if (dialogue_option_unlocked(_selected)) {
                som_toca("snd_clique_tonal", 10, false, global.ui.options.ui_volume);
                dialogue_goto(_selected.next);
            } else {
                som_toca("snd_negado", 10, false, global.ui.options.ui_volume);
            }
        }
        return;
    }

    if (ui_pointer_pressed() || ui_action_pressed("confirm")) {
        if (!_full) {
            global.crpg_dialogue.char_count = _length;
            global.crpg_dialogue.char_accum = _length;
            som_toca("snd_clique", 10, false, 0.7 * global.ui.options.ui_volume);
            return;
        }
        som_toca("snd_clique", 10, false, 0.7 * global.ui.options.ui_volume);
        if (variable_struct_exists(_node, "next")) dialogue_goto(_node.next);
        else dialogue_close();
    }
}

function dialogue_draw() {
    if (!global.crpg_dialogue.active) return;
    var _node = dialogue_node();
    if (!is_struct(_node)) return;

    var _text = dialogue_node_text(_node);
    var _visible = string_copy(_text, 1, global.crpg_dialogue.char_count);
    var _speaker = dialogue_node_speaker(_node);
    var _scale = global.ui.options.text_scale;
    var _alpha = global.ui.options.panel_alpha;
    var _options = dialogue_options(_node);
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    var _bottom = min(690, _gh - 20);
    var _top = max(420, _bottom - 270);

    draw_set_alpha(_alpha);
    draw_set_color(make_color_rgb(18, 20, 18));
    draw_rectangle(40, _top, _gw - 40, _bottom, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_rectangle(40, _top, _gw - 40, _top + 3, false);
    draw_rectangle(40, _bottom - 3, _gw - 40, _bottom, false);
    draw_set_color(make_color_rgb(84, 100, 88));
    draw_rectangle(52, _top + 12, _gw - 52, _top + 14, false);

    draw_set_font(fnt_jogo);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(make_color_rgb(240, 160, 60));
    draw_text_transformed(72, _top + 18, _speaker, _scale, _scale, 0);

    var _portrait = global.crpg_dialogue.portrait;
    if (_portrait != -1) {
        draw_set_color(make_color_rgb(217, 227, 184));
        draw_rectangle(64, _top + 48, 226, _top + 210, false);
        draw_sprite_stretched(_portrait, 0, 68, _top + 52, 154, 154);
    }

    draw_set_color(make_color_rgb(240, 245, 220));
    var _wrapped = dialogue_wrap_lines(_visible, _gw - 310, _scale);
    var _line_height = 24 * _scale;
    var _body_bottom = (array_length(_options) > 0) ? 588 : _bottom - 44;
    var _visible_lines = max(1, floor((_body_bottom - (_top + 50)) / _line_height));
    var _first_line = max(0, array_length(_wrapped) - _visible_lines);
    for (var line = _first_line; line < array_length(_wrapped); line++) {
        var _line_y = _top + 50 + (line - _first_line) * _line_height;
        draw_text_transformed(248, _line_y, _wrapped[line], _scale, _scale, 0);
    }

    if (global.crpg_dialogue.history_open) {
        draw_set_alpha(0.98);
        draw_set_color(make_color_rgb(18, 20, 18));
        draw_rectangle(232, 90, _gw - 72, _top - 12, false);
        draw_set_alpha(1);
        draw_set_color(make_color_rgb(217, 227, 184));
        draw_text(252, 104, ui_text("history"));
        for (var h = 0; h < min(5, array_length(global.crpg_dialogue.history)); h++) {
            var _history_index = global.crpg_dialogue.history_scroll + h;
            if (_history_index >= array_length(global.crpg_dialogue.history)) break;
            var _entry = global.crpg_dialogue.history[_history_index];
            draw_set_color(make_color_rgb(240, 160, 60));
            draw_text(252, 136 + h * 48, _entry.speaker);
            draw_set_color(make_color_rgb(240, 245, 220));
            draw_text_ext(420, 136 + h * 48, _entry.text, 8, _gw - 520);
        }
    } else if (global.crpg_dialogue.char_count >= string_length(_text)) {
        if (array_length(_options) > 0) {
            draw_set_font(fnt_jogo_peq);
            for (var i = 0; i < min(4, array_length(_options)); i++) {
                var _option_index = global.crpg_dialogue.option_scroll + i;
                var _option = _options[_option_index];
                var _rect = dialogue_option_rect(i);
                var _unlocked = dialogue_option_unlocked(_option);
                if (_option_index == global.crpg_dialogue.option_index) {
                    draw_set_color(make_color_rgb(84, 100, 88));
                    draw_rectangle(_rect[0], _rect[1], _rect[2], _rect[3], false);
                }
                draw_set_color(_unlocked ? make_color_rgb(240, 245, 220) : make_color_rgb(140, 142, 132));
                var _label = string(_option_index + 1) + ") " + dialogue_option_text(_option);
                if (!_unlocked) {
                    var _locked_text = variable_struct_exists(_option, "locked_text")
                        ? _option.locked_text : ui_text("locked");
                    _label += "  [" + _locked_text + "]";
                }
                draw_text(_rect[0] + 8, _rect[1] + 3, _label);
            }
        } else {
            draw_set_font(fnt_jogo_peq);
            draw_set_color(make_color_rgb(240, 160, 60));
            draw_set_halign(fa_right);
            draw_text(_gw - 64, _bottom - 28, ui_text("advance"));
        }
    }

    draw_set_font(fnt_jogo_peq);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_set_halign(fa_right);
    draw_text(_gw - 64, _top + 20, "H: " + ui_text("history") + "   Esc: " + ui_text("back"));
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}
