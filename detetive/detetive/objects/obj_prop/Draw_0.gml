// ===== obj_prop: EVENTO DRAW =====
draw_sprite_part_ext(global.spr_tiles, 0, sx, sy, sw, sh, x, y - sh, 1, 1, global.world_tint, 1);
if (kind == "H") {
    var _ty = (y div 16) - 1;
    if (_ty == 5 || _ty == 47) {
        var _fachada = (((x div 16) div 16) + _ty) mod 2;
        draw_sprite_part_ext(global.spr_tiles, 0, _fachada * 64, 208, 64, 48,
            x + 16, y - 48, 1, 1, global.world_tint, 1);
    }
}
luz_prop_brilho(kind, x, y);   // Noite Âmbar: poste aceso, janelas (scr_luz)
