// ===== obj_background (mundo): EVENTO DRAW =====
// Desenha só os tiles que aparecem na câmera.
var _cam = view_camera[0];
var _vx = camera_get_view_x(_cam);
var _vy = camera_get_view_y(_cam);
var _x0 = max(0, _vx div 16);
var _y0 = max(0, _vy div 16);
var _x1 = min(global.map_w - 1, (_vx + camera_get_view_width(_cam)) div 16);
var _y1 = min(global.map_h - 1, (_vy + camera_get_view_height(_cam)) div 16);

for (var ty = _y0; ty <= _y1; ty++) {
    for (var tx = _x0; tx <= _x1; tx++) {
        var _ch = string_char_at(ground[ty], tx + 1);
        var _h = world_hash(tx, ty) mod 10;
        var _i = 3;
        switch (_ch) {
            case "#": _i = (_h < 7) ? 0 : ((_h < 9) ? 1 : 2); break;
            case ",": _i = (_h < 6) ? 3 : ((_h < 9) ? 4 : 5); break;
            case ".": _i = 6;  break;
            case "r": _i = (_h < 7) ? 7 : ((_h < 9) ? 8 : 9); break;
            case "o": _i = 13; break;
            case "c": _i = 14; break;
        }
        draw_sprite_part_ext(global.spr_tiles, 0, _i * 16, 0, 16, 16, tx * 16, ty * 16, 1, 1, global.world_tint, 1);
    }
}

// M8 — os bilhetes não aparecem mais no chão (pedido: "tire os bilhetes do chão").
// A leitura por proximidade (E) continua; para voltar o papel, chame nb_desenha().

// Noite Âmbar: luz dos postes, poças, névoa e chuva (scr_luz, tudo por código)
luz_desenha();
