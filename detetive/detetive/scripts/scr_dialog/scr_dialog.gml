// ===== scr_dialog: caixa de diálogo + falas dos NPCs =====
// Quem chama: obj_npc (dialog_start), obj_clock (Create: dialog_init, Step: dialog_step, Draw GUI: dialog_draw).

function dialog_init() {
    global.dlg_open = false;
    global.dlg_lines = [];
    global.dlg_i = 0;
    global.dlg_char = 0;      // quantas letras já apareceram (efeito de máquina de escrever)
    global.dlg_name = "";
    global.dlg_spr = -1;      // sprite do retrato (ou -1)
    global.dlg_port_spr = -1; // sprite do retrato grande (spr_<id>_retrato) ou -1
    global.dlg_port_fn = -1;  // função que desenha o retrato (para quem não tem sprite) ou -1
    global.dlg_emos = [];     // expressão de cada fala (0 a 5) ou vazio
    global.dlg_wait = 0;      // ignora cliques logo após abrir
}

// _port_spr: sprite do retrato grande (spr_<id>_retrato, 6 quadros). Se não existir, fica -1
// e o desenho cai no retrato pixelado (dlg_port_fn ou o busto do sprite do NPC).
// _emos: expressao de cada fala (0 neutro, 1 feliz, 2 sério, 3 triste, 4 surpreso, 5 pensativo).
// Pode ficar vazio; aí o retrato usa o primeiro quadro.
function dialog_start(_name, _lines, _spr, _port_spr = -1, _emos = []) {
    global.dlg_open = true;
    global.dlg_name = _name;
    global.dlg_lines = _lines;
    global.dlg_i = 0;
    global.dlg_char = 0;
    global.dlg_spr = _spr;
    global.dlg_port_spr = _port_spr;
    global.dlg_port_fn = -1;  // quem quiser retrato próprio define isto depois do dialog_start
    global.dlg_emos = _emos;
    global.dlg_wait = 3;
}

function dialog_close() {
    global.dlg_open = false;
}

function dialog_step() {
    if (global.dlg_wait > 0) { global.dlg_wait--; return; }
    if (keyboard_check_pressed(vk_escape)) { dialog_close(); return; }

    var _full = global.dlg_lines[global.dlg_i];
    var _len = string_length(_full);
    if (global.dlg_char < _len) global.dlg_char += 0.8;

    var _adv = keyboard_check_pressed(ord("E")) || keyboard_check_pressed(vk_space)
            || keyboard_check_pressed(vk_enter) || mouse_check_button_pressed(mb_left);
    if (!_adv) return;

    if (global.dlg_char < _len) {
        global.dlg_char = _len;            // 1º aperto: mostra a fala inteira
    } else if (global.dlg_i < array_length(global.dlg_lines) - 1) {
        global.dlg_i += 1;                 // próxima fala
        global.dlg_char = 0;
    } else {
        dialog_close();                    // acabou
    }
}

function dialog_draw() {
    var _ink = make_color_rgb(26, 28, 25);
    var _pale = make_color_rgb(217, 227, 184);
    var _orange = make_color_rgb(217, 119, 47);

    draw_set_alpha(0.94);
    draw_set_color(_ink);
    draw_rectangle(40, 490, 1238, 690, false);
    draw_set_alpha(1);
    draw_set_color(_pale);   // moldura
    draw_rectangle(40, 490, 1238, 494, false);
    draw_rectangle(40, 686, 1238, 690, false);
    draw_rectangle(40, 490, 44, 690, false);
    draw_rectangle(1234, 490, 1238, 690, false);

    // nome
    draw_set_color(_orange);
    draw_rectangle(64, 466, 284, 506, false);
    draw_set_color(_ink);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(174, 486, global.dlg_name);

    // retrato em moldura à esquerda: busto do personagem
    // 1) spr_<id>_retrato (80x80) esticado na moldura, se o sprite existir
    // 2) senão, global.dlg_port_fn(x, y) desenha o busto (ex.: station_portrait_pol)
    // 3) senão, recorta a metade de cima do 1º quadro do sprite do NPC e amplia 10x
    var _has_port = (global.dlg_port_spr != -1) || is_callable(global.dlg_port_fn) || (global.dlg_spr != -1);
    if (_has_port) {
        draw_set_color(_pale);
        draw_rectangle(60, 512, 232, 680, false);
        draw_set_color(make_color_rgb(84, 100, 88));
        draw_rectangle(63, 515, 229, 677, false);
        gpu_set_texfilter(false);
        if (global.dlg_port_spr != -1) {
            // o retrato tem 6 quadros (um por expressao); a fala atual escolhe o quadro
            var _quadro = 0;
            if (array_length(global.dlg_emos) > global.dlg_i) {
                _quadro = clamp(global.dlg_emos[global.dlg_i], 0, 5);
            }
            draw_sprite_stretched_ext(global.dlg_port_spr, _quadro, 66, 516, 160, 160, c_white, 1);
        } else if (is_callable(global.dlg_port_fn)) {
            global.dlg_port_fn(66, 516);
        } else {
            draw_sprite_part_ext(global.dlg_spr, 0, 0, 0, 16, 16, 66, 516, 10, 10, c_white, 1);
        }
    }

    // texto
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _full = global.dlg_lines[global.dlg_i];
    var _typed = string_copy(_full, 1, floor(global.dlg_char));
    draw_set_color(_pale);
    draw_text_ext(260, 520, _typed, 28, 940);

    draw_set_color(_orange);
    draw_set_halign(fa_right);
    var _last = (global.dlg_i >= array_length(global.dlg_lines) - 1);
    draw_text(1214, 656, _last ? "E: fechar" : "E: continuar");
    draw_set_halign(fa_left);
    draw_set_color(c_white);
}

// João depois da perseguição: o passado foi reescrito
function npc_forgot_data() {
    return {
        lines: [
            "Boa noite. O senhor é detetive? Aconteceu alguma coisa?",
            "Alguém correndo? Ninguém correu. Passei a noite toda aqui na praça e não vi nada.",
            "(Fale com ele de novo para mostrar o caderno.)"
        ],
        emos: [0, 2, 0],
        summary: "João agora diz que ninguém correu e que não viu nada. Ele não se lembra de mim nem do que contou."
    };
}

// _ouviu: o jogador anotou o depoimento antigo do João?
function npc_confront_data(_ouviu) {
    var _lines = _ouviu
        ? [
            "Lazaros abre o caderno e lê, palavra por palavra, o que João contou antes.",
            "Essas palavras... parecem minhas. Mas eu nunca disse isso. Disse?"
        ]
        : [
            "Lazaros abre o caderno e lê o relato da vizinha sobre a porta batendo às 21h06.",
            "Uma porta... Por que isso me dá um arrepio?"
        ];
    var _emos = _ouviu ? [0, 4] : [0, 3];
    array_push(_lines, "Espera. Não lembro de homem nenhum. Mas lembro de um cachecol. Um cachecol vermelho.");
    array_push(_lines, "Lazaros anota. O assassino apagou quase tudo. Quase.");
    array_push(_emos, 4);
    array_push(_emos, 0);
    return {
        lines: _lines,
        emos: _emos,
        summary: "O passado foi reescrito, mas João ainda lembra de um cachecol vermelho. O mesmo do homem que persegui."
    };
}

// Falas e resumo de depoimento de cada NPC. O que ele diz muda a cada loop (isso gera contradições).
function npc_talk_data(_id, _loop) {
    if (_id == "joao") {
        if (_loop == 0) {
            return {
                lines: [
                    "Boa noite, detetive. Que coisa horrível aconteceu naquela casa.",
                    "Eu estava aqui na praça. Vi alguém sair correndo da casa logo depois de uma porta bater forte.",
                    "Não vi o rosto. Só sei que foram 21h06, eu olhei o relógio da barraca."
                ],
                emos: [3, 2, 0],
                summary: "João viu alguém sair correndo da casa às 21h06, logo depois de uma porta bater forte."
            };
        }
        return {
            lines: [
                "Detetive... de novo? Tenho a sensação estranha de já ter contado isso.",
                "Alguém saiu correndo da casa, isso eu sei. Mas agora acho que foram 21h02... ou foi 21h06?",
                "E a porta... bateu duas vezes? Ou foi só uma? Minha cabeça está confusa."
            ],
            emos: [5, 4, 3],
            summary: "João viu alguém sair correndo da casa às 21h02, e a porta bateu duas vezes. Ele mesmo duvida do horário."
        };
    }
    if (_id == "vizinha") {
        if (!global.chase_done) {
            return {
                lines: [
                    "Boa noite, detetive. Moro aqui ao lado.",
                    "Ouvi uma porta bater com muita força às 21h06. Foi estranho, parecia um barulho que eu já conhecia."
                ],
                emos: [0, 2],
                summary: "A vizinha jura que ouviu uma porta bater forte às 21h06."
            };
        }
        return {
            lines: [
                "Uma porta? Não ouvi nada, detetive. A rua ficou em silêncio a noite toda.",
                "Só me lembro de ter sentido frio. Um frio estranho, de repente."
            ],
            emos: [2, 3],
            summary: "A vizinha agora diz que não ouviu porta nenhuma e que a rua estava em silêncio."
        };
    }
    if (_id == "maria") {
        if (!global.chase_done) {
            return {
                lines: [
                    "Sou a Maria, tenho a banca de pães ali. Fechei às 20h30.",
                    "Antes de ir, vi o João sentado na praça. Ele não saiu do banco o tempo todo."
                ],
                emos: [0, 2],
                summary: "Maria diz que João ficou sentado na praça o tempo todo."
            };
        }
        return {
            lines: [
                "Ah, detetive. Estou com a cabeça pesada hoje.",
                "O João? Acho que o vi se afastando da praça por uns minutos. Ou foi sonho? Eu fecho a banca sempre às 21h."
            ],
            emos: [3, 5],
            summary: "Maria agora acha que João se afastou da praça por uns minutos, e diz fechar a banca às 21h."
        };
    }
    if (_id == "pedro") {
        if (!global.chase_done) {
            return {
                lines: [
                    "Pedro, ao seu dispor. Faço uns consertos pela vizinhança.",
                    "Dois dias atrás troquei a bateria do relógio da sala daquela casa. O dono me pediu."
                ],
                emos: [1, 0],
                summary: "Pedro diz que trocou a bateria do relógio da casa dois dias antes."
            };
        }
        return {
            lines: [
                "Relógio? Eu nunca mexi em relógio nenhum, detetive. Só conserto cercas.",
                "Por que todo mundo me pergunta coisas que não fazem sentido hoje?"
            ],
            emos: [2, 3],
            summary: "Pedro agora nega ter mexido em qualquer relógio e diz que só conserta cercas."
        };
    }
    return { lines: ["..."], emos: [0], summary: "" };
}
