// ===== obj_theory: EVENTO STEP =====
// Teclado da tela de teoria: E acusa, setas navegam. T e tratado pelo obj_clock.

if (global.theory_msg_t > 0) global.theory_msg_t--;

if (global.theory_mode != 1) exit;

// Navegar
if (keyboard_check_pressed(vk_left) || keyboard_check_pressed(vk_up)
    || keyboard_check_pressed(ord("A")) || keyboard_check_pressed(ord("W"))) {
    global.theory_selected--;
    if (global.theory_selected < -1) global.theory_selected = -1;
    sfx(snd_selecao);
}
if (keyboard_check_pressed(vk_right) || keyboard_check_pressed(vk_down)
    || keyboard_check_pressed(ord("D")) || keyboard_check_pressed(ord("S"))) {
    global.theory_selected++;
    if (global.theory_selected >= array_length(global.theory_hipoteses)) {
        global.theory_selected = array_length(global.theory_hipoteses) - 1;
    }
    sfx(snd_selecao);
}

// Acusar
if (keyboard_check_pressed(ord("E"))) {
    if (global.theory_selected >= 0 && global.theory_selected < array_length(global.theory_hipoteses)) {
        var _r = dd_acusar_hipotese(global.theory_hipoteses[global.theory_selected]);
        global.theory_msg = _r.msg;
        global.theory_msg_t = 240;
        if (_r.ok) sfx(snd_clique_positivo); else sfx(snd_negado);
    }
}
