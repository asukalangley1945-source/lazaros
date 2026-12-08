# Lazaros — Fase 0: diagnóstico técnico e proposta visual

**Data:** 2026-12-08
**Direção aprovada:** Noite Âmbar (ver `direcao_de_arte.md`)
**Estado:** auditoria concluída. **Nenhum recurso gráfico foi alterado** (só foi gerado um preview de medição, `preview_mundo_atual.png`).

---

## A. Diagnóstico técnico

### A.1 Estrutura do projeto

| Item | Valor |
|---|---|
| Salas | 1 (`Room1`) |
| Janela | 1280×768, `interpolate_pixels: false` (pixel art real) |
| Mundo | 80×48 tiles de 16×16 = 1280×768 |
| Câmera | **zoom 3×**, visão de 426×240 world px mostrada em 1278×720; segue o jogador |
| Tileset | `spr_tiles` 256×256, grade 16×16, **105 cores** |
| Sprites | 47 (4 com problema, ver A.6) |
| Fontes | Silkscreen 16 e Silkscreen 10 (pixel fonts) |
| Sons | 103 |
| Scripts / objetos | 16 / 7 |

### A.2 O mundo (praça)

- **Chão:** 6 letras (`#` pedra, `,` grama, `.` terra, `r` rua, `o` anel, `c` tapete). 3840 tiles: 46% grama, 33% pedra, 19% rua, 2% anel.
- **Tiles usados:** 11 dos 16 da primeira linha (índices 0,1,2,3,4,5,7,8,9,13,14).
- **Props:** 12 tipos, todos recortes do próprio tileset — `T` árvore laranja, `P` árvore roxa, `H` casa, `X` barraca, `S` banca, `L` poste, `B` barril, `b` arbusto, `C` cerca, `N` banco, `W` poço, `F` fonte.
- **Tint por loop:** `merge_color(c_white, (160,150,230), loop*0.12)` → um **roxo-azulado** que cresce até 50%.

**Medição do mundo atual** (render por script, `preview_mundo_atual.png`):

| Métrica | Mundo atual | Referência (Tails Noir) |
|---|---|---|
| Luminância mediana | **91,1** | 31,8 – 47,2 |
| % escuro (<60) | 24% | 64 – 72% |
| % claro (>160) | 2% | 1 – 3% |
| Mapa de luz 8×8 | **74 – 107 (quase uniforme)** | 2 – 144 (extremos) |
| Cores dominantes | `(80,79,102)` azul-cinza, `(106,90,73)` marrom | marrons quentes + quase-preto |

**Diagnóstico:** o mundo é **plano**. A luz não tem fonte: a variância entre o ponto mais escuro e o mais claro do mapa é de ~33, contra ~140 na referência. É um campo de grama/pedra igualmente iluminado, não uma praça à noite.

### A.3 A casa

- Cena **desenhada por código** (formas + matrizes), 800×440, 3 cômodos (sala, cozinha, corredor).
- Paleta: 24 cores. As mais claras: `chalk (241,239,226)`, `pale (217,227,184)`, `luz (255,198,96)`. As mais escuras: `sombra (10,11,9)`, `ink (26,28,25)`.
- **Medição:** luminância mediana **139,7**; 15% de pixels claros; 32% escuros.

**Diagnóstico:** a casa é o dobro da claridade do mundo e **~3× a referência**. A luz é difusa (a luminária "aclara" tudo, sem sombra dura). É o mesmo problema do mundo, com mais detalhe.

### A.4 Personagens e retratos

| Sprite | Tamanho | Cores | Luminância |
|---|---|---|---|
| `spr_lazaros_*` | 16×32 | 9–13 | 63 – 74 |
| `spr_joao_*` | 16×32 | 9–13 | 63 – 74 |
| `spr_nina_*` | 16×32 | 10–14 | 94 – 113 |
| `spr_ritinha_*` | 16×32 | 13–17 | 113 – 123 |
| `spr_port_*` (8) | 80×80 | **2.378 – 3.634** | 80 – 119 |

**Achado crítico:** `spr_lazaros_*` e `spr_joao_*` são **idênticos** — mesmo número de pixels opacos e mesma paleta. **O protagonista não tem sprite próprio.**

**Achado 2:** os retratos (80×80, milhares de cores, anti-aliasing) estão em **escala de cores incompatível** com os personagens (16×32, 9–17 cores). São dois estilos convivendo.

### A.5 Interface

- **157 cores distintas** em `make_color_rgb` nos scripts de UI. Dominantes: `(217,227,184)` verde-pálido, `(217,119,47)` laranja, `(26,28,25)` tinta, `(225,181,152)` couro.
- A delegacia (`scr_station`) usa uma paleta **fria** `(30,38,74)`, `(38,56,102)`, `(62,84,134)`; a casa usa **quente**; o menu/mural usam madeiras. São três climas de cor diferentes.
- O `spr_pista` (64×64, silhueta preta opaca) é usado como **marcador de pista** — exatamente o "marcador artificial" que a diretriz pediu para evitar.

### A.6 Recursos com problema (nenhum será deletado)

| Recurso | Problema |
|---|---|
| `Sprite21_2/3/4` | 64×64 **totalmente transparentes**, sem uso no código |
| `Sprite1_1` | 1278×720, 32 cores, **não referenciado** em lugar nenhum |
| `spr_pista` | marcador de pista não-diegetético (silhueta preta) |
| `spr_tiles` | 105 cores para 16 tiles → paleta inchada e pouco controlada |
| `spr_lazaros_*` | é o sprite do João |

---

## B. Proposta visual concreta (priorizada)

### Prioridade 1 — Mundo (praça e rua)

**Problema:** mundo plano, sem fonte de luz, 24% escuro.
**Objetivo:** mediana de luminância entre **40 e 55**; um terço escuro; luz vinda de poucos pontos.

1. **Grade noturno.** Um multiplicador por tile: o mundo desce para ~40% do brilho atual, com um tint **âmbar frio** `(196,160,120)` em vez do roxo atual. Justificativa: os prints têm mediana 32–47 e luz quente.
2. **O tint de loop muda de cor.** Hoje é roxo `(160,150,230)`. Proposta: loop 1 âmbar `(216,164,84)`, loop 2 vermelho `(190,80,60)`, loop 3 quase preto azulado `(60,60,80)`. Justificativa: o roxo não existe na paleta do jogo; âmbar/vermelho são.
3. **Postes (`L`) viram fontes de luz.** Um cone de luz quente no chão (triângulo com alpha) + halo de 24 px. Só existe luz onde há poste. Justificativa: a referência tem luz assimétrica e com dono.
4. **Poças e reflexo.** Nos tiles `r` e `#`, uma versão alongada e mais clara do cone, com 2–3 pixels de brilho. Justificativa: "superfícies molhadas e reflexos sutis".
5. **Casas (`H`) com janelas acesas.** 2–3 janelas de 2×2 px em âmbar, por casa. Justificativa: profundidade e "lugar habitado".
6. **Chuva fina + névoa baixa.** 60 gotas de 1 px por quadro, levemente inclinadas; 2–3 faixas semitransparentes ao nível do chão.
7. **Detalhe investigável no chão.** Marcas, um papel, um objeto fora do lugar — desenhados por código, sem marcador.

**O que NÃO muda:** o mapa 80×48, os `prop_defs`, os tiles 16×16, a resolução. Só cor, luz e overlays.

### Prioridade 2 — Casa (sala, cozinha, corredor)

**Problema:** 139,7 de mediana, luz difusa.
**Objetivo:** mediana entre **55 e 75**, com a luminária como única fonte quente.

1. **Luminária como fonte única.** Um círculo de luz no tapete/mesa de centro; o resto da sala cai em sombra (multiplicador radial, não uniforme).
2. **Janela fria.** Luar `(120,150,190)` a 15% — o único contraste frio, e é o que faz a luz quente parecer quente.
3. **Facho no corpo.** O contorno de giz e o corpo ficam dentro de um facho; é para onde o olho vai primeiro.
4. **Piso mais escuro que a parede.** Nos prints, a base é sempre mais escura que o topo.
5. **Densidade de detalhe.** Subir a contagem de elementos examináveis e irregulares (tábua solta, azulejo faltando, papel descascado, mancha).
6. **Variação de loop mais perceptível.** Pequenos detalhes que mudam (a cadeira, a xícara, a fotografia, a mancha) — alguns já existem; faltam mais e mais visíveis.

### Prioridade 3 — Interface

1. **Unificar a paleta:** 157 cores → ~24, Derivadas de `(217,227,184)`, `(217,119,47)`, `(26,28,25)`, `(225,181,152)`, `(54,36,46)`.
2. **Diálogo:** fundo quase preto (não marrom-claro), letra cor de osso, moldura de 1 px âmbar, retrato com luz lateral.
3. **Caderno:** papel envelhecido escuro `(196,180,150)`, manchas, aba com sombra própria.
4. **Mural:** parede escura, papéis com sombra projetada, fios com espessura variável.
5. **Menu:** fundo quase preto com um único facho; título com letterspacing; sem caixas padronizadas.

### Prioridade 4 — Personagens e retratos

1. **Lazaros precisa de sprite próprio.** Hoje é o João. Proposta: 16×32, paleta âmbar (casaco escuro, chapéu, olho claro), 9–13 cores.
2. **Retratos:** decidir o estilo. Opção A: manter o painterly (milhares de cores). Opção B: retratar em pixel art 80×80 com paleta limitada, coerente com os personagens.

---

## C. Especificação de assets a redesenhar

**Regra:** nada é substituído já. Esta é a lista do que **precisa** mudar, para você produzir ou aprovar.

| # | Asset | O quê | Por quê | Prioridade |
|---|---|---|---|---|
| C1 | `spr_lazaros_*` (4) | sprite próprio 16×32, paleta âmbar | hoje é o João | **alta** |
| C2 | `spr_tiles` — tiles de chão | paleta noturna; tile de "rua molhada" com reflexo | o chão cobre 100% do mapa | **alta** |
| C3 | `spr_tiles` — postes (`L`) | poste com luz (halo próprio) | fonte de luz do mundo | **alta** |
| C4 | `spr_tiles` — casas (`H`) | janelas acesas | profundidade | média |
| C5 | `spr_pista` | substituir o marcador por algo diegeticamente aceitável (ou remover) | diretriz anti-marcador | média |
| C6 | `spr_port_*` (8) | decidir: manter painterly ou pixel art | coerência de estilo | baixa |
| C7 | `Sprite1_1`, `Sprite21_2/3/4` | decidir: reaproveitar ou deixar parados | recursos mortos | baixa |

**O que NÃO precisa mudar:** o tileset em si (16×16, 256×256), os `prop_defs`, o mapa, os personagens além do Lazaros, as fontes, a resolução.

---

## D. Decisões que preciso de você

1. **Prioridade 1 é o mundo?** (ela muda mais coisa e é o que se vê mais).
2. **Lazeros com sprite próprio:** autoriza a spec (C1)? É o achado mais importante da auditoria.
3. **Retratos:** mantemos o estilo painterly ou vamos para pixel art? (C6)
4. **Granulado/dither e letterbox:** quer já na Fase 1, ou depois?
5. **Quer que eu prepare a spec de arte nova** (tileset de noite + sprite do Lazaros) para você produzir no editor?

---

## E. Próximo passo

Com as respostas, começo pela **Fase 1** (mundo): grade noturno + luz nos postes + poças, tudo por código, sem tocar nos assets. Cada fase termina com preview renderizado e validação estática, como nas fases anteriores.
