# PRÓLOGO — a manhã do Lazaros (documento de design)

Pedido em: 2026-12-08 · Referência visual: imagem anexa (1920×861) — cena de interior pela manhã.

> **Estado (2026-12-08): IMPLEMENTADO.** O prólogo está no jogo (script `scr_casa`,
> cenas `quarto`, `banheiro`, `cozinha`, `corredor`, `sala`, `rua`; a rua termina em
> `casa_finish()` → `station_start()`). O que segue é a **proposta original**, mantida
> como registro — a secção 13 lista o que foi feito e onde a implementação divergiu.
> Documentação viva: `detetive/detetive/Agents.md` → "A casa do Lazaros (scr_casa)".

---

## 1. Análise da arquitetura atual

### 1.1 Como o jogo começa hoje

```
obj_clock/Create_0  →  menu_start()          (global.me_open = true)
menu_draw()         →  a capa noir (PR #33)
"Novo Jogo"         →  menu_novo_jogo()  →  station_start()
```

`station_start()` (**scr_station**) abre a delegacia: uma cena lateral numa
surface 426×240 ampliada 3×, com o Lazaros andando de um lado para o outro,
o policial atrás da mesa e a porta de saída. Sair dela devolve o Lazaros à
praça (`global.spawn_x/y`, `station_finish()`).

### 1.2 As cenas que o projeto já sabe fazer

| cena | script | forma | observação |
|---|---|---|---|
| menu | `scr_menu` | GUI 1278×720, surface | capa (PR #33) |
| delegacia | `scr_station` | surface 426×240, ×3, lateral | 1 cômodo, anda esq/dir |
| perseguição | `scr_chase` | surface 426×240, ×3, lateral | corredor de 1900 px, câmera que segue |
| casa do crime | `scr_interior` | cena 800×440, zoom 2.5×, **clique** | 3 cômodos, porta, lupa |
| mundo | `obj_background` + `obj_player` | top-down 80×48 tiles (1280×768), câmera 426×240 | colisão por `global.solid`, `world_feet_free()` |

### 1.3 Sistemas reaproveitáveis

- **Movimento e colisão**: `obj_player/Step_0` (acréo, freio, 4 direções,
  `world_feet_free`, `depth = -y`, animação por `facing`), e o caso lateral de
  `scr_station`/`scr_chase` (andar esq/dir com `x` limitado).
- **Transição de porta**: `porta_start/step/draw` (150 quadros, surface
  426×240) — já faz "fecha a porta, escurece, abre a cena seguinte".
- **Diálogo**: `dialog_start(nome, linhas, spr, port_spr, confront)` — serve
  para as falas internas do Lazaros (com um nome vazio/“Lazaros” e sem retrato).
- **Áudio**: `som_toca(nome, prio, loop, ganho)` e `som_toca_varios`.
- **Luz/clima**: `scr_luz` (`luz_tint`, `luz_gui_draw` — granulado/letterbox).
- **Save**: `sv_gravar()` grava `mem`, `L`, `contadores` e `mundo`; dá para
  acrescentar o estado do prólogo em `contadores`.
- **NPCs**: `obj_npc` com `talk()` e `npc_talk_data`.

### 1.4 O que **não** existe

- **Mobília interna.** O `spr_tiles` só tem chão (pedra/terra/caminho/anel/
  tapete) e props de rua (árvore, casa, barraca, barril, poste, banca,
  arbusto, cerca, banco, poço, fonte). Não há cama, mesa, sofá, geladeira,
  pia, vaso. → qualquer casa nova precisa ser **desenhada por código**
  (como a delegacia já é), ou gerar arte nova (o que pede spec e autorização).
- **Segunda cena andável**: não há mapa de interior andável; a casa do crime é
  uma vista de perto com clique, não um espaço de caminhada.

---

## 2. A referência (imagem anexa)

Medida por script (1920×861):

| medida | valor |
|---|---|
| luminância mediana | **77,4** |
| escuro (<60) | 36% |
| claro (>200) | 2,2% |
| matizes dominantes | **30°–90°** (50,6% + 34,7%) — verde-oliva/khakí, **nada de âmbar** |
| médio geral | (83, 78, 61) — dessaturado |
| luz mais forte (janela) | branco puro (255,255,255) num retângulo |

É uma **manhã**: luz natural entrando por uma janela, tonalidade oliva
dessaturada, sem o âmbar da noite. A cena é enquadrada como um filme
(2,23:1), com o assunto à direita e a janela ao centro-esquerda.

**Consequência para o prólogo**: a casa deve ter **luz da manhã** (janelas,
cortinas, pólezinha no ar) e uma paleta mais fria/oliva que a noite — não o
âmbar da delegacia. O resto da identidade (vinheta, granulado, silhuetas,
material desgastado) permanece.

---

## 3. Decisão de arquitetura — **a ser confirmada**

### Opção recomendada: **cenas laterais** (como a delegacia e a perseguição)

Dois scripts novos, no mesmo molde dos que já existem:

- **`scr_casa`** — a casa em vista lateral, 5 cenas (quarto, corredor, sala,
  cozinha, banheiro), cada uma uma surface 426×240 ampliada 3×, com portas que
  trocam de cena (o mesmo `int_troca_cena` da casa do crime).
- **`scr_rua`** — o percurso até a delegacia, um corredor lateral de ~1900 px
  (o mesmo molde de `scr_chase`), com câmera que segue, e a fachada da
  delegacia no fim.

**Por quê**: é exatamente o padrão que o projeto já usa para interiores; não
exige nenhum asset novo (tudo desenhado por código, como a delegacia); a
transição de porta e o diálogo já funcionam; o percurso sai grátis do molde
da perseguição.

**Contra**: o jogador não anda em 4 direções dentro de casa (só esq/dir, como
na delegacia).

### Alternativa: **casa top-down** (como o mundo)

Um segundo mapa de 80×48 tiles com o interior da casa, mobília desenhada por
código, `obj_player` andando em 4 direções, e o percurso também top-down.

**Por quê**: seria a casa “como o mundo”, com caminhada livre.
**Contra**: muito mais código novo (troca de mapa, mobília sem tiles), e a
mobília desenhada por código destoaria do tileset do mundo.

> **Recomendação: Opção A (cenas laterais).** Diz-me se prefere a B.

---

## 4. O prólogo, beat por beat

```
menu → "Novo Jogo"
        ↓
   [1] APAGADO      quarto escuro, só o som da casa e da rua
        ↓  (a luz da manhã sobe devagar; nada de texto explicando quem ele é)
   [2] SENTAR       o Lazaros senta na cama (animação), pés no chão
        ↓
   [3] EM PÉ        ele se levanta; o controle é liberado
        ↓
   [4] QUARTO       exploração livre: janela, criado-mudo, foto, roupa…
        ↓  (porta à direita)
   [5] CORREDOR     hub: portas do quarto, do banheiro, da sala e a porta da rua
        ↓
   [6] SALA/COZINHA/BANHEIRO   exploração + rotina
        ↓  (casaco no corredor + chave na mesinha)
   [7] SAÍDA        porta da rua → transição (porta_draw)
        ↓
   [8] A RUA        caminhada até a delegacia (câmera segue, sons de cidade)
        ↓
   [9] CHEGADA      fachada → station_start()  →  o jogo continua de onde já estava
```

**Duração alvo**: 10–20 minutos, na maior parte opcionais.

---

## 5. A casa — cenas, objetos e intenções

Cada objeto tem **uma intenção narrativa** e um **tipo de interação**
(variação: comentário interno, som, animação curta, mudança de estado, ou só
visual). Nada de “Parece antigo”.

### 5.1 Quarto
| objeto | intenção | interação |
|---|---|---|
| cama | ele dormiu pouco; o cobertor está jogado | comentário interno ao levantar |
| janela | a manhã entrando; a rua ainda vazia | comentário + **mudança de estado** (a luz sobe no início) |
| criado-muda | um **livro aberto** de cabeça para baixo | comentário (o título aparece na fala) |
| relógio de cabeceira | **parado** às 21h07 | comentário seco — eco do caso, sem explicar |
| foto na parede | uma mulher e uma menina, moldura torta | comentário; **não** diz quem é |
| roupa no chão | a camisa de ontem | comentário curto |
| espelho do guarda-roupa | — | só visual (o reflexo de costas) |

### 5.2 Corredor (hub)
| objeto | intenção | interação |
|---|---|---|
| cabide | o **casaco** e o **cachecol** | obrigatório: pegar o casaco (fala + some do tecido) |
| mesinha | a **chave** da casa ao lado de uma carta | obrigatório: pegar a chave |
| carta na mesinha | correio: uma conta, um envelope sem remetente | comentário; o envelope volta |
| espelho | — | visual |
| sapateira | sapatos gastos, um par de botas de trabalho | comentário |
| quadro de recados | bilhetes dele, um deles rasgado | comentário |

### 5.3 Sala
| objeto | intenção | interação |
|---|---|---|
| sofá | marca do corpo, almofada torta | comentário |
| rádio | **ligado em volume baixo**: uma notícia da manhã | som + comentário (a notícia é ambiente, não pista) |
| estante | livros de procedimento, um romance marcado | comentário |
| telefone fixo | sem fio (ele cortou) | comentário seco |
| porta da rua | a saída | obrigatório: abre a transição (com a chave) |

### 5.4 Cozinha
| objeto | intenção | interação |
|---|---|---|
| fogão + chaleira | a chaleira apitada | **atividade**: por a chaleira (som + vapor) |
| geladeira | **lista de compras** presa por um ímã | comentário; a lista tem um item riscado |
| mesa | uma **xícara** lavada de ontem, virada | comentário |
| armário | pratos, um deles com a borda lascada | comentário |
| janela | dá para a rua; o cachorro do vizinho | comentário |
| lixeira | — | comentário curto |

### 5.5 Banheiro
| objeto | intenção | interação |
|---|---|---|
| pia + espelho | espelho embaçado, pia com água | **atividade**: lavar o rosto (som de água) |
| escova | — | visual |
| armário de remédios | um frasco com a receita | comentário seco (saúde, sem drama) |
| toalha | molhada, pendurada | comentário |
| ralo | — | visual |

### 5.6 Obrigatório vs. opcional

**Obrigatório (cinco gatilhos, sem softlock):**
1. levantar da cama (automático);
2. pôr o casaco no corredor;
3. pegar a chave na mesinha;
4. abrir a porta da rua;
5. caminhar até a delegacia.

**Opcionais**: todo o resto — chaleira, rosto, rádio, livro, foto, lista de
compras, remédio, etc. Nenhum bloqueia a saída. Se o jogador for direto da
cama para a rua, o prólogo dura 2 minutos e não quebra.

---

## 6. O percurso (`scr_rua`)

- Corredor lateral de ~1900 px, câmera que segue (o molde de `scr_chase`).
- Da esquerda para a direita: o portão de casa → a calçada → a **praça**
  (reaproveita o poço, a fonte, os bancos e os postes do mundo) → a **banca
  de jornal** → a esquina → a **fachada da delegacia**.
- **Sons que mudam**: dentro de casa (relógio, madeira, silêncio) → rua
  (pássaros, depois trânsito, um cachorro, a banca).
- **Luz que muda**: os postes da praça **se apagam** quando o sol sobe; o céu
  clareia ao longo do percurso (uma única cena com um degradê que desliza).
- **Momentos ambientais** (nada de drama): um vizinho varrendo a calçada, o
  cachorro que cruza a rua, um carro que passa, o jornalista balançando a banca.
- **1–2 interações**: cumprimentar o vizinho (uma fala curta, sem pista),
  olhar a manchete da banca (comentário).
- Chegando na fachada: a porta abre → `station_start()`.

---

## 7. A chegada e a integração

- `station_start()` é chamado com `global.st_mode = "inicio"`.
- A fala de chegada da delegacia é nova: “Lazaros chega a delegacia…” — o resto
  do fluxo (policial, caso, saída para a praça) **inalterado**.
- `global.hora` continua em 6:00; o tempo do prólogo não corre (como na
  delegacia), ou corre bem devagar (6:00 → 6:20) se preferires.

---

## 8. Estado e persistência

- `global.prologo = {}` com bandeiras por atividade (`cama`, `casaco`, `chave`,
  `chaleira`, `rosto`, `rádio`, `livro`, `foto`, `lista`, `remedio`, `saida`).
- Nada se repete: usar o casaco de novo só dá “Já está com ele.”
- `global.prologo_feito` (PERMANENTE) — gravado em `sv_gravar()`; se o jogador
  continuar de um save, o prólogo não recomeça (o save nasce na delegacia).
- Sem softlock: a chave está sempre no mesmo lugar; a porta avisa se falta algo
  (“Trancada por dentro. A chave está no corredor.”) e o casaco não impede a
  saída se o jogador ignorar (ele sai mesmo, com um comentário).

---

## 9. Áudio

- **Reutilizar**: `snd_tique` (relógio), `snd_porta_abre/fecha`, `snd_passo_*`,
  `snd_vidro`, `snd_clique_metalico`, `snd_batida`, `snd_dialogo`, `snd_pista`.
- **Novos (gerados, como foi o `snd_tique`)**: chaleira, água da pia, pássaros
  de manhã, trânsito longe, um cachorro. — **diz-me se quer os sons novos ou
  só os que já existem.**

---

## 10. Fases de implementação

| fase | conteúdo |
|---|---|
| **F1** | `scr_casa`: o quarto, o despertar (apagado → sentar → em pé), movimento esq/dir, a luz da manhã subindo, 2 objetos |
| **F2** | corredor + portas + troca de cena; sala, cozinha, banheiro (cenas e mobília desenhadas) |
| **F3** | as interações (comentário, som, animação, mudança de estado) e as atividades obrigatórias/opcionais |
| **F4** | `scr_rua`: o percurso, a luz que muda, os momentos ambientais, 1–2 interações |
| **F5** | a chegada (`station_start`), persistência, sons, integração e testes |

Cada fase termina com relatório (o que mudou, arquivos, limitações) e **sem
commit automático**.

---

## 11. Riscos e limites

- **Código novo considerável** (5 cômodos + rua desenhandos por primitivas).
- **Sem arte nova**: tudo será no estilo da delegacia (blocos de cor e
  silhuetas). Se quiseres um visual mais rico, é preciso gerar arte — o que
  pede spec e autorização, e mudaria o carácter do projeto.
- **Sem IDE no sandbox**: a validação é estática (parser, balanceamento) e por
  medição de pixels; **não posso compilar nem jogar**.
- **A casa não será top-down** na Opção A — se isso for importante, a Opção B
  tem de ser escolhida antes de começar.

---

## 12. Decisões que preciso de ti

1. **Arquitetura**: Opção A (cenas laterais, recomendada) ou Opção B (top-down)?
2. **Sons novos** (chaleira, água, pássaros, trânsito, cachorro) ou só os atuais?
3. **Atividades obrigatórias**: concordas com levantar + casaco + chave + porta,
   e o resto opcional?
4. **O tempo corre no prólogo** (6:00 → 6:20) ou fica parado?
5. **Começar já na F1** (uma fase de cada vez, com relatório) ou preferes ver
   o plano de uma fase específico primeiro?

---

## 13. Estado de implementação (2026-12-08)

**Feito** (tudo em `scripts/scr_casa/scr_casa.gml`, ~1750 linhas):
- Despertar em 4 fases (`cs_fase` 0–3): deitado → sentar → em pé → livre; a luz da
  manhã sobe devagar e é ela quem acorda; "E ou Espaço: acordar".
- Seis cenas laterais: `quarto`, `banheiro`, `cozinha`, `corredor`, `sala`, `rua`.
- Mobília desenhada por código (`casa_draw_banheiro/cozinha/corredor/sala`,
  `casa_detalhes_cena`), portas como itens com `porta: true`, transição de porta
  (`casa_troca_cena`/`casa_troca_step`) e `casa_porta_entrada`.
- Interações com comentário próprio (`casa_itens()`), **vista de perto** com zoom
  (`casa_zoom_abrir`, `CS_ZOOM`) e releitura que muda por loop (`casa_texto_loop`).
- Atividades: café/chaleira, lavar o rosto, correspondência, rádio — todas opcionais.
- **Checkpoint automático** (`casa_sync_state` + `casa_checkpoint` → `sv_gravar`).
- **Revisita** opcional a partir do loop 1 (`casa_revisita`), com inspeções já vistas.
- Rua com corredor de 1120 px, câmera que segue e ambientes sonoros
  (`casa_ambiente`: pássaros, trânsito e tique).
- Chegada: `casa_finish()` → `station_start()` com `global.st_mode = "inicio"` + save.
- Persistência: `global.prologo` em `contadores.prologo`.
- Sprites laterais (`spr_lazaros_lateral_body`, `spr_lazaros_pijama_lateral_body`).

**Onde a implementação divergiu da proposta** (decisões de projeto, registradas):
1. **Casaco e chave não são mais gatilhos obrigatórios.** Ao abrir a porta da rua,
   `casa_usa("porta_rua")` marca `casaco`/`chave` como feitos (anti-softlock): o jogador
   pode ir direto da cama para a rua. O design pedia 5 gatilhos obrigatórios; a
   implementação garante a saída sem prender em opcionais.
2. **A hora do prólogo corre com o tempo normal do jogo** (`minutos_por_passo` dentro
   de `casa_step`), não por um relógio próprio de 6:00→6:20. A luz da manhã é
   independente (`cs_luz`).
3. **A transição de porta é um escurecer/clarear**, não a animação de 150 quadros da
   casa do crime (essa continua exclusiva de `scr_interior`).
4. **A rua é um corredor lateral** (molde de `scr_chase`), com 5 pontos de interesse —
   não o mapa top-down do design.

**Fora do escopo (não implementado, de propósito):**
- A rua não tem "momentos ambientais" animados (vizinho varrendo, carro passando); só
  os pontos com comentário e os sons de ambiente.
- A casa não anda em 4 direções (só esq/dir), como a delegacia.

**Pendências conhecidas:**
- O erro "Unbalanced surface stack" (Create do `obj_clock`) segue aberto e sem
  relação comprovada com o prólogo — precisa de teste na IDE/runtime.
