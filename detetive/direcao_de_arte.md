# Lazaros — Direção de Arte (proposta)

**Data:** 2026-12-08
**Referência:** Tails Noir (usada como direção de atmosfera, composição e luz — não como cópia)
**Estado:** direção aprovada; Sprint 02 aplicado por código, sem alteração de sprites ou geometria.

---

## 0. Como esta análise foi feita

Eu **não enxergo imagens**. O que fiz foi medir os prints por script
(Paleta quantizada, luminância, contraste, distribuição espacial de luz) e
comparar com o que o Lazaros tem hoje. Os números abaixo são essas medições,
não impressões visuais. O que eu **não** consigo medir é composição
(intencionalidade do enquadramento, linha do horizonte, ritmo) — para isso
preciso de você.

---

## 1. Análise dos prints de Tails Noir

| Print | Resolução | Luminância mediana | % escuro (<60) | % claro (>160) | Cor da luz (top 1%) |
|---|---|---|---|---|---|
| image-20 | 3840×2160 | **43.6** | 65% | 1.2% | (191, 168, 147) |
| image-21 | 3840×2160 | **31.8** | 72% | 2.8% | (216, 203, 191) |
| image-22 | 900×506 | **47.2** | 64% | 1.0% | (198, 179, 157) |

**Paleta quantizada (10 cores, as mais frequentes):**

- image-20 (interior): `(61,50,42)` `(84,57,42)` `(103,75,59)` `(121,98,83)` `(162,138,119)` — **marrons quentes**, com sombras `(19,14,14)` `(32,26,24)`.
- image-21 (rua/noite): `(47,38,38)` `(96,70,62)` `(90,42,28)` `(147,130,127)`, sombras `(17,8,5)` `(10,2,2)`.
- image-22 (close): `(59,50,49)` `(98,77,67)` `(129,97,77)` `(159,129,103)`, sombras `(3,2,2)` `(10,8,8)`.

**Distribuição espacial da luz (mapa 8×8 de luminância):**

- **image-20:** luz concentrada no centro-direita (até 108), bordas em 22–40. Luz vem de cima (topo ~70, base ~30).
- **image-21:** luz forte no alto, centro-direita (127–144); uma **barra preta dura na base** (as 12 últimas linhas têm média 0,2 — letterbox). Lado esquerdo em 20–50.
- **image-22:** luz forte na **esquerda** (60–108), lado direito quase preto (2–26).

### O que os números dizem

1. **É uma imagem quente, não fria.** O matiz dominante é 0°–30° (vermelho–laranja). Nada de azul-petróleo. O "noir" aqui é **âmbar/sepia queimado**, não ciano.
2. **É muito escura e muito contrastada.** 64–72% dos pixels abaixo de 60 de luminância; só 1–3% claros. A luz existe em **poucas fontes pequenas** e o resto afunda.
3. **A luz é assimétrica e vem de um lado.** Nunca é uma iluminação uniforme: há sempre um lado claro e um lado que morre em sombra.
4. **Há letterbox** (barras cinematográficas) em pelo menos um print.
5. **A paleta é marrom + quase-preto**, com acentos claros em tom de pele/tungstênio (129–162, 97–138, 77–119).

---

## 2. Diagnóstico do Lazaros de hoje

| Alvo | Luminância mediana | % escuro | % claro | Paleta dominante |
|---|---|---|---|---|
| Sala (preview) | **139.7** | 32% | **15%** | `(127,146,114)` verde-sálvia 26%, `(255,198,96)` amarelo 9,5% |
| 3 cenas (preview) | 87.2 | 36% | 9% | verde-sálvia 17%, `(84,84,128)` azul-acinzentado 7% |
| `spr_tiles` (mundo) | 69.3 | — | — | 105 cores; `(10,11,9)` 13,5%, `(62,62,102)` 12,2%, `(217,227,184)` 6,7%, `(217,119,47)` 6,6% |

**Limitações técnicas do projeto (medidas):**

- Janela 1280×768, `interpolate_pixels: false` (pixel art real, sem suavizar).
- Mundo: mapa 80×48 tiles de 16×16 (`spr_tiles` 256×256, 105 cores, tiles desenhados por `draw_sprite_part_ext`).
- Personagens 16×32; retratos 80×80; cena da casa 800×440 desenhada por código.
- A casa é **desenhada por código** (formas + matrizes), não por sprites — isso é uma vantagem: dá para mudar luz e paleta sem reimportar asset.
- Já existem: `global.world_tint` (muda por loop), vinheta na perseguição/delegacia/interior.

### O problema central

**O Lazaros está ~3× mais claro que a referência e a luz é difusa.** A sala tem
15% de pixels claros; o Tails Noir tem 1–3%. Resultado: o jogo parece uma cena
diurna e plana, não uma cena noturna com uma fonte de luz. É por isso que a
casa, mesmo detalhada, não transmite o clima.

---

## 3. Proposta de direção de arte

### Conceito: **"Noite Âmbar"**

O Lazaros é filmado **à noite**, sob luz artificial quente (poste, luminária,
luz de vela, telas), com o entorno mergulhado em sombra morna. A paleta migra
do verde-sálvia para **âmbar/sepia queimado + quase-preto quente**, mantendo o
laranja `(217,119,47)` que já é a cor da identidade.

**Não é uma cópia do Tails Noir.** A referência nos dá três coisas: o **nível de
escuridão**, a **concentração da luz** e o **tom quente**. O desenho dos
cenários, dos personagens e da interface continua sendo o do Lazaros.

### Três regras de produção (para não virar "visual de IA genérica")

1. **Uma fonte de luz por cena, e ela tem que ter dono.** Nada de iluminação
   ambiente uniforme. Se há um poste, o cone de luz dele é o que existe; o resto
   é sombra.
2. **Asimetria.** A luz vem de um lado (como nos prints). Nada de gradiente
   simétrico ou vinheta redonda perfeita.
3. **Detalhe com função.** Cada marca, papel, objeto deslocado ou irregularidade
   visível ou é examinável, ou foi colocado para contar algo. Nada de "entulho
   decorativo" distribuído por algoritmo.

---

## 4. Exemplos concretos por ambiente

### 4.1 Praça e rua (prioridade)

**Hoje:** tiles claros, grama `(217,227,184)`, sem atmosfera.
**Proposta:**
- `world_tint` noturno: o mundo inteiro desce para um terço do brilho, com um
  tint quente `(217,160,110)` a 25% — o mundo fica **âmbar escuro**, não preto.
- **Três cones de luz** nos postes (fonte, poço, banco), desenhados por código:
  um triângulo de luz quente com borda suave, só no chão e na parede.
- **Poças** nos tiles de rua: reflexo do poste (uma versão alongada e mais
  clara do cone), com 2–3 pixels de brilho.
- **Prédios ao fundo** como silhuetas quase pretas com 2–3 janelas acesas
  (quadrados de 2×2 px, âmbar).
- **Chuva fina** (linhas de 1 px, 60 por quadro, levemente inclinadas) + som.
- **Névoa baixa**: 2–3 faixas horizontais semitransparentes ao nível do chão.

### 4.2 Interior da casa (prioridade)

**Hoje:** sala clara e uniforme; 15% de pixels claros.
**Proposta:**
- A **luminária** é a única fonte quente: um círculo de luz no tapete/mesa de
  centro, com o resto da sala caindo em sombra (multiplicador radial, não
  uniforme).
- A **janela** entra como luz **fria** (luar, `(120,150,190)` a 15%) — o único
  contraste frio da cena, e é o que faz a luz quente parecer quente.
- O **corpo** e o **contorno de giz** ficam dentro de um facho: é para onde o
  olho vai primeiro.
- O **piso** fica mais escuro que a parede (nos prints, a base é sempre mais
  escura que o topo).
- **Letterbox** na cena de inspeção (lupa) e nos diálogos: barras de 48 px.

### 4.3 Cozinha e corredor

- Cozinha: luz fria da janela pequena + uma fonte quente fraca do corredor.
  Azulejo perde o branco e vira cinza-azulado escuro.
- Corredor: a porta da rua vaza um cone de luz da rua; o espelho devolve um
  reflexo frio.

### 4.4 Personagens e retratos

- Personagens (16×32) com `world_tint` noturno + **rim light**: 1 px claro no
  lado da fonte (desenhado por código, sobre o sprite).
- Retratos (80×80): fundo quase preto, luz de um lado só, a face em meia-sombra.

### 4.5 Diálogo, caderno, mural, menu, HUD

- **Caixa de diálogo:** fundo quase preto (não marrom-claro), letra cor de osso,
  moldura de 1 px âmbar, retrato com luz lateral.
- **Caderno:** papel envelhecido escuro `(196,180,150)` com manchas, aba com
  sombra própria, tipografia menor e mais espaçada.
- **Mural:** parede escura, papéis colados com sombra projetada, fios com
  espessura variável, pinos com brilho.
- **Menu:** fundo quase preto com um único facho, título em serifada com
  letterspacing, sem caixas de interface padronizadas.
- **HUD:** uma linha fina, cantos arredondados nunca, tipografia `fnt_jogo_peq`
  mantida.

### 4.6 Transições e cenas cinematográficas

- Fade para preto **com letterbox fechando** (as barras crescem até se
  encontrar) em vez de fade simples.
- Clarão do loop: um único flash quente, não um branco estourado.

---

## 5. Integração com a investigação (a arte jogável)

O pedido é que a arte **participe** da investigação. Proposta de camada
"detalhe investigável" — tudo desenhado por código, nada de hotspot invisível:

- **Marcas de arrasto** no piso (o corpo foi arrastado, não carregado).
- **Objetos deslocados** com a sombra do lugar onde estavam (a cadeira, a
  xícara, o tapete).
- **Documentos** com data/hora legíveis (o recibo, o jornal, a conta de luz).
- **Fotografia** com rosto raspado (já existe) e moldura empoeirada.
- **Irregularidades**: tábua solta, azulejo faltando, papel de parede descascado,
  mancha que não sai.
- **A luz ajuda**: o facho da luminária revela o que importa; o resto fica
  legível mas não grita.

Isso já existe em parte (Fase 1 da diretriz anterior). A proposta é **subir a
densidade** e amarrar cada detalhe a uma leitura possível.

---

## 6. Como implementar sem novos assets

Tudo por código, nesta ordem de custo/benefício:

1. **Paleta** — trocar `global.int_pal` e o `world_tint` (só números).
2. **Luz concentrada** — overlays por código (círculos/triângulos com alpha),
   reaproveitando `int_rect_a`/`int_vinheta`.
3. **Letterbox** — 2 retângulos pretos no `interior_draw`/diálogo.
4. **Chuva** — array de gotas no `obj_background` (Step + Draw).
5. **Reflexos** — cópias alongadas dos cones com alpha baixo.
6. **Granulado** — um pattern pré-gerado de 4×4 com alpha 3–5%.

**Limitação honesta:** sem arte nova (tiles/sprites), o *tratamento* muda muito,
mas a *modelagem* dos cenários continua a mesma. Se você quiser o próximo
patamar (cenário e personagens desenhados no estilo), precisamos de arte nova —
eu descrevo o que fazer, você produz.

---

## 7. Plano por fases

| Fase | Conteúdo | Risco |
|---|---|---|
| 0 | Paleta "Noite Âmbar" (global) + medição por render | baixo |
| 1 | Luz concentrada + vinheta + letterbox no mundo | médio |
| 2 | Chuva + poças/reflexos + névoa | médio |
| 3 | Interior: luminária como fonte única, janela fria, facho no corpo | médio |
| 4 | Interface: diálogo, caderno, mural, menu, HUD | médio |
| 5 | Granulado + transições cinematográficas | baixo |

Cada fase termina com preview renderizado por script e validação estática, como
nas fases anteriores. **Uma fase de cada vez, com relatório ao fim.**

---

## 8. O que preciso de você para começar

1. **Aprovar a direção** (Noite Âmbar, paleta quente, luz concentrada) — ou dizer
   o que ajustar.
2. **Confirmar a prioridade** (mundo e ambientes investigáveis primeiro).
3. **Me dizer em palavras** o que você mais quer: chuva? letterbox? a paleta
   âmbar? a densidade de detalhes? (eu não vejo os prints, só medi)
4. **Se quiser arte nova** (tiles/sprites), me dizer que eu preparo a
   especificação do que redesenhar.

**Nenhum arquivo gráfico será alterado antes da sua aprovação.**

## 9. Sprint 02 — Cinematic Lighting Pass

Os números das seções 1 e 2 são a análise histórica da proposta, não uma medição
do estado atual do jogo. A baseline deste sprint foi rerenderizada com o estado
real das janelas e a ordem de desenho de `obj_background`/`obj_prop`; por isso,
seus números não devem ser comparados diretamente com as estimativas antigas.

**Parâmetros aplicados:** postes com raio `42`, força `2.2`, núcleo `0.62` e
12 elipses de alpha decrescente; sombra ambiente `0.08`; reflexos `0.07/0.13`
escalados por `0.70`; névoa quente-neutra `0.03`; halo curto de janela com
alpha `0.05/0.10`. O loop 1 foi clareado uniformemente de `(172,124,88)` para
`(186,138,102)`, preservando sua matiz seca; o loop 3 mantém o contraste frio em
`(140,146,164)`. Chuva e névoa foram suavizadas para não competir com objetos.
`scr_noir` mantém os chamadores e superfícies existentes, com sombras e paletas
quentes, névoa menos opaca e deriva mais lenta.

**Comparação medida** (luminância mediana / porcentagem de pixels abaixo de 60;
spawn e fachada da casa, todos os loops):

| Loop | Spawn antes → depois | Casa antes → depois |
|---|---:|---:|
| 0 | 49 / 81.3% → 52 / 69.2% | 43 / 88.6% → 45 / 79.2% |
| 1 | 46 / 85.6% → 53 / 67.7% | 40 / 91.7% → 46 / 78.6% |
| 2 | 54 / 66.6% → 55 / 62.1% | 46 / 78.2% → 48 / 75.0% |
| 3 | 39 / 96.2% → 48 / 78.6% | 37 / 98.4% → 46 / 82.6% |

Os mapas regionais 8×8 registram onde os ganhos ocorreram; a saturação nas
regiões luminosas foi medida separadamente para preservar o caráter de cada
loop. O preview inclui o sprite real do Lazaros, mas não as pistas da casa. A
legibilidade das pistas foi conferida pela ordem estática de desenho: cena e
personagem primeiro, efeitos aditivos de `noir_interior_fx` por último. O jogo
não foi aberto no IDE/runtime durante este sprint.
