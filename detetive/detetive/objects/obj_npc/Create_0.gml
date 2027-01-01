// ===== obj_npc: EVENTO CREATE =====
// npc_id ("joao") e npc_name chegam do obj_clock ao criar a instância.
// Os sprites devem se chamar spr_<npc_id>_down / _up / _left / _right (16x32, origem embaixo no centro).
if (!variable_instance_exists(id, "npc_id")) npc_id = "joao";
if (!variable_instance_exists(id, "npc_name")) npc_name = "João";

facing = "down";
is_watcher = (npc_id == "assassino");   // o vigia atrás da árvore não conversa nem bloqueia o caminho
watch_alpha = 0;
watch_fading = false;
watch_gone = -1;      // loop em que ele já sumiu
// Lugar do vigia: atrás da árvore do canto esquerdo (tile 2, 13), um pouco para a direita do tronco
watch_trees = [ { x: 2 * 16 + 46, y: 14 * 16 - 3 } ];
told_loop = -1;     // último loop em que o jogador ouviu o depoimento
forgot_loop = -1;   // último loop em que ele já mostrou que esqueceu
scarf_noted = false;

spr_d = asset_get_index("spr_" + npc_id + "_down");
spr_u = asset_get_index("spr_" + npc_id + "_up");
spr_l = asset_get_index("spr_" + npc_id + "_left");
spr_r = asset_get_index("spr_" + npc_id + "_right");
has_sprites = (spr_d != -1 && spr_u != -1 && spr_l != -1 && spr_r != -1);
spr_port = asset_get_index("spr_port_" + npc_id);   // retrato da caixa de diálogo (ou -1)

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
    // A fala existente marca o fechamento da barraca; depois disso, fica so o recado.
    if (npc_id == "ritinha" && global.loop == 0 && global.hora >= 21 * 60 + 10) {
        dialog_start(npc_name, [_d.lines[0]], has_sprites ? spr_d : -1, spr_port, true);
        return;
    }
    // anota o depoimento uma vez por loop e registra para detectar contradições entre loops
    if (told_loop != global.loop) {
        told_loop = global.loop;
        // M5 — carta do carteiro (e futuros recados): vai para o caderno
        if (variable_struct_exists(_d, "carta") && !lp_ja_anotado(_d.carta)) {
            array_push(global.notebook, _d.carta);
            nb_mark_new(0, "carta_" + string(global.loop));
        }
        // o caderno e memoria (nao zera com o loop): nao anotar duas vezes
        var _nota = npc_name + " (testemunha): " + _d.summary;
        if (!lp_ja_anotado(_nota)) {
            array_push(global.notebook, _nota);
            nb_mark_new(1, npc_id);
        }
        global.evidence_data[? npc_id] = _d.summary;
    }
    // o depoimento tambem vira evidencia no mural (e na linha do tempo)
    ev_achar(npc_id, global.loop);
    tl_da_evidencia(npc_id);
    dialog_start(npc_name, _d.lines, has_sprites ? spr_d : -1, spr_port, true);
};


// 1ª conversa do loop: ele esqueceu. 2ª: Lazaros repete o que ouviu e sobra o cachecol.
talk_after = function() {
    var _spr = has_sprites ? spr_d : -1;
    if (forgot_loop != global.loop) {
        forgot_loop = global.loop;
        var _d = npc_forgot_data();
        var _nota = npc_name + " (testemunha): " + _d.summary;
        if (!lp_ja_anotado(_nota)) {
            array_push(global.notebook, _nota);
            nb_mark_new(1, npc_id);
        }
        global.evidence_data[? npc_id] = _d.summary;
        ev_achar(npc_id, global.loop);
        tl_da_evidencia(npc_id);
        dialog_start(npc_name, _d.lines, _spr, spr_port, true);
    } else {
        // a vizinha so entra no confronto se o jogador a ouviu de fato (memoria),
        // nao basta o mundo dizer o que ela pensa
        var _c = npc_confront_data(ev_achada("vizinha"));
        if (!scarf_noted) {
            scarf_noted = true;
            global.scarf_found = true;
            if (!lp_ja_anotado(_c.summary)) {
                array_push(global.notebook, _c.summary);
                nb_mark_new(1, "joao");
            }
        }
        ev_achar("cachecol", global.loop);
        tl_da_evidencia("cachecol");
        dialog_start(npc_name, _c.lines, _spr, spr_port, true);
    }
};
