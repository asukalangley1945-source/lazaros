// ===== obj_theory: EVENTO CREATE =====
// Tela de teoria: placar da deducao + acusacao dos suspeitos da lista.
// Abre com a tecla T ou automaticamente quando ha contradicoes entre loops.

depth = 50;

// Modo: 0 = inativo, 1 = aberto
global.theory_mode = 0;

// Quantas contradicoes entre loops ja foram encontradas
global.theory_contradiction_count = 0;

// Surface para a tela de teoria (426x240, pixels nítidos)
global.surface_theory = surface_create(426, 240);

// Suspeitos. min_provas = quantas proposicoes de deducao CONFIRMADAS, que
// envolvam as evidencias dele, sao precisas para a acusacao. O culpado de
// verdade (o encapuzado de cachecol vermelho) nao esta na lista.
global.theory_suspects = [
    { id: 0, name: "Joao Silva",   evidence_keys: ["corpo", "relogio"], min_provas: 2 },
    { id: 1, name: "Maria Costa",  evidence_keys: ["janela", "porta"],  min_provas: 2 },
    { id: 2, name: "Pedro Santos", evidence_keys: ["chao", "xicara"],   min_provas: 2 }
];

// M7 — hipoteses concorrentes (cada suspeito vira uma hipotese viva)
th_monta();

global.theory_auto_shown = 0;    // contradições já mostradas pela abertura automática
global.theory_selected = -1;     // nenhum selecionado
global.theory_msg = "";          // recado da acusacao
global.theory_msg_t = 0;
