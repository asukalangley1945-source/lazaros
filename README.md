# Lazaros

Lazaros é um jogo narrativo de investigação em pixel art com estética noir,
desenvolvido em GameMaker Language (GML). Combina exploração em perspectiva 3/4
com cenas laterais desenhadas por código. A abertura acompanha o detetive ao
acordar em casa e caminhar pela vizinhança até a delegacia; depois, o jogador
explora a praça e a casa ligada ao caso, conversa com moradores e conecta
evidências para formar teorias.

## Premissa

Um detetive investiga um assassinato ligado a sinais de viagem no tempo. A cada
final de dia, o mundo volta ao início do ciclo, mas a memória de Lazaros permanece:
o caderno, as pistas encontradas, as relações propostas, a confiança dos personagens
e a linha do tempo não são apagados. Assim, o jogador compara como a cidade era
antes com o que ela diz agora, separando depoimentos que mudaram de evidências
físicas que também mudaram.

O jogo não entrega a solução diretamente: o jogador escolhe relações no mural,
apresenta provas a NPCs e precisa reunir a quantidade declarada de evidências
confirmadas antes de acusar.

## O que existe no projeto

- **Exploração em pixel art:** mapa de 80 × 48 tiles, tiles de 16 × 16, câmera
  ampliada em 3× e personagens controlados em vista 3/4.
- **Prólogo jogável:** despertar no quarto, explorar banheiro, cozinha, corredor
  e sala, interagir com objetos da rotina e caminhar pela rua até a delegacia.
  Atividades como preparar café, lavar o rosto e ler correspondência são
  opcionais; a saída não depende delas.
- **Investigação manual:** entrada na casa por transição animada, cena de
  investigação em múltiplos cômodos, objetos clicáveis e vista de perto com
  detalhes a serem encontrados.
- **Dois momentos investigativos:** o Caso 1, na cena original, e o Caso 2,
  depois da perseguição, em que a sala foi reescrita.
- **Loop temporal:** o estado do mundo é resetado ao novo ciclo, enquanto
  evidências, caderno, mural, confiança, histórico e proposições são conservados.
- **Caderno e mural:** anotações, papeis arrastáveis, tipos de relação,
  contraposição de versões, linha do tempo e placar de dedução.
- **Dedução:** o jogador propõe relações entre evidências; o jogo responde
  `CONFIRMA`, `CONTRADIZ` ou `INCONCLUSIVO` a partir das regras do próprio caso,
  sem revelar a resposta correta.
- **Interrogatório:** apresentação de evidências a NPCs, respostas condicionadas
  por confiança e registros no caderno.
- **Delegacia e perseguição:** introdução, retorno à delegacia em loops novos e
  sequência de perseguição ao fechar o primeiro caso.
- **Save/continuar:** gravação em JSON do estado de memória, loop, contadores e
  mundo atual, além de salvamento automático ao fim do dia e manual com F9.
  O prólogo também salva a cena, a posição e as atividades concluídas.
- **Áudio e interface:** sons próprios, caixas de diálogo com retratos e
  expressões, menu, fontes pixeladas e efeitos visuais por código.
- **Suporte visual atual:** `scr_luz` já fornece tint por loop e opções de
  granulado e barras cinematográficas; os elementos visuais, a interface e a
  câmera usam recursos já presentes no projeto.

## Controles

| Controle | Ação |
|---|---|
| `WASD` ou setas | Andar; na casa lateral, `W/S` também levam ao fundo e à frente |
| `E` | Examinar, interagir, falar ou entrar |
| `Tab` | Abrir/fechar o caderno |
| `M` | Abrir/fechar o mural de investigação |
| `Q` | Apresentar evidência durante uma conversa |
| `T` | Abrir a tela de teoria/acusar |
| `L` | Alternar modos no mural |
| `Mouse` | Examinar a cena e usar interfaces |
| `F9` | Salvar |
| `F2` | Ativar/desativar granulado |
| `F3` | Ativar/desativar barras cinematográficas |
| `Esc` | Voltar ou fechar |

## Tecnologias e como abrir

- **GameMaker Studio / GameMaker IDE:** projeto principal em
  `detetive/detetive/detetive.yyp`.
- **Linguagem:** GML.
- **Formato:** desktop 1280 × 768, com GUI de 1278 × 720 e pixel art sem
  interpolação.
- **Recursos:** sprites, retratos, tilesets, fontes, sons e uma sala já registrados
  no projeto.
- O arquivo do projeto foi criado para **GameMaker 2026.1.1.34**. Abra a IDE,
  escolha `Open` e selecione `detetive/detetive/detetive.yyp`; execute a
  configuração padrão para testar.
- Os scripts em Python dentro de `arte/gerador/` são ferramentas auxiliares para
  regenerar recursos visuais e sonoros. Eles não são o código de execução do jogo.

## Organização das pastas

```text
README.md                 visão geral do repositório
detetive/                 documentos de design, planejamento e projeto de jogo
├── detetive/             projeto principal do GameMaker
│   ├── detetive.yyp      arquivo a abrir na IDE
│   ├── objects/          controladores e entidades da cena
│   ├── scripts/          sistemas em GML
│   ├── rooms/            sala principal Room1
│   ├── sprites/          personagens, retratos, pistas e tiles
│   ├── tilesets/         definição do tileset
│   ├── fonts/            fontes Silkscreen
│   ├── sounds/           efeitos sonoros
│   └── options/          configurações por plataforma
├── planejamento_sistemas.md
├── expansao_design.md
├── direcao_de_arte.md
└── direcao_de_arte_fase0.md
arte/                     fontes, retratos, tiles, fotos e geradores auxiliares
```

## Implementado versus proposta

Os sistemas listados em **O que existe no projeto** são implementações presentes
nos scripts e objetos do repositório. Em particular, os sistemas de loop por
camadas, evidências, dedução, mural, interrogatório, linha do tempo, save e
investigação estão referenciados por código GML.

A abertura na casa está implementada em `scr_casa`: cenas laterais desenhadas
por código, comentários contextuais, sons ambientes, interações opcionais e um
percurso até a delegacia. O save pode retomar o prólogo sem reiniciar as
atividades registradas. Essa abertura já chama o fluxo existente da delegacia;
não é uma cena isolada nem substitui a investigação.

Os arquivos `detetive/planejamento_sistemas.md` e
`detetive/expansao_design.md` são documentos de planejamento: descrevem fases
futuras e mecânicas que ainda não são garantidas apenas por aparecerem ali.
`detetive/direcao_de_arte.md` e `detetive/direcao_de_arte_fase0.md` registram
diagnósticos e propostas visuais; as ideias de nova iluminação, chuva, névoa,
redesenho amplo de personagens/tiles e mudanças de paleta não devem ser
entendidas como recursos já concluídos. Também não alteram os arquivos de
recursos do GameMaker.