// ===== obj_npc: EVENTO CREATE =====
// npc_id ("joao") e npc_name chegam do obj_clock ao criar a instância.
// Os sprites devem se chamar spr_<npc_id>_down / _up / _left / _right (16x32, origem embaixo no centro).
if (!variable_instance_exists(id, "npc_id")) npc_id = "joao";
if (!variable_instance_exists(id, "npc_name")) npc_name = "João";

facing = "down";
is_watcher = (npc_id == "encapuzado");   // o vigia atrás da árvore não conversa nem bloqueia o caminho
watch_alpha = 0;
watch_fading = false;
watch_gone = -1;      // loop em que ele já sumiu
watch_trees = [];     // posições atrás das árvores (T e P) onde ele pode ficar
if (is_watcher && instance_exists(obj_background)) {
    for (var _wy = 0; _wy < global.map_h; _wy++) {
        for (var _wx = 3; _wx < 44; _wx++) {
            var _wc = string_char_at(obj_background.props[_wy], _wx + 1);
            if (_wc == "T" || _wc == "P") array_push(watch_trees, { x: _wx * 16 + 46, y: (_wy + 1) * 16 - 3 });
        }
    }
}
told_loop = -1;     // último loop em que o jogador ouviu o depoimento
old_story = "";     // o que ele contou antes da perseguição (vazio se nunca contou)
forgot_loop = -1;   // último loop em que ele já mostrou que esqueceu
scarf_noted = false;

spr_d = asset_get_index("spr_" + npc_id + "_down");
spr_u = asset_get_index("spr_" + npc_id + "_up");
spr_l = asset_get_index("spr_" + npc_id + "_left");
spr_r = asset_get_index("spr_" + npc_id + "_right");
has_sprites = (spr_d != -1 && spr_u != -1 && spr_l != -1 && spr_r != -1);

depth = -y;

// O tile onde ele pisa fica bloqueado: o jogador não atravessa
var _tx = x div 16;
var _ty = (y - 1) div 16;
if (!is_watcher && _tx >= 0 && _tx < global.map_w && _ty >= 0 && _ty < global.map_h) global.solid[_ty][_tx] = true;

// Chamada pelo obj_player ao apertar E perto dele
talk = function() {
    if (is_watcher) return;
    // depois da perseguição o assassino já mudou o passado: João não lembra mais
    if (npc_id == "joao" && global.chase_done) {
        talk_after();
        return;
    }
    var _d = npc_talk_data(npc_id, global.loop);
    // anota o depoimento uma vez por loop e registra para detectar contradições entre loops
    if (told_loop != global.loop) {
        told_loop = global.loop;
        array_push(global.notebook, npc_name + " (testemunha): " + _d.summary);
        global.evidence_data[? npc_id] = _d.summary;
        old_story = _d.summary;
    }
    dialog_start(npc_name, _d.lines, has_sprites ? spr_d : -1);
};


// 1ª conversa do loop: ele esqueceu. 2ª: Lazaros mostra o caderno e sobra o cachecol.
talk_after = function() {
    var _spr = has_sprites ? spr_d : -1;
    if (forgot_loop != global.loop) {
        forgot_loop = global.loop;
        var _d = npc_forgot_data();
        array_push(global.notebook, npc_name + " (testemunha): " + _d.summary);
        global.evidence_data[? npc_id] = _d.summary;
        dialog_start(npc_name, _d.lines, _spr);
    } else {
        var _c = npc_confront_data(old_story != "");
        if (!scarf_noted) {
            scarf_noted = true;
            global.scarf_found = true;
            array_push(global.notebook, _c.summary);
        }
        dialog_start(npc_name, _c.lines, _spr);
    }
};
