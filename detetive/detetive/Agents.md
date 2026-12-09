# Projeto: jogo "Lazaros" (GameMaker 2026.1, GML)

Jogo 2D de detetive em pixel art, vista de cima em 3/4 (estilo Stardew Valley, sem fazenda).
Lazaros investiga um serial killer viajante do tempo. O dia reinicia em loop e a cidade muda um pouco a cada loop.
Responda e comente o código em português do Brasil. Seja direto.

## Regras obrigatórias
1. Cada evento fica em um arquivo próprio dentro da pasta do objeto: Create_0.gml, Step_0.gml, Draw_0.gml, Draw_64.gml (Draw GUI).
   Nunca cole o objeto inteiro no Create.
2. Faça edições mínimas. Não reescreva arquivos inteiros e não mude o que não foi pedido.
3. NÃO mexa em: `tilesets/`, `options/`, `rooms/Room1/Room1.yy`, `detetive.resource_order`.
   Recursos novos (objeto, sprite, script, sala) e o `detetive.yyp`: **regra 7** (abaixo) —
   para engenharia, use os geradores do projeto; para conteúdo narrativo, peça aprovação.
   Autorizado por script: o PNG do tileset (`sprites/spr_tiles/`), as fontes (`fonts/`), os
   sprites de retrato (`sprites/spr_port_*/`) e os de personagem (`sprites/spr_<npc_id>_*/`).
4. Antes de editar, leia os arquivos envolvidos. Depois de editar, releia e confira a sintaxe.
5. Não invente funções do GameMaker. Se não tiver certeza que existe, diga.
6. Termine sempre listando: arquivos alterados, o que mudou e como eu testo.
7. **Regra de produtividade (2026-12-08, autorização explícita):** a regra 3 vale para
   mudanças na história/conteúdo — mas, para o trabalho de **engenharia** (scripts,
   mecânicas, geradores de assets), o agente pode criar e alterar **scripts e mecânicas
   existentes** sem pedir, inclusive gerando os `.yy` e registrando no `.yyp` pelos
   geradores do projeto (`arte/gerador/montar_scripts_yy.py`, `montar_sons_yy.py`,
   `montar_sprites_*.py`, `gerar_tileset.py`, `gerar_fonte.py`). Antes de mexer, leia os
   arquivos envolvidos; depois releia e confira a sintaxe. O que continua **intocável**:
   `tilesets/` (o `.yy`), `options/`, `rooms/Room1/Room1.yy`, `detetive.resource_order`.
   Alterações de **conteúdo narrativo** (a trama, as falas, os textos de pistas) pedem
   aprovação antes. Ao terminar, **atualize este Agents.md** com o que mudou (ele é a
   memória do projeto — se a sessão anterior deixou de fora uma mecânica, ela se perde).

## Armadilhas de GML (erros que já aconteceram aqui)
- Operadores: `&&`, `||`, `!`. Nunca "e"/"ou". Comparar com `==`.
- `draw_rectangle(x1,y1,x2,y2,false)` preenche; `true` só desenha o contorno.
- `draw_line` recebe 4 argumentos (x1,y1,x2,y2). Com espessura é `draw_line_width`.
- Só existem cores nativas (c_white, c_black, c_red...) ou `make_color_rgb(r,g,b)`. Não existe c_sky_blue, c_chalk, c_hair.
- `var` é local do evento. Para valor usado em outro evento ou função, use variável de instância (sem var) ou `global.`.
- Nunca use `random()` no evento Draw (a imagem pisca). Gere no Create ou use `world_hash(tx, ty)`.
- Não use `show_message` no meio do jogo (trava). Use `global.msg` e `global.msg_timer`.
- Struct com chave variável: `minha_struct[$ chave]`. Array: `array_push`, `array_length`.
- Não sobrescreva variáveis internas: direction, speed, sprite_index (como var), x, y, depth (só atribuir depth está ok).
- Referencie sprites criados por mim com `asset_get_index("nome")` quando não tiver certeza de que existem.
- Em evento de um objeto, `x`, `y` e `depth` são do PRÓPRIO objeto. Para mexer em outro, use `obj_player.y`, não `y` (erro que já aconteceu: `obj_player.depth = -y` no obj_clock).
- Quando um evento tem vários modos de tela (delegacia, perseguição, casa), cada modo faz `exit` no começo do Step e do Draw GUI. Se um efeito tem de aparecer em vários modos, chame a função dele em cada um (ex.: `loop_flash_draw()`).
- A fonte padrão do GameMaker só tem os caracteres 32-127 (ASCII): `ã`, `ç`, `é`, `ó` e amigos somem. Todo evento de draw que desenha texto precisa de `draw_set_font` (ver "Fontes").

## Como o jogo está organizado
- Tile de 16x16. Mapa de 80x48 tiles (1280x768). Sala com 1280x768 (a sala precisa ser ampliada no GameMaker: Width/Height e o SerialiseWidth/SerialiseHeight da camada `Tiles_1`).
- Câmera: visão 426x240 mostrada em 1278x720 (zoom 3x), criada no obj_clock. Segue o jogador com suavização (`cam_x`/`cam_y` perdem o atraso aos poucos), mas sempre em posição inteira (`round`) para o pixel art não tremular.
- obj_clock: controlador. Cria o mundo, as pistas e o jogador. Cuida do relógio, dos loops, da câmera, do clarão do loop e da interface (Draw_64). Também escolhe qual "tela" responde: **menu principal**, **prólogo (casa do Lazaros)**, delegacia, perseguição, caderno, casa ou praça. O jogo abre no menu (`menu_start()` no fim do Create); "Novo Jogo" chama `casa_start()` (o dia começa na casa do Lazaros; ver "Prólogo (scr_casa)").
- obj_background: mundo. Create guarda `ground` e `props` (strings, uma letra por tile) e `global.prop_defs`. Draw desenha os tiles visíveis. Chão: `#` pedra, `,` grama, `.` terra, `r` rua de pedra, `o` anel da praça, `c` tapete. Props: `T`/`P` árvore, `H` casa, `X` barraca, `S` banca, `L` poste, `B` barril, `b` arbusto, `C` cerca, `N` banco, `W` poço, `F` fonte. O layout do mapa é gerado por `arte/gerador/gerar_mapa.py`.
- obj_prop: árvores, casas, barracas etc. Criados pelo obj_background. `depth = -y`.
- obj_player: Lazaros. Anda com setas/WASD, E examina. Colisão com `world_feet_free(x, y)` (um eixo por vez, para deslizar ao longo da parede). `depth = -y`. `spd = 1.6` (px por passo), `acel = 0.28` (arranco) e `freio = 0.70` (sem botão, a velocidade cai a 70% por passo — parada com peso). A diagonal é normalizada (0.7071). `facing` segue a velocidade real, não só a tecla. A animação (`image_speed = 0.55 + 0.45 * rapidez`) acompanha a velocidade, e o passo sonoro sai nos quadros 0 e 2 do sprite (`passo_quadro`), ou por distância quando não há sprite.
- obj_npc: moradores da praça (npc_id e npc_name vêm do obj_clock). Sprites `spr_<npc_id>_down/up/left/right`. `talk()` abre a conversa. Hoje são 8: joao, vizinha, maria, pedro, seuze, nina, cosme e ritinha (mais o assassino, que não conversa).
- obj_clue: pista examinável. Vem com `clue_key` e `clue_text` do obj_clock.
- Scripts (cada um tem as funções chamadas pelo obj_clock). São **18** (`scripts/*/`):
  - scr_world: `world_hash`, `world_solid`, `world_feet_free`.
  - scr_evidence: dados das evidencias (`global.ev`), relacoes (`CONFIRMA`, `CONTRADIZ`, `RELACIONA`, `INCONCLUSIVO`, `TEMPORAL`, `ANOMALIA`), conexoes do jogador (`global.ev_links`) e contradicoes entre loops. A memoria do detetive NAO e apagada no loop.
  - scr_timeline: linha do tempo (`global.tl`). Cada evento tem 7 campos: `hora`, `local`, `person`, `ev`, `origem`, `loop` e `conf`. A lista e mantida ordenada na insercao (busca binaria + `array_insert`), entao `tl_lista()` devolve direto, sem ordenar por frame. `tl_filtra(person, local, loop)` devolve a vista filtrada ("" / -1 = todos); `tl_persons()` e `tl_locals()` alimentam os seletores da aba. O mural desenha a aba e os tres seletores de filtro.
  - scr_mural: mural de investigacao (tecla M). Papeis arrastaveis com o mouse (`global.mu_pos`, um {x,y} por evidencia, alinhado a `ev_lista()`), alfinetes e linhas. A faixa de 6 tipos (`global.mu_tipos`, `global.mu_tipo`) escolhe a relacao proposta; "Propor" (ou L) chama `dd_propor`. As linhas sao as proposicoes (`global.ev_props`) e a cadeia `dd_cadeia` do papel selecionado e desenhada por cima. O painel tem o detalhe, o placar `dd_veredito`, as contradicoes entre loops, as proposicoes da evidencia e a aba de linha do tempo. O recado usa `mural_recado()` (`mu_msg_t = 180`; antes `mu_msg_t` nunca passava de 0).
  - scr_interrogate: confronto de NPC com evidencia (tecla Q numa conversa), respostas por dados (`npc_ev_data`), confianca (`global.ev_trust`) e registro no caderno. Hit-test local `interrog_hit` (antes usava `interior_hit`, de scr_interior — P10). `contradiz(_npc,_ev)` diz se a evidencia contraria o relato do NPC (regra `CONTRADIZ` ou campo `contradiz`); `requer_conf(_npc,_nivel)` checa a confiança; respostas com `req` so são liberadas com confiança suficiente (o painel mostra o "!") e o recado `in_msg` explica a recusa.
  - scr_interior: investigação dentro da casa (Caso 1 e Caso 2). A procura é manual: clicou no objeto, abre a **vista de perto** (recorte ampliado 2,5x da cena, `interior_zoom_draw`), e a pista está num detalhe pequeno (`pontos`, raio ~13). Corpo, janela e porta têm duas etapas (`meio` fala entre elas). Existem também objetos que parecem pista mas não são (`int_decor`: quadro, estante, tapete). Nada de contorno laranja denunciando a pista: o mouse só mostra "Examinar".
  - scr_notebook: caderno em pixel art (`global.notebook` é um array de textos).
  - scr_dialog: caixa de diálogo com retrato (veja abaixo) e as falas dos NPCs (`npc_talk_data`).
  - scr_chase: perseguição em vista lateral (começa ao fechar o Caso 1). Também tem os móveis e personagens grandes que a delegacia reaproveita (`chase_r`, `chase_lamp`, `chase_door`, `CH_U`).
  - scr_station: delegacia em vista lateral (veja abaixo).
  - scr_casa: **prólogo — a casa do Lazaros**, em vista lateral (426x240, 3x), o mesmo molde da delegacia (veja "Prólogo (scr_casa)" no fim). `casa_init/start/step/draw/finish`, `casa_paletas`, `casa_draw_janela/mobilia/personagem/ui`, `casa_rows`, `casa_luz_tela`, `casa_interage/usa/vai_banheiro/troca_cena/troca_step/aviso/verbo/tecla/temp`, `casa_nome_cena`. Estado: `global.casa_active`, `global.cs_*`, `global.prologo`.
  - scr_menu: menu principal (`global.me_open`, `global.me_tela`, `global.me_sel`). Título, "Novo Jogo", "Continuar", "Como Jogar" e "Sair"; setas/W-S e Enter, ou mouse. "Continuar" fica desabilitado (cinza e fora da navegação) se `sv_existe()` for falso. `menu_novo_jogo()` fecha o menu e chama **`casa_start()`** (o prólogo; antes chamava `station_start()`); `menu_continuar()` chama `sv_carregar()`.
  - scr_save: save/continuar em JSON (`lazaros_save.json`). `sv_existe()`, `sv_gravar()` e `sv_carregar()`. Grava MEM (`ev`, `ev_order`, `ev_links`, `ev_log`, `ev_trust`, `tl`, `notebook`, `ev_props`, `mu_pos`, `nb_loops`, `nb_notes`, `theory_hipoteses`) + `L` + contadores/estado (inclui **`prologo`**, o que o Lazaros já fez na manhã) + MUNDO (`evidence_data`, `evidence_prev`, `int_found`, `c2_found`, `tercelho`, `npc_pos_loop`). `sv_limpo` converte ds_map/ds_list para struct/array ao gravar; `sv_de` faz o caminho de volta. `evidence_data`/`evidence_prev` voltam a ser `ds_map`. F9 grava; `lp_novo` grava no fim do dia.
  - scr_deduction: motor de deducao de evidencias (`dd_propor`, `dd_cadeia`, `dd_veredito`, `dd_provas_do_suspeito`, `dd_acusar`). O jogador propoe uma relacao entre duas evidencias; o jogo compara com o declarado em `global.ev_rules` e responde CONFIRMADA, CONTRADITA ou INCONCLUSIVO -- nao entrega a solucao. As proposicoes ficam em `global.ev_props` (MEMORIA: nao se perdem no loop). A acusação conta proposicoes CONFIRMADAS que envolvem as evidencias do suspeito (`dd_provas_do_suspeito`), nao mera presenca delas no cenario. A interface que propoe relacoes e o mural (F3, pronto).
  - scr_loop: fundacao de dados e integracao dos loops. Tres camadas: MUNDO (zera a cada loop: `evidence_data`, `evidence_prev`, `int_found`, `c2_found`, `clues_found`, `c2_count`, `int_talked`, `case1_done`, `case2_done`), MEMORIA (nao zera: `ev`, `ev_order`, `ev_links`, `ev_log`, `ev_trust`, `tl`, `notebook`, `ev_props`) e PERMANENTE (nao zera: `chase_done`, `station_returned`, `scarf_found`). Funcoes: `lp_init`, `lp_camadas`, `lp_e_depoimento`, `lp_diff`, `lp_diffs`, `lp_monta_mundo`, `lp_reset_mundo`, `lp_novo`, `lp_ja_anotado`. `lp_diff()` devolve `{ total, depoimentos, evidencias }` (P16: antes a contagem misturava depoimento e evidência física). `global.L` guarda `{ n, historico, anterior, mundo }`: `anterior` é o snapshot do mundo que terminou (com a diferença separada) e `mundo` o mundo atual. Em `lp_novo` o `loop` sobe ANTES de montar o mundo (os depoimentos mudam com o numero do loop). `evidence_data` NAO e "o que o jogador viu" -- e o que a cidade DIZ no loop; por isso e montado no Create e a cada `lp_novo()`.
- Sprites: spr_tiles (256x256, tiles na linha de cima, props abaixo), spr_lazaros_down/up/left/right (16x32, 4 quadros, origem embaixo no centro), e o mesmo molde para vizinha, maria, pedro, encapuzado, seuze, nina, cosme e ritinha (arte gerada por arte/gerador/gerar_personagens.py e montada por arte/gerador/montar_sprites_npc.py).
- O spr_tiles foi remasterizado por `arte/gerador/gerar_tileset.py`, que mantém o layout 256x256 (chão na linha de cima, props abaixo) e gera o PNG novo mais a prévia da praça em `arte/tileset/`. Para aplicar: rodar o gerador e copiar `arte/tileset/spr_tiles_novo.png` para o frame e para a layer do `sprites/spr_tiles/`. Os props novos (cerca, banco, poço e fonte) ficaram livres no canto inferior direito do tileset, e a rua de pedra usa os tiles 7-9 da linha do chão.
- Globais: global.hora (minutos desde 00:00), global.dia, global.loop, global.msg, global.msg_timer, global.notebook, global.solid, global.map_w, global.map_h, global.world_tint, global.spr_tiles, global.prop_defs, global.chase_active, global.chase_done, global.station_active, global.station_returned, global.time_loop_flash, global.spawn_x, global.spawn_y. Loop: global.L ({n, historico}), global.lp_mundo, global.lp_memoria, global.lp_permanente (listas de quais globais pertencem a cada camada).
- Ordenação por Y: todo objeto que fica "em pé" no cenário usa `depth = -y`.
- Paleta: verde-acinzentado, laranja (217,119,47), roxo, preto (26,28,25), creme (217,227,184).

## Fluxo do jogo
1. O jogo abre no menu. "Novo Jogo" leva ao **prólogo** (a casa do Lazaros): despertar → quarto → rotina → saída → rua → delegacia. (F1 implementado: quarto + despertar; corredor/sala/cozinha/banheiro/rua em andamento — ver "Prólogo (scr_casa)".)
2. O Lazaros chega à delegacia (modo "inicio"). Ouve o policial Ramos e sai pela porta: aparece na praça, na entrada sul (`global.spawn_x/spawn_y`).
3. Praça: conversa com os moradores e entra na casa da esquerda (Caso 1). Ao fechar o Caso 1 começa a perseguição (`chase_start`).
4. Fim da perseguição: `chase_finish` leva a hora a 24:00, o dia reinicia e `global.loop` vira 1.
5. Loop 1: o MUNDO e os contadores de pista são zerados (`lp_novo()`), mas a MEMORIA fica (caderno, mural, confiança, timeline). Acontece o clarão (`global.time_loop_flash`, 60 quadros). No auge do clarão o Lazaros acorda na delegacia (modo "loop"). Ramos explica o caso de novo. Ao sair aparece o pensamento "Já sei disso...". Isso acontece uma vez só (`global.station_returned`).
6. Em qualquer momento do dia o Lazaros pode voltar à delegacia: perto da entrada sul da praça aparece "E: voltar à delegacia" (modo "volta"). O tempo para enquanto ele está lá.
7. Caso 2: a sala da casa foi reescrita e o Lazaros compara com o caderno.

## Delegacia (scr_station)
- Cena lateral desenhada num surface 426x240 ampliado 3x, no mesmo estilo da perseguição. Funções: `station_init`, `station_start`, `station_step`, `station_draw`, `station_finish`, `station_talk`, `station_portrait_pol`, `station_can_leave`, `loop_flash_draw`.
- `global.st_mode`: "inicio", "loop" ou "volta". Quem chama `station_start()` define o modo logo depois (o padrão é "inicio"). O modo muda a mensagem de saída e se a porta exige ouvir o policial (só "inicio" e "loop" exigem).
- `global.st_brief_loop`: loop em que o Ramos já explicou o caso. Em loop novo ele explica de novo. A anotação do caso só entra no caderno se ainda não estiver lá.
- Quando a delegacia está ativa, o obj_player não anda e o relógio não corre. Tab abre o caderno depois da entrada.
- Para voltar à delegacia o jogador usa a porta virtual na entrada sul da praça (`door_hint == 3` no obj_player). Não existe objeto nem sprite novo para isso.

## Porta da casa do crime (scr_interior)
- Ao apertar E na porta da casa da esquerda da praça, o jogo roda uma transição curta (`porta_start` -> `porta_step` -> `porta_draw`, em `scr_interior`) antes de abrir a investigação: a fachada surge por cima do mundo, a folha da porta abre (a luz quente de dentro vaza pelo vão e pelo chão), o Lazaros anda até a porta e entra, a tela escurece e o `interior_enter()` abre a sala. Dura 150 quadros (~2,5 s).
- `global.porta_active` faz o `obj_clock` parar o tempo (Step: `porta_step` e `exit`) e o `obj_player` ficar parado. O `obj_clock` desenha a porta no Draw GUI por cima de tudo.
- Tudo é desenhado num surface 426x240 ampliado 3x (`porta_rect`), sem sprite novo.
- Toca `snd_porta_abre` se o recurso já tiver sido importado (`asset_get_index` devolve -1 enquanto não existe, e o jogo segue sem som).

## Caixa de diálogo com retrato (scr_dialog)
- `dialog_start(nome, linhas, sprite, retrato)`: `sprite` é o sprite do personagem (16x32) e `retrato` é o sprite da moldura (`spr_port_<id>`). Se `retrato` for -1, a moldura mostra o busto pixelado: ou `global.dlg_port_fn(x, y)` (quem não tem sprite define isso depois do `dialog_start`, ex.: `station_portrait_pol`), ou a metade de cima do 1º quadro do `sprite` ampliada 10x. O `dialog_start` zera `dlg_port_fn`.
- A expressão do retrato vem de etiquetas no texto: `{emo:neutro}`, `{emo:feliz}`, `{emo:assustado}`, `{emo:triste}`, `{emo:surpreso}`, `{emo:raiva}` (também aceita `{assustado}` etc.). A etiqueta não aparece no texto; ela escolhe o quadro do retrato (0 a 5) a partir dali. Se a fala não trouxer etiqueta, vale a da fala anterior. A fala é limpa por `dialog_limpa_emo()` e o quadro por `dialog_emo_linha()`.
- `global.dlg_port_spr` guarda o sprite do retrato da conversa atual e `global.dlg_emos` os quadros de cada fala.
- Os retratos são 80x80 com **6 quadros** (um por expressão). Estão no projeto como `spr_port_joao`, `spr_port_policial`, `spr_port_vizinha`, `spr_port_maria`, `spr_port_pedro`, `spr_port_seuze`, `spr_port_nina`, `spr_port_cosme` e `spr_port_ritinha` (sprites/spr_port_*/). O `dialog_draw` escolhe o quadro pela fala atual (`clamp(emos[i], 0, 5)`).
- O `.yy` de cada retrato tem **1 camada e 6 quadros** (o GameMaker monta `layers/<quadro>/<camada>.png`; com 6 camadas ele procura 6 arquivos em cada quadro e dá "File missing").
- Para recriar: `arte/gerador/extrair_retratos_rotulados.py` recorta os paineis das folhas rotuladas (`arte/retratos_ia/ref_policial_folha.png`, `ref_maria_folha.png`, `ref_pedro_folha.png`, `ref_joao_folha.png`, `ref_vizinha_folha.png`, `ref_seuze_folha.png`, `ref_nina_folha.png`, `ref_cosme_folha.png` e `ref_ritinha_folha.png`) e monta a folha 3x2 240x160 em `arte/retratos/`; `arte/gerador/montar_sprites_port.py` fatia em 6 PNGs 80x80 e escreve o `.yy` de cada sprite. `arte/gerador/gerar_retratos.py` é o fallback procedural (saída em `arte/retratos_procedural/`), hoje sem uso.
- O recorte é por painel (não caixas fixas): `paineis`/`_faixas` acham as faixas escuras da folha e `fundo_borda` faz flood fill a partir das bordas, removendo as cores frequentes das bordas (tolerância 48, cores quantizadas em `//8*8`). As 5 folhas rotuladas (policial, maria, pedro, joão e vizinha) seguem o mesmo layout: moldura escura e fundo bege. As funções `paineis_gerada`/`corta_moldura` continuam no script como recurso para folhas de IA que não seguem o layout (a folha antiga da vizinha, `ref_vizinha_folha_antiga.png`, era esse caso: fundo claro e moldura escura interna colada no personagem). Os paineis são maiores que o quadro e o `ajusta` encaixa em 80x80.

## Personagens (spr_<npc_id>_<dir>)
- `arte/gerador/gerar_personagens.py` desenha os sprites 16x32 (4 quadros por direção) a partir do dicionário `CHARS`. `arte/gerador/montar_sprites_npc.py` gera as pastas `sprites/spr_<npc_id>_<dir>/` com 1 camada e 4 quadros (origin 7, xorigin 8, yorigin 32, 8 quadros/s) e acrescenta as entradas no `detetive.yyp`.
- Lote 1 (2026-12-07): `seuze` (Seu Zé, 55, bigode grisalho, jaqueta marrom, dono do boteco), `nina` (menina de 10, tranças com laço vermelho, vestido amarelo), `cosme` (carteiro, 45, boné azul, sacola de cartas) e `ritinha` (Dona Ritinha, 62, coque grisalho, chapéu de palha, óculos, florista).
- As falas dos quatro ficam em `npc_talk_data` (scr_dialog): loop 0 diz uma coisa, nos loops seguintes elas mudam -- é isso que alimenta o contador de contradições (`global.evidence_prev` compara o resumo de cada NPC entre um loop e outro).

## Sons (sounds/)
- `detetive/detetive/sounds/` tem os sons separados para o jogo, com nome de identificador GML (`snd_passo_chao`, `snd_clique`, `snd_porta_abre`, `snd_espada_acerta`...). São mono 44,1 kHz 16 bits, com o silêncio aparado. O mapa original -> novo nome está em `sounds/LEIA.txt`.
- Quem gerou: `arte/gerador/preparar_sons.py`, que lê `detetive/Sons 1` e `detetive/Sons 2` (do disco ou de `origin/main`). Rodar de novo não muda os bytes.
- **Já estão registrados no `.yyp`** (pasta `Sounds` + **108** entradas de som em `Resources`; 187 recursos no total), então o GameMaker abre o projeto e os sons já aparecem — não precisa importar nada pela IDE. Quem montou: `arte/gerador/montar_sons_yy.py` (cada som fica em `sounds/snd_<nome>/snd_<nome>.yy` com o `.wav` ao lado). Rodar `preparar_sons.py` primeiro (gera os WAV/MP3) e `montar_sons_yy.py` depois (empacota e registra) — os dois são idempotentes.
- Para usar: `audio_play_sound(snd_passo_chao, 0, false);`. Para variar sem repetir, sorteie entre as variantes (`snd_passo_pedra`, `_2`, `_3`) no Create/Step e não use `random()` no Draw.
- `snd_voz`, `snd_voz2` e `snd_voz3` são os "bips" da fala (blip curto de 8 bits, gerados por `arte/gerador/gerar_sons_voz.py`), tocados um a cada 2 letras na caixa de diálogo.
- **Cuidado com `global.ground`**: é um array de STRINGS (uma letra por tile), então se lê com `string_char_at(ground[ty], tx + 1)`, e **não** com `ground[ty][tx]`.
- **Sempre chame por `som_toca("snd_...")`** (scr_world), nunca pelo identificador direto. O helper usa `asset_get_index` e devolve -1 se a pasta ainda não foi importada no GameMaker — assim o jogo compila e roda sem som em vez de quebrar. `som_toca_varios` escolhe uma variação entre as que existem. `som_passo_nome()` devolve o som de passo conforme o tile (`x`/`y` do jogador; só funciona chamado do obj_player).
- Sons já ligados: passos no mundo (obj_player), porta da casa (porta_start), porta trancada e entrada/saída da delegacia (obj_player/scr_station), diálogo (avançar/fechar), caderno (abrir/fechar/virar), pista anotada (obj_clue), perseguição (pulo, pouso, corrida, tropeço, fuga) e teoria certa/errada (scr_interior).
- Para adicionar um som novo: ponha o arquivo em `sounds/` e rode `montar_sons_yy.py` (cria a subpasta e o `.yy` e registra no `.yyp`).

## Fontes (fnt_jogo / fnt_jogo_peq)
- O projeto não tinha fonte nenhuma, então o jogo usava a fonte padrão do GameMaker (só ASCII) e cortava `ã`, `ç`, `é`, `ó`. Agora tem duas fontes pixel art (Silkscreen, licença OFL) geradas por `arte/gerador/gerar_fonte.py`:
  - `fnt_jogo` (16 px): a GUI inteira, de 1278x720. Setada no `Draw_64` do obj_clock, que cobre diálogo, caderno, delegacia, perseguição e casa.
  - `fnt_jogo_peq` (10 px): o que é desenhado em coordenadas de room 426x240 — dicas do mundo (`obj_clue`, `obj_npc`, `obj_player`) e a tela de teoria (`obj_theory`).
- Cada fonte é um atlas (`fonts/<nome>/<nome>.png`) mais um `.yy` com os glifos (x, y, w, h, shift, offset). O gerador lê o TTF de `arte/fontes/Silkscreen-Regular.ttf` e escreve os dois. Para mudar o tamanho, edite `FONTES` no gerador e rode de novo.
- O atlas tem que ser **branco com alpha** (o GameMaker multiplica o RGB pela cor do texto). Se o fundo do recorte for preto opaco, cada letra ganha um retângulo preto atrás e texto escuro (como o nome do personagem) some.
- O `notebook_open()` seta `fnt_jogo` antes de montar as páginas, porque `string_width` usa a fonte da vez para quebrar as linhas.
- Se um texto novo aparecer em algum draw, confira se o evento correspondente já tem o `draw_set_font` (esquecer isso faz o texto voltar para a fonte padrão, sem acentos).

## Expansão criativa (Fase D) — M1 Caderno de loops
- `global.nb_loops` (MEMORIA, nunca zera) é o registro do que o Lazaros já viveu. Cada entrada: `{ loop, dia, resumo, mudancas }`, onde `mudancas` é a lista de `{ chave, antes, agora }` (depoimentos e evidências físicas juntos, nessa ordem).
- Quem alimenta: `lp_registra_loop(_d)`, chamada de `lp_novo()` no passo 5b (antes do `sv_gravar()` do fim do dia). `lp_init()` cria a lista.
- Quem desenha: `notebook_build()` monta, logo após a capa, uma seção `LOOP N` por ciclo. As linhas passam por `notebook_wrap` e a seção é paginada por `notebook_rows()`, como as anotações — não dar `array_push` de uma página com mais linhas que `_rows`.
- O nome de cada mudança usa `ev_nome(chave)` (scr_evidence), não a chave crua.
- Save (F7): `mem.nb_loops` entra em `sv_gravar()`; em `sv_carregar()`, se a chave não existir (save antigo), `global.nb_loops = []`.
- Nada foi removido: as anotações e a paginação antiga continuam iguais; a seção de loops é só inserida após a capa.

## Expansão criativa (Fase D) — M2 Confronto de versões
- O mural tem **três abas**: `global.mu_aba` 0 = mural, 1 = linha do tempo, 2 = versões. `Tab` cicla 0→1→2→0.
- `global.mu_ver_sel` é a mudança escolhida na aba 2 (-1 = nenhuma).
- `mural_ver_itens()` monta a lista a partir de `lp_diff()` (depoimentos primeiro, depois evidências físicas), cada item `{ m: {chave,antes,agora}, tipo: "[dep]"|"[fis]" }`.
- `mural_ver_item(_i)` devolve o retângulo do item: `[784, 148+22·i, 1226, 148+22·i+18]`. O desenho e o hit-test usam a mesma função — não duplicar a geometria.
- Na aba 2, setas/W-S navegam a lista e clique seleciona; o painel mostra `ANTES:`/`AGORA:` com `dialog_wrap`.
- Botões de aba: Versoes `(770,646,903,678)`, Linha do tempo `(908,646,1075,678)`, Fechar `(1080,646,1240,678)`; `< Mural` `(40,688,270,716)` aparece nas abas 1 e 2.
- A aba 0 continua com o bloco "CONTRADICOES" (o contador). A aba 2 é a leitura antes/depois, não uma cópia do contador.

## Expansão criativa (Fase D) — M4 Objeto de contexto (cachecol)
- O mural tem **quatro abas**: `global.mu_aba` 0 = mural, 1 = linha do tempo, 2 = versões, 3 = contexto. `Tab` cicla 0→1→2→3→0.
- `global.ev_contextos` (scr_evidence, criado em `ev_init()`) é a lista de fios condutores; hoje `["cachecol"]`. `ev_contextos()` devolve a lista.
- `ev_contexto_dados(_id)` devolve `{ achada, loop, relacoes, mencoes }`: `relacoes` vem de `global.ev_rules` (com o loop da outra evidência, se achada) e `mencoes` das NPCs com `npc_ev_data(npc, _id)` declarado.
- `global.mu_ctx_sel` é o objeto escolhido na aba 3; `mural_ctx_item(_i)` = `[784, 148+20·i, 1226, 148+20·i+18]` (desenho e hit-test usam a mesma função).
- Botões de aba: Versoes `(770,646,887,678)`, Linha do tempo `(889,646,1006,678)`, Contexto `(1008,646,1125,678)`, Fechar `(1127,646,1240,678)`.
- O contexto é declarado nos dados (`ev_rules` + `npc_ev_data`), nunca por palavra-chave no texto.

## Expansão criativa (Fase D) — M5 Correspondências do carteiro
- `npc_carta_cosme(_loop)` (scr_dialog) devolve `{ lines, summary, carta }`: 6 textos cifrados que ciclam por loop, com uma frase extra que depende de `global.scarf_found`.
- `npc_talk_data("cosme", loop>=1)` devolve a carta (o "esqueceu" antigo virou carta). O `summary` muda por loop, então `evidence_data["cosme"]` continua alimentando as contradições.
- `obj_npc/talk()` anota `_d.carta` no caderno quando o campo existe e `lp_ja_anotado()` é falso — é assim que recados futuros devem entrar no caderno.
- `station_talk()` (scr_station) acrescenta uma fala de Ramos com a carta em `loop >= 1` (espelho do carteiro).
- Os textos são cifrados de propósito: não entregam a solução.

## Expansão criativa (Fase D) — M6 Linha do tempo de pessoas
- `tl_agenda_pessoa(_person, _local)` (scr_timeline) devolve `[{ person, eventos }]` agrupando os eventos de cada personagem; ignora o filtro de loop de propósito (a agenda é a visão dos dois lados do loop) e respeita o filtro de local.
- `global.mu_tl_modo`: 0 = lista corrida, 1 = agenda por pessoa. Alterna pelo botão `mural_tl_modo_botao()` (774,506–1236,534) ou pela tecla **G**, na aba LINHA DO TEMPO.
- Na agenda cada grupo mostra `PESSOA: <nome> (n)` e, por evento, horário + descrição + `[local - loop N]`. Limite de 20 linhas.
- `mural_tl_modo_botao()` é a única fonte de geometria do botão (desenho e hit-test).

## Expansão criativa (Fase D) — M8 Bilhetes do detetive
- `global.nb_notes` (MEMORIA) = `[{ id, x, y, loop, texto, lido }]`, salvo em `lazaros_save.json` (save antigo assume `[]`).
- `nb_notes_monta(_loop)` (scr_notebook) remonta os 3 bilhetes; `nb_notes_init()`, `nb_note_slots()`, `nb_note_texto(_i,_loop)`, `nb_note_proximo(_x,_y)`, `nb_note_ler(_i)`, `nb_desenha()`.
- O texto muda com o loop e com `global.scarf_found` / `global.chase_done`. Cada loop gera bilhetes novos (`lido` só vale dentro do loop).
- `obj_player` (Step): E perto de um bilhete entrega o texto ao caderno; `obj_player` (Draw) mostra "E: bilhete"; `obj_background` (Draw) desenha os papéis no chão.
- `lp_novo` chama `nb_notes_monta(global.loop)` (passo 5c); o Create do `obj_clock` monta o loop 0.
- O título do caderno para texto com "BILHETE" é "Bilhete do Lazaros".

## Expansão criativa (Fase D) — M10 Confiança em 3 eixos
- `global.ev_trust` passa a ser `npc -> { medo, respeito, cumplicidade }` (-5 a 5). Save antigo (número) é convertido na leitura por `ev_trust()` (o número vira `respeito`).
- `ev_trust(_npc)` devolve o struct; `ev_eixo(_npc,_eixo)` lê um eixo; `ev_confia(_npc,_delta,_eixo="respeito")` move um eixo; `requer_conf(_npc,_nivel,_eixo="respeito")` checa um eixo.
- `npc_ev_data` ganhou `eixo` em várias respostas (medo, respeito e cumplicidade usados); sem `eixo`, o padrão é "respeito".
- `interrog_aborda(1|2)` (botão ou tecla **P** / **A**): prometer move cumplicidade +1 e medo -1; pressionar move medo +1 e respeito -1. Cada eixo tem ao menos uma fala.
- `interrog_btn(_i)` é a única fonte de geometria dos 4 botões (Apresentar / Prometer / Pressionar / Voltar), em 60/200/340/480, y 590–630.
- `interrog_draw` mostra os 3 eixos no cabeçalho.

## Expansão criativa (Fase D) — M13 Comparador de evidências
- `global.mu_modo == 2` = modo comparar; `global.mu_cmp_a` / `mu_cmp_b` = os dois índices em `ev_lista()`.
- Alterna pela tecla **C** ou pelo botão `Comparar (C)` (280,688–520,716), só na aba do mural (0).
- Clicar num papel escolhe a primeira; clicar noutro escolhe a segunda; clicar de novo reinicia.
- `mural_cmp_draw()` / `mural_cmp_valor()` / `mural_cmp_corta()`: painel com hora, local, personagem, categoria, origem, loop e `tl_conf(relevancia)`. **Não** chama `dd_propor` — é comparação de campos, não proposição de dedução.

## Expansão criativa (Fase D) — M15 O terceiro relógio
- `global.tercelho` (MUNDO) = `{ loop, min, rotulo }`: o tempo do loop, que recomeça em 0 a cada ciclo e avança junto com `global.hora` (obj_clock Step).
- `lp_tercelho_txt()` devolve a leitura ("Terceiro tempo: N min do loop L."); aparece no recado de fim de dia.
- `lp_novo` registra na timeline `t_tercelho_<loop>` (person "Lazaros", local "Delegacia") e, a partir do loop 1,acha a evidência `tercelho` ("O terceiro relogio").
- A evidência `tercelho` é definida em `ev_define` (Pista, relevância 5).
- Save: `tercelho` na seção `mundo`; save antigo assume `{loop, min:0, rotulo}`.

## Expansão criativa (Fase D) — M3 Replay de cena
- **Novo script:** `scripts/scr_replay/scr_replay.gml` (+ `.yy` pelo gerador; na época eram 16 scripts — **hoje são 18**, com `scr_luz` e `scr_casa`).
- `rp_loop_anterior()` / `rp_loop_atual()` / `rp_tem_anterior()` / `rp_casa_itens()` / `rp_mudadas()` / `rp_item(_i)` / `rp_desenha(...)`.
- É **leitura de dados**, não minigame: mostra a casa do loop anterior (`evidence_prev`) ao lado da atual (`evidence_data`), objeto por objeto.
- Mural: `mu_aba == 4` = REPLAY; `global.mu_rp_sel` é o objeto escolhido; `rp_item(_i)` = `[784, 160+20i, 1226, +18]`.
- Os 5 botões de aba usam `mural_aba_botao(_i)` = `[770+94i, 646, +90, 678]` (Versoes / Linha / Contexto / Replay / Fechar). Tab cicla 0→1→2→3→4→0.

## Expansão criativa (Fase D) — M7 Hipóteses concorrentes
- `global.theory_hipoteses` (MEMÓRIA, salvo) = lista de `{ id, afirma, evidencias, contradiz, min_provas, suspeito }`. `th_monta()` (scr_deduction) monta a partir de `theory_suspects` + a hipótese "fora da lista" (sem suspeito).
- `dd_provas_de_chaves(_keys)` é a base; `dd_provas_do_suspeito` e `dd_provas_da_hipotese` usam-na. `dd_contradicoes_da_hipotese(_h)` conta CONTRADITAS envolvendo as evidências. `dd_acusar_hipotese(_h)` recusa hipótese sem suspeito.
- `obj_theory` (T) lista `H1..H4` com o placar próprio (`provas/min_provas` e contradições) e acusa com `dd_acusar_hipotese`.

## Expansão criativa (Fase D) — M9 Observação contextual
- `global.int_decor` ganhou `texto2` (Caso 2) e `por_loop` (3 leituras que ciclam por loop) em cada objeto decorativo.
- `int_decor_texto(_d)` (scr_interior) monta a fala: base/`texto2` conforme `chase_done`, mais `por_loop[(loop-1) mod 3]` se `loop >= 1`, mais o aviso de mudança se `lp_diff().total > 0`.
- `interior_step` usa `int_decor_texto(_obj)` ao examinar decorativo (não anota no caderno).

## Expansão criativa (Fase D) — M11 Silêncio como resposta
- `npc_ev_data` pode devolver `{ silencio: true, gatilho, resumo, lines, ... }`. Três casos: Seu Zé + cachecol (`baixa_confianca`, com `resumo2`/`lines2` de fallback), Nina + corpo e Maria + fio (`evidencia`, sempre).
- `interrog_apresenta`: se calar, registra no caderno ("...: silencio.") e em `ev_log`, avisa o gatilho em `global.in_msg` e abre o diálogo de recusa. Se o gatilho não disparar, usa a fala 2.

## Expansão criativa (Fase D) — M12 O badalado
- `tl_badalo(_loop)` (scr_timeline) registra `t_badalo_<loop>` (21h07, person "Ritinha", local "Casa do crime") com o número de badaladas (`1 + loop mod 3`) e grava `global.badaladas`.
- `tl_badalo_som(_n)` toca `snd_badalo` (novo WAV gerado em `sounds/snd_badalo/`, registrado no `.yyp`).
- `obj_clock` Step: ao cruzar 21h07 dispara a sequência de badaladas (uma a cada 40 quados) e registra na timeline. `lp_reset_mundo`/`lp_init` reiniciam `badalou`/`badaladas`.
- `npc_talk_data("ritinha", loop>=1)` menciona a contagem e que ela mudou.

## Expansão criativa (Fase D) — M14 Mapa de movimentos
- `npc_pos_loop(_npc, _loop)` e `npc_registra_pos(_loop)` (scr_world): três lugares por morador que ciclam por loop; `global.npc_pos_loop` (MUNDO, salvo) guarda as posições de cada ciclo.
- `lp_monta_mundo` chama `npc_registra_pos(_loop)`; `lp_reset_mundo` zera `npc_pos_loop`.
- Mural: `mu_aba == 5` = MAPA; `global.mu_mapa_loop` (←/→) e `global.mu_mapa_npc` (↑/↓). `mural_mapa_desenha()` desenha a praça (80×48 tiles, 4 px/tile) com um ponto por morador e os eventos da pessoa no loop.
- `mural_aba_botao(_i)` agora tem 6 botões (78 px de passo): Versoes / Linha / Contexto / Replay / Mapa / Fechar. Tab cicla 0→1→2→3→4→5→0.

## Diretriz visual (Fase 1) — a casa desenhada como cômodo habitado
- `global.int_pal` (16 cores derivadas do `spr_tiles`) e `global.int_mpal` (paleta das matrizes de texto).
- `int_rect_a` (retângulo com alpha), `int_px` (1 unidade), `int_rows` (matriz de texto: 1 caractere = 1 pixel na grade 267x147).
- `interior_pinta_geral()`: parede com papel de parede/rachadura/humidade, rodapé, chão de tábuas com juntas e veios, luz da janela, sofá, janela com cortinas e parapeito, fotografia, relógio, quadro, mesinha com gaveta entreaberta e bule, mesa de centro, estante, cristaleira, tapete, corpo, porta, luminária e luz.
- `interior_pinta_detalhe()`: camada de 1 unidade (só na lupa, que amplia 2,5x) — veios, poeira do parapeito, marca de dedo, tampa traseira do relógio, anotação do livro, data do jornal, rosto raspado, fio do cachecol, recibo, fio de cabelo.
- `interior_pinta_cena()` pinta as duas superfícies e só repinta quando `global.int_sujou`; `int_estado()` resume o estado de que a arte depende (loop, chase_done, pistas, c2, cachecol) e `interior_step` marca `int_sujou` quando muda.
- Cursor: `interior_draw` desenha uma lupa no mouse (sem texto "Examinar"); fica laranja sobre algo examinável.
- Novos decorativos examináveis: `sofa`, `foto`, `cristaleira` (com `texto`/`texto2`/`por_loop`, via M9).
- Áreas clicáveis inalteradas; as novas áreas correspondem aos elementos desenhados.
- Prévia renderizada por script: `detetive/preview_casa_fase1.png` (artefato, não é recurso do jogo).

## Diretriz visual (Fases 2–5) — variações por loop, sons, cozinha, corredor, escrita
- `int_v(_key)`: variante do elemento no loop atual (`(loop-1) mod 3`; loop 0 = 0). Usada na sala: cortina abre, rosto da fotografia volta, quadro muda de inclinação (`int_quad`), gaveta fecha/vira, luminária apaga/fraquece, mancha cresce, sapato ganha o par, data do jornal muda.
- `int_estado()` inclui `global.int_cena` → trocar de cômodo repinta a surface.
- Sons novos (44.1 kHz mono, gerados por script, registrados no `.yyp`): `snd_tique` (loop baixinho enquanto está na casa), `snd_poeira` (janela), `snd_fumo` (xícara).
- `global.int_cena`: 0 sala, 1 cozinha, 2 corredor. `interior_pinta_geral()` despacha para `interior_pinta_sala/cozinha/corredor`.
- Cozinha: azulejo xadrez, ladrilho, fogão com panela, armário, bancada com gaveta, geladeira, janela alta, mesa posta para um, lixeira. Corredor: frisos verticais, porta da rua, cabideiro, espelho, sapatos, carta, tapete.
- `int_porta(_cena,_sx,_sy)` → cômodo da porta; `int_troca_cena()` limpa o zoom, marca `int_sujou` e toca `snd_porta_abre`. Ciclo sala → cozinha → corredor → sala.
- 12 examináveis novos (`ambiente: true`), com `dica`/`texto`/`texto2`/`por_loop` e pontos de prova na lupa: `fogao`, `armario`, `bancada`, `geladeira`, `lixo`, `janela_coz`, `mesa_coz`, `porta_rua`, `cabideiro`, `espelho`, `sapatos`, `carta`. `interior_pontos()` devolve os pontos do ambiente nos dois casos; `interior_zoom_click()` não registra no caderno quando há `ambiente`.
- `interior_objeto_em()` filtra por `_c.cena`.
- Inspeção suave: `int_zt`/`int_zfecha` (a lupa abre e fecha a 0,09/quadro) e `int_vinheta()` (molduras concêntricas escuras nas bordas, 0,18 na cena e 0,30 na lupa).
- As 6 pistas da sala e a fala da vizinha foram reescritas (Fase 5).
- Prévia: `detetive/preview_cenas.png` (artefato, não é recurso do jogo).
- Limitação: os 12 itens de cozinha/corredor não contam para o total de 6 pistas (a mecânica de pistas continua sendo a da sala).

## Correção — `draw_polygon` não existe no GML
- Erro de runtime no Draw do `obj_clock`: `Variable obj_clock.draw_polygon(...) not set before reading it`, em `int_quad` (linha 840).
- Causa: `draw_polygon` não é builtin do GML; o nome foi resolvido como variável do objeto.
- `int_quad()` agora usa dois `draw_triangle(..., false)` para o trapézio do quadro torto.
- Verificado que todas as demais chamadas de `scr_interior.gml` são builtins válidas do GML.

## Volume do diálogo (pela metade)
- `dialog_start()`: `sfx(snd_dialogo, 0.3)` (era 0.6).
- `dialog_step()`: os blips de voz (`snd_voz`/`snd_voz2`/`snd_voz3`) tocam com ganho `0.5`.
- `som_toca(_nome, _prioridade, _loop, _ganho = 1)` e `som_toca_varios(_nomes, _prioridade, _ganho = 1)` aceitam ganho; chamadas antigas inalteradas.

## Bilhetes fora do chão
- `obj_background` (Draw) não chama mais `nb_desenha()`: os papéis sumiram do chão da praça.
- `obj_player` (Draw) não mostra mais o aviso "E: bilhete".
- A leitura por proximidade (E) continua (`nb_note_proximo`/`nb_note_ler` no Step de `obj_player`); o texto entra no caderno.
- `nb_desenha()` segue definido em `scr_notebook.gml`, sem chamada — para reativar o papel, basta chamá-lo no Draw do `obj_background`.

## Fase 1 (mundo) — Noite Âmbar por código
- Novo `scr_luz`: `luz_init` (F2 granulado, F3 letterbox), `luz_tint(_loop)` (noite fria; cada loop desloca o tom — substitui o tint roxo), `luz_monta(_props)`, `luz_piscina`, `luz_poca`, `luz_desenha` (luz dos postes + poças + névoa + chuva), `luz_prop_brilho` (poste aceso e janelas das casas, depois do sprite do prop), `luz_grain`, `luz_cinema` (barras de 54 px só em diálogo/perseguição/inspeção), `luz_gui_draw`.
- `global.actor_tint` (personagens, mais claros que o mundo) usado por `obj_player`/`obj_npc`.
- `obj_background` Create chama `luz_monta(props)` e `set_loop` usa `luz_tint`; Draw chama `luz_desenha()`.
- `obj_clock` Draw GUI chama `luz_gui_draw()` em todas as cenas; Step trata F2/F3.
- Specs: `detetive/spec_tileset_noturno.md`, `detetive/spec_sprite_lazaros.md`.
- Medição: mundo antes mediana 91,1 / 24% escuro; depois 49,1 / 76% escuro (referência 31,8–47,2 / 64–72%).

## Prólogo (scr_casa) — a manhã do Lazaros
- **Propósito:** o jogo não começa mais na delegacia. "Novo Jogo" leva à **casa do Lazaros**: despertar cinematográfico e discreto, exploração do quarto, rotina matinal, saída e caminhada até a delegacia. Nada de texto explicando quem ele é; a casa é o personagem.
- **Estado:** `global.casa_active` (o obj_clock desvia o Step e o Draw GUI), `global.cs_*` (cena, fase, luz, personagem) e `global.prologo` (bandeiras da manhã, gravadas em `contadores.prologo` no save).
- **Molde:** cenas laterais 426x240 ampliadas 3x — o mesmo da delegacia (`scr_station`) e da perseguição (`scr_chase`). Portas trocam de cena por `casa_troca_cena()` (escurece, troca no meio, clareia); a mobília é desenhada por primitivas (não existe sprite de mobília interna).
- **Despertar (4 fases):** `0` deitado (o mundo parado, a luz sobe; qualquer tecla adianta) → `1` sentar (o corpo sobe, os pés acham o chão) → `2` em pé → `3` livre. O controle só é liberado na fase 3, com uma dica única ("A / D ou setas: andar. E: examinar.").
- **Luz da manhã:** `global.cs_luz` (0→1) é desenhada por cima da cena (`casa_luz_tela`), com o facho no chão e a cortina abrindo. A paleta é **verde-oliva dessaturado** (referência: matiz 30°–90°) e **não** usa `luz_tint()` (o tint da Noite Âmbar é noturno e deixaria o quarto escuro demais).
- **Interações:** `global.cs_itens` — cada item tem `nome`, `x`, `w`, `dito` (uma fala por item, nunca genérica). A janela tem mudança de estado real (`prologo.cortina` → a luz sobe de uma vez).
- **Relógio da manhã:** o tempo do dia **não corre** no prólogo; `global.hora` vai de 6:00 a 6:20 ao longo da casa (`casa_finish()` devolve essa hora ao dia).
- **Sons:** `snd_passaro`, `snd_transito` (loop, baixinho), `snd_passo_chao`, `snd_vidro`, `snd_tique`, `snd_clique_metalico`, `snd_porta_abre`. Os três últimos da rotina (`snd_chaleira`, `snd_agua`) ficam para a cozinha/banheiro (F2/F3).
- **Plano:** `detetive/prologo_design.md` (beat a beat, 5 cômodos, gatilhos, persistência). **F1** = quarto + despertar (feito). **F2** = corredor + portas + sala/cozinha/banheiro. **F3** = interações e atividades. **F4** = a rua (`scr_rua`, o molde de `scr_chase`). **F5** = chegada (`station_start`) + persistência + sons.
- **Gatilhos obrigatórios** (sem softlock): levantar, pôr o casaco, pegar a chave, abrir a porta, caminhar até a delegacia. Todo o resto é opcional.
- **Medição (PIL, espelhando o código):** `arte/gerador/preview_casa.py` — mediana 36 (luz 5%) → 58 (40%) → 97 (100%).

## Geradores de assets e recursos (o que o agente pode rodar)
- `arte/gerador/montar_scripts_yy.py` — cria o `.yy` de cada `scripts/<nome>/<nome>.gml` e registra no `.yyp` (idempotente). **Sem este registro o script não existe para o jogo.**
- `arte/gerador/montar_sons_yy.py` — move o `.wav`/`.mp3` solto para `sounds/snd_<nome>/`, escreve o `.yy` e registra no `.yyp`. Lê só a raiz de `sounds/` (não recursivo).
- `arte/gerador/gerar_sons_prologo.py` — síntese numpy 44.100 Hz mono 16 bits (`snd_passaro`, `snd_transito`, `snd_chaleira`, `snd_agua`, `snd_cachorro`).
- `arte/gerador/gerar_tileset.py` (PNG + prévia), `gerar_fonte.py` (fontes), `gerar_personagens.py` + `montar_sprites_npc.py`, `gerar_retratos.py` + `montar_sprites_port.py`, `montar_sprites_retratos.py`.
- **Cuidado:** `montar_sons_yy.py` e `montar_scripts_yy.py` inserem a entrada nova **antes** do `],` que fecha o array `resources`. Inserir depois deixava o recurso fora do array (o GameMaker não enxergava o som/script). Se um recurso "não aparece" na IDE, confira isto.
- **Limitação do sandbox:** não há IDE GameMaker — a validação é estática (balanceamento, parser de `if/else`, superfícies) e por medição de pixels (PIL/numpy). Nunca declarar "compilei" ou "rodei" sem ter rodado.
