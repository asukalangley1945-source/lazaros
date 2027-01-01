// ===== scr_dialog: caixa de diálogo + falas dos NPCs =====
// Quem chama: obj_npc (dialog_start), obj_clock (Create: dialog_init, Step: dialog_step, Draw GUI: dialog_draw).

function dialog_init() {
    global.dlg_open = false;
    global.dlg_lines = [];
    global.dlg_i = 0;
    global.dlg_char = 0;      // quantas letras já apareceram (efeito de máquina de escrever)
    global.dlg_name = "";
    global.dlg_spr = -1;      // sprite do retrato (ou -1)
    global.dlg_port_spr = -1; // sprite do retrato (spr_port_<id>, 80x80) ou -1
    global.dlg_port_fn = -1;  // função que desenha o retrato (para quem não tem sprite) ou -1
    global.dlg_emos = [];     // expressão de cada fala (0 a 8) ou vazio
    global.dlg_wait = 0;      // ignora cliques logo após abrir
    global.dlg_voz_em = 0;    // em que letra o último "bip" da fala foi tocado
    global.dlg_confront = false;   // esta conversa aceita apresentacao de evidencia (Q)
}

// _port_spr: sprite do retrato (spr_port_<id>, 80x80, 6 ou 9 quadros). Se não existir, fica -1
// e o desenho cai no retrato pixelado (dlg_port_fn ou o busto do sprite do NPC).
// Etiquetas {emo} no texto: {emo:neutro} {emo:feliz} {emo:assustado} {emo:triste}
// {emo:surpreso} {emo:raiva} {emo:desconfiada} {emo:preocupada} {emo:irritada}
// trocam o quadro do retrato. As três últimas usam fallback para as expressões
// legadas quando o personagem ainda tem apenas seis quadros.
// _confront: true deixa a conversa aceitar Q (apresentar evidencia do mural)
function dialog_start(_name, _lines, _spr, _port_spr = -1, _confront = false) {
    global.dlg_open = true;
    sfx(snd_dialogo, 0.3 * global.ui.options.ui_volume);
    global.dlg_name = _name;
    global.dlg_lines = [];
    global.dlg_emos = [];
    for (var i = 0; i < array_length(_lines); i++) {
        array_push(global.dlg_lines, dialog_limpa_emo(_lines[i]));
        array_push(global.dlg_emos, dialog_emo_linha(_lines[i]));
    }
    global.dlg_i = 0;
    global.dlg_char = 0;
    global.dlg_spr = _spr;
    global.dlg_port_spr = _port_spr;
    global.dlg_port_fn = -1;  // quem quiser retrato próprio define isto depois do dialog_start
    global.dlg_confront = _confront;
    global.dlg_wait = 3;
}

// Tira as etiquetas {emo} da fala, deixando um espaco simples no lugar.
// Aceita tanto {emo:assustado} quanto {assustado}.
function dialog_limpa_emo(_texto) {
    var _nomes = ["neutro", "feliz", "assustado", "triste", "surpreso", "raiva",
                  "desconfiada", "preocupada", "irritada"];
    var _saida = _texto;
    for (var i = 0; i < array_length(_nomes); i++) {
        var _et = string_lower(_nomes[i]);
        _saida = string_replace_all(_saida, "{emo:" + _et + "}", " ");
        _saida = string_replace_all(_saida, "{emo" + _et + "}", " ");
        _saida = string_replace_all(_saida, "{" + _et + "}", " ");
    }
    return _saida;
}

// Qual o quadro do retrato para esta fala: a ultima etiqueta {emo} encontrada,
// ou a da fala anterior se a fala nao trouxer nenhuma (a expressao se mantem).
function dialog_emo_linha(_texto) {
    var _nomes = ["neutro", "feliz", "assustado", "triste", "surpreso", "raiva",
                  "desconfiada", "preocupada", "irritada"];
    var _quadro = (array_length(global.dlg_emos) > 0)
                ? global.dlg_emos[array_length(global.dlg_emos) - 1] : 0;
    for (var i = 0; i < array_length(_nomes); i++) {
        var _et = string_lower(_nomes[i]);
        if (string_count("{emo" + _et + "}", _texto) > 0 || string_count("{emo:" + _et + "}", _texto) > 0
        ||  string_count("{" + _et + "}", _texto) > 0) {
            _quadro = i;
        }
    }
    return clamp(_quadro, 0, array_length(_nomes) - 1);
}

function dialog_retrato_quadro(_sprite, _quadro) {
    var _total = sprite_get_number(_sprite);
    if (_total <= 0) return 0;
    if (_quadro >= _total) {
        switch (_quadro) {
            case 6: _quadro = 0; break;  // desconfiada -> neutra
            case 7: _quadro = 2; break;  // preocupada -> assustada
            case 8: _quadro = 5; break;  // irritada -> raiva
        }
    }
    return clamp(_quadro, 0, _total - 1);
}

function dialog_close() {
    global.dlg_open = false;
    global.in_open = false;
}

function dialog_step() {
    if (global.dlg_wait > 0) { global.dlg_wait--; return; }
    if (ui_action_pressed("cancel")) {
        som_toca("snd_clique_tonal", 0, false, global.ui.options.ui_volume);
        dialog_close();
        return;
    }
    // Q abre a lista de evidencias para confrontar quem esta falando
    if (global.dlg_confront && keyboard_check_pressed(ord("Q"))) { interrog_open(); return; }

    var _full = global.dlg_lines[global.dlg_i];
    var _len = string_length(_full);
    if (global.dlg_char < _len) {
        global.dlg_char += global.ui.options.typewriter_cps * delta_time / 1000000;
        // o "bip" da fala: um blip a cada 2 letras, com uma das três vozes
        if (floor(global.dlg_char) >= global.dlg_voz_em + 2) {
            global.dlg_voz_em = floor(global.dlg_char);
            som_toca_varios(["snd_voz", "snd_voz2", "snd_voz3"], 0, 0.5 * global.ui.options.ui_volume);
        }
    }

    var _adv = ui_action_pressed("confirm") || ui_pointer_pressed();
    if (!_adv) return;

    if (global.dlg_char < _len) {
        global.dlg_char = _len;            // 1º aperto: mostra a fala inteira
        global.dlg_voz_em = 0;
        som_toca("snd_clique", 0, false, global.ui.options.ui_volume);
    } else if (global.dlg_i < array_length(global.dlg_lines) - 1) {
        global.dlg_i += 1;                 // próxima fala
        global.dlg_char = 0;
        global.dlg_voz_em = 0;
        som_toca("snd_clique", 0, false, global.ui.options.ui_volume);
    } else {
        som_toca("snd_clique_tonal", 0, false, global.ui.options.ui_volume);
        dialog_close();                    // acabou
    }
}

// Quebra o texto em linhas que cabem em _maxw pixels (levando em conta a escala do texto)
function dialog_wrap(_text, _maxw, _scale) {
    var _lines = [];
    var _line = "";
    var _words = string_split(_text, " ");
    for (var i = 0; i < array_length(_words); i++) {
        var _try = (_line == "") ? _words[i] : _line + " " + _words[i];
        if (_line != "" && string_width(_try) * _scale > _maxw) {
            array_push(_lines, _line);
            _line = _words[i];
        } else {
            _line = _try;
        }
    }
    if (_line != "") array_push(_lines, _line);
    return _lines;
}

// Escolhe o maior tamanho de texto em que a fala inteira cabe na caixa
function dialog_fit(_text) {
    var _cands = [2, 1.75, 1.5, 1.25, 1];
    var _base = global.ui.options.text_scale;
    var _res = undefined;
    for (var k = 0; k < array_length(_cands); k++) {
        var _s = _cands[k] * _base;
        var _lines = dialog_wrap(_text, 930, _s);
        var _h = array_length(_lines) * (string_height("A") * _s + 8);
        _res = { s: _s, lines: _lines };
        if (_h <= 150) break;
    }
    return _res;
}

function dialog_draw() {
    var _ink = make_color_rgb(28, 32, 36);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(240, 160, 60);
    var _dark = make_color_rgb(14, 15, 13);
    var _line = make_color_rgb(84, 100, 88);

    // sombra e caixa
    draw_set_color(c_black);
    draw_set_alpha(0.5);
    draw_rectangle(48, 698, 1246, 706, false);
    draw_set_alpha(global.ui.options.panel_alpha);
    draw_set_color(_ink);
    draw_rectangle(40, 490, 1238, 690, false);
    draw_set_alpha(1);
    // moldura dupla: linha clara por fora, linha fina por dentro
    draw_set_color(_pale);
    draw_rectangle(40, 490, 1238, 494, false);
    draw_rectangle(40, 686, 1238, 690, false);
    draw_rectangle(40, 490, 44, 690, false);
    draw_rectangle(1234, 490, 1238, 690, false);
    draw_set_color(_line);
    draw_rectangle(52, 502, 1226, 504, false);
    draw_rectangle(52, 676, 1226, 678, false);
    draw_rectangle(52, 502, 54, 678, false);
    draw_rectangle(1224, 502, 1226, 678, false);

    // nome: etiqueta clara com letras escuras, maior e ajustada ao tamanho do nome
    draw_set_font(fnt_jogo);
    var _ns = 1.25;
    var _tw = max(200, string_width(global.dlg_name) * _ns + 56);
    draw_set_color(_pale);
    draw_rectangle(64, 446, 64 + _tw, 500, false);
    draw_set_color(_orange);
    draw_rectangle(68, 450, 64 + _tw - 4, 496, false);
    draw_set_color(_dark);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text_transformed(64 + _tw / 2, 474, global.dlg_name, _ns, _ns, 0);

    // retrato em moldura à esquerda: busto do personagem
    // 1) spr_port_<id> (80x80, 6 ou 9 quadros) esticado na moldura, se existir
    // 2) senão, global.dlg_port_fn(x, y) desenha o busto (ex.: station_portrait_pol)
    // 3) senão, recorta a metade de cima do 1º quadro do sprite do NPC e amplia 10x
    var _has_port = (global.dlg_port_spr != -1) || is_callable(global.dlg_port_fn) || (global.dlg_spr != -1);
    if (_has_port) {
        draw_set_color(_pale);
        draw_rectangle(60, 512, 232, 680, false);
        draw_set_color(_line);
        draw_rectangle(63, 515, 229, 677, false);
        gpu_set_texfilter(false);
        if (global.dlg_port_spr != -1) {
            var _quadro = 0;
            if (array_length(global.dlg_emos) > global.dlg_i) {
                _quadro = dialog_retrato_quadro(global.dlg_port_spr, global.dlg_emos[global.dlg_i]);
            }
            draw_sprite_stretched_ext(global.dlg_port_spr, _quadro, 66, 516, 160, 160, c_white, 1);
        } else if (is_callable(global.dlg_port_fn)) {
            global.dlg_port_fn(66, 516);
        } else {
            draw_sprite_part_ext(global.dlg_spr, 0, 0, 0, 16, 16, 66, 516, 10, 10, c_white, 1);
        }
    }

    // texto da fala: o maior tamanho que cabe, quebrado em linhas, letra por letra
    draw_set_font(fnt_jogo);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _full = global.dlg_lines[global.dlg_i];
    var _fit = dialog_fit(_full);
    var _lh = string_height("A") * _fit.s + 8;
    var _left = floor(global.dlg_char);
    var _y = 518;
    for (var i = 0; i < array_length(_fit.lines); i++) {
        var _l = _fit.lines[i];
        var _n = min(string_length(_l), _left);
        if (_n > 0) {
            var _part = string_copy(_l, 1, _n);
            draw_set_color(_dark);                                           // sombra
            draw_text_transformed(266, _y + 2, _part, _fit.s, _fit.s, 0);
            draw_set_color(make_color_rgb(240, 245, 220));                   // texto
            draw_text_transformed(264, _y, _part, _fit.s, _fit.s, 0);
        }
        _left -= string_length(_l) + 1;
        _y += _lh;
        if (_left <= 0) break;
    }

    // indicador piscando no canto: continuar ou fechar (só quando a fala terminou de aparecer)
    var _last = (global.dlg_i >= array_length(global.dlg_lines) - 1);
    var _done = (global.dlg_char >= string_length(_full));
    if (_done && (floor(current_time / 400) mod 2) == 0) {
        draw_set_color(_orange);
        draw_set_halign(fa_right);
        draw_set_valign(fa_middle);
        draw_text(1208, 652, _last ? "E: fechar" : "E: continuar  >>");
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_color(c_white);
}

// João depois da perseguição: o passado foi reescrito
function npc_forgot_data() {
    return {
        lines: [
            "{emo:neutro}Boa noite. O senhor é detetive? Aconteceu alguma coisa?",
            "{emo:raiva}Alguém correndo? Ninguém correu. Passei a noite toda aqui na praça e não vi nada."
        ],
        summary: "João agora diz que ninguém correu e que não viu nada. Ele não se lembra de mim nem do que contou."
    };
}

// _vizinha: o jogador conversou com a vizinha da praça? (global.evidence_data[? "vizinha"])
// O relato dela só entra em jogo se ela foi ouvida; senão o confronto cai no do próprio João.
function npc_confront_data(_vizinha) {
    var _lines = _vizinha
        ? [
            "{emo:neutro}Lazaros fecha os olhos e repete, palavra por palavra, o relato da vizinha sobre a porta batendo às 21h06.",
            "{emo:assustado}Uma porta... Por que isso me dá um arrepio?"
        ]
        : [
            "{emo:neutro}Lazaros repete, palavra por palavra, o que João contou antes.",
            "{emo:surpreso}Essas palavras... parecem minhas. Mas eu nunca disse isso. Disse?"
        ];
    array_push(_lines, "{emo:surpreso}Espera. Não lembro de homem nenhum. Mas lembro de um cachecol. Um cachecol vermelho.");
    array_push(_lines, "{emo:neutro}Lazaros anota. O assassino apagou quase tudo. Quase.");
    return {
        lines: _lines,
        summary: "O passado foi reescrito, mas João ainda lembra de um cachecol vermelho. O mesmo do homem que persegui."
    };
}

// M5 — a carta que o Lazaros deixou com Cosme. Uma por loop; o conteudo e
// cifrado (nao entrega a solucao) e muda com o que o jogador ja achou.
function npc_carta_cosme(_loop) {
    var _opts = [
        "O cachecol não é de ninguém. É de todos os loops. Quem o usa ensaia.",
        "A badalada não marca a morte. Marca o ensaio. Conte quantas vezes ela repete.",
        "O corpo não é o fim. É o ponto onde o ciclo para. Eu já pisei aí.",
        "Há um tempo que não está na casa nem na praça. É o tempo que te traz de volta.",
        "O rio devolve o que o loop trouxe. Olhe o que sobrou na margem.",
        "Ramos já viu todos os loops. Pergunte a ele o que ele não conta."
    ];
    var _idx = (_loop - 1) mod array_length(_opts);
    if (_idx < 0) _idx = 0;
    var _txt = _opts[_idx];
    var _extra = global.scarf_found
        ? " O vermelho que você achou é o mesmo que eu vi."
        : " Procure o que é vermelho e comprido.";
    return {
        lines: [
            "{emo:neutro}Detetive... o senhor deixou esta carta comigo no primeiro dia. Disse que, se eu visse o senhor de novo, devolvia.",
            "{emo:triste}O senhor escreveu: \"" + _txt + "\""
        ],
        summary: "Cosme devolve uma carta do Lazaros: " + _txt,
        carta: "CARTA (loop " + string(_loop) + "): " + _txt + _extra
    };
}

// Falas e resumo de depoimento de cada NPC. O que ele diz muda a cada loop (isso gera contradições).
function npc_talk_data(_id, _loop) {
    if (_id == "joao") {
        if (_loop == 0) {
            return {
                lines: [
                    "{emo:triste}Boa noite, detetive. Que coisa horrível aconteceu naquela casa.",
                    "{emo:neutro}Eu estava aqui na praça. Vi alguém sair correndo da casa logo depois de uma porta bater forte.",
                    "{emo:neutro}Não vi o rosto. Só sei que foram 21h06, eu olhei o relógio da barraca."
                ],
                summary: "João viu alguém sair correndo da casa às 21h06, logo depois de uma porta bater forte."
            };
        }
        return {
            lines: [
                "{emo:assustado}Detetive... de novo? Tenho a sensação estranha de já ter contado isso.",
                "{emo:surpreso}Alguém saiu correndo da casa, isso eu sei. Mas agora acho que foram 21h02... ou foi 21h06?",
                "{emo:triste}E a porta... bateu duas vezes? Ou foi só uma? Minha cabeça está confusa."
            ],
            summary: "João viu alguém sair correndo da casa às 21h02, e a porta bateu duas vezes. Ele mesmo duvida do horário."
        };
    }
    if (_id == "vizinha") {
        if (!global.chase_done) {
            return {
                lines: [
                    "{emo:neutro}Boa noite, detetive. Moro aqui ao lado.",
                    "{emo:assustado}Ouvi uma porta bater com muita força às 21h06. Foi estranho, parecia um barulho que eu já conhecia."
                ],
                summary: "A vizinha jura que ouviu uma porta bater forte às 21h06."
            };
        }
        return {
            lines: [
                "{emo:raiva}Uma porta? Não ouvi nada, detetive. A rua ficou em silêncio a noite toda.",
                "{emo:triste}Só me lembro de ter sentido frio. Um frio estranho, de repente."
            ],
            summary: "A vizinha agora diz que não ouviu porta nenhuma e que a rua estava em silêncio."
        };
    }
    if (_id == "maria") {
        if (!global.chase_done) {
            return {
                lines: [
                    "{emo:neutro}Sou a Maria, tenho a banca de pães ali. Fechei às 20h30.",
                    "{emo:neutro}Antes de ir, vi o João sentado na praça. Ele não saiu do banco o tempo todo."
                ],
                summary: "Maria diz que João ficou sentado na praça o tempo todo."
            };
        }
        return {
            lines: [
                "{emo:triste}Ah, detetive. Estou com a cabeça pesada hoje.",
                "{emo:assustado}O João? Acho que o vi se afastando da praça por uns minutos. Ou foi sonho? Eu fecho a banca sempre às 21h."
            ],
            summary: "Maria agora acha que João se afastou da praça por uns minutos, e diz fechar a banca às 21h."
        };
    }
    if (_id == "pedro") {
        if (!global.chase_done) {
            return {
                lines: [
                    "{emo:feliz}Pedro, ao seu dispor. Faço uns consertos pela vizinhança.",
                    "{emo:neutro}Dois dias atrás troquei a bateria do relógio da sala daquela casa. O dono me pediu."
                ],
                summary: "Pedro diz que trocou a bateria do relógio da casa dois dias antes."
            };
        }
        return {
            lines: [
                "{emo:raiva}Relógio? Eu nunca mexi em relógio nenhum, detetive. Só conserto cercas.",
                "{emo:triste}Por que todo mundo me pergunta coisas que não fazem sentido hoje?"
            ],
            summary: "Pedro agora nega ter mexido em qualquer relógio e diz que só conserta cercas."
        };
    }
    if (_id == "seuze") {
        if (_loop == 0) {
            return {
                lines: [
                    "{emo:feliz}Seu Zé, ao seu dispor. Tenho o boteco ali na praça, o senhor quer uma garapa?",
                    "{emo:neutro}Fechei o salão às 20h em ponto. Ficou todo mundo na rua, como sempre.",
                    "{emo:neutro}Depois que escureceu, não entrou nem saiu ninguém. O senhor está vendo fantasma."
                ],
                summary: "Seu Zé diz que o boteco fechou às 20h e que ninguém entrou nem saiu da praça depois disso."
            };
        }
        return {
            lines: [
                "{emo:neutro}Boteco? Eu trabalho até de madrugada, detetive. Nunca fechei a essa hora.",
                "{emo:assustado}Mas agora que o senhor falou... um homem passou correndo. Eram 21h02, ou 21h20?"
            ],
            summary: "Seu Zé agora diz que trabalha até de madrugada e que viu um homem passar correndo por volta das 21h."
        };
    }
    if (_id == "nina") {
        if (_loop == 0) {
            return {
                lines: [
                    "{emo:feliz}Eu estava brincando de amarelinha ali na pedra.",
                    "{emo:assustado}Eu vi um homem de cachecol vermelho saindo da casa. Ele correu para o lado do rio.",
                    "{emo:neutro}Era uma capa escura, comprida. Eu não vi o rosto."
                ],
                summary: "Nina viu um homem de cachecol vermelho e capa escura sair da casa e correr para o lado do rio."
            };
        }
        return {
            lines: [
                "{emo:triste}Homem de cachecol? Eu não vi homem nenhum, eu vi um gato.",
                "{emo:assustado}Ou era um cão? Eu estava com sono e deitei num banco."
            ],
            summary: "Nina agora diz que não viu homem nenhum, apenas um animal, e que dormiu num banco."
        };
    }
    if (_id == "cosme") {
        if (_loop == 0) {
            return {
                lines: [
                    "{emo:neutro}Sou Cosme, o carteiro. Entreguei a correspondência dessa rua às 20h50.",
                    "{emo:neutro}A casa do fim da rua estava com a luz da cozinha acesa e a porta entreaberta.",
                    "{emo:neutro}Deixei a encomenda na caixa de correio. Não vi ninguém na janela."
                ],
                summary: "Cosme diz que a casa estava com a luz da cozinha acesa e a porta entreaberta às 20h50."
            };
        }
        // M5 — nos loops seguintes Cosme devolve a carta que o Lazaros deixou
        return npc_carta_cosme(_loop);
    }
    if (_id == "ritinha") {
        if (_loop == 0) {
            return {
                lines: [
                    "{emo:feliz}Dona Ritinha, da barraca de flores. Fechei às 21h10, nem um minuto antes.",
                    "{emo:assustado}Ouvi um relógio badalando dentro da casa. Eram 21h07, olhei o relógio da praça.",
                    "{emo:neutro}Sempre achei que aquela casa tinha dois relógios. Um badalava, o outro não."
                ],
                summary: "Ritinha ouviu um relógio badalar dentro da casa às 21h07 e desconfia que haja dois relógios."
            };
        }
        // M12 — o numero de badaladas muda entre loops
        var _bad = 1 + (_loop mod 3);
        return {
            lines: [
                "{emo:neutro}Eu? Eu fico na minha barraca, detetive, nem olho para a rua.",
                "{emo:raiva}Relógio? Eu só ouço o meu, e o meu atrasa. Nunca ouvi badalada nenhuma.",
                "{emo:assustado}Mas... naquela noite eu juro que contei " + string(_bad)
                    + " badalada(s). E na outra noite foi diferente."
            ],
            summary: "Ritinha diz que não ouve badalada, mas contou " + string(_bad)
                   + " naquela noite — e o número mudou."
        };
    }
    return { lines: ["..."], summary: "" };
}
