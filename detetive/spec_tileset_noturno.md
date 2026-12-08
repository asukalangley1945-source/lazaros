# Especificação — Tileset Noturno (`spr_tiles` v2)

**Data:** 2026-12-08
**Estado:** especificação para produção. **Nenhum asset foi alterado.**
**Destino:** substituir/expander `detetive/detetive/sprites/spr_tiles/` (hoje 256×256, 105 cores).
**Restrição:** manter 16×16 por tile e o formato de recorte usado por `obj_prop` (`sx, sy, w, h`).

---

## 1. Princípios

1. **O tile não carrega a luz.** O tile é a superfície; a luz é desenhada por cima (`scr_luz`). O tile deve ter a **sombra própria** (a parte de baixo mais escura) para a luz parecer vinda de cima.
2. **Paleta limitada e fixa.** 105 cores hoje é excesso. A v2 usa **36 cores** (ver §3). Cada tile usa de 4 a 8 delas.
3. **Um tom por superfície, uma textura por superfície.** Nada de ruído aleatório por pixel; a textura é um padrão pequeno e repetível (2×2, 4×4).
4. **Borda escura de 1 px** nos tiles que têm volume (meio-fio, muro, degrau). É o que dá profundidade em pixel art de 16×16.
5. **Simetria só onde a superfície é simétrica.** Pedra de calçada não é: juntas irregulares, um tile rachado, outro gasto.

---

## 2. Layout da folha

Manter 256×256 (16×16 tiles). Organizar por faixas:

| Faixa (y) | Conteúdo |
|---|---|
| 0–240 | **Chão** (16 tiles por linha, 15 linhas) |
| 240–320 | **Props pequenos** (barril, arbusto, cerca, banco, poste) |
| 320–480 | **Props grandes** (árvore, casa, barraca, banca, poço, fonte) |
| 480–512 | **Interior** (tábuas, azulejo, tapete, limo) |

Se não couber, a folha pode passar para **512×512** — o `prop_defs` só muda de índices.

---

## 3. Paleta (36 cores)

**Sombras frias** (a noite é fria onde não há luz)

| Nome | RGB | Uso |
|---|---|---|
| `noite_0` | (12, 14, 20) | sombra profunda, contorno |
| `noite_1` | (22, 26, 36) | sombra |
| `noite_2` | (34, 40, 54) | sombra média |
| `noite_3` | (48, 56, 74) | pedra escura |
| `noite_4` | (64, 74, 96) | pedra |
| `noite_5` | (82, 94, 118) | pedra clara, meio-fio |
| `noite_6` | (102, 114, 138) | borda iluminada do meio-fio |

**Terra e construto** (os marrons quentes vêm da luz, não do tile)

| Nome | RGB | Uso |
|---|---|---|
| `terra_0` | (40, 34, 30) | terra escura |
| `terra_1` | (58, 50, 42) | terra |
| `terra_2` | (78, 66, 52) | terra clara, tábuas |
| `grama_0` | (34, 44, 36) | grama escura |
| `grama_1` | (48, 60, 48) | grama |
| `grama_2` | (64, 78, 60) | grama clara |
| `madeira_0` | (52, 38, 28) | madeira escura |
| `madeira_1` | (72, 54, 38) | madeira |
| `madeira_2` | (96, 72, 48) | madeira clara |
| `tijolo_0` | (58, 38, 34) | tijolo escuro |
| `tijolo_1` | (78, 50, 42) | tijolo |

**Luz** (usada só em tiles que emitem ou refletem luz)

| Nome | RGB | Uso |
|---|---|---|
| `lamp_0` | (120, 84, 40) | halo de luz em superfície |
| `lamp_1` | (190, 140, 70) | luz refletida |
| `lamp_2` | (255, 198, 96) | luz direta (janela, poste) |
| `lamp_3` | (255, 226, 150) | núcleo da luz |
| `luar_0` | (70, 90, 130) | reflexo frio |
| `luar_1` | (110, 140, 180) | luz do luar em superfície clara |

**Água**

| Nome | RGB | Uso |
|---|---|---|
| `agua_0` | (20, 28, 40) | poça escura |
| `agua_1` | (34, 48, 66) | poça |
| `agua_2` | (52, 72, 96) | poça com reflexo |
| `agua_3` | (150, 180, 210) | reflexo do poste na poça |

**Outros**

| Nome | RGB | Uso |
|---|---|---|
| `neve_0` / `giz` | (200, 200, 196) | giz, pó |
| `verde_0` | (54, 74, 52) | folhagem escura |
| `verde_1` | (74, 98, 66) | folhagem |
| `vermelho_0` | (120, 40, 36) | detalhe (porta, toldo) |
| `papel_0` | (196, 180, 150) | papel, jornal |
| `metal_0` | (60, 64, 72) | metal escuro |
| `metal_1` | (96, 102, 112) | metal |

---

## 4. Tiles de chão (faixa 0–240)

Cada superfície tem **3 variantes** (para o `world_hash` escolher) + 1 variante molhada.

### 4.1 Pedra da praça (`#`) — 4 tiles
- Base `noite_3`, juntas `noite_1` em 1 px, textura de 2×2 em `noite_4`.
- Variante 2: uma pedra rachada (linha `noite_0` em 2 px).
- Variante 3: uma pedra gasta (borda `noite_5` num canto).
- **Molhada:** mesmo tile + reflexo `agua_2` em 2 px no canto inferior + `agua_3` em 1 px.

### 4.2 Grama (`,`) — 4 tiles
- Base `grama_1`, tufos `grama_2` (1 px, 3 por tile), terra `terra_1` em 1 px.
- Variante 2: tufo maior. Variante 3: folha caída (`verde_0`).
- **Molhada:** `grama_0` + `agua_1` em 2 px.

### 4.3 Rua de pedra (`r`) — 4 tiles
- Base `noite_4`, juntas `noite_2`, faixas de rodagem `noite_3`.
- **Molhada:** `noite_3` + reflexo `agua_2`/`agua_3` (a rua é a superfície que mais reflete).

### 4.4 Terra (`.`) — 2 tiles
- Base `terra_1`, pedrinhas `terra_2`, sombra `terra_0`.

### 4.5 Anel da praça (`o`) — 2 tiles
- Base `noite_5` (borda do poço/fonte), borda interna `noite_2`.

### 4.6 Tapete (`c`) — 2 tiles
- Base `tijolo_0`, padrão `tijolo_1` em 4 px.

### 4.7 Meio-fio / degrau — 2 tiles
- `noite_5` com borda superior `noite_6` e sombra inferior `noite_0`.

### 4.8 Sombra projetada — 1 tile
- Todo `noite_0` com alpha? **Não**: o tile é opaco. A sombra é desenhada por cima em `scr_luz` (um retângulo `noite_0` com alpha 0.35). Este tile serve de base para sombras grandes e paradas.

---

## 5. Props (faixas 240–480)

| Prop | Tamanho | O que muda na v2 |
|---|---|---|
| `L` poste | 16×48 | poste `metal_0`/`noite_0`; **cabeça com `lamp_3`** (o `scr_luz` adiciona o halo por cima) |
| `H` casa | 96×96 | fachada `tijolo_1`, telhado `noite_0`, **2 janelas `lamp_2`** com peitoril `noite_1`; porta `vermelho_0` |
| `T` árvore laranja | 48×64 | copa `verde_0`/`verde_1` com **folhas `lamp_1` no lado da luz**; tronco `madeira_0` |
| `P` árvore roxa | 48×64 | idem, copa `noite_2`/`noite_4` |
| `X` barraca | 64×64 | toldo `vermelho_0` com dobras `tijolo_0`; balcão `madeira_1` |
| `S` banca | 48×32 | tábuas `madeira_1`/`madeira_2`, sombras `madeira_0` |
| `W` poço | 32×48 | pedra `noite_3`, água `agua_0` com `agua_3` |
| `F` fonte | 48×64 | pedra `noite_4`, água `agua_1` com `agua_3`, borda `noite_6` |
| `N` banco | 32×24 | idem `S` |
| `C` cerca | 16×16 | ripas `madeira_1`, sombra `madeira_0` |
| `B` barril | 16×16 | `madeira_1` com aros `metal_0` |
| `b` arbusto | 16×16 | `verde_0`/`grama_1` |

**Regra de luz nos props:** o lado esquerdo (de onde vem a luz da rua) recebe `lamp_1`; o direito fica em `noite_0`. Isso é o que amarra o prop à cena.

---

## 6. Interior (faixa 480–512)

| Tile | Uso |
|---|---|
| tábua | `madeira_1` com juntas `madeira_0` e veios `madeira_2` |
| tábua escura | `madeira_0` com juntas `noite_0` |
| azulejo | `noite_4` com junta `noite_2` |
| azulejo claro | `noite_5` com junta `noite_3` |
| tapete | `tijolo_0` com padrão `vermelho_0` |
| limo/umidade | `noite_2` com mancha `agua_1` |

---

## 7. O que NÃO fazer

- **Não colocar luz fixa no tile** (um tile "amarelo" que parece aceso). A luz vem de `scr_luz`.
- **Não usar mais de 8 cores por tile.**
- **Não fazer tiles "completos"** (uma casa inteira num tile de 16×16). Props grandes continuam em recortes grandes.
- **Não suavizar** (`interpolate_pixels: false` está ligado).

---

## 8. Como validar

1. Renderizar o mapa por script com a paleta nova e medir: **mediana de luminância entre 40 e 60**, % escuro entre 60 e 80%.
2. Comparar o mapa de luminância 8×8: deve haver **um ponto claro por poste** e o resto escuro.
3. conferir se os props continuam com a silhueta legível contra o chão escuro (o poste e a árvore não podem sumir).
