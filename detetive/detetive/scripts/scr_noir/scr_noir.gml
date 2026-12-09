// ===== scr_noir: visual noir dos interiores =====
// Persianas, fumaça, névoa, poças de luz e grão de filme, por cima da cena.
// Tudo é luz somada (bm_add) sobre um fundo escuro: onde há luz a cena clareia, o resto fica na sombra.
// Usado por: scr_station (delegacia) e scr_interior (casa).
// Para ajustar a intensidade, mude os números "alpha"/"forca" nas chamadas.

// Feixes de luz de persiana: faixas inclinadas que cortam a cena.
//   _x0,_y0,_y1: onde começam as faixas e até onde descem   _n: quantas faixas   _passo: distância entre elas
//   _larg: largura de cada uma   _skew: inclinação (negativo cai para a esquerda)   _alpha: intensidade
function noir_feixes(_x0, _y0, _y1, _n, _passo, _larg, _skew, _alpha) {
    var _deriva = sin(current_time / 2600) * 1.5;    // balanço bem lento, como se a persiana mexesse
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(255, 206, 128));
    draw_set_alpha(_alpha);
    for (var i = 0; i < _n; i++) {
        var _x = round(_x0 + i * _passo + _deriva);
        draw_triangle(_x, _y0, _x + _larg, _y0, _x + _larg + _skew, _y1, false);
        draw_triangle(_x, _y0, _x + _larg + _skew, _y1, _x + _skew, _y1, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// Poça de luz quente (embaixo de uma luminária).
function noir_poca_luz(_x, _y, _r, _alpha) {
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(255, 190, 110));
    for (var i = 3; i >= 1; i--) {
        draw_set_alpha(_alpha * (4 - i) / 3);
        draw_ellipse(_x - _r * i / 3, _y - _r * 0.28 * i / 3, _x + _r * i / 3, _y + _r * 0.28 * i / 3, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// Fumaça subindo de um ponto (cigarro, xícara): baforadas que sobem, abrem e somem.
function noir_fumaca(_x, _y, _n, _forca) {
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(150, 156, 170));
    for (var i = 0; i < _n; i++) {
        var _p = ((current_time / 45) + i * (100 / _n)) mod 100;    // 0 a 100: idade da baforada
        var _px = round(_x + sin(_p * 0.09 + i * 2) * 5 + _p * 0.08);
        var _py = round(_y - _p * 0.7);
        draw_set_alpha(_forca * (1 - _p / 100));
        draw_circle(_px, _py, 1 + _p * 0.045, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// Névoa/fumaça de ambiente: manchas largas que derivam devagar.
function noir_neblina(_w, _h, _forca) {
    gpu_set_blendmode(bm_add);
    draw_set_color(make_color_rgb(120, 130, 150));
    draw_set_alpha(_forca);
    for (var i = 0; i < 4; i++) {
        var _cx = round(_w * (0.15 + 0.23 * i) + sin(current_time / 3400 + i * 1.7) * 14);
        var _cy = round(_h * (0.35 + 0.12 * (i mod 2)) + cos(current_time / 4100 + i) * 4);
        draw_ellipse(_cx - _w * 0.22, _cy - _h * 0.09, _cx + _w * 0.22, _cy + _h * 0.09, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// Grão de filme: pontos determinísticos para evitar cintilação entre quadros.
function noir_grao(_w, _h, _n) {
    gpu_set_blendmode(bm_add);
    draw_set_color(c_white);
    for (var i = 0; i < _n; i++) {
        var _x = world_hash(i + 317, _w) mod _w;
        var _y = world_hash(i + 719, _h) mod _h;
        draw_set_alpha(0.025 + (world_hash(i + 1129, _h) mod 50) / 1000);
        draw_rectangle(_x, _y, _x, _y, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}

// Janela de noite com persiana, desenhada na parede (coordenadas da surface da cena).
function noir_janela(_x0, _y0, _x1, _y1, _dia = false) {
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_rectangle(_x0 - 3, _y0 - 3, _x1 + 3, _y1 + 3, false);
    draw_set_color(_dia ? make_color_rgb(138, 174, 206) : make_color_rgb(18, 26, 52));
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    // prédios ao longe
    draw_set_color(_dia ? make_color_rgb(86, 102, 118) : make_color_rgb(10, 14, 30));
    draw_rectangle(_x0, _y1 - 22, _x0 + 14, _y1, false);
    draw_rectangle(_x0 + 22, _y1 - 32, _x0 + 38, _y1, false);
    draw_rectangle(_x0 + 42, _y1 - 18, _x1, _y1, false);
    if (!_dia) {
        draw_set_color(make_color_rgb(240, 190, 90));
        draw_rectangle(_x0 + 4, _y1 - 16, _x0 + 5, _y1 - 15, false);
        draw_rectangle(_x0 + 28, _y1 - 26, _x0 + 29, _y1 - 25, false);
        draw_rectangle(_x0 + 32, _y1 - 20, _x0 + 33, _y1 - 19, false);
        draw_rectangle(_x0 + 48, _y1 - 12, _x0 + 49, _y1 - 11, false);
    }
    // lâminas da persiana: faixa clara, sombra, e um vão para a luz da cidade
    for (var _y = _y0 + 1; _y < _y1; _y += 5) {
        draw_set_color(make_color_rgb(132, 136, 132));
        draw_rectangle(_x0, _y, _x1, _y + 1, false);
        draw_set_color(make_color_rgb(54, 56, 54));
        draw_rectangle(_x0, _y + 2, _x1, _y + 2, false);
    }
    draw_set_color(make_color_rgb(26, 28, 25));
    draw_rectangle(_x0 - 3, _y1 + 1, _x1 + 3, _y1 + 4, false);
}

// Sombra azul-noite sobre o cenário da delegacia (surface 426x240).
// Chamar depois do cenário e do policial e ANTES do Lazaros, que é pintado já com cores escuras.
function noir_tom_estacao(_dia = false) {
    if (_dia) {
        draw_set_color(make_color_rgb(235, 228, 204));
        draw_set_alpha(0.08);
        draw_rectangle(0, 0, 426, 240, false);
        draw_set_alpha(1);
        return;
    }
    draw_set_color(make_color_rgb(8, 14, 34));
    draw_set_alpha(0.36);
    draw_rectangle(0, 0, 426, 240, false);
    draw_set_alpha(1);
}

// Luzes e efeitos da delegacia (chamar no fim, depois dos personagens): tudo é luz somada.
function noir_cena_estacao(_dia = false) {
    // luz quente embaixo das luminárias
    if (!_dia) {
        noir_poca_luz(120, 150, 52, 0.09);
        noir_poca_luz(330, 150, 52, 0.09);
    }
    // feixes da persiana, caindo da janela da direita para a esquerda
    noir_feixes(340, 70, 240, 7, 17, 7, -150, _dia ? 0.16 : 0.10);
    noir_neblina(426, 240, _dia ? 0.02 : 0.04);
    noir_fumaca(322, 156, 7, 0.22);      // cigarro no cinzeiro da mesa
    noir_grao(426, 240, _dia ? 35 : 70);
}

// Sombra comprida no chão, esticada para longe da janela (da direita para a esquerda).
function noir_sombra_chao(_x, _pe) {
    var _a = floor(_x);
    draw_set_color(c_black);
    draw_set_alpha(0.38);
    draw_triangle(_a - 8, _pe - 3, _a + 8, _pe - 3, _a - 58, _pe + 6, false);
    draw_triangle(_a + 8, _pe - 3, _a - 58, _pe + 6, _a - 40, _pe + 6, false);
    draw_set_alpha(1);
}

// Paleta mais escura (mistura com o azul-noite) e paleta de luz de contorno (tudo laranja quente).
function noir_pal_escura(_pal, _t) {
    var _n = {};
    var _k = variable_struct_get_names(_pal);
    for (var i = 0; i < array_length(_k); i++) _n[$ _k[i]] = merge_color(_pal[$ _k[i]], make_color_rgb(8, 14, 34), _t);
    return _n;
}
function noir_pal_luz(_pal) {
    var _n = {};
    var _k = variable_struct_get_names(_pal);
    for (var i = 0; i < array_length(_k); i++) _n[$ _k[i]] = make_color_rgb(255, 176, 96);
    return _n;
}
function noir_prepara_paletas() {
    global.noir_pal_laz = noir_pal_escura(global.ch_pal_laz, 0.36);
    global.noir_pal_luz_laz = noir_pal_luz(global.ch_pal_laz);
    global.noir_pal_luz_pol = noir_pal_luz(global.st_pal_pol);
}

// Lazaros dentro da casa: fica no canto, respira, olha para o lado do mouse e tem luz de contorno.
// Chamar no interior_draw antes do noir_interior_fx (os feixes de luz passam por cima dele).
function noir_lazaros_casa() {
    if (global.int_zoom) return;
    var _sd = asset_get_index("spr_lazaros_down");
    var _sl = asset_get_index("spr_lazaros_left");
    var _sr = asset_get_index("spr_lazaros_right");
    if (_sd == -1 || _sl == -1 || _sr == -1) return;
    var _px = INT_OX + 60;                 // pés do Lazaros (canto de baixo, à esquerda)
    var _py = INT_OY + 434;
    var _mx = device_mouse_x_to_gui(0);
    var _spr = (_mx > _px + 40) ? _sr : ((_mx < _px - 40) ? _sl : _sd);
    var _resp = (sin(current_time / 520) > 0.3) ? INT_PS : 0;      // respiração: o tronco sobe 1 pixel
    var _w = 16 * INT_PS;
    gpu_set_texfilter(false);
    // sombra no chão
    draw_set_color(c_black);
    draw_set_alpha(0.4);
    draw_ellipse(_px - 30, _py - 5, _px + 30, _py + 5, false);
    draw_set_alpha(1);
    // luz de contorno quente do lado da janela (cópia deslocada, somada, por trás)
    gpu_set_blendmode(bm_add);
    var _luz = make_color_rgb(255, 170, 90);
    draw_sprite_part_ext(_spr, 0, 0, 0, 16, 24, _px - _w / 2 + INT_PS, _py - 32 * INT_PS - _resp, INT_PS, INT_PS, _luz, 0.5);
    draw_sprite_part_ext(_spr, 0, 0, 24, 16, 8, _px - _w / 2 + INT_PS, _py - 8 * INT_PS, INT_PS, INT_PS, _luz, 0.5);
    gpu_set_blendmode(bm_normal);
    // o personagem, com tom frio de noite (tronco separado das pernas para a respiração)
    draw_sprite_part_ext(_spr, 0, 0, 0, 16, 24, _px - _w / 2, _py - 32 * INT_PS - _resp, INT_PS, INT_PS, c_white, 1);
    draw_sprite_part_ext(_spr, 0, 0, 24, 16, 8, _px - _w / 2, _py - 8 * INT_PS, INT_PS, INT_PS, c_white, 1);
}

// Efeitos da casa: desenhados numa surface pequena (pixelada) e somados por cima da cena.
// Chamar no interior_draw depois de desenhar a cena.
function noir_interior_fx() {
    if (!variable_global_exists("noir_surf")) global.noir_surf = -1;
    var _w = ceil(800 / INT_PS);
    var _h = ceil(440 / INT_PS);
    if (!surface_exists(global.noir_surf)) global.noir_surf = surface_create(_w, _h);
    surface_set_target(global.noir_surf);
    draw_clear_alpha(c_black, 1);
    if (global.int_cena == 0) {
        noir_feixes(24, 26, _h, 6, 11, 4, 48, 0.17);     // luz da janela da sala caindo para a direita
        noir_fumaca(162, 66, 6, 0.30);                    // da xícara
    } else {
        noir_feixes(-8, 0, _h, 7, 20, 5, 40, 0.11);
    }
    noir_neblina(_w, _h, 0.05);
    noir_grao(_w, _h, 60);
    surface_reset_target();
    gpu_set_texfilter(false);
    gpu_set_blendmode(bm_add);
    draw_surface_ext(global.noir_surf, INT_OX, INT_OY, INT_PS, INT_PS, 0, c_white, 1);
    gpu_set_blendmode(bm_normal);
}
