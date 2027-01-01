// ===== obj_clock: EVENTO CREATE =====
// Controlador do jogo: tempo, loops, câmera, caderno e interface.
// Também cria o mundo, as pistas e o jogador (só precisa de 1 obj_clock na sala).

// O tileset precisa estar importado como sprite "spr_tiles"
global.spr_tiles = asset_get_index("spr_tiles");
if (global.spr_tiles == -1) {
    show_message("Falta importar o sprite spr_tiles (arquivo spr_tiles.png).");
    game_end();
    exit;
}

global.hora = 6 * 60;
global.dia = 1;
global.loop = 0;
global.station_returned = false;   // o retorno automático à delegacia (1º loop) já aconteceu?
global.time_loop_flash = 0;        // quadros restantes do clarão do loop (0 = sem clarão)
global.spawn_x = 24 * 16 + 8;      // entrada sul da praça: onde o Lazaros aparece ao sair da delegacia
global.spawn_y = 37 * 16 + 15;     // (e onde ele aperta E para voltar à delegacia)
global.msg = "";
global.msg_timer = 0;
global.notebook = [];
global.total_clues = 6;
global.evidence_data = ds_map_create();  // MUNDO: o que a cidade diz (lp_monta_mundo)
global.evidence_prev = ds_map_create();  // o mundo do loop anterior, para comparar
global.theory_mode = 0;
global.theory_contradiction_count = 0;
// Teoria: instancia criada no Step Event para garantir que obj_theory ja existe
global.theory_obj = noone;
lp_init();           // fundacao de dados: camadas de estado (scr_loop)
interior_init();     // investigação dentro da casa (scr_interior)
porta_init();        // animação da porta ao entrar na casa do crime (scr_interior)
notebook_init();     // caderno em pixel art (scr_notebook)
dialog_init();       // caixa de diálogo (scr_dialog)
audio_init();        // sons (scr_audio)
luz_init();          // Noite Âmbar: luz, clima e textura do mundo (scr_luz)
chase_init();        // perseguição em vista lateral (scr_chase)
station_init();      // delegacia (scr_station)
casa_init();         // prólogo: a casa do Lazaros (scr_casa)
ev_init();           // evidencias, relacoes e memoria do detetive (scr_evidence)
global.theory_suspects = th_suspects();
th_monta();          // garante hipoteses disponiveis no caderno desde o loop 0
inventory_init();    // inventario de itens adquiridos (scr_evidence)
tl_init();           // linha do tempo (scr_timeline)
tl_seed();           // os horarios que ele ja conhece do caso
mural_init();        // mural de investigacao (scr_mural, tecla M)
interrog_init();     // confronto com evidencias (scr_interrogate, tecla Q)
menu_init();         // menu principal (scr_menu)
ui_init();           // pilha de telas, dispositivo ativo, escala GUI e opções JSON
dialogue_init();     // grafo CRPG; o obj_clock mantém o Draw GUI
anomaly3d_init();    // modelo 3D da anomalia temporal (scr_3d_anomaly)

// O mundo do loop 0: o que a cidade diz agora (casa + moradores). A memoria
// do Lazaros comeca vazia; o mundo nao -- ele existe antes de ser examinado.
lp_monta_mundo();

// M8 — bilhetes do detetive: os bilhetes do loop 0 (MEMORIA)
nb_notes_monta(global.loop);

// 10 minutos reais = 3h30 de jogo (20:30 até 24:00)
minutos_por_passo = (210) / (10 * 60 * game_get_speed(gamespeed_fps));

// Câmera com zoom 3x (visão de 426x240 mostrada em 1278x720), pixels nítidos
gpu_set_texfilter(false);
view_enabled = true;
view_visible[0] = true;
cam = camera_create_view(0, 0, 426, 240);
view_set_camera(0, cam);
view_wport[0] = 1278;
view_hport[0] = 720;
surface_resize(application_surface, 1278, 720);
ui_gui_configure(1278, 720);
window_set_size(1278, 720);
window_center();
window_set_cursor(cr_none);

// Mundo (chão + cenário)
instance_create_layer(0, 0, "Instances", obj_background);

// Pistas (tile x, tile y, nome, texto). Mude as posições como quiser.
var _clues = [
    [14, 25, "corpo",   "O corpo não tem sinais de luta. Hora da morte: 21h07, ao minuto."],
    [13, 12, "janela",  "Trancada por dentro, sem marca de arrombamento. A poeira do parapeito está intacta."],
    [23, 11, "relogio", "Parado às 21h07, o exato horário da morte. A bateria é nova."],
    [24, 15, "porta",   "Sem arrombamento. A maçaneta está gasta demais e há riscos no piso."],
    [35, 24, "xicara",  "Chá ainda quente na xícara, mas o bule na cozinha está frio."],
    [32, 12, "chao",    "Nenhuma pegada, nem do assassino, nem da vítima. Alguém limpou o chão."]
];
var _spawn_clues = false;   // as pistas agora ficam dentro da casa; mude para true para ver também as da rua
if (_spawn_clues) for (var i = 0; i < array_length(_clues); i++) {
    instance_create_layer(_clues[i][0] * 16 + 8, _clues[i][1] * 16 + 15, "Instances", obj_clue, { clue_key: _clues[i][2], clue_text: _clues[i][3] });
}

// Jogador (começa na entrada sul da praça)
instance_create_layer(global.spawn_x, global.spawn_y, "Instances", obj_player);

// Câmera começa centralizada no jogador; a suavização fica no Step
cam_x = clamp(global.spawn_x - 213, 0, room_width - 426);
cam_y = clamp(global.spawn_y - 130, 0, room_height - 240);
camera_set_view_pos(cam, round(cam_x), round(cam_y));

// João, a testemunha da praça (tile 20, 15)
instance_create_layer(20 * 16 + 8, 15 * 16 + 15, "Instances", obj_npc, { npc_id: "joao", npc_name: "João" });

// Outros moradores (sprites spr_<id>_down/up/left/right; sem sprite aparece um boneco provisório)
instance_create_layer(17 * 16 + 8, 12 * 16 + 15, "Instances", obj_npc, { npc_id: "vizinha", npc_name: "Vizinha" });
instance_create_layer(36 * 16 + 8, 12 * 16 + 15, "Instances", obj_npc, { npc_id: "maria", npc_name: "Maria" });
instance_create_layer(18 * 16 + 8, 22 * 16 + 15, "Instances", obj_npc, { npc_id: "pedro", npc_name: "Pedro" });

// Moradores novos (lote 1)
instance_create_layer(52 * 16 + 8, 13 * 16 + 15, "Instances", obj_npc, { npc_id: "seuze", npc_name: "Seu Zé" });
instance_create_layer(44 * 16 + 8, 27 * 16 + 15, "Instances", obj_npc, { npc_id: "nina", npc_name: "Nina" });
instance_create_layer(30 * 16 + 8, 39 * 16 + 15, "Instances", obj_npc, { npc_id: "cosme", npc_name: "Cosme" });
instance_create_layer(58 * 16 + 8, 13 * 16 + 15, "Instances", obj_npc, { npc_id: "ritinha", npc_name: "Dona Ritinha" });

// O encapuzado: depois da perseguição, observa de longe atrás de uma árvore e some se alguém se aproxima
instance_create_layer(-1000, -1000, "Instances", obj_npc, { npc_id: "assassino", npc_name: "Assassino" });

// O jogo abre no menu principal (scr_menu); "Novo Jogo" leva à delegacia
// (scr_station), e ao sair dela o Lazaros aparece na praça
menu_start();
