// ===== obj_clue: EVENTO CREATE =====
// clue_key e clue_text chegam do obj_clock ao criar a instância.
if (!variable_instance_exists(id, "clue_key")) clue_key = "pista";
if (!variable_instance_exists(id, "clue_text")) clue_text = "";
found = false;
depth = -y;

examine = function() {
    if (!found) {
        found = true;
        array_push(global.notebook, clue_text);
        // Atualiza/registra esta evidência no mapa global
        global.evidence_data[? clue_key] = clue_text;
        global.msg = "PISTA: " + clue_text;
    } else {
        global.msg = "Já anotado: " + clue_text;
    }
    global.msg_timer = 300;
};
