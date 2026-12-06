// ===== obj_theory: EVENTO STEP =====
// Teoria passiva: abre quando qtd contradicoes >= limite auto, ou com Tecla T
// Nao mexe no movimento do jogador nem no relogio quando aberto

if (global.theory_mode == 0) {
    // Modo inativo: verificar se deve abrir automaticamente
    // Com 2 ou mais contradicoes, abre sozinho uma vez a cada contradicao nova
    if (global.theory_contradiction_count >= 2 && global.theory_contradiction_count > global.theory_auto_shown && !global.nb_open && !global.chase_active) {
        global.theory_auto_shown = global.theory_contradiction_count;
        global.theory_mode = 1;
        global.theory_selected = -1;
    }
    // Tecla T para abrir/fechar manualmente
    if (keyboard_check_pressed(ord("T"))) {
        if (global.theory_mode == 1) {
            // Fechar teoria
            global.theory_mode = 0;
        } else {
            // Abrir teoria
            global.theory_mode = 1;
            global.theory_selected = -1;
        }
    }
} else {
    // Modo aberto: navegar e acusar
    // Setas para selecionar suspeito
    if (keyboard_check_pressed(vk_up)) {
        global.theory_selected = (global.theory_selected - 1 + array_length(global.theory_suspects)) mod array_length(global.theory_suspects);
    }
    if (keyboard_check_pressed(vk_down)) {
        global.theory_selected = (global.theory_selected + 1) mod array_length(global.theory_suspects);
    }
    // Tecla E para acusar
    if (keyboard_check_pressed(ord("E"))) {
        // Lógica de acusação baseado nas contradicoes encontradas
        if (global.theory_selected < 0) {
            global.msg = "Escolha um suspeito com as setas antes de acusar.";
            global.msg_timer = 200;
            exit;
        }
        var _suspect = global.theory_suspects[global.theory_selected];
        var _matched = 0;
        
        // Contar quantas chaves de contradicao deste suspeito foram encontradas
        for (var i = 0; i < array_length(_suspect.evidence_keys); i++) {
            var _key = _suspect.evidence_keys[i];
            if (ds_map_exists(global.evidence_data, _key)) {
                // A chave existe e tem texto registrado = contradicao potencial
                _matched += 1;
            }
        }
        
        // Depois da perseguição o culpado é o encapuzado de cachecol vermelho, não alguém desta lista
        if (global.chase_done) {
            global.msg = "Ninguem da lista usa cachecol vermelho. Lazaros hesita: falta descobrir quem e o encapuzado.";
        } else
        // Verificar se o numero de contradicoes totais >= minimo do suspeito
        if (global.theory_contradiction_count >= _suspect.min_contradictions) {
            // Acusacao bem-sucedida!
            global.msg = "ACUSACAO: " + _suspect.name + "! (" + string(_matched) + " de " + string(array_length(_suspect.evidence_keys)) + " pistas contradizem.)";
        } else {
            global.msg = "PROVA INSUFICIENTE contra " + _suspect.name + ". Encontre mais contradicoes.";
        }
        
        global.msg_timer = 300;
        global.theory_mode = 0; // Voltar ao jogo
        global.theory_selected = -1;
    }
    // Tecla T para fechar
    if (keyboard_check_pressed(ord("T"))) {
        global.theory_mode = 0;
        global.theory_selected = -1;
    }
}