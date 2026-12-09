# Arquitetura de UI/UX — Lazaros

## Decisão de integração

O projeto já tem uma UI autoritativa em `obj_clock`: as telas usam flags/globais,
seus próprios `*_step()` e `*_draw()`, e o Draw GUI está registrado como
`Draw_64.gml`. Para preservar o fluxo e evitar recursos órfãos, esta entrega
mantém `obj_clock` como roteador e dono do Draw GUI; não cria `obj_ui_manager`
nem `obj_dialogue_box`. O gerenciador e o diálogo ramificado ficam em scripts
registrados pelo gerador oficial. Não há gerador de objetos no projeto, então
adicionar objetos ou eventos exigiria edição manual de `.yy`/`.yyp`, que não é
segura neste fluxo.

## Asset Browser: recursos e camadas

### Criados e registrados

```text
Scripts/
  scr_ui_system/
    scr_ui_system.gml
    scr_ui_system.yy                # criado por montar_scripts_yy.py
  scr_dialogue_system/
    scr_dialogue_system.gml
    scr_dialogue_system.yy          # criado por montar_scripts_yy.py
```

### Objetos que continuam sendo usados

```text
Objects/
  obj_background                    # mundo e cenário
  obj_clock                         # UI manager/roteador real e Draw GUI
  obj_player                        # movimento e interação no mundo
  obj_npc                            # conversas lineares atuais
  obj_clue                           # pistas do mundo
  obj_prop                           # props do cenário
  obj_theory                         # modal de hipótese existente
```

`obj_clock`, `obj_player`, NPCs e pistas permanecem na camada de instâncias
`Instances` já usada pelo projeto. A interface é desenhada em **Draw GUI**,
portanto não requer camada de instâncias `UI`, sprite/painel ou mudança de room.
`scr_dialog` e os sistemas atuais de caderno, mural e investigação continuam
ativos; os scripts novos não os substituem.

### Recursos planejados, não criados

`obj_ui_manager` e `obj_dialogue_box` são nomes lógicos para futuras
responsabilidades, não recursos presentes no projeto. Se forem necessários
como objetos separados, crie-os pela IDE ou por um gerador de objetos validado,
registre eventos individuais (`Create_0.gml`, `Step_0.gml`, `Draw_64.gml`) e só
então mova o roteamento para eles. Não crie `.yy` manualmente. Também não há
asset Nine-Slice de painel; os painéis novos usam primitivas desenhadas em GUI,
enquanto a caixa legada mantém sua moldura atual.

## Estado e entrada

`ui_init()` cria `global.ui`; `ui_update_device()` e `ui_sync_legacy()` rodam no
começo do Step de `obj_clock`. A pilha pública contém `{ state, payload }` e
parte de `EXPLORATION`. O espelhamento das telas existentes produz estes estados:

| Tela do jogo | Estado da pilha |
|---|---|
| praça livre | `EXPLORATION` |
| inspeção da casa | `INSPECTION_VIEWER` |
| mural | `MODAL_CLUES` |
| caderno | `MODAL_INVENTORY` |
| conversa | `DIALOGUE` |
| teoria | `PUZZLE` |
| pausa ou menu principal | `PAUSE_MENU` |

A cena corrente (`prologue`, `station`, `chase`, `inspection` ou `transition`)
fica no payload da raiz. `global.ui.blocks_gameplay()` bloqueia o jogador quando
há uma tela no topo ou quando a cena base não é a praça. Somente o Step
prioritário de `obj_clock` processa a tela/modal atual. `ui_push()`/`ui_pop()`
permitem que componentes novos controlem a pilha sem alterar as flags antigas;
um payload struct pode fornecer callbacks `step` e `draw`, chamados somente
enquanto o componente está no topo.
Ao fechar uma tela, a trava curta de gameplay consome o input de confirmação e
evita que o mesmo pressionamento ative uma interação no mundo.

Detecção dinâmica:

- teclado ou movimento/clique do mouse escolhe `last_device = "keyboard_mouse"`;
- botões ou eixo analógico escolhem `last_device = "gamepad"`;
- o cursor pixelado some em modo gamepad; o jogador pode andar pelo eixo esquerdo
  e interagir com `A`/`gp_face1`;
- `ui_action_pressed()` centraliza confirmar/cancelar/navegação para o diálogo
  CRPG. As telas legadas não foram todas remapeadas para gamepad.

`ui_world_to_gui(x, y, camera)` transforma coordenadas da câmera para as
coordenadas lógicas de GUI; `ui_context_hint_draw()` usa a conversão e limita a
dica contextual aos limites visíveis. A resolução lógica continua 1278x720
(426x240 a 3x), 16:9. `ui_gui_configure()` define essa resolução uma vez; não
reconfigure por frame nem dimensione a GUI com as dimensões físicas da janela.
O layout 16:10/Steam Deck ainda precisa de validação visual no GameMaker e
definição de letterbox/safe area; esta entrega não afirma suportá-lo sem teste.

## Diálogo CRPG

`dialogue_start(graph, entry, portrait)` abre um grafo de structs. Cada nó tem
`speaker`/`speaker_key`, `text`/`text_key`, e opcionalmente `next` ou `options`.
Cada opção contém `text`/`text_key`, `next`, e opcionalmente uma função `condition`
sem efeitos colaterais e `locked_text`. Condições falsas continuam visíveis,
mas bloqueadas; o texto de bloqueio aparece quando a opção é exibida. O retrato
pode ser um asset index ou nome de sprite. Exemplo de formato (conteúdo de
ilustração, não inserido na narrativa):

```gml
var _graph = {
    start: {
        speaker: "Nome",
        text: "Texto do nó.",
        options: [
            { text: "Primeira resposta", next: "reply" },
            {
                text: "Resposta condicionada",
                next: "reply",
                condition: function() { return global.example_condition; },
                locked_text: "Requer condição"
            }
        ]
    },
    reply: { speaker: "Nome", text: "Texto final." }
};
dialogue_start(_graph);
```

O typewriter usa `delta_time` em microssegundos e `typewriter_cps`; confirmar
durante a animação revela o texto inteiro. Linhas longas rolam pela janela de
leitura e o histórico preserva o texto completo do nó. Depois, teclado/gamepad navegam e
confirmam opções, mouse aponta/clica, `H` abre histórico rolável e cancelar
fecha. `dialogue_draw()` é chamado pelo Draw GUI do `obj_clock`. A localização
PT-BR/EN e os ajustes JSON (`locale`, `text_scale`, `typewriter_cps`,
`panel_alpha`, `ui_volume`, `bindings`) são carregados/salvos por
`ui_options_load()`/`ui_options_save()` em `ui_options.json`.

O diálogo NPC atual continua usando `dialog_start()`/`dialog_step()`/`dialog_draw()`;
recebeu velocidade por `delta_time`, volume/escala/opacidade e controles de
confirmação/cancelamento do gerenciador. O novo grafo está disponível para
conteúdo que o adote; os NPCs existentes não foram convertidos nem traduzidos
automaticamente. Não há tela de configurações para editar esses ajustes ainda.

## Checklist de bordas e teste manual

- [ ] Abrir conversa, revelar texto e fechar com clique/E/Enter/A; confirmar que
  o mesmo input não examina uma pista ou NPC após o fechamento.
- [ ] Com opções, navegar por setas/D-pad, mouse e confirmar; testar uma condição
  falsa e verificar que aparece bloqueada sem avançar.
- [ ] Abrir/fechar caderno, mural, pausa e inspeção, verificando que só a tela
  prioritária recebe input e que o mundo fica parado.
- [ ] Alternar teclado/mouse e gamepad; conferir que o cursor e o rótulo de ação
  refletem o último dispositivo.
- [ ] Testar arquivo `ui_options.json` ausente, válido, vazio, inválido e com
  valores fora de faixa; defaults devem permanecer válidos e erro deve aparecer.
- [ ] Testar janela redimensionada e tela cheia em 16:9; no Steam Deck, conferir
  letterbox/safe area e nitidez antes de declarar suporte a 16:10.
- [ ] Se surfaces forem adicionadas futuramente, criar e destruir cada surface
  com o ciclo de vida do objeto; parear `surface_set_target()` /
  `surface_reset_target()` em todos os caminhos de saída.

## Validação de recursos

Depois de adicionar scripts, rode `python3 arte/gerador/montar_scripts_yy.py` e
`python3 arte/gerador/validar.py`. O gerador oficial cria os `.yy` de scripts e
registra as entradas no `detetive.yyp`; não editar esses arquivos à mão.
