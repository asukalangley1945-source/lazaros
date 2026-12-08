# Especificação — menu principal "Noite Âmbar"

Referência: [Detective game pause menu — Mathew Erwin (ArtStation)](https://www.artstation.com/artwork/zPvbZ2)
Pedido em: 2026-12-08 · Estado: **implementado** (2026-12-08) · Tipografia escolhida: **serifada**

---

## 1. A referência, medida

A imagem de referência (1920×1080) foi medida por script (sem julgamento visual
humano — o sandbox não tem IDE nem visão de imagem; a análise é numérica).

| medida | referência |
|---|---|
| luminância mediana | **52,4** |
| pixels escuros (<60) | **51%** |
| pixels claros (>200) | **7,5%** |
| matiz dominante | **0°–20°** (100% dos pixels com saturação) — âmbar/sepia puro, **nenhum azul** |
| cor da luz (janela acesa) | (232, 201, 152) |
| cor do chão molhado | (213, 169, 103) |
| sombra | mediana 35; os 5% mais claros da sombra (207, 195, 183) |
| título | branco puro (255, 255, 255), ~26% da sua região |

**Composição** (mapa de luminância 96×54):
- **Título grande no canto superior esquerdo**, serifado, alto contraste,
  ocupando ~13%–20% da altura; **uma linha de texto menor logo abaixo**
  (região 0,19–0,23 da altura).
- **Cena de rua noturna** preenchendo o resto: skyline em silhueta, um prédio
  alto à direita com janelas acesas, um poste, chão molhado com reflexos.
- **Clarão quente no centro-direita** (janelas acesas) contra sombra profunda
  nos cantos — chiaroscuro, vinheta.
- Grão de filme e chuva.

Ou seja: não é um painel de menu. É uma **cena** com o título por cima.

## 2. Proposta

Trocar o menu atual (painel de madeira + moldura + caixas de opção) por uma
**cena noir desenhada por código**, com o título por cima — a mesma linguagem
da "Noite Âmbar", agora na tela de entrada.

- **Fundo**: rua noturna procedural (céu em gradiente, skyline em silhueta com
  janelas acesas, prédio alto à direita, poste com halo, chão molhado com
  reflexos, chuva fina, vinheta, granulado).
- **Título** no canto superior esquerdo, com uma régua fina e um marcador.
- **Opções** em caixa alta, espaçadas, alinhadas à esquerda sob o título, com
  um marcador âmbar na selecionada.
- **O Lazaros** em silhueta sob o poste (reusa `spr_lazaros_down`), com reflexo
  no chão — o protagonista presente na capa.
- **Granulado** e **vinheta** da Noite Âmbar (desativáveis com F2/F3).
- Nada de painel, nada de madeira: a cena é o menu.

### Paleta (a mesma do jogo)

| papel | cor |
|---|---|
| céu topo / horizonte | (20,14,9) → (152,102,50) |
| silhueta | (10,8,5) |
| fachada | (84,60,34) |
| luz de janela | (232,194,122) / (246,220,170) |
| título | (245,239,226) |
| texto | (216,201,168) |
| acento | (217,119,47) |

Medição do mockup: mediana **59,0**, 68% escuro, 3,5% claro — próximo da
referência (52,4 / 51% / 7,5%).

## 3. Layout (1278×720)

| elemento | posição |
|---|---|
| título "LAZAROS" | x 84, y 78 (serif 96) / y 96 (pixel 64) |
| régua | x 88–556, y 208; trecho âmbar x 88–250; losango em 578 |
| subtítulo | x 90, y 228, espaçado |
| opções | x 92, y 326 + i·54, caixa alta espaçada |
| marcador da opção | barra 3×22 em x 72 + linha fina até x 520 |
| rodapé | centro, y 660 |
| poste | x 980, halo |
| Lazaros | pés em y 560, x 936 |

## 4. Tipografia — **decisão necessária**

A referência usa uma serifada de alto contraste. O jogo só tem Silkscreen
(pixel). Duas opções:

- **A) Serifada** — gerar `fnt_titulo` (título) e `fnt_menu` (opções) a partir
  de DejaVuSerif (já no sandbox). Exige **mudar o gerador de fontes**
  (célula configurável, sem o limiar duro de 127, AntiAlias ligado) e **dois
  novos recursos de fonte**. Mais próximo da referência.
- **B) Pixel** — usar `fnt_jogo` em escala maior, com espaçamento entre letras.
  **Zero assets novos**, coerente com o pixel art do mundo. Menos próximo da
  referência.

Os dois mockups estão em `detetive/preview_menu_proposta_serif.png` e
`detetive/preview_menu_proposta_pixel.png`.

## 5. O que não muda

- As quatro opções e a navegação (W/S, setas, Enter, mouse) — `menu_opcoes`,
  `menu_nav`, `menu_op_off`, `menu_hit`, `menu_novo_jogo`, `menu_continuar`.
- A tela "Como Jogar" (mesma função, visual ajustado).
- O save e o `Continuar` desabilitado sem save.
- F2/F3 (granulado/letterbox) continuam valendo.

## 6. Implementação (feita)

- `scripts/scr_menu/scr_menu.gml` — reescrito o desenho: `menu_cena()` (a cena
  estática, numa surface 1278×720), `menu_predio()`, `menu_poste()` (poste +
  halo aditivo), `menu_chuva()` (gotas que se movem), `menu_texto()` (texto com
  tracking), `menu_draw()` e `menu_draw_ajuda()`. A lógica (opções, navegação,
  save, "Como Jogar") não mudou.
- `arte/gerador/gerar_fonte.py` — passou a aceitar config por fonte (`ttf`,
  `size`, `cell_w`, `ranges`, `limiar`, `anti_alias`) e a só gerar o que falta
  (as fontes originais não são regeneradas sem `--todas`).
- **Novas fontes** (geradas, não baixadas): `fnt_titulo` (DejaVuSerif-Bold 80,
  atlas 1024×1067, 96 glifos) e `fnt_menu` (DejaVuSerif 22, atlas 1024×232,
  227 glifos). Registradas no `.yyp`.
- Medição do mockup (que espelha o código): mediana **59,1**, 67% escuro,
  4,6% claro — contra 52,4 / 51% / 7,5% da referência.

## 7. Limitações

- O fundo é procedural: não é a arte da referência, é a mesma linguagem de
  luz do jogo aplicada à capa.
- A referência é mais clara (mais "névoa de rua"); o menu precisa de contraste
  para as opções — o mockup ficou um pouco mais escuro de propósito.
- Sem IDE no sandbox: a validação é por script (parser + medição de pixels),
  não por compilação.
