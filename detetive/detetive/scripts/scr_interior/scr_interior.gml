// ===== scr_interior: investigação dentro da casa (Caso 1: A sala limpa) =====
// Funciona como uma "tela" por cima do jogo: o mouse clica nos objetos da cena.
// Quem chama: obj_player (entrar), obj_clock (Create: interior_init, Step: interior_step, Draw GUI: interior_draw).

#macro INT_OX 20   // deslocamento da cena na tela (GUI 1278x720)
#macro INT_OY 90
#macro INT_PS 3    // tamanho do "pixel" da cena (igual ao zoom 3x do jogo)
#macro INT_ZX 60   // vista de perto (lupa): posição e tamanho na GUI
#macro INT_ZY 110
#macro INT_ZW 680
#macro INT_ZH 440
#macro INT_ZZ 2.5  // quanto a vista de perto amplia a cena

function interior_init() {
    global.interior = false;
    global.int_stage = 0;        // 0 = explorando, 1 = escolher teoria, 2 = final
    global.int_found = {};
    global.int_talked = false;
    global.int_say = "";
    global.int_fb = "";
    global.clues_found = 0;
    global.case1_done = false;

    // Caso 2 (depois da perseguição): a sala foi reescrita
    global.c2_found = {};
    global.c2_count = 0;
    global.c2_total = 4;
    global.case2_done = false;
    global.scarf_found = false;   // João lembrou do cachecol vermelho
    global.c2_texts = {
        relogio: "O relógio agora marca 21h02. Pelo que eu lembro, estava parado às 21h07.",
        porta:   "Há um fio vermelho preso na maçaneta. É do cachecol. Ele passou por aqui.",
        xicara:  "A xícara sumiu. Sobrou só a marca redonda na mesa, como se nunca tivesse existido chá.",
        chao:    "Os riscos no chão sumiram. Ele voltou para limpar o que tinha deixado passar."
    };
    global.int_surf = -1;        // surface pequeno onde a cena é desenhada (pixelada)
    global.int_full = -1;        // surface 800x440 (1:1), usado na vista de perto
    global.int_f = INT_PS;       // fator das helpers de desenho da cena

    // Vista de perto (lupa): clica no objeto, abre o zoom e procura o detalhe
    global.int_zoom = false;
    global.int_zkey = "";
    global.int_zc = undefined;   // o objeto em exame
    global.int_zetapa = 0;       // qual ponto de prova vale agora
    global.int_zcx = 0;          // centro da vista, em coordenadas da cena
    global.int_zcy = 0;
    global.int_zt = 0;           // 0 = fechada, 1 = aberta (transicao suave)
    global.int_zfecha = false;

    // Objetos clicáveis: área (x0,y0,x1,y1) em coordenadas da cena (800x440).
    // "pontos" são os detalhes que o jogador precisa achar na vista de perto
    // (x, y, raio); cada ponto é uma etapa. "meio" é a fala entre uma etapa e outra.
    global.int_clues = [
        { key: "corpo",   x0: 196, y0: 318, x1: 422, y1: 434, nome: "O corpo",
          dica: "Observe o pulso estendido (o relógio) e a postura do corpo no contorno de giz.",
          pontos: [ { x: 296, y: 334, r: 16 }, { x: 248, y: 374, r: 18 } ],
          meio: "O relógio de pulso cravou em 21h07. Agora observe o tronco e as roupas — há sinal de luta?",
          text: "O corpo não tem um arranhão. O relógio de pulso parou às 21h07, no minuto. Ninguém lutou aqui. Ninguém correu. Ninguém gritou." },
        { key: "janela",  x0: 52,  y0: 62,  x1: 238, y1: 242, nome: "A janela",
          dica: "Verifique o trinco no centro da esquadria e a camada de poeira no parapeito.",
          pontos: [ { x: 146, y: 145, r: 16 }, { x: 168, y: 234, r: 17 } ],
          meio: "O trinco está fechado por dentro, sem marcas de força. Agora examine a poeira do parapeito.",
          text: "O trinco corre livre, por dentro. Sem marca de arrombamento. A poeira do parapeito está intacta — menos num retalho, onde alguém a tocou." },
        { key: "relogio", x0: 291, y0: 56,  x1: 399, y1: 168, nome: "O relógio",
          dica: "Observe os ponteiros no mostrador e a tampa da bateria na base do relógio.",
          dica2: "Compare a posição atual dos ponteiros no mostrador com o que anotou antes.",
          pontos: [ { x: 345, y: 110, r: 16 }, { x: 345, y: 152, r: 16 } ],
          meio: "Ponteiros parados às 21h07. Na parte de baixo, a tampa da pilha está entreaberta.",
          text: "Parado às 21h07. A bateria é nova, e a data da fábrica ainda está legível. O pêndulo não tem poeira." },
        { key: "porta",   x0: 592, y0: 52,  x1: 758, y1: 316, nome: "A porta",
          dica: "Examine o desgaste na maçaneta e os riscos no assoalho logo abaixo da folha.",
          dica2: "Algo vermelho ficou preso bem junto à maçaneta.",
          pontos: [ { x: 722, y: 190, r: 16 }, { x: 664, y: 304, r: 18 } ],
          meio: "A maçaneta foi polida por uso excessivo. Olhe para o piso logo abaixo da porta.",
          text: "A maçaneta brilha. Madeira não brilha em dois anos. E estes riscos no assoalho não são de mobília arrastada. É vai-e-vem. Muito vai-e-vem." },
        { key: "xicara",  x0: 424, y0: 186, x1: 568, y1: 310, nome: "A xícara",
          dica: "Observe a fumaça que ainda sobe da xícara sobre a mesa.",
          dica2: "A xícara sumiu. Examine a marca que ficou sobre o tampo da mesa.",
          pontos: [ { x: 485, y: 228, r: 18 } ],
          text: "O chá ainda fumega. O bule, lá na cozinha, está frio e com a tampa no lugar. Alguém fez chá às 21h e não ficou para ver beber. Ou ficou. Só não bebeu." },
        { key: "chao",    x0: 436, y0: 368, x1: 606, y1: 434, nome: "O chão",
          dica: "Varra as tábuas limpas até a mancha escura deixada para trás.",
          dica2: "Examine o trecho de tábuas mais claro onde antes ficavam a mancha e os riscos.",
          pontos: [ { x: 556, y: 412, r: 20 } ],
          text: "Nenhuma pegada. Nem do assassino, nem da vítima, nem de quem chamou a polícia. Alguém passou a escova antes de qualquer um chegar. Mas a escova não chegou à mancha." }
    ];

    // Objetos que chamam a atenção mas não guardam pista: examinar dá trabalho e
    // não anota. M9 — a leitura muda com o estado (Caso 2) e com o loop.
    global.int_decor = [
        { key: "quadro",  x0: 430, y0: 70,  x1: 560, y1: 190, nome: "O quadro",
          texto: "Um quadro de paisagem, pendurado torto. Atrás dele a parede é mais clara.",
          texto2: "O quadro está direito. Alguém o endireitou, ou nunca o tirou do lugar.",
          por_loop: [
            "O rio da paisagem aparece duas vezes. Um rio não tem pressa.",
            "A paisagem é da praça. A casa do crime está ao fundo.",
            "O quadro está torto de novo. O loop o devolveu."
          ] },
        { key: "estante", x0: 620, y0: 320, x1: 790, y1: 430, nome: "A estante",
          texto: "Livros empoeirados, todos alinhados. Nada fora do lugar.",
          texto2: "Os livros continuam alinhados, mas o pó sumiu de três prateleiras. Alguém folheou.",
          por_loop: [
            "Há uma anotação na margem: 'de novo não'.",
            "Os livros foram trocados de lugar e depois postos de volta.",
            "Uma página marcada fala do rio."
          ] },
        { key: "tapete",  x0: 60,  y0: 330, x1: 180, y1: 430, nome: "O tapete",
          texto: "Um tapete gasto. Debaixo dele, o chão está limpo demais.",
          texto2: "O tapete foi virado. A parte de baixo tem marcas de arrasto.",
          por_loop: [
            "O tapete está no mesmo lugar. Sempre esteve.",
            "Há um vinco novo, como se tivesse sido dobrado à pressa.",
            "O tapete some e volta. O loop o devolve."
          ] },
        { key: "sofa", x0: 60, y0: 235, x1: 230, y1: 320, nome: "O sofá",
          texto: "Um sofá de dois lugares. O estofo afundou do lado esquerdo, como se alguém sentasse ali sempre.",
          texto2: "O sofá está virado para a parede. Alguém o arrastou. O chão continua limpo atrás.",
          por_loop: [
            "Falta um botão no encosto. O buraco está aberto, não rasgado.",
            "Há um fio vermelho preso no estofo. Comprido. De cachecol.",
            "O sofá está no lugar. Sempre esteve."
          ] },
        { key: "foto", cena: 0, x0: 246, y0: 78, x1: 302, y1: 128, nome: "A fotografia",
          dica: "Aproxime o olhar da figura do meio na moldura.",
          pontos: [ { x: 273, y: 100, r: 14 } ],
          texto: "Uma fotografia de moldura. Três pessoas. O rosto do meio foi raspado com uma lâmina.",
          texto2: "O rosto do meio continua raspado. A lâmina levou o papel e deixou o vidro.",
          por_loop: [
            "A fotografia está torta. Ninguém a endireita.",
            "Atrás da fotografia, a parede é mais clara.",
            "A fotografia sumiu. O prego continua."
          ] },
        { key: "cristaleira", x0: 758, y0: 146, x1: 800, y1: 296, nome: "A cristaleira",
          texto: "Seis taças e uma virada ao contrário. A poeira está por cima, não por baixo.",
          texto2: "As taças estão todas no lugar. Alguém as pôs de volta, uma a uma.",
          por_loop: [
            "A taça virada tem uma rachadura no pé.",
            "Faltam duas taças. O espaço está marcado no pano.",
            "Há uma taça a mais. Não combinha com as outras."
          ] },

        // ---------- cozinha (cena 1) ----------
        { key: "fogao", cena: 1, x0: 60, y0: 162, x1: 240, y1: 320, nome: "O fogão",
          dica: "Observe a panela sobre a boca e o queimador ao lado.", pontos: [ { x: 120, y: 176, r: 16 }, { x: 175, y: 192, r: 14 } ], meio: "A panela está fria, com marca de fogo no fundo. Veja a boca ao lado.", ambiente: true,
          texto: "O fogão está frio. A panela seca tem fundo queimado, mas não cheiro de comida.",
          texto2: "A panela sumiu. A boca do meio está limpa, as outras não.",
          por_loop: [
            "A panela está no fogo, fria. Ninguém cozinhou.",
            "Há água na panela. Fria, mas recente.",
            "O fogão está no lugar. Sempre esteve."
          ] },
        { key: "armario", cena: 1, x0: 300, y0: 80, x1: 520, y1: 220, nome: "O armário",
          dica: "Observe os puxadores e a fresta entre as portas do armário.", pontos: [ { x: 408, y: 150, r: 16 }, { x: 458, y: 128, r: 15 } ], meio: "A fresta revela pratos empilhados por tamanho. Um deles tem a borda lascada.", ambiente: true,
          texto: "Pratos empilhados por tamanho. Um deles tem a borda lascada e está no topo.",
          texto2: "Faltam dois pratos. O espaço está marcado no papel do fundo.",
          por_loop: [
            "O armário está fechado. A poeira na fresta não foi tocada.",
            "Há uma xícara a menos. A que sobrou está virada.",
            "O armário está no lugar. Sempre esteve."
          ] },
        { key: "bancada", cena: 1, x0: 300, y0: 220, x1: 520, y1: 320, nome: "A bancada",
          dica: "Verifique o papel que escapa da gaveta entreaberta.", pontos: [ { x: 335, y: 273, r: 16 } ], ambiente: true,
          texto: "A gaveta está entreaberta. Lá dentro, um recibo: 21h00, dois pães.",
          texto2: "A gaveta está fechada. O recibo não está mais lá.",
          por_loop: [
            "A gaveta abre e fecha sozinha, com a corrente de ar.",
            "O recibo mudou de lugar. Está por cima, dobrado.",
            "A gaveta está no lugar. Sempre esteve."
          ] },
        { key: "geladeira", cena: 1, x0: 560, y0: 120, x1: 700, y1: 320, nome: "A geladeira",
          dica: "Examine o papel preso na porta e a borracha de vedação abaixo.", pontos: [ { x: 620, y: 165, r: 16 }, { x: 630, y: 265, r: 16 } ], meio: "O papel é uma conta de luz atrasada. Veja a porta inferior.", ambiente: true,
          texto: "A geladeira não liga. O papel na porta é a conta de luz, atrasada.",
          texto2: "A geladeira ligou. Lá dentro, um bule. Frio.",
          por_loop: [
            "O papel na porta é de outro mês.",
            "Há um ímã que não era daqui.",
            "A geladeira está no lugar. Sempre esteve."
          ] },
        { key: "lixo", cena: 1, x0: 720, y0: 344, x1: 770, y1: 420, nome: "O lixo",
          dica: "Examine o papel amassado no topo da lixeira.", pontos: [ { x: 745, y: 364, r: 16 } ], ambiente: true,
          texto: "A lixeira está virada para a parede. O papel de cima é uma lista de compras.",
          texto2: "A lixeira está no lugar. A lista sumiu.",
          por_loop: [
            "A lista tem um item riscado: sal.",
            "A lista tem um item a mais, na mesma letra.",
            "O lixo está no lugar. Sempre esteve."
          ] },
        { key: "janela_coz", cena: 1, x0: 700, y0: 60, x1: 780, y1: 180, nome: "A janela da cozinha",
          dica: "Observe a marca no vidro pelo lado de dentro.", pontos: [ { x: 740, y: 120, r: 16 } ], ambiente: true,
          texto: "Uma janela pequena, alta. O vidro está por dentro, não por fora.",
          texto2: "A janela está fechada. Atrás dela, a parede é mais clara.",
          por_loop: [
            "Há uma marca de mão no vidro, pequena.",
            "A janela está aberta. Não havia corrente.",
            "A janela está no lugar. Sempre esteve."
          ] },
        { key: "mesa_coz", cena: 1, x0: 60, y0: 340, x1: 300, y1: 430, nome: "A mesa de jantar",
          dica: "Observe os dois lugares postos sobre a mesa.", pontos: [ { x: 186, y: 358, r: 16 } ], ambiente: true,
          texto: "A mesa está posta para um. O outro lugar tem o prato virado.",
          texto2: "A mesa está posta para dois. Os dois pratos estão limpos.",
          por_loop: [
            "Há uma cadeira a menos. O espaço está vazio.",
            "A toalha está dobrada ao contrário.",
            "A mesa está no lugar. Sempre esteve."
          ] },

        // ---------- corredor (cena 2) ----------
        { key: "porta_rua", cena: 2, x0: 340, y0: 60, x1: 460, y1: 308, nome: "A porta da rua",
          dica: "Verifique a fechadura e o vão da folha da porta.", pontos: [ { x: 426, y: 217, r: 15 }, { x: 400, y: 250, r: 16 } ], meio: "A chave não está na fechadura interna. Observe as lascas no batente.", ambiente: true,
          texto: "A porta da rua. A fechadura está do lado de dentro, e a chave não está na fechadura.",
          texto2: "A porta está destrancada. Alguém saiu sem trancar.",
          por_loop: [
            "A fechadura tem uma marca nova, de chave que não é desta porta.",
            "A porta range. O batente tem uma lasca.",
            "A porta está no lugar. Sempre esteve."
          ] },
        { key: "cabideiro", cena: 2, x0: 100, y0: 100, x1: 220, y1: 150, nome: "O cabideiro",
          dica: "Observe o bolso do casaco pesado pendurado.", pontos: [ { x: 160, y: 136, r: 15 } ], ambiente: true,
          texto: "Um casaco pesado e um chapéu. O casaco é grande demais para o dono da casa.",
          texto2: "O casaco sumiu. O chapéu ficou.",
          por_loop: [
            "O casaco tem um bolso furado. Há algo lá dentro.",
            "O chapéu está virado para o outro lado.",
            "O cabideiro está no lugar. Sempre esteve."
          ] },
        { key: "espelho", cena: 2, x0: 600, y0: 80, x1: 700, y1: 220, nome: "O espelho",
          dica: "Observe a marca de dedo na quina superior do espelho.", pontos: [ { x: 676, y: 104, r: 15 } ], ambiente: true,
          texto: "O espelho está limpo demais. Alguém passou o pano hoje, com cuidado.",
          texto2: "O espelho está embaçado. Atrás, a parede é mais clara.",
          por_loop: [
            "O reflexo demora um instante a mais.",
            "Há uma marca de dedo na quina, pequena.",
            "O espelho está no lugar. Sempre esteve."
          ] },
        { key: "sapatos", cena: 2, x0: 360, y0: 320, x1: 430, y1: 336, nome: "Os sapatos",
          dica: "Observe o alinhamento de cada sapato voltado para a saída.", pontos: [ { x: 376, y: 328, r: 14 }, { x: 414, y: 328, r: 14 } ], meio: "O pé esquerdo está alinhado para a porta. Veja o par ao lado.", ambiente: true,
          texto: "Dois sapatos, lado a lado, virados para a porta. Alguém saiu e não voltou.",
          texto2: "Um sapato só. O outro está debaixo do espelho.",
          por_loop: [
            "Os sapatos estão trocados de pé.",
            "Há um terceiro sapato, pequeno, atrás dos dois.",
            "Os sapatos estão no lugar. Sempre estiveram."
          ] },
        { key: "carta", cena: 2, x0: 250, y0: 380, x1: 286, y1: 396, nome: "A carta no chão",
          dica: "Aproxime o olhar da caligrafia no envelope caído.", pontos: [ { x: 268, y: 388, r: 15 } ], ambiente: true,
          texto: "Uma carta sem selo, caída junto à porta. A letra é a sua, detetive.",
          texto2: "A carta está no mesmo lugar. O dobramento mudou.",
          por_loop: [
            "A carta fala do rio. Da margem.",
            "A carta não tem letra nenhuma. Só uma marca de água.",
            "A carta está no lugar. Sempre esteve."
          ] }
    ];

    // Caso 2: onde estão os detalhes que mudaram (as outras áreas não têm ponto)
    global.int_pontos2 = {
        relogio: [ { x: 345, y: 110, r: 16 } ],
        porta:   [ { x: 720, y: 206, r: 18 } ],
        xicara:  [ { x: 485, y: 254, r: 18 } ],
        chao:    [ { x: 546, y: 408, r: 20 } ]
    };

    global.int_neighbor = "Vizinha: “Às 21h06. Eu sei porque tinha acabado de dar nove na televisão. A porta bateu uma vez, seca, daquele jeito que a gente conhece sem saber de onde. Eu não ouvi os passos. Passos eu ouviria.”";

    global.int_theories = [
        { t: "Um ladrão profissional que limpou tudo.", ok: false, f: "Isso não explica o relógio parado na hora exata nem a porta gasta. Um ladrão não repete a mesma cena." },
        { t: "Um crime planejado com muito cuidado, e só.", ok: false, f: "Cuidado explica a limpeza, mas não explica a vizinha ter a sensação de já ter ouvido aquilo." },
        { t: "Alguém está repetindo essa cena até ela ficar perfeita.", ok: true, f: "Os rastros sugerem que este crime não aconteceu uma vez só." }
    ];

    // ---------- paleta da casa: NOITE ÂMBAR ----------
    // Parede, chão, tecido e metal saem do verde-sálvia/azulado e vêm para o
    // âmbar queimado. O FRIQUE fica onde a direção pede contraste: vidro/janela
    // (vidro) e o azul da noite. Madeiras, luz e o fio vermelho não mudam.
    global.int_pal = {
        ink:      make_color_rgb(26, 28, 25),
        pale:     make_color_rgb(216, 201, 161),
        chalk:    make_color_rgb(236, 223, 196),
        papel:    make_color_rgb(224, 207, 170),
        mad_esc:  make_color_rgb(76, 48, 30),
        mad_med:  make_color_rgb(120, 76, 44),
        mad_clar: make_color_rgb(150, 100, 60),
        mad_neg:  make_color_rgb(46, 40, 36),
        pare_clar: make_color_rgb(148, 124,  92),
        pare_esc:  make_color_rgb(103,  88,  73),
        reboco:   make_color_rgb(93, 83, 71),
        asso_esc: make_color_rgb(58, 60, 72),
        asso_med: make_color_rgb(66, 64, 80),
        asso_clar:make_color_rgb(78, 74, 90),
        tecido:   make_color_rgb(141, 117,  84),
        tec_esc:  make_color_rgb(94, 80, 72),
        tec_clar: make_color_rgb(172, 147, 109),
        metal:    make_color_rgb(89, 81, 71),
        met_esc:  make_color_rgb(48, 46, 44),
        vidro:    make_color_rgb(72, 116, 158),
        luz:      make_color_rgb(255, 198, 96),
        luz2:     make_color_rgb(224, 106, 38),
        fio:      make_color_rgb(190, 46, 52),
        marca:    make_color_rgb(66, 59, 64),
        sombra:   make_color_rgb(10, 11, 9)
    };
    // Paleta das matrizes de texto (1 caractere = 1 pixel; a escala vem de global.int_f)
    global.int_mpal = {
        K: make_color_rgb(26, 28, 25),
        T: make_color_rgb(148, 124, 92),
        E: make_color_rgb(94, 80, 72),
        t: make_color_rgb(172, 147, 109),
        M: make_color_rgb(120, 76, 44),
        m: make_color_rgb(150, 100, 60),
        P: make_color_rgb(216, 201, 161),
        V: make_color_rgb(72, 116, 158),
        v: make_color_rgb(103, 88, 73),
        L: make_color_rgb(255, 198, 96),
        A: make_color_rgb(89, 81, 71),
        a: make_color_rgb(48, 46, 44),
        F: make_color_rgb(190, 46, 52),
        B: make_color_rgb(46, 40, 36)
    };
    global.int_row_mesa = [
        "....................",
        "....................",
        "..KKKKKKKKKKKKKKKK..",
        ".KMMMMMMMMMMMMMMMMK.",
        ".KmMMMMMMMMMMMMMMmK.",
        ".KKKKKKKKKKKKKKKKKK.",
        "..KEEEEEEEEEEEEEEK..",
        "..KEEEEEEEEEEEEEEK..",
        "..KKKKKKKKKKKKKKKK..",
        "..KK............KK..",
        "..KK............KK..",
        "..KK............KK..",
        "..KK............KK..",
        "..KK............KK..",
        "..KK............KK..",
        "..KK............KK..",
        ".KKKK..........KKKK.",
        "....................",
    ];
    global.int_row_crist = [
        "..............",
        "..KKKKKKKKKK..",
        ".KMMMMMMMMMMK.",
        ".KMMMMMMMMMMK.",
        ".KKKKKKKKKKKK.",
        ".KVVvVVvVVvVK.",
        ".KvvVvvVvvVvK.",
        ".KKKKKKKKKKKK.",
        ".KMMMMMMMMMMK.",
        ".KKKKKKKKKKKK.",
        ".KVVvVVvVVvVK.",
        ".KvvVvvVvvVvK.",
        ".KKKKKKKKKKKK.",
        ".KMMMMMMMMMMK.",
        ".KKKKKKKKKKKK.",
        ".KMMMMMMMMMMK.",
        ".KKKKKKKKKKKK.",
        "..............",
    ];
    global.int_row_lum = [
        "..........................",
        ".............KK...........",
        ".............KK...........",
        ".............KK...........",
        "............KKKK..........",
        "...........KKKKKK.........",
        "..........KKKKKKKK........",
        ".........KKKKKKKKKK.......",
        ".........KLLLLLLLLK.......",
        "........KLLLLLLLLLLK......",
        "........KLLLLLLLLLLK......",
        ".........KLLLLLLLLK.......",
        "..........KKKKKKKK........",
        "...........KKKKKK.........",
        "............KKKK..........",
        ".............KK...........",
        "..........................",
    ];
    global.int_row_foto = [
        "..............",
        ".KKKKKKKKKKKK.",
        ".KMMMMMMMMMMK.",
        ".KMMPPPPPMMMK.",
        ".KMPPppppPMMK.",
        ".KMPPpKKpPMMK.",
        ".KMPPpKKpPMMK.",
        ".KMPPppppPMMK.",
        ".KMPPPPPPPMMK.",
        ".KMMMMMMMMMMK.",
        ".KKKKKKKKKKKK.",
        "..............",
    ];

    // Fase 1: a casa e repintada so quando o estado muda (loop, caso, pistas)
    global.int_sujou = true;
    global.int_estado_visto = "";
    // Fases 3/4: a casa tem tres cenas (0 sala, 1 cozinha, 2 corredor)
    global.int_cena = 0;
    global.int_tique = -1;
}

// Hash do estado que a arte da casa depende. Se mudar, a surface e repintada.
function int_estado() {
    return string(global.loop) + "|" + string(global.chase_done) + "|"
         + string(global.clues_found) + "|" + string(global.c2_count) + "|"
         + string(global.scarf_found) + "|" + string(global.int_cena);
}

// Para onde a porta deste ponto leva? (-1 = não é porta)
function int_porta(_cena, _sx, _sy) {
    if (_cena == 0) {
        if (interior_hit(_sx, _sy, 0, 120, 40, 296)) return 1;    // cozinha
    } else if (_cena == 1) {
        if (interior_hit(_sx, _sy, 0, 120, 40, 296)) return 0;    // sala
        if (interior_hit(_sx, _sy, 760, 120, 800, 296)) return 2; // corredor
    } else if (_cena == 2) {
        if (interior_hit(_sx, _sy, 0, 120, 40, 296)) return 1;    // cozinha
        if (interior_hit(_sx, _sy, 760, 120, 800, 296)) return 0; // sala
    }
    return -1;
}

function int_troca_cena(_n) {
    global.int_cena = _n;
    global.int_zoom = false;
    global.int_sujou = true;
    som_toca("snd_porta_abre");
}

function interior_enter() {
    global.interior = true;
    global.int_stage = 0;
    global.int_fb = "";
    global.int_zoom = false;
    global.int_zt = 0;
    global.int_zfecha = false;
    global.int_sujou = true;          // a casa muda com o loop e com o caso
    global.int_estado_visto = "";
    global.int_say = "Lazaros entra na sala. Tudo está arrumado demais. Vai ter que procurar nos detalhes.";
    if (global.chase_done) global.int_say = "Lazaros entra na sala e para. Não é a mesma sala que ele lembra.";
    // o tique do relogio, em loop e baixinho, enquanto ele esta na casa
    var _t = asset_get_index("snd_tique");
    if (_t != -1) {
        global.int_tique = audio_play_sound(_t, 0, true);
        audio_sound_gain(global.int_tique, 0.16, 0);
    }
}

function interior_exit() {
    global.interior = false;
    global.int_zoom = false;
    if (variable_global_exists("int_tique") && audio_is_playing(global.int_tique)) audio_stop_sound(global.int_tique);
    global.int_tique = -1;
}

function interior_hit(_x, _y, _x0, _y0, _x1, _y1) {
    return (_x >= _x0 && _x <= _x1 && _y >= _y0 && _y <= _y1);
}

// ---------- anotação ----------
// Anota a pista no caderno (Caso 1) ou a mudança (Caso 2)
function interior_registra(_c) {
    if (_c.key == "foto") {
        var _txt = int_decor_texto(_c);
        ev_achar("foto", global.loop);
        if (!variable_struct_exists(global.int_found, "foto")) {
            global.int_found[$ "foto"] = true;
            if (!lp_ja_anotado(_txt)) array_push(global.notebook, _txt);
            global.evidence_data[? "foto"] = _txt;
            tl_add("ev_foto", -1, _txt, "exame", "Lazaros", "foto", 3, global.loop, false, "Casa do crime");
            sfx(snd_pista);
        }
        global.int_say = _txt;
        som_toca_varios(["snd_item", "snd_item_metalico"]);
        return;
    }

    // memoria do detetive: a evidencia (ou a anomalia do Caso 2) entra no mural
    var _eid = ev_id_do_caso(_c.key);
    ev_achar(_eid, global.loop);
    tl_da_evidencia(_eid);

    if (global.chase_done) {
        if (!variable_struct_exists(global.c2_texts, _c.key)) return;
        var _txt = global.c2_texts[$ _c.key];
        if (!variable_struct_exists(global.c2_found, _c.key)) {
            global.c2_found[$ _c.key] = true;
            global.c2_count += 1;
            sfx(snd_pista);
            // o caderno e memoria (nao zera com o loop): nao anotar duas vezes
            if (!lp_ja_anotado(_txt)) array_push(global.notebook, _txt);
            global.evidence_data[? _c.key] = _txt;
        }
        global.int_say = _txt;
        som_toca_varios(["snd_item", "snd_item_metalico"]);
        return;
    }
    if (!variable_struct_exists(global.int_found, _c.key)) {
        global.int_found[$ _c.key] = true;
        global.clues_found += 1;
        sfx(snd_pista);
        // o caderno e memoria (nao zera com o loop): nao anotar duas vezes
        if (!lp_ja_anotado(_c.text)) array_push(global.notebook, _c.text);
        global.evidence_data[? _c.key] = _c.text;
    }
    global.int_say = _c.text;
    som_toca_varios(["snd_item", "snd_item_metalico"]);
}

// M9 — a leitura do objeto decorativo muda com o estado (Caso 2) e com o loop.
function int_decor_texto(_d) {
    var _t = _d.texto;
    if (global.chase_done && variable_struct_exists(_d, "texto2")) _t = _d.texto2;
    if (global.loop >= 1 && variable_struct_exists(_d, "por_loop")) {
        var _p = _d.por_loop;
        _t += " " + _p[(global.loop - 1) mod array_length(_p)];
    }
    if (lp_diff().total > 0) _t += " (A casa mudou desde o loop anterior.)";
    return _t;
}

// ---------- vista de perto ----------
// Os pontos de prova do Caso 2; as áreas sem ponto não mudaram
function interior_pontos(_c) {
    if (_c.key == "foto") return _c.pontos;
    // detalhe de ambiente (cozinha/corredor) tem os seus pontos nos dois casos
    if (variable_struct_exists(_c, "ambiente")) return _c.pontos;
    if (global.chase_done) {
        if (!variable_struct_exists(global.int_pontos2, _c.key)) return [];
        return global.int_pontos2[$ _c.key];
    }
    return _c.pontos;
}

// Qual objeto está sob o ponto da cena (pistas primeiro, depois os decorativos)
function interior_objeto_em(_sx, _sy) {
    for (var i = 0; i < array_length(global.int_clues); i++) {
        var _c = global.int_clues[i];
        if (variable_struct_exists(_c, "cena") && _c.cena != global.int_cena) continue;
        if (interior_hit(_sx, _sy, _c.x0, _c.y0, _c.x1, _c.y1)) return _c;
    }
    for (var j = 0; j < array_length(global.int_decor); j++) {
        var _d = global.int_decor[j];
        if (variable_struct_exists(_d, "cena") && _d.cena != global.int_cena) continue;
        if (interior_hit(_sx, _sy, _d.x0, _d.y0, _d.x1, _d.y1)) return _d;
    }
    return undefined;
}

// Centro da vista: entre o meio do objeto e o detalhe da etapa, para o detalhe
// sempre aparecer sem ficar colado no centro (a procura é manual)
function interior_zoom_centro(_c, _etapa) {
    var _ox = (_c.x0 + _c.x1) / 2;
    var _oy = (_c.y0 + _c.y1) / 2;
    var _pontos = interior_pontos(_c);
    if (array_length(_pontos) == 0) return [ _ox, _oy ];
    var _a = _pontos[_etapa];
    return [ lerp(_ox, _a.x, 0.5), lerp(_oy, _a.y, 0.5) ];
}

// Abre a vista de perto de um objeto
function interior_zoom_open(_c) {
    if (array_length(interior_pontos(_c)) == 0) {
        global.int_say = "Igual ao que eu lembro. Ele não mexeu aqui.";
        som_toca("snd_clique_tonal");
        return;
    }
    global.int_zoom = true;
    global.int_zkey = _c.key;
    global.int_zc = _c;
    global.int_zetapa = 0;
    global.int_zt = 0;                 // a lupa entra devagar, como um olhar
    global.int_zfecha = false;
    var _ct = interior_zoom_centro(_c, 0);
    global.int_zcx = _ct[0];
    global.int_zcy = _ct[1];
    global.int_say = (global.chase_done && variable_struct_exists(_c, "dica2")) ? _c.dica2 : _c.dica;
    som_toca("snd_item");
    if (_c.key == "xicara") som_toca("snd_fumo");      // o chá ainda fumega
    if (_c.key == "janela") som_toca("snd_poeira");    // a poeira do parapeito
}

function interior_zoom_close() {
    global.int_zfecha = true;         // sai devagar
    som_toca("snd_clique_tonal");
}

// Converte o clique da tela para a coordenada da cena dentro da vista de perto
function interior_zoom_cena(_gx, _gy) {
    var _sw = INT_ZW / INT_ZZ;
    var _sh = INT_ZH / INT_ZZ;
    var _sx = clamp(global.int_zcx - _sw / 2, 0, 800 - _sw);
    var _sy = clamp(global.int_zcy - _sh / 2, 0, 440 - _sh);
    return [ _sx + (_gx - INT_ZX) / INT_ZZ, _sy + (_gy - INT_ZY) / INT_ZZ ];
}

// Clique dentro da vista de perto: acertou o detalhe?
function interior_zoom_click(_gx, _gy) {
    if (global.int_zt < 1) return;      // ainda abrindo
    var _p = interior_zoom_cena(_gx, _gy);
    var _pontos = interior_pontos(global.int_zc);
    var _alvo = _pontos[global.int_zetapa];
    var _dx = _p[0] - _alvo.x;
    var _dy = _p[1] - _alvo.y;
    if (_dx * _dx + _dy * _dy <= _alvo.r * _alvo.r) {
        if (global.int_zetapa + 1 < array_length(_pontos)) {
            global.int_zetapa += 1;
            var _ct = interior_zoom_centro(global.int_zc, global.int_zetapa);
            global.int_zcx = _ct[0];
            global.int_zcy = _ct[1];
            global.int_say = variable_struct_exists(global.int_zc, "meio") ? global.int_zc.meio : "Continue examinando este objeto.";
            som_toca("snd_item");
            return;
        }
        var _c = global.int_zc;
        interior_zoom_close();
        if (_c.key == "foto") {
            interior_registra(_c);
            return;
        }
        if (variable_struct_exists(_c, "ambiente")) {
            // detalhe de ambiente: examina, mas não entra no caderno de pistas
            global.int_say = int_decor_texto(_c);
            som_toca("snd_item");
            return;
        }
        interior_registra(_c);
        return;
    }
    var _dir_hint = "";
    if (abs(_dx) > abs(_dy)) _dir_hint = (_dx > 0) ? "Olhe mais à esquerda." : "Olhe mais à direita.";
    else _dir_hint = (_dy > 0) ? "Olhe mais acima." : "Olhe mais abaixo.";
    global.int_say = "Nada relevante nesse ponto. " + _dir_hint;
    som_toca("snd_clique_tonal");
}

// Chamada todo frame pelo obj_clock enquanto global.interior for true
function interior_step() {
    // O inventario aberto fica por cima da casa: nem o clique nos slots nem o
    // Esc que fecha a jaqueta podem chegar aos objetos da cena.
    if (global.inv_open) return;
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _click = mouse_check_button_pressed(mb_left);
    var _esc = keyboard_check_pressed(vk_escape);

    // a lupa abre e fecha devagar (o olhar do detetive)
    if (global.int_zoom) {
        global.int_zt = clamp(global.int_zt + (global.int_zfecha ? -0.09 : 0.09), 0, 1);
        if (global.int_zfecha && global.int_zt <= 0) {
            global.int_zoom = false;
            global.int_zkey = "";
            global.int_zc = undefined;
            global.int_zetapa = 0;
            global.int_zfecha = false;
        }
    }

    // Fase 1: a casa é repintada quando o estado que a arte depende muda
    var _est = int_estado();
    if (_est != global.int_estado_visto) {
        global.int_estado_visto = _est;
        global.int_sujou = true;
    }

    if (global.int_stage != 0) {
        if (global.int_stage == 1) {
            if (_esc) { global.int_stage = 0; return; }
            if (!_click) return;
            for (var j = 0; j < array_length(global.int_theories); j++) {
                var _y0 = 170 + j * 84;
                if (interior_hit(_gx, _gy, 40, _y0, 800, _y0 + 68)) {
                    var _th = global.int_theories[j];
                    global.int_fb = _th.f;
                    if (_th.ok) { global.int_stage = 2; global.case1_done = true; som_toca_varios(["snd_estrela", "snd_moeda"]); }
                    else som_toca("snd_negado");
                    return;
                }
            }
        } else {
            if (_esc || (_click && interior_hit(_gx, _gy, 40, 440, 340, 490))) {
                interior_exit();
                if (!global.chase_done) chase_start();   // ao fechar o Caso 1 começa a perseguição
            }
        }
        return;
    }

    // Estágio 0: exploração
    if (_esc) {
        if (global.int_zoom) interior_zoom_close();
        else interior_exit();
        return;
    }
    if (!_click) return;
    if (interior_hit(_gx, _gy, 860, 90, 1258, 500)) { notebook_open(); return; }

    // Dentro da vista de perto só ela responde
    if (global.int_zoom) { interior_zoom_click(_gx, _gy); return; }

    // Painel direito
    if (!global.int_talked && global.clues_found >= 3 && interior_hit(_gx, _gy, 860, 540, 1258, 580)) {
        global.int_talked = true;
        global.int_say = global.int_neighbor;
        if (!lp_ja_anotado(global.int_neighbor)) {
            array_push(global.notebook, global.int_neighbor);
            nb_mark_new(1, "vizinha");
        }
        som_toca("snd_item");
        return;
    }
    if (global.chase_done && global.c2_count >= global.c2_total && !global.case2_done && interior_hit(_gx, _gy, 860, 590, 1258, 630)) {
        global.case2_done = true;
        global.int_stage = 2;
        return;
    }
    if (!global.chase_done && global.clues_found >= 6 && global.int_talked && interior_hit(_gx, _gy, 860, 590, 1258, 630)) {
        global.int_stage = 1;
        global.int_fb = "";
        return;
    }
    if (interior_hit(_gx, _gy, 860, 640, 1258, 680)) { interior_exit(); return; }

    // Portas entre os cômodos (sala <-> cozinha <-> corredor)
    var _pr = int_porta(global.int_cena, _gx - INT_OX, _gy - INT_OY);
    if (_pr >= 0) { int_troca_cena(_pr); return; }

    // Cena: o que será que é isso?
    var _obj = interior_objeto_em(_gx - INT_OX, _gy - INT_OY);
    if (is_undefined(_obj)) {
        global.int_say = "Nada aqui além da poeira.";
        som_toca("snd_clique_tonal");
        return;
    }
    if (variable_struct_exists(_obj, "pontos")) {
        if (!variable_struct_exists(_obj, "ambiente")) {
            var _ja = variable_struct_exists(global.chase_done ? global.c2_found : global.int_found, _obj.key);
            if (_ja) {
                global.int_say = "Já anotado: " + (global.chase_done ? global.c2_texts[$ _obj.key] : _obj.text);
                som_toca("snd_clique_tonal");
                return;
            }
        }
        interior_zoom_open(_obj);
        return;
    }
    global.int_say = int_decor_texto(_obj);   // decorativo: não anota (M9)
    som_toca("snd_clique_tonal");
}

// ---------- desenho ----------
// Os helpers abaixo desenham na superfície atual, dividindo as coordenadas da
// cena por global.int_f (INT_PS na superfície pequena, 1 na grande 1:1).
function interior_rect(_x0, _y0, _x1, _y1, _col) {
    draw_set_color(_col);
    draw_rectangle(round(_x0 / global.int_f), round(_y0 / global.int_f), round(_x1 / global.int_f) - 1, round(_y1 / global.int_f) - 1, false);
}
function interior_line(_x0, _y0, _x1, _y1, _w, _col) {
    draw_set_color(_col);
    draw_line_width(round(_x0 / global.int_f), round(_y0 / global.int_f), round(_x1 / global.int_f), round(_y1 / global.int_f), max(1, round(_w / global.int_f)));
}
function interior_circle(_x, _y, _r, _col) {
    draw_set_color(_col);
    draw_circle(round(_x / global.int_f), round(_y / global.int_f), max(1, round(_r / global.int_f)), false);
}
function interior_frame(_x0, _y0, _x1, _y1, _w, _col) {
    interior_line(_x0, _y0, _x1, _y0, _w, _col);
    interior_line(_x1, _y0, _x1, _y1, _w, _col);
    interior_line(_x1, _y1, _x0, _y1, _w, _col);
    interior_line(_x0, _y1, _x0, _y0, _w, _col);
}
// Vinheta: molduras escuras que afundam as bordas da cena, dando profundidade.
function int_vinheta(_x0, _y0, _x1, _y1, _forca) {
    var _p = 8;
    for (var i = 0; i < _p; i++) {
        var _f = i / _p;
        var _ix = (_x1 - _x0) * 0.5 * _f * 0.5;
        var _iy = (_y1 - _y0) * 0.5 * _f * 0.5;
        var _a0 = _x0 + _ix, _b0 = _y0 + _iy, _a1 = _x1 - _ix, _b1 = _y1 - _iy;
        var _esp = 2 + 3 * (1 - _f);
        draw_set_alpha(_forca * (1 - _f) * 0.35);
        draw_set_color(c_black);
        draw_rectangle(_a0, _b0, _a1, _b0 + _esp, false);
        draw_rectangle(_a0, _b1 - _esp, _a1, _b1, false);
        draw_rectangle(_a0, _b0, _a0 + _esp, _b1, false);
        draw_rectangle(_a1 - _esp, _b0, _a1, _b1, false);
    }
    draw_set_alpha(1);
}

function interior_button(_x0, _y0, _x1, _y1, _label, _col, _txt, _hover) {
    draw_set_alpha(1);
    draw_set_color(_hover ? merge_color(_col, c_white, 0.15) : _col);
    draw_rectangle(_x0, _y0, _x1, _y1, false);
    draw_set_color(_txt);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text((_x0 + _x1) / 2, (_y0 + _y1) / 2, _label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// Pinta a cena nas duas superfícies: a pequena (pixelada, o visual de sempre)
// e a grande 800x440 em 1:1, que alimenta o recorte da vista de perto.
function interior_pinta_cena() {
    // A casa só é repintada quando algo muda (loop, caso, pistas). Assim a
    // camada de detalhe da lupa, que tem muitos pixels, não custa por frame.
    if (!global.int_sujou && surface_exists(global.int_surf) && surface_exists(global.int_full)) return;

    var _sw = ceil(800 / INT_PS);
    var _sh = ceil(440 / INT_PS);
    if (!surface_exists(global.int_surf)) global.int_surf = surface_create(_sw, _sh);
    if (!surface_exists(global.int_full)) global.int_full = surface_create(800, 440);

    // Uma surface por vez: surface_set_target() empilha e cada set precisa do
    // seu surface_reset_target() (senão sobra alvo na pilha: "Unbalanced surface stack")
    global.int_f = INT_PS;
    surface_set_target(global.int_surf);
    draw_clear_alpha(c_black, 0);
    interior_pinta_geral();
    surface_reset_target();

    global.int_f = 1;
    surface_set_target(global.int_full);
    draw_clear_alpha(c_black, 0);
    interior_pinta_geral();
    interior_pinta_detalhe();   // 1 unidade: só aparece na lupa
    surface_reset_target();

    global.int_f = INT_PS;
    global.int_sujou = false;
}

// ---------- Fase 1: a casa desenhada como um cômodo habitado ----------
// Duas camadas:
//   interior_pinta_geral()  -> múltiplos de 3 (a grade 267x147 que aparece na tela)
//   interior_pinta_detalhe() -> 1 unidade (só existe na lupa, que amplia 2,5x)
function int_rect_a(_x0, _y0, _x1, _y1, _col, _a) {
    draw_set_color(_col);
    draw_set_alpha(_a);
    draw_rectangle(round(_x0 / global.int_f), round(_y0 / global.int_f),
                   round(_x1 / global.int_f) - 1, round(_y1 / global.int_f) - 1, false);
    draw_set_alpha(1);
}
function int_px(_x, _y, _col) {
    draw_set_color(_col);
    var _p = round(_x / global.int_f);
    var _q = round(_y / global.int_f);
    draw_rectangle(_p, _q, _p, _q, false);
}
// Matriz de texto: 1 caractere = 1 pixel da superfície (na geral) ou 3 (na lupa)
function int_rows(_rows, _x, _y) {
    var _passo = (global.int_f == 1) ? 3 : 1;
    var _ox = round(_x / global.int_f);
    var _oy = round(_y / global.int_f);
    for (var r = 0; r < array_length(_rows); r++) {
        var _line = _rows[r];
        var _n = string_length(_line);
        for (var c = 1; c <= _n; c++) {
            var _ch = string_char_at(_line, c);
            if (_ch == "." || _ch == " ") continue;
            var _col = global.int_mpal[$ _ch];
            if (is_undefined(_col)) continue;
            draw_set_color(_col);
            draw_rectangle(_ox + (c - 1) * _passo, _oy + r * _passo,
                           _ox + c * _passo - 1, _oy + (r + 1) * _passo - 1, false);
        }
    }
}

// Variante visual deste elemento no loop atual (0, 1 ou 2). O loop 0 fica na 0.
function int_v(_key) {
    if (global.loop <= 0) return 0;
    return (global.loop - 1) mod 3;
}
// Trapézio com o topo deslocado em _dx (o quadro torto)
function int_quad(_x0, _y0, _x1, _y1, _dx, _col) {
    var _f = global.int_f;
    var _ax = round((_x0 + _dx) / _f), _ay = round(_y0 / _f);
    var _bx = round((_x1 + _dx) / _f), _by = round(_y1 / _f);
    var _cx = round(_x1 / _f), _cy = round(_y1 / _f);
    var _dx2 = round(_x0 / _f), _dy2 = round(_y0 / _f);
    draw_set_color(_col);
    // duas triangulos: o quadro torto (draw_polygon nao existe no GML)
    draw_triangle(_ax, _ay, _bx, _by, _cx, _cy, false);
    draw_triangle(_ax, _ay, _cx, _cy, _dx2, _dy2, false);
}

// 0 = sala, 1 = cozinha, 2 = corredor
function interior_pinta_geral() {
    if (global.int_cena == 1) { interior_pinta_cozinha(); return; }
    if (global.int_cena == 2) { interior_pinta_corredor(); return; }
    interior_pinta_sala();
}

function interior_pinta_sala() {
    var P = global.int_pal;

    // ---------- parede ----------
    interior_rect(0, 0, 800, 296, P.pare_clar);
    for (var _fx = 0; _fx < 800; _fx += 24) interior_rect(_fx, 0, _fx + 6, 296, P.pare_esc);
    interior_rect(0, 276, 800, 296, P.pare_esc);          // desgaste junto ao rodapé
    interior_rect(56, 250, 96, 286, P.reboco);             // humidade
    interior_rect(570, 240, 610, 280, P.reboco);
    interior_line(64, 8, 70, 30, 2, P.mad_neg);            // rachadura no canto
    interior_line(70, 30, 62, 44, 2, P.mad_neg);
    interior_line(62, 44, 74, 58, 2, P.mad_neg);
    // rodapé
    interior_rect(0, 296, 800, 306, P.mad_esc);
    interior_rect(0, 296, 800, 299, P.mad_neg);
    interior_line(30, 302, 120, 302, 1, P.mad_neg);
    interior_line(400, 303, 520, 303, 1, P.mad_neg);

    // ---------- chão de tábuas ----------
    for (var _tx = 0; _tx < 800; _tx += 24) {
        var _tom = ((_tx div 24) mod 2 == 0) ? P.asso_med : P.asso_esc;
        interior_rect(_tx, 306, _tx + 24, 440, _tom);
        interior_rect(_tx, 306, _tx + 24, 309, P.asso_clar);
        interior_rect(_tx + 22, 306, _tx + 24, 440, P.mad_neg);
    }
    for (var _jy = 346; _jy < 440; _jy += 40) interior_rect(0, _jy, 800, _jy + 2, P.mad_neg);
    // veios
    interior_line(60, 320, 90, 322, 1, P.mad_neg);
    interior_line(300, 360, 360, 358, 1, P.mad_neg);
    interior_line(640, 330, 700, 332, 1, P.mad_neg);

    // ---------- luz da janela (fria) ----------
    // O mesmo fator da poça dinâmica: o vidro e o chão não discordam no loop.
    var _ext = interior_luz_externa((variable_global_exists("loop") && is_real(global.loop)) ? floor(global.loop) : 0);
    int_rect_a(80, 306, 230, 400, P.vidro, 0.10 * _ext);
    int_rect_a(140, 306, 148, 400, P.sombra, 0.10);
    int_rect_a(190, 306, 198, 400, P.sombra, 0.10);

    // ---------- sofá ----------
    int_rect_a(60, 318, 230, 326, P.sombra, 0.25);
    interior_rect(60, 235, 230, 288, P.tec_esc);
    interior_rect(66, 241, 224, 284, P.tecido);
    interior_rect(60, 288, 230, 320, P.tec_esc);
    interior_rect(66, 292, 224, 318, P.tecido);
    interior_rect(84, 294, 150, 316, P.tec_clar);
    interior_rect(154, 294, 220, 316, P.tec_clar);
    interior_rect(60, 235, 76, 320, P.tec_esc);
    interior_rect(63, 238, 73, 318, P.tecido);
    interior_rect(214, 235, 230, 320, P.tec_esc);
    interior_rect(217, 238, 227, 318, P.tecido);
    interior_line(110, 241, 110, 284, 1, P.tec_esc);       // pregas
    interior_line(170, 241, 170, 284, 1, P.tec_esc);
    interior_rect(142, 254, 146, 258, P.mad_neg);          // botão faltando
    interior_line(196, 300, 204, 314, 2, P.fio);           // fio preso no estofo
    interior_line(204, 314, 210, 318, 2, P.fio);

    // ---------- janela ----------
    interior_rect(52, 62, 238, 228, P.mad_esc);
    interior_rect(58, 68, 232, 222, P.vidro);
    interior_rect(143, 68, 149, 222, P.mad_esc);
    interior_rect(58, 142, 232, 148, P.mad_esc);
    // Trinco metalico visivel no cruzamento central da janela
    interior_rect(138, 138, 154, 152, P.met_esc);
    interior_rect(140, 141, 152, 149, P.metal);
    interior_rect(144, 143, 152, 147, P.luz);
    int_rect_a(70, 80, 110, 200, P.pale, 0.10);            // reflexo
    int_rect_a(160, 90, 200, 180, P.pale, 0.06);
    interior_rect(48, 228, 242, 240, P.mad_med);           // parapeito
    interior_rect(48, 228, 242, 232, P.mad_clar);
    // Camada visivel de poeira no parapeito com retalho limpo onde alguem tocou (154..182)
    int_rect_a(54, 229, 152, 238, P.chalk, 0.34);
    int_rect_a(184, 229, 204, 238, P.chalk, 0.34);
    interior_rect(154, 230, 182, 238, P.mad_esc);          // retalho sem poeira
    interior_rect(206, 216, 220, 228, P.mad_med);          // vaso
    interior_line(213, 216, 208, 204, 2, P.tecido);
    interior_line(213, 216, 218, 202, 2, P.tecido);
    interior_rect(46, 56, 66, 232, P.tec_esc);             // cortina caída
    interior_rect(48, 58, 64, 230, P.tecido);
    interior_line(56, 58, 56, 230, 1, P.tec_esc);
    var _cv = int_v("cortina");
    if (_cv == 1) {                                        // aberta: cobre mais o vidro
        interior_rect(66, 56, 90, 232, P.tec_esc);
        interior_rect(68, 58, 88, 230, P.tecido);
    }
    interior_rect(228, 56, 246, 140, P.tec_esc);           // cortina recolhida
    interior_rect(230, 58, 244, 138, P.tecido);

    // ---------- fotografia ----------
    int_rows(global.int_row_foto, 252, 84);
    if (int_v("foto") == 2) {                              // o rosto voltou
        interior_rect(266, 92, 272, 104, P.pale);
        interior_rect(268, 94, 270, 102, P.tecido);
    }

    // ---------- relógio ----------
    interior_circle(345, 110, 47, P.mad_esc);
    interior_circle(345, 110, 41, P.mad_med);
    interior_circle(345, 110, 36, P.papel);
    interior_line(345, 78, 345, 84, 2, P.ink);
    interior_line(345, 136, 345, 142, 2, P.ink);
    interior_line(313, 110, 319, 110, 2, P.ink);
    interior_line(371, 110, 377, 110, 2, P.ink);
    if (global.chase_done) {
        interior_line(345, 110, 321, 110, 5, P.ink);       // 21h02
        interior_line(345, 110, 352, 77, 5, P.ink);
    } else {
        interior_line(345, 110, 345, 78, 5, P.ink);        // 21h07
        interior_line(345, 110, 366, 118, 5, P.ink);
    }
    // Compartimento da bateria na base do relogio (tampa entreaberta + pilha nova visivel)
    interior_rect(329, 146, 361, 162, P.mad_neg);
    interior_rect(334, 148, 356, 159, P.met_esc);
    interior_rect(339, 150, 351, 158, P.luz2);             // corpo cobre da pilha nova
    interior_rect(349, 151, 354, 157, P.luz);              // polo positivo
    interior_rect(326, 158, 356, 163, P.metal);            // tampa solta/entreaberta

    // ---------- quadro (a inclinação muda a cada loop) ----------
    var _qdx = (int_v("quadro") == 0) ? 3 : ((int_v("quadro") == 1) ? 0 : 7);
    int_rect_a(436 + _qdx, 76, 566 + _qdx, 196, P.sombra, 0.20);
    int_quad(430, 70, 560, 190, _qdx, P.mad_med);
    int_quad(437, 77, 553, 183, _qdx, P.mad_esc);
    int_quad(441, 81, 549, 179, _qdx, P.pale);            // céu
    int_quad(441, 130, 549, 179, _qdx, P.tecido);        // colina
    int_quad(441, 150, 500, 179, _qdx, P.vidro);         // rio
    interior_circle(528 + _qdx, 100, 12, P.luz);         // sol
    interior_line(441 + _qdx, 128, 549 + _qdx, 128, 1, P.pare_esc);

    // ---------- mesinha ----------
    int_rows(global.int_row_mesa, 240, 270);
    var _gv = int_v("gaveta");
    if (_gv == 1) {
        interior_rect(246, 288, 294, 296, P.mad_med);      // gaveta fechada
    } else {
        interior_rect(246, 288, 294, 294, P.mad_neg);      // fresta da gaveta
        interior_rect(246, 294, 294, 299, P.mad_med);      // gaveta entreaberta
        if (_gv == 2) interior_rect(268, 280, 288, 292, P.papel);  // recibo virado
        else interior_rect(270, 282, 286, 290, P.papel);   // recibo saindo
    }
    interior_rect(258, 252, 282, 270, P.metal);            // bule frio
    interior_rect(262, 248, 278, 254, P.met_esc);          // tampa
    interior_line(282, 256, 290, 252, 3, P.metal);         // bico
    interior_rect(252, 262, 258, 268, P.pale);             // xícara lavada

    // ---------- mesa de centro ----------
    int_rect_a(430, 306, 560, 312, P.sombra, 0.25);
    interior_rect(430, 250, 560, 264, P.mad_esc);
    interior_rect(430, 250, 560, 254, P.mad_clar);
    interior_rect(445, 264, 455, 310, P.mad_esc);
    interior_rect(535, 264, 545, 310, P.mad_esc);
    interior_circle(485, 254, 11, P.mad_neg);              // marca da xícara (visível no Caso 2)
    if (!global.chase_done) {
        interior_rect(468, 216, 502, 252, P.mad_neg);      // xícara
        interior_rect(472, 220, 498, 248, P.pale);
        interior_rect(472, 220, 498, 228, P.chalk);        // chá
        interior_line(482, 214, 478, 204, 2, P.chalk);     // fumo
        interior_line(478, 204, 484, 194, 2, P.chalk);
        interior_line(492, 214, 488, 204, 2, P.chalk);
        interior_line(488, 204, 494, 194, 2, P.chalk);
        interior_rect(502, 230, 510, 240, P.pale);         // asa
    } else {
        interior_circle(485, 254, 9, P.mad_esc);
        interior_circle(485, 254, 8, P.mad_neg);           // anel úmido onde a xícara estava
        interior_circle(485, 254, 5, P.mad_med);
    }

    // ---------- estante ----------
    int_rect_a(620, 428, 790, 434, P.sombra, 0.25);
    interior_rect(620, 320, 790, 430, P.mad_esc);
    interior_rect(626, 326, 784, 366, P.mad_neg);
    interior_rect(626, 372, 784, 412, P.mad_neg);
    for (var _b = 0; _b < 10; _b++) {
        var _bx = 630 + _b * 15;
        var _cor = (_b mod 3 == 0) ? P.papel : ((_b mod 3 == 1) ? P.tecido : P.luz2);
        interior_rect(_bx, 332 + (_b mod 2) * 4, _bx + 10, 362, _cor);
        interior_rect(_bx + 2, 378 + (_b mod 2) * 4, _bx + 12, 408, _cor);
        interior_rect(_bx, 342, _bx + 10, 346, P.mad_neg);
    }
    interior_rect(700, 366, 712, 380, P.papel);            // página marcada
    interior_rect(740, 306, 760, 320, P.mad_med);          // vaso
    interior_line(750, 306, 744, 296, 2, P.tecido);
    interior_line(750, 306, 756, 294, 2, P.tecido);

    // ---------- cristaleira ----------
    int_rows(global.int_row_crist, 758, 146);
    interior_rect(758, 200, 800, 296, P.mad_esc);
    interior_rect(764, 206, 794, 290, P.mad_med);
    interior_rect(768, 212, 790, 250, P.mad_esc);

    // ---------- tapete ----------
    interior_rect(60, 330, 180, 430, P.tec_esc);
    interior_rect(66, 336, 174, 424, P.papel);
    interior_rect(72, 342, 168, 418, P.tecido);
    interior_rect(78, 348, 162, 412, P.papel);
    interior_rect(84, 354, 156, 406, P.tec_esc);
    interior_line(90, 330, 120, 430, 2, P.tec_esc);        // vinco
    interior_line(60, 330, 60, 430, 1, P.mad_neg);
    interior_line(180, 330, 180, 430, 1, P.mad_neg);

    // ---------- corpo (contorno de giz) ----------
    int_rect_a(196, 430, 422, 438, P.sombra, 0.20);
    interior_circle(230, 372, 20, P.chalk);
    interior_line(250, 372, 330, 360, 4, P.chalk);
    interior_line(330, 360, 400, 382, 4, P.chalk);
    interior_line(400, 382, 330, 392, 4, P.chalk);
    interior_line(330, 392, 255, 384, 4, P.chalk);
    interior_line(300, 362, 296, 332, 4, P.chalk);
    interior_line(310, 390, 318, 416, 4, P.chalk);
    // Detalhes visiveis no tronco e no pulso: gola intacta + relogio de pulso parado
    interior_line(244, 366, 256, 374, 2, P.pale);
    interior_line(244, 382, 256, 374, 2, P.pale);
    interior_circle(296, 334, 8, P.met_esc);               // caixa do relógio de pulso
    interior_circle(296, 334, 6, P.papel);                 // mostrador visível
    interior_circle(318, 416, 4, P.chalk);                 // mão
    interior_circle(296, 326, 4, P.chalk);
    interior_rect(404, 378, 422, 390, P.mad_neg);          // sapato torto
    if (int_v("sapato") == 2) interior_rect(404, 394, 422, 406, P.mad_neg);   // o par
    // facho quente da luminária caindo sobre o corpo: é para onde o olho vai primeiro
    int_rect_a(190, 310, 430, 440, P.luz, 0.07);
    int_rect_a(212, 332, 408, 428, P.luz, 0.07);

    // ---------- chão: limpeza que não deu conta ----------
    if (!global.chase_done) {
        interior_line(450, 390, 488, 390, 3, P.marca);
        interior_line(480, 400, 520, 400, 3, P.marca);
        interior_line(510, 388, 548, 388, 3, P.marca);
        int_rect_a(534, 398, 582, 426, P.mad_neg, 0.48);   // mancha escura visível
        interior_circle(556, 412, 8, P.ink);
        if (int_v("mancha") == 2)                          // no loop 3 ela cresce
            int_rect_a(520, 392, 606, 434, P.mad_neg, 0.30);
    } else {
        // Caso 2: tábuas raspadas/limpas demais onde ficavam a mancha e os riscos
        int_rect_a(518, 390, 578, 426, P.asso_clar, 0.55);
        interior_line(524, 402, 572, 402, 2, P.pale);
        interior_line(528, 414, 568, 414, 2, P.pale);
    }

    // ---------- porta ----------
    int_rect_a(596, 306, 756, 314, P.sombra, 0.25);
    interior_rect(592, 52, 758, 308, P.mad_neg);
    interior_rect(603, 63, 747, 297, P.mad_esc);
    interior_rect(615, 78, 735, 170, P.mad_med);
    interior_rect(615, 185, 735, 285, P.mad_med);
    interior_rect(619, 82, 731, 166, P.mad_esc);
    interior_rect(619, 189, 731, 281, P.mad_esc);
    interior_circle(722, 190, 10, P.luz2);                 // maçaneta gasta/polida
    interior_circle(722, 190, 6, P.luz);
    interior_rect(716, 210, 728, 218, P.met_esc);          // fechadura
    interior_rect(605, 90, 610, 110, P.metal);             // dobradiças
    interior_rect(605, 240, 610, 260, P.metal);
    // Riscos em arco no assoalho logo abaixo da folha da porta (visíveis e alinhados ao ponto)
    interior_line(626, 300, 706, 306, 3, P.chalk);
    interior_line(634, 305, 696, 311, 3, P.mad_neg);
    interior_line(644, 309, 688, 313, 2, P.chalk);
    if (global.chase_done) {                               // fio do cachecol bem visível
        interior_line(722, 190, 714, 214, 6, P.fio);
        interior_line(714, 214, 724, 238, 6, P.fio);
    }

    // ---------- luminária e a luz ----------
    int_rows(global.int_row_lum, 361, 20);
    var _lv = int_v("luz");
    if (_lv == 1) int_rect_a(372, 40, 428, 62, P.sombra, 0.55);   // apagada
    else {
        var _la = (_lv == 2) ? 0.06 : 0.13;                       // fraca ou normal
        int_rect_a(340, 60, 460, 200, P.luz, _la);
        int_rect_a(360, 60, 440, 180, P.luz, _la);
        int_rect_a(380, 60, 420, 160, P.luz, _la);
        int_rect_a(300, 300, 500, 440, P.luz, _la * 0.6);
    }
}

// A cozinha: azulejo, fogão, armário, geladeira, janela pequena e a mesa.
function interior_pinta_cozinha() {
    var P = global.int_pal;
    // parede de azulejo
    interior_rect(0, 0, 800, 296, P.asso_clar);
    for (var _ty = 0; _ty < 296; _ty += 40) {
        for (var _tx = 0; _tx < 800; _tx += 40) {
            var _tom = (((_tx div 40) + (_ty div 40)) mod 2 == 0) ? P.asso_clar : P.asso_med;
            interior_rect(_tx, _ty, _tx + 40, _ty + 40, _tom);
        }
    }
    interior_rect(0, 276, 800, 296, P.pare_esc);
    // chão de ladrilho
    for (var _ty = 306; _ty < 440; _ty += 34) {
        for (var _tx = 0; _tx < 800; _tx += 44) {
            var _tom = (((_tx div 44) + (_ty div 34)) mod 2 == 0) ? P.mad_med : P.mad_esc;
            interior_rect(_tx, _ty, _tx + 44, _ty + 34, _tom);
        }
    }
    // porta para a sala
    interior_rect(0, 120, 40, 296, P.mad_neg);
    interior_rect(6, 126, 34, 290, P.mad_esc);
    interior_rect(10, 132, 30, 200, P.mad_med);
    // porta para o corredor
    interior_rect(760, 120, 800, 296, P.mad_neg);
    interior_rect(766, 126, 794, 290, P.mad_esc);
    interior_rect(770, 132, 790, 200, P.mad_med);
    // fogão
    int_rect_a(60, 318, 240, 326, P.sombra, 0.25);
    interior_rect(60, 180, 240, 320, P.metal);
    interior_rect(60, 180, 240, 200, P.met_esc);
    interior_rect(82, 188, 128, 196, P.ink);               // boca esquerda
    interior_rect(152, 188, 198, 196, P.ink);              // boca direita
    interior_rect(70, 210, 230, 250, P.met_esc);           // forno
    interior_rect(78, 218, 222, 244, P.mad_neg);
    interior_rect(104, 166, 136, 186, P.chalk);            // panela sobre a boca
    interior_rect(104, 182, 136, 187, P.ink);              // fundo queimado
    interior_line(136, 174, 154, 172, 3, P.metal);         // cabo
    // armário de parede
    interior_rect(300, 80, 520, 220, P.mad_esc);
    interior_rect(308, 88, 404, 212, P.mad_med);
    interior_rect(412, 88, 512, 212, P.mad_med);
    interior_rect(405, 88, 411, 212, P.mad_neg);           // fresta entre as portas
    interior_rect(450, 114, 488, 146, P.mad_neg);          // vidro/abertura mostrando pratos
    interior_rect(456, 132, 482, 138, P.chalk);            // prato lascado no topo
    interior_rect(456, 140, 482, 144, P.pale);
    interior_rect(396, 140, 404, 160, P.metal);            // puxadores
    interior_rect(412, 140, 420, 160, P.metal);
    // bancada com gaveta entreaberta
    interior_rect(300, 220, 520, 240, P.mad_esc);
    interior_rect(300, 220, 520, 226, P.mad_clar);
    interior_rect(300, 240, 520, 320, P.mad_esc);
    interior_rect(310, 248, 400, 270, P.mad_med);          // gaveta
    interior_rect(310, 270, 400, 276, P.mad_neg);          // fresta
    interior_rect(320, 266, 350, 280, P.papel);            // recibo
    interior_rect(410, 248, 510, 310, P.mad_med);          // porta do armário baixo
    interior_rect(470, 256, 500, 264, P.metal);
    // geladeira
    int_rect_a(560, 318, 700, 326, P.sombra, 0.25);
    interior_rect(560, 120, 700, 320, P.metal);
    interior_rect(560, 120, 700, 210, P.met_esc);
    interior_rect(568, 128, 692, 204, P.pale);
    interior_rect(568, 218, 692, 312, P.met_esc);
    interior_rect(600, 150, 640, 180, P.luz2);             // ímã / papel
    interior_rect(606, 156, 634, 174, P.papel);
    interior_rect(612, 256, 648, 274, P.mad_neg);          // puxador / vedação inferior
    interior_line(568, 210, 692, 210, 2, P.ink);
    // janela pequena
    interior_rect(700, 60, 780, 180, P.mad_esc);
    interior_rect(706, 66, 774, 174, P.vidro);
    interior_line(740, 66, 740, 174, 3, P.mad_esc);
    int_rect_a(710, 70, 740, 170, P.pale, 0.08);
    interior_circle(740, 120, 7, P.pale);                  // marca no vidro
    // mesa de jantar e cadeiras
    int_rect_a(120, 420, 300, 428, P.sombra, 0.25);
    interior_rect(120, 360, 300, 376, P.mad_med);
    interior_rect(120, 360, 300, 364, P.mad_clar);
    interior_rect(144, 353, 172, 360, P.chalk);            // prato posto
    interior_rect(198, 353, 226, 360, P.pale);             // outro prato virado
    interior_line(198, 355, 226, 355, 2, P.mad_esc);
    interior_rect(132, 376, 142, 424, P.mad_esc);
    interior_rect(288, 376, 298, 424, P.mad_esc);
    interior_rect(60, 380, 100, 400, P.mad_esc);           // cadeira
    interior_rect(60, 340, 100, 380, P.mad_med);
    interior_rect(62, 400, 70, 430, P.mad_esc);
    interior_rect(92, 400, 100, 430, P.mad_esc);
    // lixeira
    int_rect_a(720, 418, 770, 426, P.sombra, 0.25);
    interior_rect(720, 350, 770, 420, P.metal);
    interior_rect(724, 344, 766, 352, P.met_esc);
    interior_rect(730, 356, 750, 370, P.papel);            // papel amassado
    interior_line(750, 358, 762, 366, 2, P.chalk);
    // raro: uma tábua de sol
    int_rect_a(250, 306, 480, 400, P.pale, 0.06);
}

// O corredor de entrada: a porta da rua, o cabideiro, o espelho e os sapatos.
function interior_pinta_corredor() {
    var P = global.int_pal;
    interior_rect(0, 0, 800, 296, P.pare_clar);
    for (var _fx = 0; _fx < 800; _fx += 24) interior_rect(_fx, 0, _fx + 6, 296, P.pare_esc);
    interior_rect(0, 276, 800, 296, P.pare_esc);
    for (var _tx = 0; _tx < 800; _tx += 24) {
        var _tom = ((_tx div 24) mod 2 == 0) ? P.asso_med : P.asso_esc;
        interior_rect(_tx, 306, _tx + 24, 440, _tom);
        interior_rect(_tx, 306, _tx + 24, 309, P.asso_clar);
        interior_rect(_tx + 22, 306, _tx + 24, 440, P.mad_neg);
    }
    for (var _jy = 346; _jy < 440; _jy += 40) interior_rect(0, _jy, 800, _jy + 2, P.mad_neg);
    // portas laterais
    interior_rect(0, 120, 40, 296, P.mad_neg);
    interior_rect(6, 126, 34, 290, P.mad_esc);
    interior_rect(760, 120, 800, 296, P.mad_neg);
    interior_rect(766, 126, 794, 290, P.mad_esc);
    // porta da rua (a entrada)
    int_rect_a(340, 306, 460, 314, P.sombra, 0.25);
    interior_rect(340, 60, 460, 308, P.mad_neg);
    interior_rect(350, 70, 450, 300, P.mad_esc);
    interior_rect(362, 84, 438, 180, P.mad_med);
    interior_rect(362, 196, 438, 288, P.mad_med);
    interior_circle(436, 196, 7, P.metal);
    interior_rect(420, 212, 434, 222, P.met_esc);
    interior_rect(425, 214, 429, 220, P.ink);              // miolo da fechadura sem chave
    interior_line(396, 246, 408, 254, 2, P.mad_clar);      // lasca no batente/folha
    // cabideiro
    interior_rect(100, 100, 220, 108, P.mad_esc);
    interior_rect(110, 108, 116, 150, P.mad_esc);
    interior_rect(204, 108, 210, 150, P.mad_esc);
    interior_rect(118, 112, 150, 118, P.metal);            // ganchos
    interior_rect(150, 118, 172, 150, P.tec_esc);          // casaco
    interior_rect(152, 122, 170, 146, P.tecido);
    interior_rect(155, 134, 165, 142, P.mad_neg);          // bolso rasgado
    interior_rect(180, 116, 206, 134, P.mad_neg);          // chapéu
    interior_rect(186, 108, 200, 118, P.mad_neg);
    // espelho
    interior_rect(600, 80, 700, 220, P.mad_med);
    interior_rect(608, 88, 692, 212, P.vidro);
    int_rect_a(616, 96, 650, 200, P.pale, 0.10);
    int_rect_a(656, 96, 686, 200, P.pale, 0.06);
    interior_circle(676, 104, 6, P.chalk);                 // marca de dedo na quina
    // sapatos
    interior_rect(362, 322, 386, 336, P.mad_neg);
    interior_rect(376, 320, 392, 330, P.mad_esc);
    interior_rect(400, 322, 424, 336, P.mad_neg);
    interior_rect(414, 320, 430, 330, P.mad_esc);
    // carta no chão
    interior_rect(250, 380, 286, 396, P.papel);
    interior_line(252, 384, 284, 384, 1, P.ink);
    interior_line(252, 388, 278, 388, 1, P.ink);
    // tapete de entrada
    interior_rect(300, 340, 500, 430, P.tec_esc);
    interior_rect(308, 348, 492, 422, P.papel);
    interior_rect(316, 356, 484, 414, P.tecido);
}

// Camada de 1 unidade: detalhes visiveis em alta nitidez dentro da vista de perto.
function interior_pinta_detalhe() {
    if (global.int_f != 1) return;
    var P = global.int_pal;

    if (global.int_cena == 1) {
        // Cozinha: marca de fogo na panela, lasca no prato e linha do recibo
        draw_set_color(P.ink);
        draw_line(324, 270, 344, 270);
        draw_line(324, 274, 340, 274);
        draw_set_color(P.luz2);
        draw_line(108, 184, 132, 184);
        draw_set_color(P.chalk);
        draw_circle(740, 120, 5, true);
        return;
    }
    if (global.int_cena == 2) {
        // Corredor: miolo da fechadura, marcas na quina do espelho e caligrafia na carta
        draw_set_color(P.metal);
        draw_line(423, 215, 430, 219);
        draw_set_color(P.chalk);
        draw_circle(676, 104, 5, true);
        draw_set_color(P.ink);
        draw_line(254, 384, 280, 384);
        draw_line(254, 389, 276, 389);
        return;
    }

    // Sala (cena 0)
    // veios das tábuas
    for (var _x = 0; _x < 800; _x += 24) {
        for (var _y = 310; _y < 440; _y += 40) {
            draw_set_color(P.mad_neg);
            draw_line(_x + 4, _y + 8, _x + 20, _y + 10);
        }
    }
    // Relogio de pulso do corpo: ponteiros cravados em 21h07 e pulseira
    draw_set_color(P.metal);
    draw_circle(296, 334, 8, true);
    draw_set_color(P.ink);
    draw_line(296, 334, 296, 329);
    draw_line(296, 334, 300, 336);
    // Colarinho e mao da vitima sem luta
    draw_set_color(P.chalk);
    draw_circle(248, 374, 10, true);
    // Janela: trinco metalico nitido no centro e poeira espessa ao redor do retalho limpo
    draw_set_color(P.metal);
    draw_rectangle(139, 141, 153, 149, false);
    draw_set_color(P.luz);
    draw_rectangle(144, 143, 152, 147, false);
    for (var _d = 0; _d < 150; _d++) {
        var _px = 52 + ((_d * 31) mod 184);
        var _py = 229 + ((_d * 7) mod 10);
        if (_px >= 153 && _px <= 183) continue;   // retalho limpo onde alguem tocou (centro 168)
        int_px(_px, _py, P.chalk);
        int_px(_px + 1, _py, P.pale);
    }
    draw_set_color(P.chalk);
    draw_rectangle(154, 230, 182, 238, true);
    // Relogio de parede: marcadores das horas e bateria nova na tampa inferior
    draw_set_color(P.ink);
    draw_circle(345, 110, 36, true);
    draw_set_color(P.metal);
    draw_rectangle(328, 146, 362, 162, true);
    draw_set_color(P.luz2);
    draw_rectangle(338, 150, 352, 158, false);
    draw_set_color(P.chalk);
    draw_line(340, 154, 350, 154);
    // Porta: brilho na macaneta, riscos em arco no piso e fio vermelho no Caso 2
    draw_set_color(P.chalk);
    draw_circle(722, 190, 5, true);
    draw_set_color(P.chalk);
    draw_line(626, 300, 706, 306);
    draw_line(634, 305, 696, 311);
    if (global.chase_done) {
        draw_set_color(P.fio);
        draw_line_width(722, 192, 714, 214, 4);
        draw_line_width(714, 214, 724, 238, 4);
    }
    // Chao: marcas de escova + mancha e fio de cabelo (ou trecho raspado no Caso 2)
    if (!global.chase_done) {
        draw_set_color(P.marca);
        for (var _r = 0; _r < 8; _r++) draw_line(446 + _r * 16, 386 + (_r mod 3) * 8, 464 + _r * 16, 386 + (_r mod 3) * 8);
        draw_set_color(P.ink);
        draw_line(548, 408, 566, 418);
    } else {
        draw_set_color(P.chalk);
        draw_rectangle(520, 392, 576, 424, true);
    }
    // Fotografia: rosto do meio raspado (no loop 3 o rosto volta)
    if (int_v("foto") != 2) {
        draw_set_color(P.mad_med);
        draw_rectangle(266, 92, 278, 108, false);
        draw_set_color(P.vidro);
        draw_line(267, 93, 277, 107); draw_line(277, 93, 267, 107);
    }
}

// Vista de perto: um recorte ampliado da cena com resposta tatil ao varrer o mouse
function interior_zoom_draw() {
    var _pale = make_color_rgb(216, 201, 161);
    var _orange = make_color_rgb(217, 119, 47);
    var _slate = make_color_rgb(96, 80, 72);
    var _t = global.int_zt;                 // 0..1, a lupa entra devagar

    var _sw = INT_ZW / INT_ZZ;
    var _sh = INT_ZH / INT_ZZ;
    var _sx = clamp(global.int_zcx - _sw / 2, 0, 800 - _sw);
    var _sy = clamp(global.int_zcy - _sh / 2, 0, 440 - _sh);

    // escurece o resto da tela
    draw_set_alpha(0.75 * _t);
    draw_set_color(c_black);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);

    // moldura
    draw_set_color(_slate);
    draw_rectangle(INT_ZX - 6, INT_ZY - 6, INT_ZX + INT_ZW + 5, INT_ZY - 1, false);
    draw_rectangle(INT_ZX - 6, INT_ZY + INT_ZH + 1, INT_ZX + INT_ZW + 5, INT_ZY + INT_ZH + 6, false);
    draw_rectangle(INT_ZX - 6, INT_ZY - 6, INT_ZX - 1, INT_ZY + INT_ZH + 6, false);
    draw_rectangle(INT_ZX + INT_ZW, INT_ZY - 6, INT_ZX + INT_ZW + 5, INT_ZY + INT_ZH + 6, false);

    // recorte ampliado da cena
    gpu_set_texfilter(false);
    draw_surface_part_ext(global.int_full, _sx, _sy, _sw, _sh,
                          INT_ZX, INT_ZY, INT_ZZ, INT_ZZ, interior_noite_tint(), _t);
    // vinheta: as bordas da vista de perto afundam no escuro
    int_vinheta(INT_ZX, INT_ZY, INT_ZX + INT_ZW, INT_ZY + INT_ZH, 0.24 * _t);

    // Indicador discreto do detalhe em foco quando a lupa termina de abrir
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _pontos = interior_pontos(global.int_zc);
    var _total_pts = array_length(_pontos);
    var _on_target = false;
    var _near_target = false;
    if (_total_pts > 0 && global.int_zetapa < _total_pts) {
        var _alvo = _pontos[global.int_zetapa];
        var _ax_gui = INT_ZX + (_alvo.x - _sx) * INT_ZZ;
        var _ay_gui = INT_ZY + (_alvo.y - _sy) * INT_ZZ;
        var _ar_gui = _alvo.r * INT_ZZ;
        var _p_mouse = interior_zoom_cena(_mx, _my);
        var _dist = point_distance(_p_mouse[0], _p_mouse[1], _alvo.x, _alvo.y);
        _on_target = (_dist <= _alvo.r);
        _near_target = (_dist <= _alvo.r * 2.2);

        // O contorno tatil so se acende quando a lupa varre perto do detalhe
        if (_near_target) {
            var _prox = clamp(1 - (_dist - _alvo.r) / (_alvo.r * 1.2), 0.25, 0.9);
            draw_set_alpha(_prox * _t);
            draw_set_color(_on_target ? _orange : _pale);
            draw_circle(_ax_gui, _ay_gui, _ar_gui, true);
            draw_set_alpha(1);
        }
    }

    // título, etapa e ajuda
    draw_set_font(fnt_jogo);
    draw_set_color(_orange);
    var _step_lbl = (_total_pts > 1)
        ? ("  (" + string(global.int_zetapa + 1) + "/" + string(_total_pts) + ")")
        : "";
    draw_text(INT_ZX, INT_ZY - 34, "Examinando: " + global.int_zc.nome + _step_lbl);
    draw_set_font(fnt_jogo_peq);
    draw_set_halign(fa_right);
    draw_set_color(_pale);
    draw_text(INT_ZX + INT_ZW, INT_ZY - 30, "Varra e clique no detalhe indicado   |   Esc: afastar");
    draw_set_halign(fa_left);

    // anel da lupa no mouse: reage ao passar sobre o detalhe
    var _ret_col = _on_target ? make_color_rgb(255, 206, 108) : (_near_target ? _orange : _pale);
    var _ret_r = _on_target ? 13 : 10;
    draw_set_color(_ret_col);
    draw_circle(_mx, _my, _ret_r, true);
    draw_line(_mx - _ret_r - 5, _my, _mx - _ret_r + 3, _my);
    draw_line(_mx + _ret_r - 3, _my, _mx + _ret_r + 5, _my);
    draw_line(_mx, _my - _ret_r - 5, _mx, _my - _ret_r + 3);
    draw_line(_mx, _my + _ret_r - 3, _mx, _my + _ret_r + 5);
    if (_on_target) {
        draw_set_halign(fa_center);
        draw_set_color(make_color_rgb(20, 18, 16));
        draw_rectangle(_mx - 48, _my + 16, _mx + 48, _my + 34, false);
        draw_set_color(_ret_col);
        draw_text(_mx, _my + 17, "Inspecionar");
        draw_set_halign(fa_left);
    }
    draw_set_font(fnt_jogo);
}

// ---------- Noite Âmbar ----------
// A casa usa um verde-frio leve; a luz artificial quente cria o contraste sem
// escurecer os detalhes que precisam ser lidos durante a investigação.
// O tom acompanha o loop (como o mundo), mas só 22%: a casa é feita de âmbar
// queimado — um multiply forte do mundo apagaria as pistas.
function interior_noite_tint() {
    var _base = make_color_rgb(174, 178, 168);
    var _loop = (variable_global_exists("loop") && is_real(global.loop)) ? floor(global.loop) : 0;
    return merge_color(_base, luz_tint(_loop), 0.22);
}

// Poça aditiva de luz com miolo mais claro que a borda. _a escala o brilho
// inteiro (0 = apagada); as cores entram como estão para a fonte manter o tom.
function interior_poca(_cx, _cy, _r, _c1, _c2, _c3, _a) {
    if (_a <= 0) return;
    var _s = clamp(_a, 0, 1);
    gpu_set_blendmode(bm_add);
    draw_circle_colour(_cx, _cy, _r, merge_color(c_black, _c1, _s), c_black, false);
    draw_circle_colour(_cx, _cy, _r * 0.6, merge_color(c_black, _c2, _s), c_black, false);
    draw_circle_colour(_cx, _cy, _r * 0.28, merge_color(c_black, _c3, _s), c_black, false);
    gpu_set_blendmode(bm_normal);
}

// Fator da luz que vem da rua, por loop: 0 normal, 1 fraca, 2 forte.
// Usado no vidro pintado e na poça dinâmica para os dois não divergirem.
function interior_luz_externa(_loop) {
    var _cyc = _loop mod 3;
    return (_cyc == 1) ? 0.55 : ((_cyc == 2) ? 1.0 : 0.8);
}

// Luz só onde existe fonte: o abajur da sala (que apaga/fraqueja por loop), a
// janela da sala, a janela alta da cozinha e a fresta da porta do corredor.
// A luz de fora varia por loop — a rua não está igual a cada ciclo.
function interior_noite_luz() {
    var _loop = (variable_global_exists("loop") && is_real(global.loop)) ? floor(global.loop) : 0;
    var _ext = interior_luz_externa(_loop);
    _ext *= 1 + 0.05 * sin(current_time / 500);    // respiração lenta, nunca pisca

    var _frio1 = make_color_rgb(14, 24, 34);
    var _frio2 = make_color_rgb(30, 52, 68);
    var _frio3 = make_color_rgb(56, 92, 116);
    var _quente1 = make_color_rgb(60, 44, 12);
    var _quente2 = make_color_rgb(120, 84, 24);
    var _quente3 = make_color_rgb(190, 132, 36);

    if (global.int_cena == 0) {
        // abajur: 0 normal, 1 apagada, 2 fraca (int_v)
        var _lv = int_v("luz");
        var _la = (_lv == 1) ? 0 : ((_lv == 2) ? 0.45 : 1);
        if (_la > 0) {
            var _f = (0.96 + 0.04 * sin(current_time / 200)) * _la;
            interior_poca(INT_OX + 400, INT_OY + 370, 150,
                          _quente1, _quente2, _quente3, _f);
        }
        // janela: a luz fria da rua cai no chão, à frente do sofá
        interior_poca(INT_OX + 150, INT_OY + 350, 100,
                      _frio1, _frio2, _frio3, 0.55 * _ext);
    } else if (global.int_cena == 1) {
        // janela alta da cozinha: poça fria junto à parede direita
        interior_poca(INT_OX + 742, INT_OY + 345, 90,
                      _frio1, _frio2, _frio3, 0.45 * _ext);
    } else {
        // corredor: a rua entra pela fresta da porta
        interior_poca(INT_OX + 400, INT_OY + 330, 95,
                      _frio1, _frio2, _frio3, 0.40 * _ext);
    }
}

// Chamada pelo obj_clock no evento Draw GUI quando global.interior for true
function interior_draw() {
    var _ink = make_color_rgb(26, 28, 25);
    var _sage = make_color_rgb(150, 124, 92);   // moldura da cena (âmbar)
    var _slate = make_color_rgb(96, 80, 72);     // botões (marrom escuro)
    var _pale = make_color_rgb(216, 201, 161);
    var _orange = make_color_rgb(217, 119, 47);
    var _brown = make_color_rgb(75, 58, 42);
    var _chalk = make_color_rgb(236, 223, 196);
    var _gx = device_mouse_x_to_gui(0);
    var _gy = device_mouse_y_to_gui(0);
    var _sx = _gx - INT_OX;
    var _sy = _gy - INT_OY;

    draw_set_alpha(1);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(_ink);
    draw_rectangle(0, 0, 1278, 720, false);

    var _cena_nome = (global.int_cena == 1) ? "A cozinha"
                   : ((global.int_cena == 2) ? "O corredor"
                   : (global.chase_done ? "A sala reescrita" : "A sala limpa"));
    draw_set_color(_orange);
    draw_text(20, 22, "Lazaros — Caso " + (global.chase_done ? "2" : "1") + ": " + _cena_nome);
    draw_set_color(_pale);
    draw_text(20, 48, global.chase_done
        ? "Compare a sala com o que você lembra (mural: M). Clique no que mudou, e também no lugar do que sumiu."
        : "Clique num objeto para examinar de perto. A pista está num detalhe: varra a vista com o mouse.");

    // --- cena: pintada nas duas superfícies (a pequena, que aparece na tela,
    //     e a grande 1:1, que alimenta a vista de perto) ---
    interior_pinta_cena();
    gpu_set_texfilter(false);   // sem suavizar: cada pixel do surface vira um bloco INT_PS x INT_PS
    draw_surface_ext(global.int_surf, INT_OX, INT_OY, INT_PS, INT_PS, 0, interior_noite_tint(), 1);
    interior_noite_luz();   // poças com fonte: abajur, janela e fresta da porta
    noir_lazaros_casa();    // Lazaros no canto da sala, respirando e olhando para o mouse (scr_noir)
    noir_interior_fx();     // persiana, fumaça, névoa e grão (scr_noir)
    int_vinheta(INT_OX, INT_OY, INT_OX + 800, INT_OY + 440, 0.18);   // as bordas afundam
    // moldura da cena
    draw_set_color(_sage);
    draw_rectangle(INT_OX - 4, INT_OY - 4, INT_OX + 803, INT_OY - 1, false);
    draw_rectangle(INT_OX - 4, INT_OY + 441, INT_OX + 803, INT_OY + 444, false);
    draw_rectangle(INT_OX - 4, INT_OY - 4, INT_OX - 1, INT_OY + 444, false);
    draw_rectangle(INT_OX + 800, INT_OY - 4, INT_OX + 803, INT_OY + 444, false);

    // Cursor discreto: lupa que destaca o objeto ou passagem sob o mouse com rótulo legível.
    if (global.int_stage == 0 && !global.int_zoom && _gx > INT_OX && _gx < INT_OX + 800 && _gy > INT_OY && _gy < INT_OY + 440) {
        var _porta_dest = int_porta(global.int_cena, _sx, _sy);
        var _obj_hover = (_porta_dest >= 0) ? undefined : interior_objeto_em(_sx, _sy);
        var _sobre = (_porta_dest >= 0) || !is_undefined(_obj_hover);
        if (!is_undefined(_obj_hover)) {
            draw_set_alpha(0.85);
            draw_set_color(_orange);
            draw_rectangle(INT_OX + _obj_hover.x0, INT_OY + _obj_hover.y0,
                           INT_OX + _obj_hover.x1, INT_OY + _obj_hover.y1, true);
            draw_set_alpha(1);
        }
        draw_set_color(_sobre ? _orange : _pale);
        draw_circle(_gx, _gy, _sobre ? 8 : 6, true);
        draw_line(_gx + 5, _gy + 5, _gx + 12, _gy + 12);

        if (_sobre) {
            var _hover_txt = "";
            if (_porta_dest == 0) _hover_txt = "Ir para a sala";
            else if (_porta_dest == 1) _hover_txt = "Ir para a cozinha";
            else if (_porta_dest == 2) _hover_txt = "Ir para o corredor";
            else if (!is_undefined(_obj_hover)) {
                _hover_txt = _obj_hover.nome;
                if (variable_struct_exists(_obj_hover, "pontos") && !variable_struct_exists(_obj_hover, "ambiente")) {
                    var _ja_h = variable_struct_exists(global.chase_done ? global.c2_found : global.int_found, _obj_hover.key);
                    if (_ja_h) _hover_txt += " (anotado)";
                }
            }
            if (_hover_txt != "") {
                draw_set_font(fnt_jogo_peq);
                var _tw = string_width(_hover_txt) + 14;
                var _lx = clamp(_gx + 14, INT_OX + 4, INT_OX + 800 - _tw - 4);
                var _ly = clamp(_gy - 22, INT_OY + 4, INT_OY + 440 - 24);
                draw_set_alpha(0.9);
                draw_set_color(_ink);
                draw_rectangle(_lx, _ly, _lx + _tw, _ly + 20, false);
                draw_set_alpha(1);
                draw_set_color(_orange);
                draw_rectangle(_lx, _ly, _lx + _tw, _ly + 20, true);
                draw_set_color(_chalk);
                draw_text(_lx + 7, _ly + 2, _hover_txt);
                draw_set_font(fnt_jogo);
            }
        }
    }

    // --- fala do Lazaros ---
    draw_set_color(make_color_rgb(34, 31, 27));
    draw_rectangle(20, 540, 840, 700, false);
    draw_set_color(_orange);
    draw_rectangle(20, 540, 24, 700, false);
    draw_set_color(_chalk);
    draw_text_ext(38, 552, global.int_say, 20, 790);

    // --- caderno (clique ou Tab para abrir) ---
    var _over = (global.int_stage == 0 && interior_hit(_gx, _gy, 860, 90, 1258, 500));
    draw_set_color(make_color_rgb(34, 31, 27));
    draw_rectangle(860, 90, 1258, 500, false);
    notebook_icon(981, _over ? 142 : 150, 6);
    draw_set_halign(fa_center);
    draw_set_color(_over ? _orange : _chalk);
    draw_text(1059, 400, "Abrir caderno (Tab)");
    draw_set_color(_pale);
    draw_text(1059, 428, "Anotações: " + string(array_length(global.notebook)));
    if (nb_has_unread()) {
        draw_set_color(_orange);
        draw_text(1059, 456, "Há anotação nova!");
    }
    draw_set_halign(fa_left);
    draw_set_color(_chalk);
    var _conta = "Pistas: " + string(global.clues_found) + " de 6" + (global.int_talked ? "  ·  vizinha ouvida" : "");
    if (global.chase_done) _conta = "Mudanças encontradas: " + string(global.c2_count) + " de " + string(global.c2_total);
    draw_text(860, 508, _conta);

    // --- botões ---
    var _grey = make_color_rgb(92, 84, 74);
    var _can_talk = (!global.int_talked && global.clues_found >= 3);
    var _can_close = (global.clues_found >= 6 && global.int_talked);
    if (global.chase_done) _can_close = (global.c2_count >= global.c2_total && !global.case2_done);
    interior_button(860, 540, 1258, 580, "Falar com a vizinha", _can_talk ? _orange : _grey, _can_talk ? _ink : make_color_rgb(176, 162, 138), _can_talk && interior_hit(_gx, _gy, 860, 540, 1258, 580));
    interior_button(860, 590, 1258, 630, "Fechar o caso", _can_close ? _orange : _grey, _can_close ? _ink : make_color_rgb(176, 162, 138), _can_close && interior_hit(_gx, _gy, 860, 590, 1258, 630));
    interior_button(860, 640, 1258, 680, "Sair da casa (Esc)", _slate, _chalk, interior_hit(_gx, _gy, 860, 640, 1258, 680));

    // --- escolher teoria ---
    if (global.int_stage == 1) {
        draw_set_alpha(0.94);
        draw_set_color(_ink);
        draw_rectangle(20, 90, 820, 530, false);
        draw_set_alpha(1);
        draw_set_color(_orange);
        draw_text(40, 116, "O que explica essa cena?  (Esc: voltar)");
        for (var j = 0; j < array_length(global.int_theories); j++) {
            var _y0 = 170 + j * 84;
            interior_button(40, _y0, 800, _y0 + 68, global.int_theories[j].t, _slate, _chalk, interior_hit(_gx, _gy, 40, _y0, 800, _y0 + 68));
        }
        draw_set_color(_pale);
        draw_text_ext(40, 430, global.int_fb, 20, 760);
    }

    // --- final da demo ---
    if (global.int_stage == 2) {
        draw_set_alpha(0.96);
        draw_set_color(_ink);
        draw_rectangle(20, 90, 820, 530, false);
        draw_set_alpha(1);
        draw_set_color(_orange);
        draw_text(40, 116, global.case2_done ? "Caso 2 resolvido" : "Caso 1 resolvido");
        draw_set_color(_chalk);
        var _fim = global.case2_done
            ? "Lazaros anota no caderno: “Ele não repete o crime. Ele corrige os próprios erros.” Mas esqueceu um fio vermelho. Da próxima vez, vai tentar apagar isso também. O Ato 3 ainda está em desenvolvimento."
            : "Lazaros anota no caderno: “Alguém está refazendo o crime.” Do outro lado da rua, uma porta bate. No relógio da parede, os ponteiros voltam a andar. Lá fora, alguém corre pelo corredor. Lazaros vai atrás.";
        draw_text_ext(40, 160, _fim, 22, 760);
        interior_button(40, 440, 340, 490, "Continuar", _orange, _ink, interior_hit(_gx, _gy, 40, 440, 340, 490));
    }

    // Vista de perto por cima de tudo
    if (global.int_zoom) interior_zoom_draw();

    draw_set_color(c_white);
    draw_set_alpha(1);
}

// ---------- animação da porta (transição ao entrar na casa do crime) ----------
// Desenhada num surface 426x240 ampliado 3x (o mesmo padrão da delegacia e da
// perseguição). Quem chama: obj_player (porta_start), obj_clock (Step: porta_step,
// Draw GUI: porta_draw). A casa do crime é a da esquerda da praça (door_hint == 1).
#macro PORTA_DUR 150      // duração total da transição, em quadros
#macro PORTA_SX  426
#macro PORTA_SY  240
#macro PORTA_VAO_X0 191   // vão da porta no surface
#macro PORTA_VAO_X1 235
#macro PORTA_VAO_Y0 74
#macro PORTA_VAO_Y1 150

function porta_init() {
    global.porta_active = false;
    global.porta_t = 0;
    global.porta_surf = -1;
    global.porta_spr = asset_get_index("spr_lazaros_right");
    global.porta_som = asset_get_index("snd_porta_abre");   // -1 se ainda não importou o som
}

// O jogador apertou E na porta da casa do crime
function porta_start() {
    global.porta_active = true;
    global.porta_t = 0;
    if (global.porta_som != -1) audio_play_sound(global.porta_som, 0, false);
}

function porta_step() {
    global.porta_t += 1;
    if (global.porta_t >= PORTA_DUR) {
        global.porta_active = false;
        interior_enter();
    }
}

// Retângulo em pixels do surface (1 unidade = 3 px na tela)
function porta_rect(_x, _y, _w, _h, _col) {
    draw_set_color(_col);
    draw_rectangle(round(_x), round(_y), round(_x + _w), round(_y + _h), false);
}

function porta_draw() {
    var _t = global.porta_t;
    var _fade_in  = clamp(_t / 18, 0, 1);          // a fachada surge por cima do mundo
    var _abre     = clamp((_t - 10) / 60, 0, 1);   // a folha abrindo
    var _luz      = clamp((_t - 14) / 48, 0, 1);   // a luz de dentro vazando
    var _anda     = clamp((_t - 56) / 56, 0, 1);   // o Lazaros andando até a porta
    var _fade_out = clamp((_t - 116) / 26, 0, 1);  // escurece para a investigação

    var _ink     = make_color_rgb(26, 28, 25);
    var _parede  = make_color_rgb(58, 48, 62);
    var _topo    = make_color_rgb(44, 36, 48);
    var _chao    = make_color_rgb(34, 30, 38);
    var _batente = make_color_rgb(40, 28, 22);
    var _folha   = make_color_rgb(110, 78, 48);
    var _folha2  = make_color_rgb(70, 48, 30);
    var _quente  = make_color_rgb(255, 198, 96);
    var _quente2 = make_color_rgb(224, 106, 38);

    if (!surface_exists(global.porta_surf)) global.porta_surf = surface_create(PORTA_SX, PORTA_SY);
    surface_set_target(global.porta_surf);
    draw_clear_alpha(c_black, 1);

    // parede, rodapé e chão
    porta_rect(0, 0, PORTA_SX, PORTA_SY, _parede);
    porta_rect(0, 0, PORTA_SX, 12, _topo);
    porta_rect(0, PORTA_VAO_Y1, PORTA_SX, PORTA_SY - PORTA_VAO_Y1, _chao);

    // luz derramada no chão (cresce com a porta abrindo)
    var _lg = 24 + 62 * _luz;
    porta_rect(PORTA_VAO_X0 + 22 - _lg, PORTA_VAO_Y1, _lg * 2, 3,
               merge_color(_chao, _quente2, _luz));
    porta_rect(PORTA_VAO_X0 + 22 - _lg * 0.6, PORTA_VAO_Y1 + 3, _lg * 1.2, 3,
               merge_color(_chao, _quente, _luz * 0.8));

    // batente
    porta_rect(PORTA_VAO_X0 - 7, PORTA_VAO_Y0 - 8,
               (PORTA_VAO_X1 - PORTA_VAO_X0) + 14, (PORTA_VAO_Y1 - PORTA_VAO_Y0) + 8, _batente);
    porta_rect(PORTA_VAO_X0 - 7, PORTA_VAO_Y0 - 8,
               (PORTA_VAO_X1 - PORTA_VAO_X0) + 14, 3, _ink);

    // vão (o fundo escuro da casa)
    porta_rect(PORTA_VAO_X0, PORTA_VAO_Y0,
               PORTA_VAO_X1 - PORTA_VAO_X0, PORTA_VAO_Y1 - PORTA_VAO_Y0,
               make_color_rgb(52, 30, 18));

    // a luz de dentro, entrando pelo vão que a folha deixou
    var _folha_w = (PORTA_VAO_X1 - PORTA_VAO_X0) * (1 - _abre) + 7 * _abre;
    var _lx0 = PORTA_VAO_X0 + _folha_w;
    var _lw  = PORTA_VAO_X1 - _lx0;
    if (_lw > 0.5) {
        porta_rect(_lx0, PORTA_VAO_Y0, _lw, PORTA_VAO_Y1 - PORTA_VAO_Y0,
                   merge_color(_quente2, _quente, _luz));
        porta_rect(_lx0 + 1, PORTA_VAO_Y0 + 8, max(1, _lw - 2),
                   (PORTA_VAO_Y1 - PORTA_VAO_Y0) - 16,
                   merge_color(_quente, _quente2, _luz));
    }

    // folha da porta (encolhe para a esquerda: a dobradiça é no lado esquerdo)
    porta_rect(PORTA_VAO_X0, PORTA_VAO_Y0, _folha_w, PORTA_VAO_Y1 - PORTA_VAO_Y0,
               merge_color(_folha, _folha2, _abre));
    porta_rect(PORTA_VAO_X0, PORTA_VAO_Y0, _folha_w, 3,
               merge_color(_folha2, _ink, _abre * 0.6));                       // sombra de cima
    porta_rect(PORTA_VAO_X0 + _folha_w - 2, PORTA_VAO_Y0 + 4, 2,
               (PORTA_VAO_Y1 - PORTA_VAO_Y0) - 8, _ink);                       // lateral da folha
    if (_folha_w > 9) porta_rect(PORTA_VAO_X0 + _folha_w - 6, 116, 3, 3,
                                 make_color_rgb(232, 198, 84));                // maçaneta

    // o Lazaros andando até a porta (some ao entrar)
    if (_anda > 0 && _anda < 1) {
        var _lx = 58 + (214 - 58) * _anda;
        var _alpha = 1;
        if (_anda > 0.9) _alpha = 1 - (_anda - 0.9) / 0.1;   // some ao passar pela porta
        porta_rect(_lx - 14, PORTA_VAO_Y1 - 2, 28, 3, make_color_rgb(22, 20, 26));   // sombra
        if (global.porta_spr != -1) {
            draw_set_alpha(_alpha);
            draw_sprite_ext(global.porta_spr, floor(_t / 7) mod 4,
                            _lx, PORTA_VAO_Y1, 2, 2, 0, c_white, _alpha);
            draw_set_alpha(1);
        }
    }

    surface_reset_target();

    // a fachada por cima do mundo (surge devagar) e o escuro final
    gpu_set_texfilter(false);
    draw_surface_ext(global.porta_surf, 0, 0, 3, 3, 0, c_white, _fade_in);
    draw_set_color(c_black);
    draw_set_alpha(_fade_out);
    draw_rectangle(0, 0, 1278, 720, false);
    draw_set_alpha(1);
    draw_set_color(c_white);
}
