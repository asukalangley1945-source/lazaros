# Projeto: jogo "Lazaros" (GameMaker 2026.1, GML)

Jogo de investigação, mistério e narrativa psicológica em pixel art 2D, com atmosfera noir e loops temporais. Lazaros investiga um assassino que atravessa o tempo; o dia reinicia, o mundo muda e a memória do detetive persiste.
Responda e comente o código em português do Brasil. Seja direto.

## Escopo e autonomia
Atue como desenvolvedor do projeto, mas mantenha cada tarefa estritamente dentro do que foi pedido. Autonomia significa resolver o pedido com responsabilidade, não ampliar o projeto por iniciativa própria.

- Faça a menor alteração completa e confiável. Evite feature creep: não crie sistemas, mecânicas, áreas, personagens, diálogos, objetos, efeitos ou arquivos extras "para aproveitar" a tarefa.
- Não crie muitos recursos nem altere várias partes do jogo sem necessidade: mudanças amplas podem afetar estabilidade, integração e o ritmo do desenvolvimento. Toque somente nos arquivos e sistemas necessários; explique quando uma alteração relacionada em outros pontos for indispensável.
- Está autorizado criar sprites, mecânicas e scripts quando isso ajudar a cumprir o pedido ou fizer o jogo funcionar melhor. Mantenha essas adições proporcionais ao objetivo: essa autorização não é para incluir expansões sem relação nem criar recursos em excesso.
- **Diretriz visual autorizada pelo usuário:** ao embelezar o jogo ou seguir uma referência visual fornecida, não se limite a código/GML. Pode criar ou editar sprites, ilustrações e outros assets visuais, além dos recursos necessários para integrá-los, buscando aproximar o resultado da referência. Não é preciso pedir autorização novamente para esse tipo de trabalho; siga os geradores e formatos do projeto, valide a integração e mantenha as mudanças ligadas ao escopo visual solicitado.
- Reutilize primeiro os recursos, funções, padrões e ferramentas existentes. Crie recursos novos quando forem necessários para a solução, inclusive sprites, mecânicas e scripts autorizados acima.
- Não adicione dependências, ferramentas, migrações ou mudanças de arquitetura sem necessidade direta. Não refatore nem reorganize sistemas não relacionados.
- Preserve funcionalidades e trabalho existente. Não mude narrativa, controles, fluxo de jogo ou comportamento além do escopo solicitado.
- Se a implementação depender de uma decisão criativa ou técnica que altere significativamente o escopo, escolha uma opção conservadora e reversível ou peça orientação; não improvise uma expansão.

## Regras obrigatórias
1. Cada evento fica em um arquivo próprio dentro da pasta do objeto: Create_0.gml, Step_0.gml, Draw_0.gml, Draw_64.gml (Draw GUI).
   Nunca cole o objeto inteiro no Create.
2. Faça edições mínimas. Não reescreva arquivos inteiros e não mude o que não foi pedido. Evite criar recursos em quantidade ou espalhar mudanças por sistemas independentes.
3. Alterações em recursos do GameMaker devem ser necessárias ao pedido e seguir os formatos e geradores já usados pelo projeto. Não crie arquivos `.yy` manualmente nem altere `detetive.yyp` ou `detetive.resource_order` de forma improvisada. Antes, confira as ferramentas existentes; valide referências e compatibilidade. Se não houver um método confiável para criar ou registrar o recurso, explique o bloqueio e peça a etapa manual necessária.
   As pastas `sprites/`, `tilesets/`, `options/` e `rooms/` não são proibidas por padrão, mas mudanças nelas exigem necessidade clara e escopo controlado. Há procedimentos de geração existentes para tileset, fontes, retratos, personagens e sons (veja as seções correspondentes).
4. Antes de editar, leia os arquivos envolvidos. Depois de editar, releia e confira a sintaxe.
5. Não invente funções do GameMaker. Se não tiver certeza que existe, diga.
6. Termine sempre listando: arquivos alterados, o que mudou e como eu testo. **Rode
   `python3 arte/gerador/validar.py` antes de entregar** (balanceamento, superfícies, órfãos, `.yyp`).
7. **Mantenha este Agents.md em dia.** Ele é a memória do projeto: se uma mecânica, script,
   gerador ou fluxo mudou, atualize a seção correspondente **na mesma tarefa** (fluxo do jogo,
   lista de scripts, sons, geradores, seções por sistema). Documentação atrasada faz a próxima
   sessão trabalhar em cima de informação errada.
8. **Confira os eventos órfãos.** Um `.gml` na pasta do objeto só existe para o jogo se o
   `.yy` do objeto registrar aquele evento (Create/Step/Draw/Draw GUI). `Draw_0.gml` e
   `Draw_64.gml` são dois eventos diferentes: o 64 é o Draw GUI; o outro, o Draw normal.
   Se o `.yy` não registra, o arquivo está morto — remova em vez de deixar versão duplicada.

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
- obj_clock: controlador. Cria o mundo, as pistas e o jogador. Cuida do relógio, dos loops, da câmera, do clarão do loop e da interface (Draw_64). Também escolhe qual "tela" responde: **menu principal**, pausa, **prólogo (casa do Lazaros)**, delegacia, perseguição, caderno, casa ou praça. Esc abre a pausa no gameplay, inclusive em cenas-base de tela cheia, bloqueando tempo e jogador; menus, diálogos, caderno, mural, zooms e transições continuam prioritários. O jogo abre no menu (`menu_start()` no fim do Create); "Novo Jogo" chama `casa_start()` (ver "Prólogo (scr_casa)" e "A casa do Lazaros (scr_casa)").
- obj_background: mundo. Create guarda `ground` e `props` (strings, uma letra por tile) e `global.prop_defs`. Draw desenha os tiles visíveis. Chão: `#` pedra, `,` grama, `.` terra, `r` rua de pedra, `o` anel da praça, `c` tapete. Props: `T`/`P` árvore, `H` casa, `X` barraca, `S` banca, `L` poste, `B` barril, `b` arbusto, `C` cerca, `N` banco, `W` poço, `F` fonte. O layout do mapa é gerado por `arte/gerador/gerar_mapa.py`.
- obj_prop: árvores, casas, barracas etc. Criados pelo obj_background. `depth = -y`. As casas decorativas dos bairros norte/sul (rows 5/47) recebem uma moldura de porta gerada em `spr_tiles`; as casas de investigação da praça permanecem sem essa sobreposição. O detalhe é visual e não altera a colisão nem as luzes/janelas.
- obj_player: Lazaros. Anda com setas/WASD ou eixo esquerdo do gamepad; E/A examina. Colisão com `world_feet_free(x, y)` (um eixo por vez, para deslizar ao longo da parede). `depth = -y`. `spd = 1.6` (px por passo), `acel = 0.28` (arranco) e `freio = 0.70` (sem botão, a velocidade cai a 70% por passo — parada com peso). A diagonal é normalizada (0.7071). `facing` segue a velocidade real, não só a tecla. A animação (`image_speed = 0.55 + 0.45 * rapidez`) acompanha a velocidade, e o passo sonoro sai nos quadros 0 e 2 do sprite (`passo_quadro`), ou por distância quando não há sprite.
- obj_npc: moradores da praça (npc_id e npc_name vêm do obj_clock). Sprites `spr_<npc_id>_down/up/left/right`. `talk()` abre a conversa. Hoje são 8: joao, vizinha, maria, pedro, seuze, nina, cosme e ritinha (mais o assassino, que não conversa). No loop 0, Ritinha só dá o depoimento completo antes das 21h10; depois, responde apenas com a fala de fechamento já existente, sem registrar o testemunho.
- obj_clue: pista examinável. Vem com `clue_key` e `clue_text` do obj_clock.
- Scripts (cada um tem as funções chamadas pelo obj_clock). Hoje são **21** (`scripts/*/`), incluindo `scr_luz`, `scr_casa`, `scr_noir`, `scr_ui_system` e `scr_dialogue_system`:
  - scr_world: `world_hash`, `world_solid`, `world_feet_free`.
  - scr_evidence: dados das evidencias (`global.ev`), relacoes (`CONFIRMA`, `CONTRADIZ`, `RELACIONA`, `INCONCLUSIVO`, `TEMPORAL`, `ANOMALIA`), conexoes legadas (`global.ev_links`) e contradicoes entre loops. Ao fim do loop, as evidencias achadas voltam a nao-achadas, exceto `cachecol` quando `global.scarf_found` confirma que Joao se lembrou dele; o caderno, as deducoes e a timeline continuam como registros permanentes. `ev_loop_novo()` faz essa transicao. Combinar evidencias pela jaqueta usa as regras declaradas e `dd_propor`, registrando descobertas em `global.ev_props` para persistir e aparecer no mural; pares sem regra ficam inconclusivos sem revelar relacoes.
  - Inventario (scr_evidence): tecla I (ou Select/Back no gamepad) abre `global.inv_open` na exploracao livre, em tempo real — o mundo continua correndo. A tela e uma surface 426x240 desenhada 3x, com a jaqueta policial em 1a pessoa (`inventory_draw`) e 12 espacos (`inventory_slots`): 0–4 a esquerda, 5–8 a direita e 9–11 fixos para chaves, casaco e envelope. Mostra somente evidencias/pistas fisicas ja adquiridas (`inventory_evidence_list()`), em paginas de sete; depoimentos ficam no caderno, mas continuam no mural e nas regras de deducao. PgUp/PgDn, roda do mouse ou ombros do gamepad trocam a pagina. Setas/WASD e D-Pad navegam; I/Esc fecham; F examina o item focado. Combinar: C, E/Enter, botao direito ou clicar um item e depois outro (`inventory_try_combine`); a primeira pista continua selecionada ao trocar de pagina. Duas evidencias com regra declarada geram feedback e uma proposicao persistente em `global.ev_props`, visivel no mural via F3. Pares sem regra mostram `INCONCLUSIVO`. O inventario nao abre antes de vestir a farda no prologo.
  - scr_timeline: linha do tempo (`global.tl`). Cada evento tem 7 campos: `hora`, `local`, `person`, `ev`, `origem`, `loop` e `conf`. A lista e mantida ordenada na insercao (busca binaria + `array_insert`), entao `tl_lista()` devolve direto, sem ordenar por frame. `tl_filtra(person, local, loop)` devolve a vista filtrada ("" / -1 = todos); `tl_persons()` e `tl_locals()` alimentam os seletores da aba. O mural desenha a aba e os tres seletores de filtro.
  - scr_mural: mural de investigacao (tecla M). Papeis arrastaveis com o mouse (`global.mu_pos`, um {x,y} por evidencia, alinhado a `ev_lista()`), alfinetes e linhas. A faixa de 6 tipos (`global.mu_tipos`, `global.mu_tipo`) escolhe a relacao proposta; "Propor" (ou L) chama `dd_propor`. As linhas sao as proposicoes (`global.ev_props`), coloridas pelo estado, e a cadeia confirmada `dd_cadeia` do papel selecionado e desenhada por cima. O painel selecionado conecta visualmente a evidencia e a cadeia confirmada aos candidatos ligados por `evidence_keys` e aos locais dessas evidencias, sem pontuar candidatos nem apontar culpado; mostra tambem o placar `dd_veredito`, contradicoes entre loops, proposicoes e relacoes do caso. O recado usa `mural_recado()` (`mu_msg_t = 180`; antes `mu_msg_t` nunca passava de 0).
  - scr_interrogate: confronto de NPC com evidencia (tecla Q numa conversa), respostas por dados (`npc_ev_data`), confianca (`global.ev_trust`) e registro no caderno. Hit-test local `interrog_hit` (antes usava `interior_hit`, de scr_interior — P10). `contradiz(_npc,_ev)` diz se a evidencia contraria o relato do NPC (regra `CONTRADIZ` ou campo `contradiz`); `requer_conf(_npc,_nivel)` checa a confiança; respostas com `req` so são liberadas com confiança suficiente (o painel mostra o "!") e o recado `in_msg` explica a recusa.
  - scr_interior: investigação dentro da casa (Caso 1 e Caso 2). A procura é manual: clicou no objeto, abre a **vista de perto** (recorte ampliado 2,5x da cena, `interior_zoom_draw`), e a pista está num detalhe pequeno (`pontos`, raio ~13). Corpo, janela e porta têm duas etapas (`meio` fala entre elas). Existem também objetos que parecem pista mas não são (`int_decor`: quadro, estante, tapete); a fotografia é exceção: observar o rosto raspado pela lupa registra `foto` como evidência física, no caderno e na timeline sem horário inventado. A descrição varia conforme o loop; a descoberta usa `int_found` (MUNDO), `global.notebook`/`global.tl` (MEMÓRIA) e o save existente. Não há relação dedutiva nova para a foto. Nada de contorno laranja denunciando a pista: o mouse só mostra "Examinar". Com o inventário aberto, `interior_step` não responde: cliques na jaqueta e o Esc que a fecha não vazam para os hotspots nem para a saída da casa.
  - scr_notebook: caderno em pixel art (`global.notebook` é um array de textos), aberto por Tab. A capa mostra o progresso do caso ativo; as páginas seguintes resumem objetivos, pistas disponíveis na jaqueta e perguntas em aberto derivadas de `global.ev_props`, antes da seção própria de depoimentos e dos resumos históricos de loops. O livro usa abas coloridas, marcações de margem e destaque visual para depoimentos. Evidências antigas só permanecem disponíveis se o sistema de memória as mantiver (atualmente, o cachecol); as anotações antigas continuam no caderno.
  - Depoimentos: conversas com testemunhas registram seus resumos persistentes em `global.notebook`. `notebook_build()` os agrupa em páginas próprias; `inventory_evidence_list()` exclui a categoria `Testemunha` dos bolsos, sem removê-la do mural, da timeline ou das regras de dedução. Notificações indicam quando um depoimento foi anotado no caderno.
  - scr_dialog: caixa de diálogo com retrato (veja abaixo) e as falas dos NPCs (`npc_talk_data`).
  - scr_ui_system: `global.ui` com pilha `{state,payload}`, bloqueio de gameplay, espelhamento dos estados legados, último dispositivo, navegação de gamepad, conversão `ui_world_to_gui`, dica contextual e opções JSON (`ui_options_load/save`). Inicializado pelo obj_clock; não cria objetos nem camada UI. `ui_action_pressed` aceita setas e W/S como navegação vertical e E/Espaço como confirmar.
  - scr_dialogue_system: grafo CRPG de structs (`dialogue_start`, `dialogue_step`, `dialogue_draw`), opções com condição/bloqueio, typewriter via `delta_time`, histórico e entrada híbrida. Desenhado pelo Draw GUI do obj_clock. Disponível para novo conteúdo; os NPCs atuais continuam no scr_dialog. As opções aparecem numeradas (1–9, número absoluto na lista, mesmo com rolagem); teclas 1–9 escolhem direto, o mouse marca por hover (som `snd_selecao`) e clicar/confirmar toca `snd_clique_tonal`; opção bloqueada toca `snd_negado`; avançar texto toca `snd_clique`.
  - scr_chase: perseguição em vista lateral (começa ao fechar o Caso 1). Também tem os móveis e personagens grandes que a delegacia reaproveita (`chase_r`, `chase_lamp`, `chase_door`, `CH_U`).
  - scr_station: delegacia em vista lateral (veja abaixo).
  - scr_casa: **a casa do Lazaros (prólogo)** em vista lateral, 426x240 a 3x (veja a seção própria no fim).
  - scr_noir: treatment de imagem/cena noir por código (usado pelas cenas laterais).
  - scr_menu: menu principal (`global.me_open`, `global.me_tela`, `global.me_sel`) e pausa (`global.pause_open`, `global.pause_sel`). Título, "Novo Jogo", "Continuar", "Como Jogar" e "Sair"; a pausa oferece "Continuar", "Salvar" (`sv_gravar()`), "Opções" e "Voltar ao menu principal" (`menu_start()`), com setas/W-S, Enter/Esc ou mouse. A tela de opções (`global.pause_tela == 1`, `global.pause_opt`) ajusta tamanho do texto, velocidade do typewriter, opacidade do painel e volume da UI com ←/→ (ou A/D, D-Pad) e clique; **Esc salva em `ui_options.json`** por `ui_options_save()` e volta à pausa. "Continuar" do menu principal fica desabilitado se `sv_existe()` for falso. `menu_novo_jogo()` fecha o menu e chama **`casa_start()`** (o prólogo; antes chamava `station_start()`); `menu_continuar()` chama `sv_carregar()`.
  - scr_save: save/continuar em JSON (`lazaros_save.json`). `sv_existe()`, `sv_gravar()` e `sv_carregar()`. Grava MEM (`ev`, `ev_order`, `ev_links`, `ev_log`, `ev_trust`, `tl`, `notebook`, `ev_props`, `mu_pos`) + `L` + contadores/estado + MUNDO (`evidence_data`, `evidence_prev`, `int_found`, `c2_found`). `sv_limpo` converte ds_map/ds_list para struct/array ao gravar; `sv_de` faz o caminho de volta. `evidence_data`/`evidence_prev` voltam a ser `ds_map`. Também grava a cutscene de carro (`car_active`, `car_t`, `car_dur`, `car_hora0`) e serializa `inv_crafted` (estrutura legada; as descobertas de pistas ficam em `ev_props`); ao carregar, `ev_registra` migra o registro da fotografia em saves antigos. Diálogo, caderno, mural e teoria não são restaurados (o conteúdo deles não vai para o save) e a cena de carro retoma o som. O carregamento rejeita saves com `loop` ausente ou não inteiro. F9 grava; `lp_novo` grava no fim do dia.
  - scr_deduction: motor de deducao de evidencias (`th_suspects`, `dd_propor`, `dd_cadeia`, `dd_veredito`, `dd_provas_do_suspeito`, `dd_acusar`). `th_suspects()` e a fonte compartilhada da lista de candidatos usada pela teoria e pelo mural. O jogador propoe uma relacao entre duas evidencias; o jogo compara com o declarado em `global.ev_rules` e responde CONFIRMADA, CONTRADITA ou INCONCLUSIVO -- nao entrega a solucao. As proposicoes ficam em `global.ev_props` (MEMORIA: nao se perdem no loop). A acusação conta proposicoes CONFIRMADAS que envolvem as evidencias do suspeito (`dd_provas_do_suspeito`), nao mera presenca delas no cenario. A interface que propoe relacoes e o mural (F3, pronto).
  - scr_loop: fundacao de dados e integracao dos loops. Tres camadas: MUNDO (zera a cada loop: `evidence_data`, `evidence_prev`, `int_found`, `c2_found`, `clues_found`, `c2_count`, `int_talked`, `case1_done`, `case2_done`), MEMORIA (registros que continuam: `ev`, `ev_order`, `ev_links`, `ev_log`, `ev_trust`, `tl`, `notebook`, `ev_props`; `ev_loop_novo()` apaga a disponibilidade das pistas achadas, exceto o cachecol lembrado) e PERMANENTE (nao zera: `chase_done`, `station_returned`, `scarf_found`). Funcoes: `lp_init`, `lp_camadas`, `lp_e_depoimento`, `lp_diff`, `lp_diffs`, `lp_monta_mundo`, `lp_reset_mundo`, `lp_novo`, `lp_ja_anotado`. `lp_diff()` devolve `{ total, depoimentos, evidencias }` (P16: antes a contagem misturava depoimento e evidência física). `global.L` guarda `{ n, historico, anterior, mundo }`: `anterior` é o snapshot do mundo que terminou (com a diferença separada) e `mundo` o mundo atual. Em `lp_novo` o `loop` sobe ANTES de montar o mundo (os depoimentos mudam com o numero do loop), e o relógio reinicia às 20:30. `evidence_data` NAO e "o que o jogador viu" -- e o que a cidade DIZ no loop; por isso e montado no Create e a cada `lp_novo()`.
- Sprites: spr_tiles (256x256, tiles na linha de cima, props abaixo), spr_lazaros_down/up/left/right (16x32, 4 quadros, origem embaixo no centro; o Lazaros voltou aos quadros legados), e o mesmo molde para vizinha, maria, pedro, encapuzado, seuze, nina, cosme e ritinha (arte gerada por arte/gerador/gerar_personagens.py e montada por arte/gerador/montar_sprites_npc.py). As cenas laterais também usam `spr_lazaros_lateral_body` (casaco) e `spr_lazaros_pijama_lateral_body` (pijama), gerados por `arte/gerador/gerar_sprites_laterais_lazaros.py`; a casa, a delegacia e a perseguição desenham esses torsos com as pernas animadas existentes.
- **O Lazaros usa novamente a arte legada** dos sprites direcionais; os quadros anteriores à identidade própria compartilhavam arte com João.
- O spr_tiles foi remasterizado por `arte/gerador/gerar_tileset.py`, que mantém o layout 256x256 (chão na linha de cima, props abaixo) e gera o PNG novo mais a prévia da praça em `arte/tileset/`. Para aplicar: rodar o gerador e copiar `arte/tileset/spr_tiles_novo.png` para o frame e para a layer do `sprites/spr_tiles/`. Os props novos (cerca, banco, poço e fonte) ficaram livres no canto inferior direito do tileset; os dois estilos de moldura de porta do bairro usam o espaço vazio em `x=0..127, y=208..255`, e a rua de pedra usa os tiles 7-9 da linha do chão.
- Globais: global.hora (minutos desde 00:00; prólogo às 06:00, delegacia de manhã a partir das 08:00, investigação e loops às 20:30), global.dia, global.loop, global.msg, global.msg_timer, global.notebook, global.solid, global.map_w, global.map_h, global.world_tint, global.spr_tiles, global.prop_defs, global.chase_active, global.chase_done, global.station_active, global.station_returned, global.car_active, global.inv_open, global.time_loop_flash, global.spawn_x, global.spawn_y. Loop: global.L ({n, historico}), global.lp_mundo, global.lp_memoria, global.lp_permanente (listas de quais globais pertencem a cada camada).
- Ordenação por Y: todo objeto que fica "em pé" no cenário usa `depth = -y`.
- Paleta: verde-acinzentado, laranja (217,119,47), roxo, preto (26,28,25), creme (217,227,184).

## Fluxo do jogo
1. O jogo abre no menu. "Novo Jogo" leva ao **prólogo** (a casa do Lazaros): despertar → quarto → rotina → saída → rua → delegacia (`casa_finish()` chama `station_start()`). (Veja "A casa do Lazaros (scr_casa)".)
2. O Lazaros chega à delegacia de manhã (modo "inicio"). Ouve o policial Ramos ("Bom dia") e sai pela porta; a saída dispara a **cutscene de carro** (`station_finish` -> `car_cutscene_start`), que atravessa o dia até as 20:30 e abre o diálogo de chegada. Ele já está na praça, na entrada sul (`global.spawn_x/spawn_y`).
3. Praça: conversa com os moradores e entra na casa da esquerda (Caso 1). Ao fechar o Caso 1 começa a perseguição (`chase_start`).
4. A investigação noturna começa às 20:30, com a cidade já à noite. A fala de Ramos usa "Bom dia" na chegada matinal (modo "inicio" e hora antes das 18:00) e "Boa noite" no retorno do loop (20:30).
5. Fim da perseguição: `chase_finish` leva a hora a 24:00; `lp_novo()` reinicia o dia e o loop às 20:30. O ritmo preserva cerca de 10 minutos jogáveis entre 20:30 e meia-noite.
6. Loop 1: o MUNDO e os contadores de pista são zerados (`lp_novo()`), mas a MEMORIA fica (caderno, mural, confiança, timeline). Acontece o clarão (`global.time_loop_flash`, 60 quadros). No auge do clarão o Lazaros acorda na delegacia (modo "loop"). Ramos explica o caso de novo. Ao sair aparece o pensamento "Já sei disso...". Isso acontece uma vez só (`global.station_returned`).
7. Em qualquer momento do loop o Lazaros pode voltar à delegacia: perto da entrada sul da praça aparece "E: voltar à delegacia" (modo "volta"). O tempo para enquanto ele está lá.
8. Caso 2: a sala da casa foi reescrita e o Lazaros compara com o caderno.

## Delegacia (scr_station)
- Cena lateral desenhada num surface 426x240 ampliado 3x, no mesmo estilo da perseguição. Funções: `station_init`, `station_start`, `station_step`, `station_draw`, `station_finish`, `station_talk`, `station_portrait_pol`, `station_can_leave`, `loop_flash_draw` e a cutscene de carro (`car_cutscene_init/start/step/draw/finish`, `car_som_inicia`, `car_portrait_lazaros`).
- `global.st_mode`: "inicio", "loop" ou "volta". Quem chama `station_start()` define o modo logo depois (o padrão é "inicio"). O modo muda a mensagem de saída e se a porta exige ouvir o policial (só "inicio" e "loop" exigem).
- `global.st_brief_loop`: loop em que o Ramos já explicou o caso. Em loop novo ele explica de novo. Na primeira chegada (modo "inicio" e hora antes das 18:00) ele cumprimenta com "Bom dia"; no retorno do loop (20:30) a fala vira "Boa noite". A anotação do caso só entra no caderno se ainda não estiver lá.
- **Cutscene de carro** (`scr_station`): sai da porta da delegacia em `station_finish()` quando o modo é "inicio". Dura 360 quadros (~6 s), leva `global.hora` de `car_hora0` (manhã, no mínimo 8:00) até 20:30, mostra céu dia→noite, estrada em paralaxe, viatura e o relógio; Espaço/Enter/E pulam depois de 20 quadros. O motor é `snd_transito` em loop (`car_som_inicia`) e para no fim (ou ao voltar ao menu principal); `car_cutscene_finish` abre o diálogo de chegada. `global.car_active` bloqueia jogador e inventário; o save guarda `car_active/car_t/car_dur/car_hora0` para retomar a viagem e o som.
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
- `dialog_step` avança typewriter por `delta_time` e lê escala, opacidade, volume e confirmar/cancelar em `global.ui.options`; `ui_update_device` no obj_clock detecta teclado/mouse versus gamepad. O manager sincroniza a pilha antes do roteamento de telas.
- A implementação detalhada, a lista exata de recursos/camadas e os limites de suporte ao Steam Deck estão em `detetive/arquitetura_ui_ux.md`. `obj_ui_manager` e `obj_dialogue_box` não foram criados: obj_clock continua sendo o roteador e dono do Draw GUI; não há gerador de objetos validado. O `dialog_draw` escolhe o quadro pela fala atual (`clamp(emos[i], 0, 5)`).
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
- **Já estão registrados no `.yyp`** (pasta `Sounds` + **108** entradas de som em `Resources`; 190 recursos no total), então o GameMaker abre o projeto e os sons já aparecem — não precisa importar nada pela IDE. Quem montou: `arte/gerador/montar_sons_yy.py` (cada som fica em `sounds/snd_<nome>/snd_<nome>.yy` com o `.wav` ao lado). Rodar `preparar_sons.py` primeiro (gera os WAV/MP3) e `montar_sons_yy.py` depois (empacota e registra) — os dois são idempotentes.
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
- **Novo script:** `scripts/scr_replay/scr_replay.gml` (+ `.yy` pelo gerador; na época eram 16 scripts — **hoje são 19**).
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
- `interior_step` usa `int_decor_texto(_obj)` ao examinar decorativo. A fotografia ganhou um ponto observável pela lupa; ao acertá-lo, registra a evidência física `foto` (inventário e mural), a leitura do loop atual no caderno e um evento de hora desconhecida na timeline. O registro por loop usa `int_found`; `ev_loop_novo()` exige nova observação do mundo, mas caderno/evidência/timeline persistem. `sv_carregar()` repõe os metadados `foto` quando um save antigo não os contém. Não foi criada regra de dedução para a foto.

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
- **Noite Âmbar na casa**: `global.int_pal`/`int_mpal` migraram do verde-sálvia para âmbar queimado (o frio fica só no `vidro` da janela); `interior_noite_tint()` mistura a base `(174,178,168)` com `luz_tint(loop)` a 22% (acompanha o loop sem engolir as pistas); `interior_noite_luz()` desenha poças **só onde há fonte** — abajur da sala (apaga/fraqueja por `int_v("luz")`), janela da sala, janela alta da cozinha e fresta da porta do corredor —, e a luz de fora varia por loop por `interior_luz_externa()` (`loop mod 3`: normal/fraca/forte), usada tanto no vidro pintado quanto na poça, com respiração lenta de 5% só na dinâmica; `interior_poca` é o helper aditivo (miolo claro, borda preta). `interior_draw` usa moldura/botões/painéis âmbar; a luminária ganhou facho sobre o corpo (`int_rect_a` com `P.luz`). Medido por `arte/gerador/medir_paleta.py`.
- Cursor: `menu_cursor_draw()` (scr_menu, chamado pelo Draw GUI do obj_clock) desenha um ponteiro pixel art com detalhe âmbar; a ponta coincide com `device_mouse_*_to_gui`. `window_set_cursor(cr_none)` esconde o cursor do sistema dentro da janela. Na lupa do zoom da casa, o anel existente substitui o ponteiro; durante clarões e transições em tela cheia, o cursor não é desenhado.
- Cursor da lupa: `interior_draw` desenha um anel no mouse (sem texto "Examinar"); fica laranja sobre algo examinável.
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
- `scr_luz` — **Noite Âmbar** (identidade visual do mundo; ver `direcao_de_arte.md`): `luz_init` (F2 granulado, F3 letterbox; `actor_tint` âmbar), `luz_tint(_loop)` (**multiplier âmbar** por loop: 0 `(176,142,88)` · 1 `(172,124,88)` · 2 `(196,150,78)` · 3+ `(116,122,140)` frio/estranho; loop 0 como fallback), `luz_monta(_props)` (postes e **base** das casas em `global.luz_casas`), `luz_piscina(_x,_y,_r,_cor,_forca)` (**oito elipses aditivas achatadas** `rx=_r·i/8`, `ry=rx·0.22`, alphas em queda + núcleo `rx=_r·0.22`, `ry=rx·0.22`; `_forca` 2.4 nos postes), `luz_poca`, `luz_janela_estado(_hx,_hy,_i,_loop)` (estado 0 acesa / 1 apagada / 2 fraca / 3 TV, determinístico pela posição e pelo loop — **fonte única** para desenho e luz no chão), `luz_janela_chao(_hx,_hy,_loop)` (poça da janela acesa no chão, abaixo da fachada; apaga quando a janela apaga), `luz_desenha` (**sombra de ambiente** 0.12 sobre a visão + luz dos postes com **oscilação lenta** por fase + **luz das janelas no chão** + poças + **fios, névoa e chuva**), `luz_prop_brilho` (poste aceso com núcleo 1.2; **janelas acesas variam por casa e por loop**), `luz_grain` (**determinístico**, tempo quantizado), `luz_cinema` (barras de 54 px só em diálogo/perseguição/inspeção), `luz_vinheta` (**vinheta de bordas suave por faixas sobrepostas**, desenhada no Draw GUI antes do HUD na exploração, inclusive com diálogo CRPG por cima; as cenas laterais já têm a própria), `luz_gui_draw`.
- `arte/gerador/preview_mundo.py` reproduz a ordem de camadas do preview, preserva a transparência dos recortes do tileset, espelha as elipses e emissões GML e desenha 42 gotas com velocidade, alpha e fase temporal variáveis. `--todos-loops` gera `previews_mundo/mundo_l0.png` a `mundo_l3.png` no mesmo enquadramento; `--tempo-ms` fixa a fase e `--antes-dir` compara com imagens anteriores do mesmo tamanho. A saída mede luminância, mapa espacial 8×8, paleta e diferenças antes/depois e preview/GML.
- `global.actor_tint` (personagens, mais claros que o mundo) usado por `obj_player`/`obj_npc`.
- `obj_background` Create chama `luz_monta(props)` e `set_loop` usa `luz_tint`; Draw chama `luz_desenha()`.
- `obj_clock` Draw GUI chama `luz_vinheta()` na exploração (antes do HUD, para o texto não escurecer) e `luz_gui_draw()` em todas as cenas; Step trata F2/F3.
- Specs: `detetive/spec_tileset_noturno.md`, `detetive/spec_sprite_lazaros.md`.
- Medição do preview 426×240 (fase temporal 123456 ms): mediana de luminância por loop 0–3 = `43, 40, 47, 38`; relatório detalhado e comparação antes/depois são emitidos pelo gerador.
- Sprint 02 — `scr_noir`: sombras da delegacia e paletas de personagens em marrom-preto quente; névoa neutra-quente com deriva reduzida (estação `0.025`, interior `0.025`); sombra da estação `0.30`, mistura da paleta `0.32`. Chamadas e surfaces existentes foram mantidas.
- Sprint 02 — comparação reproduzível em `preview_mundo.py`, antes/depois nos enquadramentos spawn e casa; luminância mediana / pixels abaixo de 60:

  | Loop | Spawn antes → depois | Casa antes → depois |
  |---|---:|---:|
  | 0 | 49 / 81.3% → 52 / 69.2% | 43 / 88.6% → 45 / 79.2% |
  | 1 | 46 / 85.6% → 53 / 67.7% | 40 / 91.7% → 46 / 78.6% |
  | 2 | 54 / 66.6% → 55 / 62.1% | 46 / 78.2% → 48 / 75.0% |
  | 3 | 39 / 96.2% → 48 / 78.6% | 37 / 98.4% → 46 / 82.6% |

  Saturação média nas regiões luminosas ficou entre `29.3–69.6%` no spawn e `18.1–62.5%` na casa; mapas regionais 8×8 e imagens comparativas foram gerados no diretório de artefatos da sessão. O preview inclui o sprite real do Lazaros, mas não contém as pistas da investigação; a legibilidade delas foi conferida pela ordem de desenho já existente (`interior_draw` antes de `noir_interior_fx`), não em runtime.

## A casa do Lazaros (scr_casa) — o prólogo
- **Propósito:** o jogo não começa mais na delegacia. "Novo Jogo" leva à casa do Lazaros: despertar cinematográfico e discreto, rotina matinal, saída e caminhada até a delegacia. Nada de texto explicando quem ele é; a casa é o personagem. Plano em `detetive/prologo_design.md`.
- **Molde:** cenas laterais 426x240 ampliadas 3x (`CS_W/CS_H/CS_Z`), o mesmo da delegacia. Câmera lateral `global.cs_cam_x` (a rua tem 1120 px de corredor, `CS_RUA_FIM`). A mobília é desenhada por primitivas (`casa_draw_banheiro/cozinha/corredor/sala`, `casa_detalhes_cena`) — não existe sprite de mobília interna.
- **Cenas:** `quarto`, `banheiro`, `cozinha`, `corredor`, `sala`, `rua`. As portas são itens com `porta: true` em `casa_itens()`; `porta_x` altera só a posição desenhada, sem mover o hotspot em `x`. `casa_troca_cena()`/`casa_troca_step()` fazem a transição (escurece, troca no meio, clareia) e `casa_porta_entrada(_cena, _origem)` reposiciona o Lazaros ao chegar. `casa_draw_portas()` desenha as portas da cena.
- **Estado:** `global.casa_active` (o obj_clock desvia Step e Draw GUI; `obj_player` e `obj_npc` param). `global.prologo` (o save grava em `contadores.prologo`) é o estado da manhã: `cena`, `feito`, `casaco`, `chave`, `cafe`, `vestido`, `rosto`, `cortina`, `correio`, `radio`, `saida`, `revisita`, `visitas`, `inspecoes`, `fase`, `t`, `luz`, `x`, `cam_x`, `andou`, `msg`. `casa_estado_novo()` cria o padrão e `casa_normaliza_estado()` preenche chaves ausentes e normaliza `luz` para número entre 0 e 1 (save antigo não quebra).
- **Despertar (descrição antiga, substituída pela PARTE "Despertar por juntas"):** `0` deitado (o mundo parado, a luz sobe; "E ou Espaço: acordar") → `1` sentar → `2` em pé → `3` livre. `global.cs_luz` (0→1) é a luz da manhã, desenhada por cima (`casa_draw_janela` + facho no chão); a paleta é verde-oliva dessaturado e **não** usa `luz_tint()` (o tint da Noite Âmbar é noturno).
- **Checkpoint automático:** `casa_sync_state()` copia o jogável para `global.prologo` e `casa_checkpoint()` grava o save (`sv_gravar`) — o prólogo não perde progresso. F9 dentro de casa também sincroniza antes de gravar.
- **Revisita (opcional, a partir do loop 1):** a porta direita da praça chama `casa_revisita()` — o Lazaros volta à casa já vestido, na sala, com as inspeções marcadas. Sair por `casa_revisita_sair()` devolve-o à praça (não à delegacia). `casa_registra_visita()` registra a visita. **A revisita recomeça com a casa limpa:** `casa_limpa_flags()` zera as flags de rotina (`casaco`, `chave`, `cafe`, `rosto`, `cortina`, `correio`, `radio`, `saida`), e `casa_start(_novo=false)` só as limpa quando `revisita` é verdadeiro — no save do meio do prólogo (`feito == false`) elas são o progresso da manhã e precisam ser preservadas.
- **Interações:** `casa_itens()` devolve, por cena, os itens com `nome`, `x`, `w` e `dito`; alguns têm `zoom: true, zx, zy, titulo`, mas a interação não abre mais o painel de perto: o texto aparece na faixa inferior contextual por `casa_zoom_abrir`. A geladeira abre a vista modal de primeira pessoa (`casa_geladeira_pinta()` / `casa_geladeira_ui()`), desenhada na surface 426x240 e sem entrar na lista de cenas. **O interior é desenhado em código (cena autoral, não mais sprite):** `casa_geladeira_pinta()` chama `casa_geladeira_cozinha/corpo/itens/porta/luz/vapor` e depois o realce. `spr_geladeira_int` deixou de ser usado pelo jogo (o `.yy` e o `detetive.yyp` não foram mexidos; remover o recurso é tarefa separada); as caixas de clique de `casa_geladeira_item_em()` (geleia, marmita, leite, pão, verduras, mostarda, vinho, azeite) batem com os itens do sprite, então se o item mudar de lugar no gerador a caixa muda junto; clique nos alimentos mostra o nome e uma descrição, E/Enter/Esc fecha, e o Step retorna antes de avançar o relógio ou processar movimento/interações. No prólogo, `guarda_roupa` no quarto é a única interação que marca `global.prologo.vestido`; a porta da rua bloqueia a saída enquanto a farda não for vestida. `casa_texto_loop()` faz a fala mudar por loop e `casa_inspecao_ja_vista()` evita repetir inspeção.
- **Leitura do loop:** `casa_loop_atual()` valida `global.loop` e usa 0 como fallback se o global estiver ausente ou não for um inteiro válido; todas as variantes e registros da casa usam essa leitura.
- **A luz das janelas controla o escuro:** quarto e cozinha começam escuros com as cortinas fechadas. `global.cs_luz` (quarto) e `global.cs_janela_coz` (cozinha) sobem só depois de abrir a respectiva janela e fazem a luz entrar gradualmente; fechadas, o escurecimento da cena permanece mesmo na fase livre.
- **A janela da cozinha segue a mesma regra:** `global.prologo.janela_coz` (flag) + `global.cs_janela_coz` (0..1, a cortina de lá). O item `janela_coz` (`casa_itens()` da cozinha, x 308) abre com E e o hint diz "E: abrir a janela"; `casa_draw_janela(_aberta)` passou a receber o quanto a janela está aberta (o quarto passa `cs_luz`, a cozinha passa `cs_janela_coz`), então as duas cortinas são independentes. A geladeira virou x 340/w 16 para não disputar a área da janela.
- **Chegada:** `casa_finish()` (fim da rua) desativa a casa, garante `global.hora = max(global.hora, 8*60)` (manhã; nunca volta no tempo), reposiciona o `obj_player` na praça, chama `station_start()` com `global.st_mode = "inicio"` e grava o save. O prólogo começa às 06:00; o dia só vira noite na cutscene de carro, ao sair da delegacia (20:30). A partir daí o fluxo existente (Ramos, caso, praça) continua igual.
- **Sons:** `casa_ambiente(_rua)` controla três loops — `snd_passaro` e `snd_transito` (mais altos na rua) e `snd_tique` (baixinho, só dentro de casa). Os loops são parados em `casa_finish()`/`casa_revisita_sair()`.
- **Sprites laterais:** o torso do Lazaros é `spr_lazaros_lateral_body` (casaco) ou `spr_lazaros_pijama_lateral_body` (pijama), gerados por `arte/gerador/gerar_sprites_laterais_lazaros.py`; as pernas vêm das matrizes `global.cs_pijama_legs`/`global.ch_legs` (como na delegacia).
- **Quarto redesenhado (Etapa 2, `casa_quarto_base` / `casa_quarto_chao` / `casa_draw_mobilia` / `casa_quarto_feixe`):** cena autoral, não ajuste de cor. Parede de papel frio com listras e motivo, manchas de umidade, rodapé, tábuas com juntas e veio; tapete oval; cama desfeita (lençol amassado, travesseiro, cobertor caindo); criado-mudo com livro aberto, despertador e copo; guarda-roupa com cornija e puxadores; cadeira com camisola; sapatos no chão; foto com passe-partout e a marca da moldura retirada. A janela do quarto é **fria** (`casa_draw_janela(_l, true)`); a cozinha continua quente. O feixe de luz entra em diagonal da janela e pousa no chão e na cama (`bm_add`, só com `cs_luz > 0`); a sombra projetada vai para a esquerda; o canto da porta fica em penumbra, sem preto chapado. Hotspots de `casa_itens()` do quarto **não mudaram de posição**.
- **Vapor do café (cozinha):** o círculo flutuante sobre a chaleira foi removido (era o "ícone de caneca" pedido).
- **Validação desta etapa:** a cena não foi executada no GameMaker (sem IDE no sandbox). O `validar.py` confere a estrutura; o resultado visual fica para a captura em runtime. `arte/gerador/preview_prologo.py` **não acompanha mais o quarto** (reproduz a versão anterior) e não deve ser usado como prova do quarto novo.
- **Relevo dos móveis (`casa_relevo`):** faixa clara de 1 px no topo e sombra de 2 px na base. Sem ele, cama, armários e sofá viravam retângulos chapados no escuro.
- **Escuro dos cômodos sem luz:** `_esc` de quarto e cozinha é 0,5 (antes 0,66). O quarto continua escuro com a cortina fechada (critério da PARTE 65); só o chapado some.
- **Banheiro:** azulejos e parede em tom quente (família âmbar). A pia bege que ficava atrás da cabeça do Lazaros (`176..246 × 128..139`) saiu; a pia agora é uma bancada baixa, abaixo da linha da cabeça. A banheira é `casa_draw_banheira(258, 146)`: aro, corpo, água, torneira e pés (antes era um retângulo branco).
- **Lençol da fase 1 (sentar):** removido o retângulo bege atrás da cabeça ao sentar.
- **Painel de texto:** altura proporcional (`_h` calculado com `string_height_ext`), texto em `fnt_menu`. Os controles são **por ação** (`prologo.ajuda_mover`, `ajuda_acao`, `ajuda_salvar`): cada um some após o primeiro uso; sem pendências, a linha de controles não aparece. Saves antigos ganham as flags por `casa_normaliza_estado()`.
- **Passos:** dentro de casa tocam `snd_passo_duro` (volume 0,42); o primeiro passo sai no mesmo quadro em que o Lazaros começa a andar. Rua continua com `snd_passo_concreto`.
- **Sombra de contato:** `station_char(..., _sombra)` recebe a intensidade; a casa usa 0,6 (o chão é mais claro que o da delegacia, então 0,35 sumia). A delegacia continua com 0,35 (padrão).
- **Respiração (idle):** período 560 → 900 ms, limiar 0,3 → 0,2. Mais lenta e menos frequente.
- **Medição (PIL, espelhando o código):** `arte/gerador/preview_casa.py` — mediana 36 (luz 5%) → 58 (40%) → 97 (100%).

## Lote 1 do padrão visual (banheiro, cozinha, sala, rua, delegacia)
- **Padrão:** o mesmo do quarto aprovado (`e501ca9`): cena autoral, com 8+ elementos próprios do lugar, luz como linguagem, poça de luz onde a fonte bate, sombra projetada e de contato. Sem preto chapado. Critério: diferença óbvia num 320 px lado a lado com a cena anterior.
- **Luz por cena:** banheiro frio (janela alta, feixe azulado, poça no piso); cozinha quente (feixe da janela, poça na bancada e no piso); sala em penumbra com a fresta quente da porta da rua; rua: RESTAURADA como em e501ca9 (não faz parte do lote) com neblina baixa; delegacia fluorescente esverdeada.
- **Funções novas:** `casa_base_propria()` (base de banheiro, cozinha e sala; o quarto continua em `casa_quarto_base`), `casa_banheiro_base/casa_draw_banheiro`, `casa_cozinha_base/casa_draw_cozinha`, `casa_sala_base/casa_draw_sala`, `casa_sapato` (sapatos do quarto). `casa_draw_banheiro/cozinha/sala` **substituem** as versões antigas; `casa_detalhes_cena` perdeu os casos de banheiro e sala, e `casa_draw_frentes_porta` saiu (a porta da cozinha é desenhada por `casa_draw_portas`).
- **Rua (restaurada):** `casa_draw_rua`, o ramo da rua em `casa_draw` e `casa_rua_ret` são os de `e501ca9`, como eram antes do lote. Os helpers de rua acrescentados depois (`casa_rua_fachada`, `casa_rua_veu`, `casa_rua_carro`, `casa_draw_rua_frente`, etc.) foram retirados; a escala do Lazaros na rua também saiu. As frestas escuras entre fachadas são da rua original e ficam como estão.
- **Hotspots e portas:** não mudaram de posição em nenhuma cena. Os objetos novos ficam fora dos `x` dos hotspots.
- **Correções do lote:** (4) a pose de acordar não desenha mais o bloco cinza sob o corpo; (5) o guarda-roupa tem 36 px de largura (antes 22) e os sapatos são desenhados por `casa_sapato`; (6) **colisão mínima:** `CS_CAMA_DIR` (142) — vindo da direita, o Lazaros para na frente da cama. Sair da cama para a esquerda continua livre, então nunca fica preso no canto.
- **Colisão não aplicada à cadeira nem ao sofá:** o piso é uma linha só; bloqueá-los separaria o `marca_parede` (w 8) e o quarto em dois lados. Isso fere a regra de não travar hotspot.
- **Delegacia:** posições dos personagens, porta, janela, mesa e hotspots preservados. Saíram as luminárias quentes de `chase_lamp` e as poças `chase_noite_luz`/`noir_cena_estacao` (âmbar). Entraram `st_teto_fluor` (placas e duas fluorescentes em x 120 e 330), `st_objetos_parede` (relógio, cartaz, garrafão, banco), `st_luz_fluor` (poça verde-frio no piso) e `st_tom_estacao`. `noir_cena_estacao` e `noir_tom_estacao` **ficaram sem uso** na delegacia e foram mantidos em `scr_noir` (compartilhado).
- **Validação:** `validar.py` verde. Sem IDE no sandbox: a aparência final fica para a captura da MAGI em runtime. Não há prova em PIL.

## Despertar por juntas (prólogo, scr_casa)
- **Sequência (156 quadros, ~2,6 s a 60 fps):** `global.cs_fase` 0 (quadros 0–70: dorme com respiração lenta sob o cobertor, despertador toca no quadro 40 com `snd_clique_rattling` e marcas piscando, vira de lado e o cobertor escorrega) → 1 (quadros 70–125: senta na beira, pernas descem, mão no rosto, cabeça baixa) → 2 (quadros 125–156: mão no colchão, quadril sobe, fica em pé ao lado da cama, em x 162) → 3 (controle do jogador, pose e escala normais).
- **Tempo:** `casa_acorda_T()` soma o tempo da fase (0, 70 ou 125) ao `global.cs_t`, então a pose é única mesmo após um save no meio. Pose por juntas em `casa_acorda_kf()` (6 poses) com `casa_acorda_pose()` (smoothstep entre poses, sem troca seca).
- **Desenho:** `casa_acorda_desenha()` — membros e tronco em blocos de `CH_U` alinhados à grade (`casa_acorda_linha`), cabeça com a mesma matriz do quadro em pé (`casa_cabeca_rows`), cobertor (`casa_acorda_cobertor`) que termina no retângulo do cobertor da mobília, e a sombra de contato sob o quadril (na cama) ou sob o pé (no chão). A cama desfeita continua na mobília depois que ele levanta.
- **Pular:** E, Espaço ou outra tecla de `casa_tecla()` a partir do quadro 20 (para não pegar a tecla do menu) vai direto para a fase 3 por `casa_acorda_fim()`, que é o mesmo estado final do quadro 156 (x 162, em pé, mensagem e checkpoint).
- **Relógio e textos:** `global.hora` avança em todas as fases (o passo é igual ao resto da casa); a mensagem e a dica não mudam de fluxo. A dica de início é "E ou Espaço: pular o despertar".
- **Limite:** sem IDE no sandbox. O desenho é por primitivas (não há sprite de pose deitada/sentada); a validação visual fica para a captura da MAGI em runtime. A transição em pé é para o sprite de pixel art da fase 3.

## Fundo preto do quarto (correção) e portas da casa
- **Causa:** o despacho da base da cena (`casa_base_propria`) perdeu o caso `quarto` no lote visual (commit `f283360`). `casa_quarto_base()` deixou de ser chamada, então parede e chão nunca eram pintados; o fundo ficava o `draw_clear_alpha(c_black)` e só sobravam tapete, sombra e mobília. Não dependia de estado (revisita, cortina, porta): era estático e afetava sempre o quarto.
- **Correção:** `casa_base_propria` tem o caso `quarto` de novo. **Guarda:** `validar.py` (`confere_fundo_casa`) falha se um dos quatro cômodos novos (quarto, banheiro, cozinha, sala) sair do despacho. Corredor e rua têm base própria (o bloco genérico do `casa_draw` e `casa_draw_rua`).
- **Cobertura das bases:** quarto pinta de y 0 a `CS_H`; banheiro, cozinha e sala também. Não há faixa sem pintura.
- **Portas (`casa_draw_portas` → `casa_porta_desenha`):** batente com profundidade (quina clara, lateral escura), vão escuro, folha com dois painéis rebaixados (`casa_porta_painel`), veio de três traços, dobradiças, maçaneta de metal com sombra, soleira e sombra de contato no piso e projetada na parede.
- **Fresta de luz:** `casa_porta_luz_valor(destino)` dá a intensidade da luz do outro lado: quarto segue `cs_luz` (cortina), cozinha segue `cs_janela_coz`, rua é a mais clara. Fresta por baixo e pela borda livre, somada (`bm_add`).
- **Porta da rua** (destino `rua`, `porta_rua` na sala): batente mais largo, placa de chute, fechadura, corrente e olho mágico, com luz âmbar da rua na fresta.
- **Animação na troca de cena (`casa_porta_amp`):** quadros 1–25, a porta de saída (`porta_<destino>`) gira para abrir (a largura da folha encolhe); a partir do quadro 26 a porta de chegada (`porta_<origem>`) abre e fecha até o quadro 44. O som `snd_porta_abre` já tocava no início; `snd_porta_fecha` toca no quadro 44. Não há trava: a troca já bloqueava o controle e o fluxo, os hotspots e os textos ficam iguais.

## Interior da geladeira (cena autoral)
- **Vista:** `casa_geladeira_pinta()` na surface 426x240. Porta aberta com espessura e gaxeta de borracha ranhurada; freezer no alto com gelo acumulado nas bordas e pingos; duas prateleiras de vidro com reflexo; gaveta de legumes com puxador; cozinha à esquerda com a luz fria caindo no piso.
- **Itens:** os mesmos oito de antes, nas mesmas caixas de clique de `casa_geladeira_item_em()` (geleia, marmita, leite, pão, verduras, mostarda, vinho, azeite). Textos de `casa_geladeira_ui()` não mudaram. Sem caixa (só cenário, não examináveis): pote de feijão de ontem, queijo, ovos na bandeja, maionese, e a lata estufada no fundo à esquerda.
- **Luz:** tira de LED no freezer e brilho frio no piso da cozinha (`casa_geladeira_luz`, aditivo). A vista modal não mostra o Lazaros, então a luz sobre ele não aparece aqui.
- **Vapor:** `casa_geladeira_vapor()` usa `global.cs_geladeira_t` (quadros desde a abertura, zerado em `casa_geladeira_abrir`). Seis bolhas sobem por ~110 quadros. Sem random no Draw.
- **Sons:** `snd_porta_abre_2` ao abrir, `snd_porta_fecha_2` ao fechar (E, Enter ou Esc).
- **Coerência:** geladeira de homem sozinho, quase vazia: pouca coisa, com o que sobrou de ontem.

## Geradores de assets e recursos (o que o agente pode rodar)
- **`arte/gerador/validar.py`** — validação estática, **rode sempre antes de entregar**: balanceamento de chaves/parênteses (ignorando strings e comentários), `surface_set_target`/`reset` por função, **arquivos de evento órfãos** (`.gml` que o `.yy` do objeto não registra — o GameMaker não executa) e a integridade do `.yyp` (recursos dentro do array, sem duplicatas, com arquivo) **e se o `.yyp` é JSON válido** (um JSON quebrado deixa o projeto sem abrir na IDE — foi o caso do PR #39, linha 180). Sai com código 1 se achar problema. Ex.: um `Draw_0.gml` órfão em `obj_theory` existed e foi removido.
- `arte/gerador/montar_scripts_yy.py` — cria o `.yy` de cada `scripts/<nome>/<nome>.gml` e registra no `.yyp` (idempotente). **Sem este registro o script não existe para o jogo.**
- `arte/gerador/montar_sons_yy.py` — move o `.wav`/`.mp3` solto para `sounds/snd_<nome>/`, escreve o `.yy` e registra no `.yyp`. Lê só a raiz de `sounds/` (não recursivo).
- `arte/gerador/gerar_sons_prologo.py` — síntese numpy 44.100 Hz mono 16 bits (`snd_passaro`, `snd_transito`, `snd_chaleira`, `snd_agua`, `snd_cachorro`).
- `arte/gerador/gerar_sprites_laterais_lazaros.py` — torsos laterais do Lazaros (`spr_lazaros_lateral_body`, `spr_lazaros_pijama_lateral_body`) para as cenas laterais (casa, delegacia, perseguição).
- `arte/gerador/gerar_geladeira_pixel.py` — gerava o sprite antigo `spr_geladeira_int`; **sem uso pelo jogo desde a cena autoral da geladeira** (mantido só como referência).
- `arte/gerador/validar.py` — ver o topo desta seção.
- `arte/gerador/preview_prologo.py` — previews PIL do prólogo (menu, acordou, quarto, banheiro, cozinha, painel), cada um em **antes** e **depois** (`arte/gerador/previews_prologo/`). São reproduções das primitivas, **não são runtime**; se o código da casa mudar, o script precisa acompanhar.
- `arte/gerador/gerar_tileset.py` gera o tileset 256×256 e prévias; `tile_rua` mantém a rua de paralelepípedos com reflexos de chuva discretos nos tiles 7–9, e `fachada_porta` gera dois detalhes de porta para as casas decorativas fora da praça. `preview_mundo.py` reproduz esses detalhes nos enquadramentos comparativos. Para fontes: `gerar_fonte.py`; personagens: `gerar_personagens.py` + `montar_sprites_npc.py`; retratos: `gerar_retratos.py` + `montar_sprites_port.py` e `montar_sprites_retratos.py`.
- **Cuidado:** `montar_sons_yy.py` e `montar_scripts_yy.py` inserem a entrada nova **antes** do `],` que fecha o array `resources`. Inserir depois deixava o recurso fora do array (o GameMaker não enxergava o som/script). Se um recurso "não aparece" na IDE, confira isto.
- **Limitação do sandbox:** não há IDE GameMaker — a validação é estática (balanceamento, parser de `if/else`, superfícies) e por medição de pixels (PIL/numpy). Nunca declarar "compilei" ou "rodei" sem ter rodado.
