# Projeto: jogo "Lazaros" (GameMaker 2026.1, GML)

Jogo 2D de detetive em pixel art, vista de cima em 3/4 (estilo Stardew Valley, sem fazenda).
Lazaros investiga um serial killer viajante do tempo. O dia reinicia em loop e a cidade muda um pouco a cada loop.
Responda e comente o código em português do Brasil. Seja direto.

## Regras obrigatórias
1. Cada evento fica em um arquivo próprio dentro da pasta do objeto: Create_0.gml, Step_0.gml, Draw_0.gml, Draw_64.gml (Draw GUI).
   Nunca cole o objeto inteiro no Create.
2. Faça edições mínimas. Não reescreva arquivos inteiros e não mude o que não foi pedido.
3. NÃO mexa em: sprites/, tilesets/, options/, rooms/Room1/Room1.yy, detetive.yyp, detetive.resource_order.
   Se a tarefa exigir um recurso novo (objeto, sprite, script, sala), pare e peça para eu criar pelo GameMaker. Não crie arquivos .yy à mão.
   Exceções já autorizadas: o PNG do tileset (`sprites/spr_tiles/`), as fontes (`fonts/`), os sprites de retrato (`sprites/spr_port_*/`) e os sprites de personagem (`sprites/spr_<npc_id>_*/`) com os `.yy` gerados por script (veja "Fontes", "Caixa de diálogo" e "Personagens" no fim do arquivo).
4. Antes de editar, leia os arquivos envolvidos. Depois de editar, releia e confira a sintaxe.
5. Não invente funções do GameMaker. Se não tiver certeza que existe, diga.
6. Termine sempre listando: arquivos alterados, o que mudou e como eu testo.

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
- obj_clock: controlador. Cria o mundo, as pistas e o jogador. Cuida do relógio, dos loops, da câmera, do clarão do loop e da interface (Draw_64). Também escolhe qual "tela" responde: **menu principal**, delegacia, perseguição, caderno, casa ou praça. O jogo abre no menu (`menu_start()` no fim do Create); "Novo Jogo" chama `station_start()`.
- obj_background: mundo. Create guarda `ground` e `props` (strings, uma letra por tile) e `global.prop_defs`. Draw desenha os tiles visíveis. Chão: `#` pedra, `,` grama, `.` terra, `r` rua de pedra, `o` anel da praça, `c` tapete. Props: `T`/`P` árvore, `H` casa, `X` barraca, `S` banca, `L` poste, `B` barril, `b` arbusto, `C` cerca, `N` banco, `W` poço, `F` fonte. O layout do mapa é gerado por `arte/gerador/gerar_mapa.py`.
- obj_prop: árvores, casas, barracas etc. Criados pelo obj_background. `depth = -y`.
- obj_player: Lazaros. Anda com setas/WASD, E examina. Colisão com `world_feet_free(x, y)` (um eixo por vez, para deslizar ao longo da parede). `depth = -y`. `spd = 1.6` (px por passo), `acel = 0.28` (arranco) e `freio = 0.70` (sem botão, a velocidade cai a 70% por passo — parada com peso). A diagonal é normalizada (0.7071). `facing` segue a velocidade real, não só a tecla. A animação (`image_speed = 0.55 + 0.45 * rapidez`) acompanha a velocidade, e o passo sonoro sai nos quadros 0 e 2 do sprite (`passo_quadro`), ou por distância quando não há sprite.
- obj_npc: moradores da praça (npc_id e npc_name vêm do obj_clock). Sprites `spr_<npc_id>_down/up/left/right`. `talk()` abre a conversa. Hoje são 8: joao, vizinha, maria, pedro, seuze, nina, cosme e ritinha (mais o assassino, que não conversa).
- obj_clue: pista examinável. Vem com `clue_key` e `clue_text` do obj_clock.
- Scripts (cada um tem as funções chamadas pelo obj_clock):
  - scr_world: `world_hash`, `world_solid`, `world_feet_free`.
  - scr_evidence: dados das evidencias (`global.ev`), relacoes (`CONFIRMA`, `CONTRADIZ`, `RELACIONA`, `INCONCLUSIVO`, `TEMPORAL`, `ANOMALIA`), conexoes do jogador (`global.ev_links`) e contradicoes entre loops. A memoria do detetive NAO e apagada no loop.
  - scr_timeline: linha do tempo (`global.tl`), eventos com horario, origem, personagem e confiabilidade.
  - scr_mural: mural de investigacao (tecla M) - papeis, alfinetes, linhas de conexao, detalhe, relacoes do caso, contradicoes e a aba de linha do tempo.
  - scr_interrogate: confronto de NPC com evidencia (tecla Q numa conversa), respostas por dados (`npc_ev_data`), confianca (`global.ev_trust`) e registro no caderno.
  - scr_interior: investigação dentro da casa (Caso 1 e Caso 2). A procura é manual: clicou no objeto, abre a **vista de perto** (recorte ampliado 2,5x da cena, `interior_zoom_draw`), e a pista está num detalhe pequeno (`pontos`, raio ~13). Corpo, janela e porta têm duas etapas (`meio` fala entre elas). Existem também objetos que parecem pista mas não são (`int_decor`: quadro, estante, tapete). Nada de contorno laranja denunciando a pista: o mouse só mostra "Examinar".
  - scr_notebook: caderno em pixel art (`global.notebook` é um array de textos).
  - scr_dialog: caixa de diálogo com retrato (veja abaixo) e as falas dos NPCs (`npc_talk_data`).
  - scr_chase: perseguição em vista lateral (começa ao fechar o Caso 1). Também tem os móveis e personagens grandes que a delegacia reaproveita (`chase_r`, `chase_lamp`, `chase_door`, `CH_U`).
  - scr_station: delegacia em vista lateral (veja abaixo).
  - scr_menu: menu principal (`global.me_open`, `global.me_tela`, `global.me_sel`). Título, "Novo Jogo", "Como Jogar" e "Sair"; setas/W-S e Enter, ou mouse. `menu_novo_jogo()` fecha o menu e chama `station_start()`.
- Sprites: spr_tiles (256x256, tiles na linha de cima, props abaixo), spr_lazaros_down/up/left/right (16x32, 4 quadros, origem embaixo no centro), e o mesmo molde para vizinha, maria, pedro, encapuzado, seuze, nina, cosme e ritinha (arte gerada por arte/gerador/gerar_personagens.py e montada por arte/gerador/montar_sprites_npc.py).
- O spr_tiles foi remasterizado por `arte/gerador/gerar_tileset.py`, que mantém o layout 256x256 (chão na linha de cima, props abaixo) e gera o PNG novo mais a prévia da praça em `arte/tileset/`. Para aplicar: rodar o gerador e copiar `arte/tileset/spr_tiles_novo.png` para o frame e para a layer do `sprites/spr_tiles/`. Os props novos (cerca, banco, poço e fonte) ficaram livres no canto inferior direito do tileset, e a rua de pedra usa os tiles 7-9 da linha do chão.
- Globais: global.hora (minutos desde 00:00), global.dia, global.loop, global.msg, global.msg_timer, global.notebook, global.solid, global.map_w, global.map_h, global.world_tint, global.spr_tiles, global.prop_defs, global.chase_active, global.chase_done, global.station_active, global.station_returned, global.time_loop_flash, global.spawn_x, global.spawn_y.
- Ordenação por Y: todo objeto que fica "em pé" no cenário usa `depth = -y`.
- Paleta: verde-acinzentado, laranja (217,119,47), roxo, preto (26,28,25), creme (217,227,184).

## Fluxo do jogo
1. O jogo começa na delegacia (modo "inicio"). O Lazaros ouve o policial Ramos e sai pela porta: aparece na praça, na entrada sul (`global.spawn_x/spawn_y`).
2. Praça: conversa com os moradores e entra na casa da esquerda (Caso 1). Ao fechar o Caso 1 começa a perseguição (`chase_start`).
3. Fim da perseguição: `chase_finish` leva a hora a 24:00, o dia reinicia e `global.loop` vira 1.
4. Loop 1: o caderno e os contadores de pista são zerados e acontece o clarão (`global.time_loop_flash`, 60 quadros). No auge do clarão o Lazaros acorda na delegacia (modo "loop"). Ramos explica o caso de novo. Ao sair aparece o pensamento "Já sei disso...". Isso acontece uma vez só (`global.station_returned`).
5. Em qualquer momento do dia o Lazaros pode voltar à delegacia: perto da entrada sul da praça aparece "E: voltar à delegacia" (modo "volta"). O tempo para enquanto ele está lá.
6. Caso 2: a sala da casa foi reescrita e o Lazaros compara com o caderno.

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
- **Já estão registrados no `.yyp`** (pasta `Sounds` + 92 entradas em `Resources`), então o GameMaker abre o projeto e os sons já aparecem — não precisa importar nada pela IDE. Quem montou: `arte/gerador/montar_sons_yy.py` (cada som fica em `sounds/snd_<nome>/snd_<nome>.yy` com o `.wav` ao lado). Rodar `preparar_sons.py` primeiro (gera os WAV/MP3) e `montar_sons_yy.py` depois (empacota e registra) — os dois são idempotentes.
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
