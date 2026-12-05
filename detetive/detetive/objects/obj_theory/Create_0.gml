// ===== obj_theory: EVENTO CREATE =====
// Tela de teoria: mostra contradicoes entre loops e permite acusar suspeitos.
// Fica em execucao passiva ate o jogador abrir (Tecla T) ou o sistema acionar apos muitas contradicoes.

depth = 50;

// Modo: 0 = inativo, 1 = aberto pelo jogador (T), 2 = auto-apos contradicoes
global.theory_mode = 0;

// Quantas contradicoes foram encontradas esta sessao
global.theory_contradiction_count = 0;

// Surface para a tela de teoria (426x240, pixels nítidos)
global.surface_theory = surface_create(426, 240);

// Suspeitos e suas "notas de culpa" baseadas em combinações de contradicoes
// Cada suspeito tem um conjunto de chaves de contradicao que o incriminam
global.theory_suspects = [
    { id: 0, name: "Joao Silva", evidence_keys: ["corpo", "relogio"], min_contradictions: 2 },
    { id: 1, name: "Maria Costa", evidence_keys: ["janela", "porta"], min_contradictions: 2 },
    { id: 2, name: "Pedro Santos", evidence_keys: ["chao", "xicara"], min_contradictions: 2 }
];

global.theory_auto_shown = 0;   // contradições já mostradas pela abertura automática
global.theory_selected = -1; // Nenhum selecionado ainda
global.theory_scroll_offset = 0;