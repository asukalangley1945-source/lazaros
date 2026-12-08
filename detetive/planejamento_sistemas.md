================================================================================
PLANEJAMENTO DOS NOVOS SISTEMAS — PROJETO LAZAROS
================================================================================
Data: 2026-12-08
Branch: arena/32e1cabb-lazaros
Base: commit 03f0927 (main)

Este documento e o plano (Prompt 2). Nao e um relatorio de implementacao: o que
esta aqui ainda nao existe no codigo. A ordem de implementacao segue o relatorio
do Prompt 1:

  F1 fundacao de dados -> F2 deducao -> F3 mural -> F4 interrogatorio ->
  F5 timeline -> F6 integracao do loop -> F7 save/continuar

Regras transversais (valem para todas as fases):
- Nao mexer em rooms/Room1/Room1.yy, options/, sprites/, tilesets/.
- detetive.yyp so por gerador (arte/gerador/montar_scripts_yy.py).
- Preservar a paleta noir: (26,28,25) tinta, (217,119,47) laranja,
  (217,227,184) creme, (241,239,226) giz, (127,146,114) salvia,
  (70,70,122) ardosia, (58,46,38) madeira.
- Preservar as fontes fnt_jogo (16px) e fnt_jogo_peq (10px).
- Reusar as etiquetas {emo:*-} e os retratos spr_port_<id>.
- Relacoes declaradas nos dados (global.ev_rules), nunca por palavra-chave.
- O jogo nao entrega a solucao.
- Documentar limitacoes; nao declarar concluido o que esta parcial.

--------------------------------------------------------------------------------
F1 — FUNDACAO DE DADOS (CAMADAS DE ESTADO)
--------------------------------------------------------------------------------

FINALIDADE
  Corrigir os problemas P5 (loop 2+ sem conclusao) e P6 (reset de loop
  inconsistente) separando o estado em tres camadas de ciclo de vida diferente.

  MUNDO     o que a cidade E agora. Zera a cada loop.
  MEMORIA   o que Lazaros SABE. Nunca zera.
  PERMANENTE transicao de ato. Nunca zera.

FUNCIONAMENTO
  O mundo mora em global.evidence_data (mundo atual) e global.evidence_prev
  (mundo do loop anterior). A memoria mora em global.ev / ev_order / ev_links /
  ev_log / ev_trust / tl / notebook. O permanente em chase_done /
  station_returned / scarf_found.

  lp_init()        cria global.L (controle) e as listas de camadas.
  lp_monta_mundo() preenche evidence_data com o texto que a cidade diz NESTE
                   loop (casa: int_clues.text ou c2_texts; moradores:
                   npc_talk_data(id, loop).summary). O mundo existe antes do
                   jogador examinar.
  lp_reset_mundo() copia evidence_data -> evidence_prev, limpa evidence_data e
                   zera os contadores do mundo.
  lp_novo()        detecta contradicoes, reseta o mundo, monta o mundo novo,
                   sobe dia/loop/hora, aplica o tint e escreve o recado.
  lp_ja_anotado()  verdadeiro se o texto ja esta no caderno (evita anotar duas
                   vezes quando o mundo recomeca e a memoria continua).

ESTRUTURAS
  global.L = { n, historico: [ {n, tint} ], claroes: 0 }
  global.lp_mundo     = [evidence_data, evidence_prev, int_found, c2_found,
                         clues_found, c2_count, int_talked, case1_done,
                         case2_done, world_tint, hora, dia]
  global.lp_memoria   = [ev, ev_order, ev_links, ev_log, ev_trust, tl, notebook,
                         ev_props, mu_pos]
  global.lp_permanente= [chase_done, station_returned, scarf_found]

ARQUIVOS
  novo      scripts/scr_loop/scr_loop.gml (+ .yy por montar_scripts_yy.py)
  modifica  objects/obj_clock/Create_0.gml   (lp_init + lp_monta_mundo)
            objects/obj_clock/Step_0.gml     (lp_novo no fim do dia)
            scripts/scr_interior/scr_interior.gml (lp_ja_anotado)
            objects/obj_npc/Create_0.gml     (lp_ja_anotado)
  reutiliza scripts/scr_evidence (ev_contradicoes), obj_background (set_loop)

INTEGRACAO
  obj_clock/Create: lp_init() antes de ev_init(); lp_monta_mundo() ao final.
  obj_clock/Step:   no bloco de fim de dia, lp_novo() substitui o reset atual.
  A funcao ev_contradicoes() (scr_evidence) ja itera as chaves de
  evidence_data e compara com evidence_prev: com o mundo pre-montado, ela
  continua correta sem mudar uma linha.

TESTES
  1. Estatico: lp_reset_mundo zera exatamente a camada mundo e nao toca na
     memoria.
  2. Funcional: no loop 1, caderno e mural continuam com o conteudo do loop 0,
     clues_found volta a 0, e o Caso 2 pode ser concluido de novo.
  3. Funcional: o mural ja abre no loop 1 mostrando as contradicoes entre os
     dois mundos.
  4. Funcional: anotar a mesma pista em dois loops nao duplica a pagina.

--------------------------------------------------------------------------------
F2 — DEDUCAO DE EVIDENCIAS
--------------------------------------------------------------------------------

FINALIDADE
  O jogador deduz relacoes entre duas evidencias e o jogo confirma, contradiz
  ou diz que e inconclusivo — sempre a partir de global.ev_rules.

FUNCIONAMENTO
  dd_propor(a, b, tipo):
    EMBARALHADO  nenhuma regra entre a e b          -> "INCONCLUSIVO"
    CONFIRMADA   regra existe e o tipo coincide      -> som, soma no placar
    CONTRADITA   regra existe e o tipo difere        -> NAO revela a relacao certa
  dd_cadeia(id)    caminha pelas proposicoes confirmadas a partir de id.
  dd_veredito()    { confirmadas, contraditas, anomalias, contradicoes }.
  dd_acusar(s)     exige limiar (min_provas) declarado nos dados.

ESTRUTURAS
  global.ev_props = [ { a, b, tipo, estado, loop } ]
  estado em EMBARALHADO, CONFIRMADA, CONTRADITA

ARQUIVOS
  novo      scripts/scr_deduction/scr_deduction.gml (+ .yy)
  modifica  scripts/scr_evidence/scr_evidence.gml (expoe ev_tipo_declarado)
            objects/obj_theory/Step_0.gml e Draw_64.gml (usa dd_veredito; P4)

TESTES
  corpo+relogio TEMPORAL -> CONFIRMADA
  corpo+relogio CONTRADIZ -> CONTRADITA (sem revelar a certa)
  corpo+nina -> EMBARALHADO
  fio -> cachecol -> cadeia de 1 salto
  acusar sem limiar -> "PROVA INSUFICIENTE"

--------------------------------------------------------------------------------
F3 — MURAL (INVESTIGATION BOARD)
--------------------------------------------------------------------------------

FINALIDADE
  Mural completo: papeis arrastaveis, tipo de relacao escolhido pelo jogador,
  cadeia de deducao visivel, contradicoes por loop e placar.

FUNCIONAMENTO
  mu_modo 0 normal / 1 ligar / 2 deduzir (tecla L alterna).
  Seletor de tipo (6 botoes ou tecla R) vale para o proximo ligar.
  Papeis com posicao livre (global.mu_pos) e arrastar com o botao esquerdo.
  dd_cadeia desenhada em salvia; RELACIONA em laranja; CONTRADIZ em vermelho.
  Corrige P1: toda atribuicao de global.mu_msg seta global.mu_msg_t = 180.

ARQUIVOS
  modifica scripts/scr_mural/scr_mural.gml (mantem mural_init/open/close/step/draw)
  reutiliza scr_evidence, scr_deduction, scr_timeline, scr_dialog

TESTES
  arrastar e soltar um papel; ligar com tipo errado -> CONTRADITA + recado;
  ligar com tipo certo -> cadeia; recados aparecem (P1).

--------------------------------------------------------------------------------
F4 — INTERROGATORIO
--------------------------------------------------------------------------------

FINALIDADE
  Apresentar evidencia a um NPC, ver contradicao automatica e desbloquear
  dialogos por confianca.

FUNCIONAMENTO
  npc_ev_data ganha { contradiz, requer_conf }.
  contradiz     a evidencia contradiz o depoimento do NPC neste loop.
  requer_conf   a resposta so aparece se ev_trust(npc) >= requer_conf.
  interrog_open sem evidencias emite global.msg (P14).
  interrog_hit() local substitui interior_hit() (P10).

ARQUIVOS
  modifica scripts/scr_interrogate/scr_interrogate.gml,
            scripts/scr_dialog/scr_dialog.gml,
            objects/obj_npc/Create_0.gml
  reutiliza ev_trust/ev_confia, ev_log, global.notebook, spr_port_<id>, {emo:*}

TESTES
  relogio ao Pedro -> confiança sobe; nina ao Seu Ze -> contradição;
  requer_conf alto com confianca baixa -> fala bloqueada.

--------------------------------------------------------------------------------
F5 — LINHA DO TEMPO
--------------------------------------------------------------------------------

FINALIDADE
  Tempo com 7 campos: horario, local, personagem, evidencia, origem, loop e
  confiabilidade.

FUNCIONAMENTO
  tl_add ganha _local; ordenacao so quando o conjunto muda (tl_dirty);
  tl_filtra(person, local, loop); aba do mural agrupa por loop e mostra local.

ESTRUTURAS
  { id, hora, desc, origem, person, ev, conf, loop, fixo, local }
  origem em depoimento, exame, comparacao, deducao
  conf   -> tl_conf(): suposicao, duvidosa, provavel, certa

ARQUIVOS
  modifica scripts/scr_timeline/scr_timeline.gml
  reutiliza scr_mural, scr_evidence

TESTES
  tl_seed cria 5; examinar adiciona 1; filtro por personagem e loop;
  eventos sem horario ficam no fim; aba mostra loop e local.

--------------------------------------------------------------------------------
F6 — INTEGRACAO DOS LOOPS
--------------------------------------------------------------------------------

FINALIDADE
  Amarrar as camadas (F1) com os sistemas (F2-F5) e corrigir P5, P6 e P16.

FUNCIONAMENTO
  lp_novo() executa snapshot -> reset -> monta mundo -> tint -> recado.
  lp_diff() separa depoimento (chave = id de NPC) de evidencia fisica.
  case1_done/case2_done passam para a camada mundo.
  Texto final do Caso 2 ganha variante por loop.

ARQUIVOS
  novo      scripts/scr_loop/scr_loop.gml
  modifica  objects/obj_clock/Create_0.gml, objects/obj_clock/Step_0.gml,
            scripts/scr_evidence/scr_evidence.gml,
            scripts/scr_timeline/scr_timeline.gml,
            scripts/scr_notebook/scr_notebook.gml

TESTES
  loop 1 mantem memoria e zera o mundo; contradicao aparece no mural com o
  loop de origem; depoimento nao e tratado como evidencia fisica; loop 2 sem
  estado duplicado.

--------------------------------------------------------------------------------
F7 — SAVE / CONTINUAR
--------------------------------------------------------------------------------

FINALIDADE
  Opcao "Continuar" no menu, sem perda de progresso.

FUNCIONAMENTO
  sv_gravar() / sv_carregar() / sv_existe().
  Serializa MEM + L + contadores em working_directory.
  O menu so habilita "Continuar" se sv_existe().
  Pontos de gravacao: ao abrir o menu, no fim do dia, ao fechar um caso.

ARQUIVOS
  novo      scripts/scr_save/scr_save.gml (+ .yy)
  modifica  scripts/scr_menu/scr_menu.gml,
            objects/obj_clock/Create_0.gml, objects/obj_clock/Step_0.gml

RISCO
  E a fase mais arriscada (serializacao de structs com chaves dinamicas). Fica
  por ultimo e pode ser cortada sem afetar F1-F6.

--------------------------------------------------------------------------------
ORDEM DE IMPLEMENTACAO E CRITERIOS DE ACEITE
--------------------------------------------------------------------------------
F1  scr_loop + reset por camada   loop 1 mantem memoria, zera mundo,
                                  case2_done nao bloqueia
F2  scr_deduction + veredito      propor/confirma/contradiz sem revelar
F3  mural completo                arrastar, tipo, cadeia, recados (P1)
F4  contradicao e bloqueio        contradiz e requer_conf; sem interior_hit
F5  timeline de 7 campos          filtro por pessoa/local/loop
F6  integracao                    lp_diff separa depoimento de evidencia
F7  save/continuar                gravar/carregar sem perder estado

Regras de trabalho por fase (Prompt 3): uma fase de cada vez; relatorio por
fase; sem commit/push automatico; preservar codigo e narrativa; interfaces na
identidade visual; nao declarar concluido o que esta parcial.

Riscos transversais: sem IDE no sandbox (so validacao estatica); erro de surface
aberto (P15); Agents.md proibe .yy a mao e rooms/options/sprites; fonte
Silkscreen com 227 glifos; F7 e o maior risco.

O que nao muda: rooms/Room1/Room1.yy, options/, sprites/, tilesets/, paleta,
fontes, {emo:*}, spr_port_<id> e os nomes das funcoes ja usadas pelos objetos.
================================================================================
FIM DO PLANEJAMENTO
================================================================================
