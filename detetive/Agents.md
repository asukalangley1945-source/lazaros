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

## Como o jogo está organizado
- Tile de 16x16. Mapa de 48x32 tiles. Sala com 768x512.
- Câmera: visão 426x240 mostrada em 1278x720 (zoom 3x), criada no obj_clock.
- obj_clock: controlador. Cria o mundo, as pistas e o jogador. Cuida do relógio, dos loops, da câmera e da interface (Draw_64).
- obj_background: mundo. Create guarda `ground` e `props` (strings, uma letra por tile) e `global.prop_defs`. Draw desenha os tiles visíveis.
- obj_prop: árvores, casas, barracas etc. Criados pelo obj_background. `depth = -y`.
- obj_player: Lazaros. Anda com setas/WASD, E examina. Colisão com `world_feet_free(x, y)`. `depth = -y`.
- obj_clue: pista examinável. Vem com `clue_key` e `clue_text` do obj_clock.
- scr_world: funções `world_hash`, `world_solid`, `world_feet_free`.
- Sprites: spr_tiles (256x256, tiles na linha de cima, props abaixo), spr_lazaros_down/up/left/right (16x32, 4 quadros, origem embaixo no centro).
- Globais: global.hora (minutos desde 00:00), global.dia, global.loop, global.msg, global.msg_timer, global.notebook, global.solid, global.map_w, global.map_h, global.world_tint, global.spr_tiles, global.prop_defs.
- Ordenação por Y: todo objeto que fica "em pé" no cenário usa `depth = -y`.
- Paleta: verde-acinzentado, laranja (217,119,47), roxo, preto (26,28,25), creme (217,227,184).