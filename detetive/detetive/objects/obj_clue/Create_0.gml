// ===== obj_clue: EVENTO CREATE =====
// clue_key e clue_text chegam do obj_clock ao criar a instância.
if (!variable_instance_exists(id, "clue_key")) clue_key = "pista";
if (!variable_instance_exists(id, "clue_text")) clue_text = "";
found = false;
depth = -y;

examine = function() {
    if (!found) {
        found = true;
        if (!lp_ja_anotado(clue_text)) array_push(global.notebook, clue_text);
        // Atualiza/registra esta evidência no mapa global
        global.evidence_data[? clue_key] = clue_text;
        ev_achar(clue_key, global.loop);   // memoria do detetive (mural/linha do tempo)
        tl_da_evidencia(clue_key);
        global.msg = "PISTA: " + clue_text;
        som_toca_varios(["snd_item", "snd_item_metalico"]);   // anotar a pista
    } else {
        global.msg = "Já anotado: " + clue_text;
        som_toca("snd_clique_tonal");
    }
    global.msg_timer = 300;
};
