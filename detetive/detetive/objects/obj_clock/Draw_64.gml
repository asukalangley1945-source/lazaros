// ===== obj_clock: EVENTO DRAW GUI =====
// Fonte do jogo (tem acentos: a~ c, e' o'); sem isto o GameMaker usa a fonte
// padrao, que so cobre ASCII e corta os acentos.
draw_set_font(fnt_jogo);

if (global.ui.manual_override) {
    // O dialogo CRPG pode abrir sobre a praca: mantem a mesma vinheta do mundo
    // (as cenas laterais ja tem a propria e nao devem receber outra).
    if (!(global.me_open || global.porta_active || global.casa_active || global.mu_open
          || global.station_active || global.chase_active || global.interior)) {
        luz_vinheta();
    }
    ui_dispatch_draw();
    luz_gui_draw();
    menu_cursor_draw();
    exit;
}

// Menu principal: por cima de tudo (o mundo fica lá, escurecido, esperando)
if (global.me_open) {
    menu_draw();
    ui_options_warning_draw();
    luz_gui_draw();
    menu_cursor_draw();
    exit;
}

// Visor 3D da anomalia temporal (tecla V)
if (variable_global_exists("anom3d_open") && global.anom3d_open) {
    anomaly3d_draw_viewer();
    luz_gui_draw();
    menu_cursor_draw();
    exit;
}

// Animação da porta: por cima de tudo (o mundo já foi desenhado)
if (global.porta_active) {
    porta_draw();
    luz_gui_draw();
    exit;
}

// Prólogo: a casa do Lazaros (não deixa interfaces da praça cobrirem a cena)
if (global.casa_active) {
    casa_draw();
    luz_lanterna_draw();
    luz_lanterna_bateria_hud();
    if (global.inv_open) inventory_draw();
    inventory_toast_draw();
    luz_gui_draw();
    if (global.pause_open) menu_pause_draw();
    if (global.inv_open || (global.cs_troca <= 0 && global.cs_entrada <= 0
        && !(global.cs_fase == 0 && global.cs_t < 30))) menu_cursor_draw();
    exit;
}

// Mural de investigação: tela por cima de tudo (tecla M)
if (global.mu_open) {
    mural_draw();
    loop_flash_draw();
    luz_gui_draw();
    menu_cursor_draw();
    exit;
}

// Cutscene de carro: delegacia -> cidade do crime
if (global.car_active) {
    car_cutscene_draw();
    luz_gui_draw();
    if (global.pause_open) menu_pause_draw();
    menu_cursor_draw();
    exit;
}

// Delegacia: desenha só a cena lateral
if (global.station_active) {
    station_draw();
    luz_lanterna_draw();
    luz_lanterna_bateria_hud();
    if (global.nb_open) notebook_draw();
    if (global.inv_open) inventory_draw();
    inventory_toast_draw();
    loop_flash_draw();
    luz_gui_draw();
    if (global.pause_open) menu_pause_draw();
    menu_cursor_draw();
    exit;
}

// Perseguição: desenha só a cena lateral
if (global.chase_active) {
    chase_draw();
    luz_gui_draw();
    if (global.pause_open) menu_pause_draw();
    menu_cursor_draw();
    exit;
}

// Dentro da casa: desenha só a tela da investigação
if (global.interior) {
    interior_draw();
    if (global.nb_open) notebook_draw();
    if (global.inv_open) inventory_draw();
    inventory_toast_draw();
    luz_gui_draw();
    if (global.pause_open) menu_pause_draw();
    if (!global.int_zoom || global.nb_open || global.inv_open) menu_cursor_draw();
    exit;
}

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
var _hh = floor(global.hora / 60);
var _mm = floor(global.hora mod 60);
var _txt = "Dia " + string(global.dia) + "   "
         + ((_hh < 10) ? "0" : "") + string(_hh) + ":"
         + ((_mm < 10) ? "0" : "") + string(_mm);

// Noite Âmbar: vinheta sobre o mundo, antes do HUD (o HUD continua legível)
anomaly3d_draw_bg();
luz_lanterna_draw();
luz_lanterna_pistas_draw();
luz_chuva_draw();
luz_vinheta();

ui_context_hint_draw();
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
draw_set_color(c_white);
draw_text(16, 16, _txt);
draw_set_font(fnt_jogo_peq);
draw_set_halign(fa_right);
draw_set_color(make_color_rgb(217, 227, 184));
draw_text(_gw - 16, 14, "I  INVENTARIO");
if (nb_has_unread()) {
    var _nb_lbl = "TAB  CADERNO (novo)";
    draw_set_color(make_color_rgb(217, 138, 52));
    draw_circle(_gw - 16 - string_width(_nb_lbl) - 8, 39, 3, false);
    draw_set_color(make_color_rgb(236, 224, 200));
    draw_text(_gw - 16, 32, _nb_lbl);
}
draw_set_halign(fa_left);


// Mensagem na parte de baixo da tela
if (global.msg_timer > 0) {
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_set_alpha(0.85);
    draw_rectangle(40, _gh - 190, _gw - 40, _gh - 110, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(217, 227, 184));
    draw_text_ext(56, _gh - 180, global.msg, 22, _gw - 112);
}

// Conversa com NPC (e o painel de apresentacao de evidencia, tecla Q)
if (global.dlg_open) {
    dialog_draw();
    if (global.in_open) interrog_draw();
}

// Caderno (Tab abre e fecha)
if (global.nb_open) notebook_draw();

// Inventario em tempo real (tecla I ou Select/Back)
if (global.inv_open) inventory_draw();
inventory_toast_draw();
luz_lanterna_bateria_hud();

// Guia discreto de controles no rodape (tecla H recolhe/mostra)
if (variable_global_exists("op_controls_hud") && global.op_controls_hud
    && !global.inv_open && !global.nb_open && !global.dlg_open
    && !global.mu_open && !global.pause_open) {
    draw_set_font(fnt_jogo_peq);
    draw_set_alpha(0.72);
    draw_set_color(make_color_rgb(16, 18, 18));
    draw_rectangle(14, _gh - 38, 636, _gh - 12, false);
    draw_set_alpha(1);
    draw_set_color(make_color_rgb(200, 208, 178));
    draw_text(22, _gh - 32, "[I] Jaqueta   [Tab] Caderno   [M] Mural   [L] Lanterna   [Shift] Correr   [H] Ocultar");
    if (nb_has_unread()) {
        draw_set_color(make_color_rgb(217, 138, 52));
        draw_circle(22 + string_width("[I] Jaqueta   [Tab] Caderno") + 5, _gh - 27, 3, false);
    }
}

// Clarão do loop (por cima de tudo)
loop_flash_draw();

// Noite Âmbar: granulado sutil + barras cinematográficas (scr_luz)
luz_gui_draw();
draw_set_color(c_white);

// O painel de pausa fica acima da interface normal do jogo.
if (global.pause_open) menu_pause_draw();
menu_cursor_draw();