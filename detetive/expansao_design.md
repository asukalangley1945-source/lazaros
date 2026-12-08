================================================================================
EXPANSAO CRIATIVA DO PROJETO LAZAROS — DOCUMENTO DE DESIGN (FASE C)
================================================================================
Data: 2026-12-08
Branch: arena/32e1cabb-lazaros
Base: commit 03f0927 (main)
Protocolo: CREATIVE EXPANSION PROTOCOL — Fase C
Estado: DESIGN. Nenhum arquivo de codigo foi alterado nesta fase.

Este documento e a Fase C do protocolo. Ele nao e um relatorio de
implementacao: o que esta aqui ainda nao existe no codigo, exceto onde o
proprio documento diz [EXISTENTE]. A Fase D (implementacao) so comeca depois
da sua autorizacao, e uma mecanica de cada vez.

A classificacao da Fase B e mantida:

  Lote 1 (fazer primeiro): 1, 2, 4, 5, 6, 8, 10, 13, 15
  Lote 2 (depois):        3, 7, 9, 11, 12, 14
  Recriacao do Ato 3:     so depois que as camadas narrativas estiverem no jogo

--------------------------------------------------------------------------------
0. COMO LER ESTE DOCUMENTO
--------------------------------------------------------------------------------
Legenda por mecanica:

  [NOVO]     estrutura que nao existe; precisa de script/arquivo novo.
  [ESTENDE]  estrutura que existe e sera ampliada (mesmo arquivo, funcoes ou
             campos novos), sem reescrever o que funciona.
  [EXISTENTE] sistema atual, listado para mostrar o que sera reaproveitado.

Cada mecanica traz os 8 campos pedidos pelo protocolo:

  CONCEITO · COMO FUNCIONA · O QUE O JOGADOR FAZ · INTEGRACAO NARRATIVA ·
  SISTEMAS REUTILIZADOS · DIFICULDADE · RISCO · POR QUE MERECE EXISTIR

A Fase B entregou 15 mecânicas originais com esses campos e a classificacao
por impacto x relevancia x dificuldade. Aqui as 15 sao desenvolvidas, com o
mesmo nome e numero, e com o estado [NOVO]/[ESTENDE].

--------------------------------------------------------------------------------
1. PRINCIPIOS E CRITERIOS DE QUALIDADE
--------------------------------------------------------------------------------
Identidade preservada:
  - Investigacao manual, escape room: procurar pista no detalhe, sem realce de
    hotspot.
  - O jogo nao entrega a solucao.
  - Paleta noir e fontes Silkscreen (fnt_jogo / fnt_jogo_peq).
  - Reusar {emo:*}, spr_port_<id> e as relacoes declaradas nos dados
    (global.ev_rules), nunca por palavra-chave.
  - Separar estado por loop (MUNDO / MEMORIA / PERMANENTE) e nao duplicar.

Toda mecanica precisa responder a pelo menos um criterio:

  A. investigacao mais interessante
  B. aprofunda a historia
  C. desenvolve personagem
  D. loops mais significativos
  E. novas interpretacoes
  F. imersao
  G. recompensa a curiosidade

Cada mecanica da secao 5 marca os criterios que atende. Se uma mecanica nao
atender a nenhum, ela sai do plano.

Regras GML transversais (valem para a Fase D):
  - Reusar scripts/objetos; nao duplicar sistemas.
  - Separar logica, dados e apresentacao.
  - Preservar o que funciona; nao remover dialogos nem conteudo.
  - Nao substituir arquivos inteiros sem necessidade.
  - Nao inventar assets: se faltar asset, implementar a estrutura e documentar.
  - Nada de pseudocodigo como implementacao.
  - Nao mexer em rooms/Room1/, options/, sprites/, tilesets/.
  - detetive.yyp so por gerador (arte/gerador/montar_scripts_yy.py).
  - Sem commits/pushes automaticos; uma mecanica de cada vez; relatorio ao fim.

--------------------------------------------------------------------------------
2. O QUE JA EXISTE (INVENTARIO TECNICO)
--------------------------------------------------------------------------------
2.1 Sistemas [EXISTENTE]

  scr_loop (F1/F6)
    Tres camadas: MUNDO (zera a cada loop), MEMORIA (nunca zera), PERMANENTE.
    lp_init, lp_camadas, lp_e_depoimento, lp_diff, lp_diffs, lp_monta_mundo,
    lp_reset_mundo, lp_novo, lp_ja_anotado.
    global.L = { n, historico, anterior, mundo }; lp_diff() devolve
    { total, depoimentos, evidencias } e deixa global.contradiction_key.

  scr_evidence (F2)
    global.ev (id -> evidencia), ev_order, ev_links, ev_log, ev_props.
    ev_init, ev_registra, ev_achar, ev_achada, ev_nome, ev_desc, ev_lista,
    ev_total, ev_hora_txt, ev_conecta, ev_desconecta, ev_tem_conexao,
    ev_conexoes, ev_relacoes, ev_relacao_declarada, ev_contradicoes, ev_forca,
    ev_log, ev_id_do_caso, ev_define.
    19 evidencias e 16 regras (ev_define). Regras: CONFIRMA, CONTRADIZ,
    RELACIONA, INCONCLUSIVO, TEMPORAL, ANOMALIA.

  scr_deduction (F2)
    dd_propor, dd_cadeia, dd_veredito, dd_provas_do_suspeito, dd_acusar.
    global.ev_props = propostas { a, b, tipo, estado, loop }.

  scr_mural (F3/F5/F6)
    Papeis arrastaveis (global.mu_pos), 6 tipos de relacao (mu_tipos), cadeia
    dd_cadeia, contradicoes por loop (lp_diff), placar dd_veredito, aba de
    linha do tempo com 3 seletores (tl_f_person/tl_f_local/tl_f_loop).
    mural_init/open/close/recado/hit/papel_grade/garante_pos/papel/botao/
    indice/desfaz/step/tipo_botao/draw/botao_draw, mural_filtro_caixa/
    rotulo/draw/cicla.

  scr_interrogate (F4)
    interrog_init/open/close/hit/step/apresenta/draw/botao, ev_trust, ev_confia,
    contradiz, requer_conf, interrog_npc_ev, npc_ev_data.
    global.ev_trust = npc -> numero (-5 a 5).

  scr_timeline (F5)
    tl_init, tl_add, tl_seed, tl_da_evidencia, tl_lista, tl_filtra, tl_persons,
    tl_locals, tl_conf, tl_hora_txt. Evento de 7 campos: hora, local, person,
    ev, origem, loop, conf. Lista ordenada na insercao (busca binaria).

  scr_notebook
    Caderno em pixel art. global.notebook = array de textos. notebook_init/
    build/open/close/flip/step/draw/title/wrap. Paginacao e superficies proprias.

  scr_dialog
    dialog_init/start/close/step/draw/wrap/fit, dialog_limpa_emo,
    dialog_emo_linha, npc_talk_data, npc_forgot_data, npc_confront_data.
    Etiquetas {emo:*}; retratos spr_port_<id> (80x80, 6 quadros).

  scr_interior
    interior_init/enter/exit/registra/pontos/objeto_em/zoom_* /pinta_* /draw/
    step, porta_init/start/step/draw. int_clues (6), int_decor (3), int_theories
    (3), c2_texts (4), int_pontos2. Vista de perto 2,5x, pontos de prova.

  scr_chase, scr_station, scr_menu, scr_save, scr_audio, scr_world
    Perseguição (chase_*), delegacia (station_*), menu 4 opcoes (menu_*),
    save JSON (sv_*), audio (sfx, som_toca, som_toca_varios, som_passo_nome),
    mundo (world_solid, world_feet_free, world_hash).

  Objetos
    obj_clock (controlador: tempo, loops, camera, telas), obj_background
    (ground/props/solid, set_loop), obj_player (anda, E, door_hint), obj_npc
    (talk, talk_after, vigia), obj_clue, obj_prop, obj_theory (T: placar e
    acusacao).

2.2 Narrativa e personagens [EXISTENTE]

  - 8 moradores que conversam: joao, vizinha, maria, pedro, seuze, nina,
    cosme, ritinha. Mais o assassino (vigia, nao conversa) e o policial Ramos.
  - Cada morador tem uma versao por loop em npc_talk_data (loop 0 e loops >0);
    e isso que alimenta as contradicoes entre loops.
  - Caso 1: 6 pistas na casa; teoria final "alguem esta repetindo essa cena".
  - Caso 2: 4 mudancas na sala reescrita (relogio2, fio, xicara2, chao2).
  - Cachecol vermelho: visto por Nina, fio na porta, lembrado por Joao.
  - 5 eventos-semeados na timeline (20h30 a 21h10).
  - O dia acaba as 24h00 e o loop recomeça; o mundo zera, a memoria nao.

2.3 O que nao muda
  - rooms/Room1/, options/, sprites/, tilesets/.
  - Paleta, fontes, {emo:*}, spr_port_<id>, nomes de funcao ja usados.
  - O conteudo do Caso 1 e do Caso 2 existente: nada e removido.
  - O fluxo menu -> delegacia -> praca -> casa -> perseguicao -> loop.

2.4 Lacunas que a expansao ataca (da Fase A)
  1. O loop existe como mecanica, nao como experiencia: o jogador nao tem onde
     "ver" o que ja viveu.
  2. A contradicao entre loops e um contador, nao uma leitura: nao da para ver o
     antes e o depois.
  3. Os moradores mudam de versao, mas nao tem historia propria: nao ha o que
     descobrir neles.
  4. O cachecol aparece, mas nao conecta: e uma pista solta.
  5. O tempo e um relogio parado, nao um fenomeno: faltam o badalado e o
     terceiro tempo.
  6. O Ato 3 esta em desenvolvimento e o ciclo nao tem progressao perceptivel.

--------------------------------------------------------------------------------
3. NARRATIVA — AS CAMADAS
--------------------------------------------------------------------------------
As 5 camadas da Fase B, desenvolvidas como design. Cada camada diz onde aparece
no jogo e o que a expansao faz.

3.1 Camada 1 — O crime ensaiado
  Ideia: o assassinato nao acontece uma vez; ele e ensaiado. A casa limpa, o
  relogio parado na hora exata e a porta gasta indicam repeticao. O culpado
  volta para corrigir o que escapou.
  Onde aparece: a teoria do Caso 1 ja diz "alguem esta repetindo essa cena".
  A expansao mostra o ensaio: as correcoes entre loops (M2), a repeticao da
  cena (M3) e os residuos (M4, M8).

3.2 Camada 2 — O cachecol como marca do ensaio
  Ideia: o cachecol vermelho e o que sobra entre loops. E a assinatura do
  ensaio, nao um item generico.
  Onde aparece: Nina ve, o fio fica na porta, Joao lembra.
  A expansao faz do cachecol um fio condutor (M4) que conecta versoes e
  personagens.

3.3 Camada 3 — A vitima nao morreu
  Ideia: a "morte" as 21h07 e o ponto de sincronia do ciclo; o corpo e o marco
  do ensaio, nao um fim.
  Onde aparece: o relogio parado, o corpo sem sinais de luta.
  A expansao usa o terceiro tempo (M15) e a badalada (M12) para tratar a morte
  como marco, nao como evento unico.

3.4 Camada 4 — O Lazaros ja foi vitima
  Ideia: o detetive ja viveu esse crime antes, como vitima. Por isso ele
  reconhece a cena e por isso o loop o devolve a delegacia.
  Onde aparece: "Ja sei disso...", o arrepio ao ouvir o relato da vizinha.
  A expansao da voz ao detetive (M1, M8, M9) e ao seu passado (M5).

3.5 Camada 5 — O rio devolve o que o loop trouxe
  Ideia: o rio (Nina: "correndo para o lado do rio") devolve objetos e pistas
  entre loops.
  Onde aparece: a fala de Nina; a ausencia de um espaco de rio no mapa.
  A expansao usa o rio como logica de residuo (M4, M8) e como promessa de
  conteudo futuro; nao cria sala nova agora (fora de escopo).

3.6 As 8 historias paralelas
  Cada historia e contada com os NPCs que ja existem; nenhum NPC novo e
  obrigatorio.
  1. Joao retem o cachecol — ele esquece o resto, mas nao o cachecol. (M4)
  2. Nina desenha — ela desenha o que viu; os desenhos mudam entre loops. (M5)
  3. A vizinha ressou e tem um radio velho — o radio pega emissões de outros
     loops. (M9, M12)
  4. Seu Ze atende os dois tempos — o boteco existe em dois horarios. (M5, M14)
  5. Cosme entrega cartas que o Lazaros escreveu — correspondencia entre loops.
     (M5)
  6. Ritinha e o metronomo — marca a badalada e e o referencial de tempo. (M12)
  7. Pedro trocou a bateria — a bateria nova prova que o relogio foi parado de
     proposito. (M2, M13)
  8. Ramos ja viu todos os loops — o policial percebe que o detetive repete;
     ele e o espelho. (M5, M7)

3.7 Os 5 eixos de loop
  1. Caderno de loops — o caderno acumula o que o mundo apaga. (M1)
  2. Residuos — objetos que sobram: fio, marca da xicara, bilhetes. (M4, M8)
  3. Interferencia — o jogador muda o mundo ao agir. (M8, M10)
  4. Progressao entre ciclos — o loop avanca um pouco a cada ciclo. (M1, M15)
  5. Consequencias — as acoes tem consequencia noutro loop. (M5, M11)

3.8 Pergunta central e regra de ouro
  Pergunta: o que o Lazaros ja viveu que o mundo insiste em apagar?
  Regra de ouro: o jogador nunca recebe a resposta pronta; ele a le por
  comparacao (M2), por residuo (M4/M8) e por tempo (M12/M15).

--------------------------------------------------------------------------------
4. PERSONAGENS
--------------------------------------------------------------------------------
4.1 Existing [EXISTENTE]
  joao, vizinha, maria, pedro, seuze, nina, cosme, ritinha, assassino (vigia),
  policial Ramos. Retratos: spr_port_<id> para todos.

4.2 Novos papeis (sem novos NPCs por enquanto)
  - Joao: a ancora do cachecol; retem o que os outros esquecem.
  - Nina: a testemunha que desenha; o desenho e a pista que muda.
  - Vizinha: a que ouve o que ja aconteceu; o radio velho e o seu objeto.
  - Seu Ze: o que atende os dois tempos; o boteco existe nos dois horarios.
  - Cosme: o mensageiro do ciclo; as cartas que o Lazaros escreveu.
  - Ritinha: o metronomo; a badalada e o seu sinal.
  - Pedro: o da bateria; a prova de que o relogio foi parado de proposito.
  - Ramos: o espelho; ja viu todos os loops.

4.3 O que muda em cada NPC
  - Falas por loop (npc_talk_data) ganham conteudo especifico por loop e por
    estado, nao apenas "mudou".
  - Confianca em 3 eixos (M10) por NPC.
  - Silêncio como resposta (M11) quando o gatilho e atendido.
  - Cartas (M5) para Cosme e Ramos.
  - Nenhum nome, sprite ou retrato novo e necessario.

--------------------------------------------------------------------------------
5. AS 15 MECANICAS (8 CAMPOS CADA)
--------------------------------------------------------------------------------
A ordem numerica e a da Fase B. A ordem de implementacao (Lote 1/2) esta na
secao 6. Cada mecanica marca os criterios da secao 1 que atende.

--------------------------------------------------------------------------------
M1 — CADERNO DE LOOPS
Status: [ESTENDE] (scr_notebook + scr_loop + scr_save)
CONCEITO
  O caderno hoje anota o que o Lazaros viu; a expansao da a ele uma secao por
  loop, com o resumo do ciclo que terminou e o que mudou. O caderno e a unica
  coisa que o loop nao apaga.
COMO FUNCIONA
  lp_novo() ja monta L.anterior = { loop, tint, dia, diff }. Criar
  global.nb_loops (array de { loop, resumo, mudancas, bilhetes }) e alimentar
  em lp_novo(). notebook_build() ganha uma pagina "LOOP N" e o titulo da
  secao; notebook_title() reconhece o resumo. lp_ja_anotado() continua
  evitando duplicar.
O QUE O JOGADOR FAZ
  Abre o caderno (Tab), vira ate a pagina do loop e rele o que ja viveu;
  compara com a cidade atual.
INTEGRACAO NARRATIVA
  O Lazaros e o unico que lembra; o caderno e a prova e o fardo. E o coracao
  da camada 4 ("o Lazaros ja foi vitima").
SISTEMAS REUTILIZADOS
  scr_notebook (build/render/title/spreads), scr_loop (lp_novo, L.anterior,
  lp_diff), scr_save (nova lista em mem).
DIFICULDADE
  Baixa.
RISCO
  A paginacao do caderno pode quebrar; a secao tem de caber na grade sem
  mudar a arte. O save precisa da nova lista.
POR QUE MERECE EXISTIR
  Atende D (loops mais significativos), G (recompensa curiosidade) e E (novas
  interpretacoes). Ataca a lacuna 1 e o eixo 1.

--------------------------------------------------------------------------------
M2 — CONFRONTO DE VERSOES
Status: [ESTENDE] (scr_mural + scr_loop)
CONCEITO
  Ver o antes e o depois de cada contradicao, lado a lado, em vez de um
  numero no placar.
COMO FUNCIONA
  lp_diff() ja devolve { total, depoimentos, evidencias } com antes/agora.
  O mural ganha a aba "VERSOES" (mu_aba == 2) que lista as chaves que mudaram,
  separadas em [dep] e [fis], e ao clicar mostra as duas versões completas.
  O painel ja tem o bloco "CONTRADICOES"; a aba mostrara o conteudo, nao so
  a contagem.
O QUE O JOGADOR FAZ
  Abre o mural (M), vai a aba VERSSOES, escolhe uma mudanca e le o antes e o
  depois.
INTEGRACAO NARRATIVA
  A cidade e reescrita a cada loop; ver a reescrita e o que importa. Liga a
  camada 1 e a historia 7 (Pedro).
SISTEMAS REUTILIZADOS
  scr_mural (abas, painel, mural_filtro_*), scr_loop (lp_diff), scr_evidence
  (ev_nome, ev_desc).
DIFICULDADE
  Baixa.
RISCO
  Repetir o bloco "CONTRADICOES" que ja existe; a aba tem de mostrar conteudo
  novo (antes/agora completo), nao so a lista de chaves.
POR QUE MERECE EXISTIR
  Atende A (investigacao mais interessante), D e E. Ataca a lacuna 2 e o eixo 2.

--------------------------------------------------------------------------------
M3 — REPLAY DE CENA
Status: [NOVO] (prever scripts/scr_replay/scr_replay.gml + .yy; Lote 2)
CONCEITO
  Reviver uma cena ja vista para notar o que mudou — sem re-executar o
  minigame.
COMO FUNCIONA
  A casa e so dados (int_clues, int_pontos2, c2_texts, pontos); a perseguicao
  e dados de posicao/tempo. A "memoria" do mural reconstrui a cena com os
  valores de um loop anterior e mostra ao lado da cena atual. Prever uma
  secao no mural (mu_aba == 3) e um script novo para a leitura dos dados.
O QUE O JOGADOR FAZ
  Escolhe a cena e o loop que quer ver e compara com o atual.
INTEGRACAO NARRATIVA
  O crime ensaiado: a cena se repete com correcoes.
SISTEMAS REUTILIZADOS
  scr_interior (int_clues/int_pontos2/c2_texts), scr_chase (estados),
  scr_loop (L.anterior), scr_mural.
DIFICULDADE
  Alta.
RISCO
  Virar um segundo minigame. Precisa ser leitura de dados, nao gameplay. Se o
  escopo crescer, cortar e deixar so a casa (dados simples).
POR QUE MERECE EXISTIR
  Atende B (aprofunda historia), E e F (imersao). Lote 2.

--------------------------------------------------------------------------------
M4 — OBJETO DE CONTEXTO (CACHECOL)
Status: [ESTENDE] (scr_evidence + scr_mural + scr_interrogate)
CONCEITO
  O cachecol vermelho e a marca do ensaio; reunir tudo o que o menciona em um
  lugar so.
COMO FUNCIONA
  cachecol e fio ja existem como evidencias. Criar uma visao "objeto de
  contexto" (no mural ou no caderno) que lista, para um objeto, todas as
  evidencias ligadas por ev_rules e todas as falas que o mencionam (via
  ev_log e npc_ev_data). O jogador seleciona o cachecol e ve onde ele
  apareceu em cada loop.
O QUE O JOGADOR FAZ
  Segue o fio do cachecol e confronta quem o viu (Q).
INTEGRACAO NARRATIVA
  O cachecol liga Nina, Joao, o fio da porta e o ensaio. Camada 2.
SISTEMAS REUTILIZADOS
  scr_evidence (ev_registra, ev_rules, ev_conexoes, ev_forca), scr_mural,
  scr_interrogate (contradiz).
DIFICULDADE
  Baixa.
RISCO
  Transformar em item generico; o conteudo tem de ser declarado nos dados, nao
  por palavra-chave.
POR QUE MERECE EXISTIR
  Atende A, B, E e G. Ataca a lacuna 4 e o eixo 2.

--------------------------------------------------------------------------------
M5 — CORRESPONDENCIAS DO CARTEIRO
Status: [ESTENDE] (scr_dialog + scr_notebook + scr_loop)
CONCEITO
  Cosme entrega cartas que o proprio Lazaros escreveu em loops anteriores.
COMO FUNCIONA
  npc_talk_data("cosme", loop) ganha falas novas por loop; ao falar, o
  conteudo da carta entra no caderno como anotacao (com lp_ja_anotado). O
  conteudo depende do estado (menciona o cachecol, a badalada, um bilhete).
  Ramos pode receber a mesma carta (espelho).
O QUE O JOGADOR FAZ
  Fala com Cosme, le a carta e percebe que ela traz algo que ele ainda nao
  sabe.
INTEGRACAO NARRATIVA
  O loop como correio; o carteiro e o mensageiro do ciclo. Historia 5 e 8.
SISTEMAS REUTILIZADOS
  scr_dialog (npc_talk_data), scr_notebook, scr_loop (lp_novo para variar),
  scr_evidence (ev_log).
DIFICULDADE
  Baixa.
RISCO
  Fala generica; cada loop precisa de conteudo especifico e amarrado ao
  estado.
POR QUE MERECE EXISTIR
  Atende B, D, E e G. Ataca a lacuna 3 e o eixo 5.

--------------------------------------------------------------------------------
M6 — LINHA DO TEMPO DE PESSOAS
Status: [ESTENDE] (scr_timeline + scr_mural)
CONCEITO
  A timeline ja tem 7 campos e filtro por personagem; dar uma visao por pessoa,
  com os movimentos e as mudancas de versao.
COMO FUNCIONA
  tl_filtra e tl_persons ja existem. A aba de timeline do mural ganha uma forma
  de agrupar por pessoa e mostrar, de cada um, os eventos em todos os loops
  (com local e versao). O seletor de person ja existe; usar o mesmo.
O QUE O JOGADOR FAZ
  Escolhe uma pessoa e ve onde ela estava em cada horario e como o que ela
  diz mudou.
INTEGRACAO NARRATIVA
  Alibis e contradicoes pessoais. Liga as historias 1 a 8 ao tempo.
SISTEMAS REUTILIZADOS
  scr_timeline (tl_filtra, tl_persons, tl_conf), scr_mural (aba e seletores).
DIFICULDADE
  Baixa (quase tudo existe).
RISCO
  A aba ja tem 12 linhas e 3 seletores; nao poluir. Agrupar, nao empilhar.
POR QUE MERECE EXISTIR
  Atende A e D. Ataca a lacuna 2 e o eixo 4.

--------------------------------------------------------------------------------
M7 — HIPOTESES CONCORRENTES
Status: [ESTENDE] (obj_theory + scr_deduction)
CONCEITO
  O jogador mantem mais de uma hipotese viva e ve quais evidências a apoiam e
  quais a contradizem.
COMO FUNCIONA
  global.theory_suspects e uma lista; transformar em hipoteses
  { afirma, evidencias: [], contradiz: [] }. dd_veredito e dd_provas_do_suspeito
  ja contam provas. A tela de teoria (T) mostra cada hipotese com o placar
  proprio.
O QUE O JOGADOR FAZ
  Compara hipoteses, nao so suspeitos; ve qual hipotese o caso derruba.
INTEGRACAO NARRATIVA
  O jogo nao entrega a solucao; hipoteses concorrentes mantem a duvida.
SISTEMAS REUTILIZADOS
  obj_theory (Create/Step/Draw), scr_deduction (dd_provas_do_suspeito,
  dd_veredito, dd_acusar).
DIFICULDADE
  Media.
RISCO
  Virar a mesma lista com outro nome; precisa de estrutura de hipotese
  (afirmacao + evidencias + contradicao).
POR QUE MERECE EXISTIR
  Atende A, B e E. Ataca a lacuna 3. Lote 2.

--------------------------------------------------------------------------------
M8 — BILHETES DO DETETIVE
Status: [ESTENDE] (obj_player + scr_notebook + scr_loop + scr_save)
CONCEITO
  O Lazaros deixa bilhetes para si mesmo em pontos do mapa; ao passar,
  recupera a anotacao.
COMO FUNCIONA
  global.nb_notes (array de { x, y, loop, texto, lido }). obj_player detecta a
  aproximacao (como faz com obj_clue/NPC) e, ao apertar E, entrega o texto ao
  caderno. lp_novo pode reposicionar ou gerar bilhetes por loop.
O QUE O JOGADOR FAZ
  Explora a praca e a casa e encontra bilhetes.
INTEGRACAO NARRATIVA
  O detetive se ajuda entre loops. Eixo 2 e 3.
SISTEMAS REUTILIZADOS
  obj_player (tecla E), scr_notebook, scr_loop (lp_novo), scr_evidence
  (ev_achar), scr_save.
DIFICULDADE
  Baixa.
RISCO
  Bilhetes genericos; o conteudo tem de mudar com o loop e com o que o jogador
  ja sabe.
POR QUE MERECE EXISTIR
  Atende D, E e G. Ataca a lacuna 1 e o eixo 2.

--------------------------------------------------------------------------------
M9 — OBSERVACAO CONTEXTUAL
Status: [ESTENDE] (scr_interior + scr_loop)
CONCEITO
  Examinar o contexto (nao so o objeto) revela detalhes que so fazem sentido
  com o que o jogador ja sabe.
COMO FUNCIONA
  int_decor ganha textos que mudam com o estado/loop (ex.: o tapete "limpo
  demais" ganha outra leitura depois do Caso 2; o quadro torto muda). O mundo
  tem pontos de observacao com falas curtas.
O QUE O JOGADOR FAZ
  Examina o ambiente e liga ao que ja sabe.
INTEGRACAO NARRATIVA
  A casa foi reescrita; o contexto tambem. Historia 3 (radio da vizinha).
SISTEMAS REUTILIZADOS
  scr_interior (int_decor, int_say, int_stage), scr_loop (lp_diff).
DIFICULDADE
  Media.
RISCO
  Texto que nao muda; cada observacao precisa de variacao por loop/estado.
POR QUE MERECE EXISTIR
  Atende A, F e E. Lote 2.

--------------------------------------------------------------------------------
M10 — CONFIANCA EM 3 EIXOS
Status: [ESTENDE] (scr_interrogate + scr_save)
CONCEITO
  A confianca de cada NPC deixa de ser um numero e passa a ter 3 eixos (medo,
  respeito, cumplicidade); as falas dependem do eixo.
COMO FUNCIONA
  global.ev_trust hoje e npc -> numero; vira npc -> { medo, respeito,
  cumplicidade }. ev_confia passa a receber o eixo. requer_conf checa um eixo.
  interrog_draw mostra os 3 eixos. npc_ev_data ganha eixo nas respostas.
O QUE O JOGADOR FAZ
  Escolhe como abordar cada NPC (apresentar evidencia, prometer, pressionar) e
  ve qual eixo move.
INTEGRACAO NARRATIVA
  Personagens mais complexos; o medo e a repressao. Historia 3.
SISTEMAS REUTILIZADOS
  scr_interrogate (ev_trust, ev_confia, requer_conf, npc_ev_data,
  interrog_draw), scr_save.
DIFICULDADE
  Media.
RISCO
  Quebrar o save e as respostas existentes; migrar ev_trust sem perder
  valores. Nao inventar eixos sem uso: cada eixo precisa de ao menos uma
  fala.
POR QUE MERECE EXISTIR
  Atende C (desenvolve personagem), A e D. Lote 1.

--------------------------------------------------------------------------------
M11 — SILENCIO COMO RESPOSTA
Status: [ESTENDE] (scr_interrogate + scr_dialog + scr_notebook)
CONCEITO
  Alguns NPCs nao respondem; o silêncio e uma pista.
COMO FUNCIONA
  npc_ev_data pode devolver { silencio: true }. O painel mostra que o NPC se
  recusou a falar e o caderno registra. O silêncio tem gatilho declarado (ex.:
  evidencia errada, confianca baixa).
O QUE O JOGADOR FAZ
  Interpreta o silêncio e tenta outra abordagem.
INTEGRACAO NARRATIVA
  O medo e o que nao se diz. Historia 3.
SISTEMAS REUTILIZADOS
  scr_interrogate (npc_ev_data, interrog_apresenta), scr_dialog, scr_notebook,
  scr_evidence (ev_log).
DIFICULDADE
  Baixa.
RISCO
  Silencio generico; precisa de gatilho claro e de um registro visivel.
POR QUE MERECE EXISTIR
  Atende A, C e F. Lote 2.

--------------------------------------------------------------------------------
M12 — O BADALADO
Status: [ESTENDE] (scr_audio + scr_timeline + scr_dialog)
CONCEITO
  O relogio que badala as 21h07 (Ritinha) e uma pista auditiva; a badalada
  marca o momento exato e muda entre loops.
COMO FUNCIONA
  Um som de badalada (reaproveitar snd_* existente ou gerar um novo,
  documentado) toca no evento da badalada; tl_add registra a badalada com
  origem; o jogador compara o numero de badaladas entre loops.
O QUE O JOGADOR FAZ
  Ouve, conta e compara.
INTEGRACAO NARRATIVA
  O tempo e os dois relogios. Historia 6.
SISTEMAS REUTILIZADOS
  scr_audio (som_toca), scr_timeline (tl_add), scr_dialog (npc_talk_data da
  Ritinha).
DIFICULDADE
  Baixa.
RISCO
  Precisa de asset de som; se faltar, implementar a estrutura e documentar.
POR QUE MERECE EXISTIR
  Atende F, E e A. Ataca a lacuna 5. Lote 2.

--------------------------------------------------------------------------------
M13 — COMPARADOR DE EVIDENCIAS
Status: [ESTENDE] (scr_mural + scr_evidence + scr_timeline)
CONCEITO
  Comparar duas evidencias lado a lado pelos campos (hora, local, origem, loop,
  confiabilidade), sem propor relacao.
COMO FUNCIONA
  O mural ganha um modo "comparar" que mostra os dois papéis com os campos.
  ev_* ja tem os campos; tl_conf ja traduz confiabilidade. Nao chama
  dd_propor.
O QUE O JOGADOR FAZ
  Seleciona duas evidencias e compara os campos.
INTEGRACAO NARRATIVA
  A investigacao ganha uma leitura de detalhe. Liga a historia 7 (Pedro).
SISTEMAS REUTILIZADOS
  scr_mural, scr_evidence (ev, ev_nome, ev_hora_txt), scr_timeline (tl_conf).
DIFICULDADE
  Baixa.
RISCO
  Confundir com a deducao; deixar claro que e comparacao de campos, nao de
  relacao.
POR QUE MERECE EXISTIR
  Atende A e E. Lote 1.

--------------------------------------------------------------------------------
M14 — MAPA DE MOVIMENTOS
Status: [ESTENDE] (obj_background + scr_world + scr_timeline + scr_mural)
CONCEITO
  Um mapa da praca com os movimentos dos moradores por horario/loop, para ver
  alibis.
COMO FUNCIONA
  Os NPCs tem posicao (obj_npc) e o mapa e conhecido (global.map_w/h, solid).
  O mural ganha uma aba-mapa que desenha a praca e os pontos; a timeline por
  pessoa alimenta. Registrar posicao por loop se mudar.
O QUE O JOGADOR FAZ
  Ve onde cada um estava e cruza com o que disse.
INTEGRACAO NARRATIVA
  Alibis. Liga as historias 1 a 8.
SISTEMAS REUTILIZADOS
  obj_background, scr_world, scr_timeline, scr_mural.
DIFICULDADE
  Media.
RISCO
  Os NPCs nao se movem; decidir se o mapa mostra posicao estatica ou movimento
  por loop. Comecar com posicao por loop (mais simples).
POR QUE MERECE EXISTIR
  Atende A e D. Lote 2.

--------------------------------------------------------------------------------
M15 — O TERCEIRO RELOGIO
Status: [ESTENDE] (scr_loop + scr_timeline + scr_evidence)
CONCEITO
  Um terceiro tempo, alem do relogio da casa (21h07) e do relogio da praca: o
  tempo do loop.
COMO FUNCIONA
  global.tercelho (minutos do loop) ou um identificador por loop; a timeline
  registra eventos do loop; pistas e badaladas mencionam o terceiro tempo. O
  jogador percebe a diferenca.
O QUE O JOGADOR FAZ
  Percebe a diferenca entre o tempo da casa, o da praca e o do loop.
INTEGRACAO NARRATIVA
  O loop e o tempo. Camada 3 e 5.
SISTEMAS REUTILIZADOS
  scr_loop (lp_novo, global.hora/dia/loop), scr_timeline (tl_add),
  scr_evidence (ev_registra).
DIFICULDADE
  Baixa.
RISCO
  Confundir com o relogio da casa; o terceiro tempo precisa de identidade
  propria e de ao menos uma pista clara.
POR QUE MERECE EXISTIR
  Atende E, D e B. Ataca a lacuna 5 e o eixo 4.

--------------------------------------------------------------------------------
6. CLASSIFICACAO E ORDEM (FASE D)
--------------------------------------------------------------------------------
6.1 Impacto x relevancia x dificuldade (mesma da Fase B)

  #  Mecanica                    Impacto  Relevancia  Dificuldade  Lote
  1  Caderno de loops            alto     alta        baixa        1
  2  Confronto de versoes        alto     alta        baixa        1
  3  Replay de cena              alto     alta        alta         2
  4  Objeto de contexto          alto     alta        baixa        1
  5  Correspondencias            medio    alta        baixa        1
  6  Linha do tempo de pessoas   alto     alta        baixa        1
  7  Hipoteses concorrentes      alto     alta        media        2
  8  Bilhetes do detetive        medio    alta        baixa        1
  9  Observacao contextual       medio    alta        media        2
  10 Confianca em 3 eixos        alto     alta        media        1
  11 Silencio como resposta      medio    alta        baixa        2
  12 O badalado                  medio    alta        baixa        2
  13 Comparador de evidencias    alto     alta        baixa        1
  14 Mapa de movimentos          medio    alta        media        2
  15 O terceiro relogio          alto     alta        baixa        1

6.2 Ordem de implementacao (mantem a Fase B)
  Lote 1: 1, 2, 4, 5, 6, 8, 10, 13, 15
  Lote 2: 3, 7, 9, 11, 12, 14
  Ato 3: so depois que as camadas narrativas (secao 3) estiverem no jogo.

  A ordem dentro do Lote 1 pode ser ajustada na Fase D, mas a lista do Lote 1
  vem antes do Lote 2. Cada mecanica e implementada sozinha, com relatorio ao
  fim e sem commit/push automatico.

6.3 Dependencias
  - Nenhuma dependencia circular.
  - M2, M6, M13, M14 dependem de sistemas que ja existem (lp_diff, timeline,
    mural) — prontas para o Lote 1.
  - M10 depende de scr_interrogate (existe) e exige migracao do save.
  - M7 depende de obj_theory + scr_deduction (existem).
  - M3 depende de scr_interior/scr_chase (existem) e e a de maior risco.
  - M15 depende de scr_loop/scr_timeline (existem).
  - M1 depende de scr_notebook + scr_loop (existem) e do save.

--------------------------------------------------------------------------------
7. PROGRESSAO DO JOGADOR
--------------------------------------------------------------------------------
7.1 Arco por loop
  Loop 0 (existente): Caso 1. Assim que o jogador tem evidencias, M1, M2, M4,
    M6, M13 e M15 ficam visiveis; o caderno comeca a acumular.
  Loop 1 (existente): Caso 2. M2 mostra as versoes da casa; M5 entrega a
    primeira carta; M8 espalha bilhetes; M10 faz a confianca pesar.
  Loop 2+: M6 e M11 aprofundam as pessoas; M12 badalada; M7 hipoteses; M3
    replay; M9 observacao; M14 mapa.
  Ato 3: apenas depois que as 5 camadas narrativas estiverem implementadas.

7.2 Encadeamento
  M1 (caderno) -> M2 (versoes) -> M4 (cachecol) -> M5 (cartas) -> M8
  (bilhetes) -> M10 (confianca) -> M13 (comparador) -> M15 (terceiro tempo).
  O jogador sempre tem uma acao possivel: reler, comparar, seguir um fio, falar,
  ouvir.

7.3 Meta-objetivos por loop (orientacao, nao trava)
  Loop 1: fechar o Caso 2 e achar o primeiro residuo (fio).
  Loop 2: desbloquear uma fala por confianca e ler uma carta.
  Loop 3: fechar uma hipotese e achar um bilhete.
  O jogo nao bloqueia o fim do dia; o loop continua.

7.4 O que o jogador faz em cada loop
  - Rele o caderno (M1).
  - Compara versoes no mural (M2).
  - Segue o cachecol (M4).
  - Fala com Cosme/Ramos (M5).
  - Ve a timeline por pessoa (M6).
  - Acha bilhetes (M8).
  - Aborda os NPCs por um eixo (M10).
  - Compara evidencias (M13).
  - Percebe o terceiro tempo (M15).

--------------------------------------------------------------------------------
8. DEPENDENCIAS TECNICAS
--------------------------------------------------------------------------------
8.1 Por mecanica (arquivos, global nova, save, assets, risco)

  M1  arquivos: scr_notebook.gml, scr_loop.gml, scr_save.gml
      global: nb_loops (mem) · save: sim · assets: nenhum ·
      risco: paginacao do caderno.
  M2  arquivos: scr_mural.gml
      global: mu_aba == 2 (novo valor) · save: nao · assets: nenhum ·
      risco: repetir o bloco de contradicoes.
  M3  arquivos: NOVO scripts/scr_replay/scr_replay.gml (+ .yy), scr_mural.gml,
      obj_clock Step/Draw
      global: rp_* · save: nao · assets: nenhum ·
      risco: virar minigame; maior da expansao.
  M4  arquivos: scr_evidence.gml, scr_mural.gml, scr_interrogate.gml
      global: ev_contexto (mem) · save: sim · assets: nenhum ·
      risco: item generico.
  M5  arquivos: scr_dialog.gml, scr_notebook.gml, scr_loop.gml
      global: nenhuma (usa npc_talk_data) · save: nao · assets: nenhum ·
      risco: fala generica.
  M6  arquivos: scr_timeline.gml, scr_mural.gml
      global: nenhum · save: nao · assets: nenhum ·
      risco: poluir a aba.
  M7  arquivos: objects/obj_theory/Create_0.gml, Step_0.gml, Draw_64.gml,
      scr_deduction.gml
      global: theory_hipoteses (mem) · save: sim · assets: nenhum ·
      risco: renomear a lista sem mudar a estrutura.
  M8  arquivos: objects/obj_player/Step_0.gml, scr_notebook.gml, scr_loop.gml,
      scr_save.gml
      global: nb_notes (mem) · save: sim · assets: nenhum ·
      risco: bilhetes genericos.
  M9  arquivos: scr_interior.gml
      global: nenhum · save: nao · assets: nenhum ·
      risco: texto que nao muda.
  M10 arquivos: scr_interrogate.gml, scr_save.gml
      global: ev_trust muda de forma (mem) · save: sim (migracao) ·
      assets: nenhum · risco: quebrar respostas/save existentes.
  M11 arquivos: scr_interrogate.gml, scr_dialog.gml, scr_notebook.gml
      global: nenhum · save: nao · assets: nenhum ·
      risco: silencio generico.
  M12 arquivos: scr_timeline.gml, objects/obj_clock/Step_0.gml,
      scr_dialog.gml
      global: nenhum · save: nao · assets: som de badalada (opcional) ·
      risco: som inexistente; documentar se faltar.
  M13 arquivos: scr_mural.gml
      global: mu_modo == 2 (comparar) · save: nao · assets: nenhum ·
      risco: confundir com deducao.
  M14 arquivos: scr_mural.gml, scr_timeline.gml, objects/obj_npc/Create_0.gml
      global: npc_pos_loop (mundo) · save: sim · assets: nenhum ·
      risco: NPCs nao se movem; comecar com posicao por loop.
  M15 arquivos: scr_loop.gml, scr_timeline.gml, scr_evidence.gml
      global: tercelho (mundo) · save: sim · assets: nenhum ·
      risco: confundir com o relogio da casa.

8.2 Arquivos previstos
  - Novo: scripts/scr_replay/scr_replay.gml (+ .yy por montar_scripts_yy.py),
    apenas para M3 (Lote 2).
  - Todos os demais: edicoes em arquivos existentes.
  - Agents.md: documentar cada mecanica ao implementar.
  - alteracoes_resumo.txt: uma PARTE por mecanica (ou por lote, se preferir).

8.3 Riscos tecnicos e regras GML
  - Sem IDE no sandbox: validacao estatica e simulacao; nao declarar
    compilado/executado.
  - .yy nao e JSON valido: usar regex/grep.
  - .yyp so por gerador; nao criar .yy a mao.
  - Balanceamento de surface: cada surface_set_target() precisa do seu
    surface_reset_target() no mesmo frame (P15 segue aberto).
  - Nao usar random() no Draw; gerar no Create/Step.
  - Nao esquecer draw_set_font antes de texto (fonte padrao nao tem acentos).
  - Save (F7): qualquer global nova de MEMORIA entra em sv_gravar/sv_carregar;
    MUNDO entra em mundo; migrar ev_trust sem perder valores.
  - lp_monta_mundo() tem a lista de ids de moradores; se criar NPC, incluir la e
    em obj_clock/Create.
  - interrog_npc_ev() e npc_ev_data() sao os pontos de integracao de NPC novo.

8.4 Assets: o que existe e o que falta
  - Existe: 47 sprites (personagens 16x32 e retratos 80x80), tileset, 100 sons
    + Walk_stone_sound, 2 fontes, 1 room.
  - Falta (opcional, documentar): som de badalada para M12; se gerar, usar
    arte/gerador/preparar_sons.py + montar_sons_yy.py.
  - Nenhum sprite/retrato/room novo e necessario para as 15 mecanicas.

--------------------------------------------------------------------------------
9. CRITERIOS DE ACEITE E TESTES (SEM IDE)
--------------------------------------------------------------------------------
Para cada mecanica, na Fase D:
  1. Estatico: balanceamento de chaves/parênteses/colchetes em todos os .gml
     (0 desbalanceados).
  2. .yyp: se houver script novo, gerado pelo gerador, 1x cada, sem ",,".
  3. Simulacao: em Python ou manual, o caminho de dados da mecanica (antes/depois,
     ida e volta do save, filtro) reproduzido sem o GameMaker.
  4. Layout: os elementos cabem na GUI 1278x720 (mural 1278x720; caderno; menu).
  5. Regressao: as 15 mecanicas nao podem quebrar Caso 1, Caso 2, mural,
     timeline, interrogatorio, caderno ou save.
  6. Save: se a mecanica adiciona estado, a ida e volta e testada (structs ->
     JSON -> structs) e a corrupcao desabilita o Continuar.
  7. Relatorio por mecanica, com limitacoes declaradas; aguardar autorizacao
     antes da proxima.

--------------------------------------------------------------------------------
10. FORA DE ESCOPO / DECISOES
--------------------------------------------------------------------------------
  - Recriacao do Ato 3: so depois das camadas narrativas. Nao comecar agora.
  - Novos NPCs, sprites, retratos, salas, tilesets: nao necessarios; se um dia
    forem, precisam de gerador e .yyp.
  - Mudar o conteudo do Caso 1 ou do Caso 2 existente: proibido.
  - Substituir o mural, o caderno ou a timeline por outro sistema: proibido.
  - HTML5/mobile: o save (F7) e desktop; a expansao nao muda isso.
  - Nao usar pseudocodigo como implementacao.
  - Sem commits/pushes automaticos; sem alteracoes remotas sem autorizacao.

================================================================================
FIM DO DOCUMENTO DE DESIGN (FASE C)
================================================================================
