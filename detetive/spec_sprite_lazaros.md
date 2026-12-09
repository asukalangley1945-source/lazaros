# Especificação — Sprite do Lazaros (`spr_lazaros_*`)

**Data:** 2026-12-08
**Estado:** especificação de produção dos sprites de exploração em quatro direções.
**Hoje:** `spr_lazaros_down/up/left/right` são **idênticos aos do João** (mesmo número de pixels e mesma paleta). Esta spec define o sprite próprio.

**Atualização:** a casa, a delegacia e a perseguição agora usam `spr_lazaros_lateral_body` e `spr_lazaros_pijama_lateral_body` (18×21, dois quadros), gerados por `arte/gerador/gerar_sprites_laterais_lazaros.py`. São sprites de torso lateral com braços e mãos definidos na arte; as pernas e as direções de perfil espelhadas continuam sendo desenhadas pelo jogo. Isso não substitui esta especificação dos sprites de exploração em quatro direções.

---

## 1. O problema a resolver

O Lazaros precisa ser **reconhecível em 16×32**, a 3× de zoom, contra um chão escuro. Hoje ele é um homem laranja qualquer. A identidade visual dele deve dizer: **detetive, noite, chuva, melancolia** — sem cair em "carteiro de anime" nem em "boneco genérico".

Referências de clima (não de forma): o detetive do Tails Noir — **silhueta de chapéu e sobretudo**, luz vinda de um lado, resto em sombra.

---

## 2. Silhueta e proporções (16×32)

```
linhas  0– 5   chapéu (fedora): aba 12 px, copa 8 px
linhas  6–11   rosto: 8 px de largura, 1 olho de 1 px de cada lado
linhas 12–14   ombros / colarinho: 14 px (o ponto mais largo do corpo)
linhas 15–25   sobretudo: 12–14 px, abrindo levemente até 14
linhas 26–31   pernas e botas: 10 px, 2 px de abertura
```

**Regras:**
- O ponto mais largo é o **ombro (14 px)**, não o chapéu (12 px) — o chapêu não pode ser maior que os ombros, senão parece um cogumelo.
- A silhueta tem **três massas**: chapéu, ombros, saia do casaco. Se as três forem visíveis a 16 px, o boneco funciona.
- **Nada de cauda, capa esvoaçante ou braços para fora** — a 16 px vira borrão.

---

## 3. Paleta (10 cores)

| Nome | RGB | Uso |
|---|---|---|
| `contorno` | (10, 11, 9) | contorno de tudo |
| `chap_0` | (34, 34, 38) | chapéu escuro |
| `chap_1` | (52, 52, 58) | chapéu claro (topo) |
| `chap_fita` | (217, 119, 47) | a fita do chapéu — **o acento âmbar** |
| `rosto_0` | (150, 108, 72) | rosto em sombra |
| `rosto_1` | (196, 146, 108) | rosto iluminado |
| `casaco_0` | (28, 30, 36) | sobretudo em sombra |
| `casaco_1` | (44, 48, 56) | sobretudo |
| `casaco_2` | (66, 72, 84) | sobretudo iluminado (o lado da luz) |
| `botas` | (18, 18, 20) | botas e pernas |

**Regra de luz:** o **lado esquerdo** é sempre `casaco_2`/`rosto_1` (a luz da rua vem da esquerda, como nos prints); o direito é `casaco_0`/`rosto_0`. Isso amarra o personagem à cena.

---

## 4. Modelo — `spr_lazaros_down` (frente)

Mapa de caracteres (16×32). Letras = cores da tabela; `.` = transparente.

```
..................
...cccccccccc.....
..cchhhhhhhcc.....
..chhhhhhhhhc.....
..chhffffhhhc.....
..cchhhhhhhcc.....
...cccccccccc.....
...rrrrrrrrr......
...rrrroorrr......   <- rosto: 1 px de olho (contorno) em cada lado
....rrroorrr.......
....rrrrrrrr.......
...cccccccccc......
..cccccccccccc.....
.casccccccccccca...
.casccaaaaaaaa...    <- colarinho: a aba do casaco abre
.cassccaaaaacc....
.cassccccccca....
..accccccccca....
..accccccccca....
..accccccccca....
..accccccccca....
...ccccccccc......
....bbbbbb....     <- pernas
....bb..bb....
....bb..bb....
....bb..bb....
....bb..bb....
...bbb..bbb...
...bbb..bbb...
....bb..bb....
..................
```

**O que importa aqui:**
- A **fita âmbar** (`f`) é o único ponto quente do boneco: é o que o olho acha primeiro.
- O rosto tem **1 px de olho**, não dois — a 16 px, dois olhos viram duas manchas.
- O casaco abre em `a` (contorno) na altura do colarinho, mostrando a gola.

---

## 5. As quatro direções

| Sprite | Diferença |
|---|---|
| `_down` | como o modelo acima |
| `_up` | sem rosto; a **aba do chapéu** ocupa as linhas 6–9 (vende-se de costas); o casaco abre atrás com 2 pregas (`casaco_0`) |
| `_left` | silhueta de perfil: o chapéu projeta 2 px para a esquerda; o casaco tem 1 prega; **1 perna à frente** |
| `_right` | espelho de `_left` |

**Animação:** 2 quadros por direção (perna esquerda / perna direita). O quadro 2 só muda as linhas 26–31. Hoje os sprites têm 1 quadro; o `obj_player` faz `image_index` — conferir se vale a pena o 2º quadro.

---

## 6. Variações de iluminação

O `scr_luz` já aplica `global.actor_tint` por cima. Além disso, o sprite deve ter **duas versões de luz** para os momentos-chave:

| Versão | Quando | Como |
|---|---|---|
| normal | exploração | a paleta da §3 |
| `luar` | dentro de um cone de luz de poste | 1 px extra de `casaco_2` no lado esquerdo + `rosto_1` em 2 px |
| `silhueta` | de costas para uma janela acesa | casaco quase todo `casaco_0`, só o contorno `contorno` + 1 px de `luar_1` |

**Implementação:** não é obrigatório ter 3 sprites por direção. O `actor_tint` já resolve 80%. A versão `silhueta` pode ser feita por código (`actor_tint` mais escuro) se precisar.

---

## 7. Expressões

A 16×32 **não cabe expressão**. As expressões ficam no **retrato 80×80** (`spr_port_lazaros`, que hoje não existe). O spec do retrato:

- Mesma paleta da §3, mais 4 tons de pele.
- Chapéu com a aba baixa, sombreando os olhos (é o que dá o ar melancólico).
- Olhos: **duas faixas de 2 px**, não brancos — em pixel art de poucas cores, olho branco vira "surpreso".
- Boca: 1 px, reta ou em linha descida 2 px.
- **Expressões pedidas:** `neutro`, `cansado`, `desconfiado`, `determinado`. Quatro quadros de 80×80, como os outros retratos (`spr_port_*`).
- Luz: **esquerda quente (`lamp_1`), direita fria (`luar_0`)** — coerente com o mundo.

---

## 8. Como validar

1. **Teste de silhueta:** pintar o sprite de preto puro e colar num fundo escuro. Se ainda der para distinguir chapéu/ombros/casaco, a silhueta funciona.
2. **Teste de tamanho:** o sprite a 1× (16×32) e a 3× (48×96). Tem que ler nos dois.
3. **Teste de cena:** colar o sprite no preview do mundo (`preview_mundo_noite.png`) e ver se ele some. Se sumir, clarear `casaco_1` em 1 tom.
4. **Teste de coerência:** o Lazaros não pode ter mais cores que os outros moradores (9–17).

---

## 9. Entrega

- `spr_lazaros_down`, `_up`, `_left`, `_right` — 16×32, 1 ou 2 quadros, paleta da §3.
- `spr_port_lazaros` — 80×80, 4 quadros (neutro, cansado, desconfiado, determinado).
- Registro no `.yyp` via `arte/gerador/montar_sprites_npc.py` / `montar_sprites_port.py`.
