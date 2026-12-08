// ===== obj_theory: EVENTO DRAW =====
// Desenha tela de teoria em surface pixelada (426x240) zoom 3x = 1278x720

// Desativar interpolação para pixels nítidos
// (pixels nítidos: gpu_set_texfilter(false) já é ligado no obj_clock)
// Fonte menor: a teoria e desenhada numa surface de 426x240 (a GUI tem 1278x720)
draw_set_font(fnt_jogo_peq);

// Se teoria nao aberta, nada a desenhar
if (global.theory_mode == 0) exit;

// Calcular área
var _sw = 426;  // width da camera em pixels
var _sh = 240;  // height da camera em pixels

// Surface para a teoria
if (!surface_exists(global.surface_theory)) {
    surface_resize(global.surface_theory, _sw, _sh);
}
surface_set_target(global.surface_theory);

// Fundo semitransparente
draw_clear_alpha(c_black, 0.7);

// Título
draw_set_color(c_white);
draw_set_halign(fa_center);
draw_set_valign(fa_middle);
draw_text(_sw div 2, 8, "T E O R I A");

// Placar da deducao
var _v = dd_veredito();
var _contrad_text = "CONFIRMADAS " + string(_v.confirmadas)
    + "   CONTRADITAS " + string(_v.contraditas)
    + "   ANOMALIAS " + string(_v.anomalias);
draw_text(10, 26, _contrad_text);
draw_set_color(make_color_rgb(127, 146, 114));
draw_text(10, 38, "CONTRADICOES ENTRE LOOPS: " + string(_v.contradicoes));
draw_set_color(c_white);

// Lista de suspeitos com retratos baseados em sprites do Lazaros com tintas diferentes
draw_set_halign(fa_left);
draw_set_valign(fa_top);

var _suspect_y = 58;
for (var i = 0; i < array_length(global.theory_hipoteses); i++) {
    var _h = global.theory_hipoteses[i];
    var _selected = (global.theory_selected == i);
    var _prefix = _selected ? "> " : "  ";

    // M7 — cada hipotese tem o proprio placar de provas e de contradicoes
    var _matched = dd_provas_da_hipotese(_h);
    var _contra = dd_contradicoes_da_hipotese(_h);
    var _display_text = _prefix + "H" + string(i + 1) + ": " + _h.afirma
                      + "  [" + string(_matched) + "/" + string(_h.min_provas) + " provas";
    if (_contra > 0) _display_text += ", " + string(_contra) + " contr.";
    _display_text += "]";
    draw_text(10, _suspect_y, _display_text);

    // Desenhar "retrato" do suspeito usando sprite adequado
    // Cada suspeito tem uma cor/ sprite diferente
    var _sprite_portrait;
    var _tint_color;

    if (i == 0) {
        // João Silva - usar sprite próprio criado pelo usuário (spr_joao_down)
        _sprite_portrait = spr_joao_down;
        _tint_color = c_white; // sprite já tem cor própria
    } else if (i == 1) {
        // Maria Costa - usar sprite do Lazaros com blend vermelho
        _sprite_portrait = spr_lazaros_down;
        _tint_color = make_color_rgb(200, 80, 80);
    } else if (i == 2) {
        // Pedro Santos - usar sprite do Lazaros com blend verde
        _sprite_portrait = spr_lazaros_down;
        _tint_color = make_color_rgb(80, 160, 80);
    } else {
        // A hipotese que o jogo nao entrega: o encapuzado (sem rosto)
        _sprite_portrait = spr_lazaros_down;
        _tint_color = make_color_rgb(120, 120, 120);
    }

    // Desenhar sprite escolhido com a tinta apropriada
    var _portrait_x = 220;
    draw_sprite_ext(_sprite_portrait, 0, _portrait_x, _suspect_y + 18, 0.5, 0.5, 0, _tint_color, 1);

    _suspect_y += 18;
}

// Recado da acusação
if (global.theory_msg_t > 0) {
    draw_set_color(make_color_rgb(241, 239, 226));
    draw_text(10, _suspect_y + 10, global.theory_msg);
    draw_set_color(c_white);
} else {
    draw_text(10, _suspect_y + 10, "Setas: Navegar  E: Acusar  T: Fechar");
}

// Pistas-chave do assassino (aparecem depois da perseguição)
if (global.chase_done) {
    var _ky = _suspect_y + 36;
    draw_set_color(make_color_rgb(217, 119, 47));
    draw_text(10, _ky, "PISTAS DO ENCAPUZADO");
    draw_set_color(c_white);
    draw_text(10, _ky + 14, global.scarf_found ? "- Cachecol vermelho (João lembrou)" : "- ? (fale com o João depois da perseguição)");
    draw_text(10, _ky + 28, variable_struct_exists(global.c2_found, "porta") ? "- Fio vermelho preso na porta" : "- ? (compare a casa com o caderno)");
    draw_text(10, _ky + 42, variable_struct_exists(global.c2_found, "relogio") ? "- Relógio mudou para 21h02" : "- ?");
}

// Restaurar surface alvo
surface_reset_target();

// Desenhar a surface na tela com zoom 3x (inteiro!)
draw_surface_ext(global.surface_theory, 0, 0, 3, 3, 0, c_white, 1);