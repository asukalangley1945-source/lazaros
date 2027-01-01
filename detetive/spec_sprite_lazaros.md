# Direção visual — Lazaros

Esta especificação descreve os assets atuais e substitui a proposta histórica
de chapéu fedora e sobretudo. Não alterar a identidade narrativa estabelecida.

## Exploração

- `spr_lazaros_down/up/left/right`: 16x32, quatro quadros por direção,
  origem inferior central (8,32), 8 quadros/s.
- Manter cabelo cobre, roupa escura e silhueta humana coerente com a escala
  dos moradores. Usar textura e desgaste discretos, luz e sombras âmbar
  integradas ao cenário. Não adicionar chapéu, capa ou clichês noir.
- A animação de caminhada conserva os quatro quadros e o posicionamento dos
  pés; não inventar idle ou movimentos sem função.

## Cenas laterais

- `spr_lazaros_lateral_body` e `spr_lazaros_pijama_lateral_body`: torsos
  18x21 de dois quadros. O jogo anima as pernas separadamente; preservar
  dimensões, alinhamento e convenções existentes.

## Retrato

- `spr_port_lazaros`: quadros 80x80, origem 0; identidade, enquadramento,
  iluminação e fundo coerentes com os demais retratos.
- Índices 0-5 mantêm a ordem compartilhada: neutro, feliz, assustado, triste,
  surpreso e raiva. Índices 6-8 são desconfiada, preocupada e irritada.
- Expressões sutis e reconhecíveis; evitar olhos exagerados, simetria
  artificial, caricatura e alteração da identidade facial.

## Geração e validação

Na raiz do repositório:

```sh
python3 arte/gerador/gerar_personagens.py
python3 arte/gerador/montar_sprites_npc.py
python3 arte/gerador/gerar_retratos.py
python3 arte/gerador/montar_sprites_port.py
```

Esses geradores atualizam as fontes em `arte/personagens/` e `arte/retratos/`,
os sprites GameMaker e os registros em `detetive.yyp`. Compare as folhas
geradas em escala nativa e ampliadas; valide dimensões, origens, quadros e
referências. A validação do projeto não substitui teste no GameMaker IDE ou
runtime.
