// ===== scr_deduction: deducao de evidencias (motor) =====
// Quem chama: scr_mural (modo Deduzir, F3), obj_theory (placar e acusacao).
//
// O jogador propoe uma relacao entre duas evidencias. O jogo compara com o que
// esta declarado em global.ev_rules e responde:
//   CONFIRMADA   ha regra e o tipo proposto coincide
//   CONTRADITA   ha regra e o tipo proposto difere  (NAO revela a relacao certa)
//   INCONCLUSIVO nenhuma regra entre as duas        (o jogo nao entrega a solucao)
//
// Tudo memoria: as proposicoes (global.ev_props) nao se perdem com o loop.

function th_suspects() {
    return [
        { id: 0, name: "Joao Silva",   evidence_keys: ["corpo", "relogio"], min_provas: 2 },
        { id: 1, name: "Maria Costa",  evidence_keys: ["janela", "porta"],  min_provas: 2 },
        { id: 2, name: "Pedro Santos", evidence_keys: ["chao", "xicara"],   min_provas: 2 }
    ];
}

// Propoem uma relacao. Devolve o estado: CONFIRMADA, CONTRADITA ou INCONCLUSIVO.
// Se a dupla ja foi proposta antes, a nova tentativa vale -- mas uma proposicao
// ja CONFIRMADA nao volta atras (o jogador descobriu aquilo).
function dd_propor(_a, _b, _tipo) {
    if (_a == _b) return "INCONCLUSIVO";

    var _idx = -1;
    for (var i = 0; i < array_length(global.ev_props); i++) {
        var _p = global.ev_props[i];
        if ((_p.a == _a && _p.b == _b) || (_p.a == _b && _p.b == _a)) { _idx = i; break; }
    }

    var _decl = ev_relacao_declarada(_a, _b);
    var _estado;
    if (_decl == "") _estado = "INCONCLUSIVO";
    else _estado = (_decl == _tipo) ? "CONFIRMADA" : "CONTRADITA";

    if (_idx >= 0 && global.ev_props[_idx].estado == "CONFIRMADA") {
        // ja descoberto: nao desfazer
        som_toca("snd_clique");
        return "CONFIRMADA";
    }

    if (_idx < 0) {
        array_push(global.ev_props, { a: _a, b: _b, tipo: _tipo, estado: _estado, loop: global.loop });
    } else {
        global.ev_props[_idx].tipo = _tipo;
        global.ev_props[_idx].estado = _estado;
        global.ev_props[_idx].loop = global.loop;
    }
    nb_mark_new(5, _a + "_" + _b);

    if (_estado == "CONFIRMADA") { sfx(snd_item); return "CONFIRMADA"; }
    if (_estado == "CONTRADITA") { som_toca_varios(["snd_negado", "snd_clique_tonal"]); return "CONTRADITA"; }
    som_toca("snd_clique_tonal");
    return "INCONCLUSIVO";
}

// As evidencias alcancaveis a partir de _id, andando so pelas proposicoes
// CONFIRMADAS. E a cadeia que o mural (F3) desenha.
function dd_cadeia(_id) {
    var _vistos = {};
    var _fila = [_id];
    var _saida = [];
    while (array_length(_fila) > 0) {
        var _x = _fila[0];
        array_delete(_fila, 0, 1);
        if (variable_struct_exists(_vistos, _x)) continue;
        _vistos[$ _x] = true;
        array_push(_saida, _x);
        for (var i = 0; i < array_length(global.ev_props); i++) {
            var _p = global.ev_props[i];
            if (_p.estado != "CONFIRMADA") continue;
            if (_p.a == _x) array_push(_fila, _p.b);
            else if (_p.b == _x) array_push(_fila, _p.a);
        }
    }
    return _saida;
}

// Placar da deducao. Usa ev_forca() (scr_evidence), que por sua vez le as
// relacoes do caso e as contradicoes entre loops.
function dd_veredito() {
    var _conf = 0, _cont = 0, _inco = 0;
    for (var i = 0; i < array_length(global.ev_props); i++) {
        if (global.ev_props[i].estado == "CONFIRMADA") _conf++;
        else if (global.ev_props[i].estado == "CONTRADITA") _cont++;
        else _inco++;
    }
    var _f = ev_forca();
    return {
        confirmadas: _conf,
        contraditas: _cont,
        inconclusivas: _inco,
        anomalias: _f.anomalias,
        contradicoes: _f.contradicoes
    };
}

// Quantas proposicoes CONFIRMADAS envolvem as evidencias que incriminam _s.
function dd_provas_do_suspeito(_s) {
    return dd_provas_de_chaves(_s.evidence_keys);
}

// M7 — base das hipoteses: provas (CONFIRMADAS) de uma lista de chaves.
function dd_provas_de_chaves(_keys) {
    var _n = 0;
    for (var i = 0; i < array_length(global.ev_props); i++) {
        var _p = global.ev_props[i];
        if (_p.estado != "CONFIRMADA") continue;
        for (var k = 0; k < array_length(_keys); k++) {
            if (_p.a == _keys[k] || _p.b == _keys[k]) { _n++; break; }
        }
    }
    return _n;
}

// M7 — contradições (CONTRADITAS) que envolvem as evidencias da hipotese.
function dd_contradicoes_da_hipotese(_h) {
    var _n = 0;
    var _keys = _h.evidencias;
    for (var i = 0; i < array_length(global.ev_props); i++) {
        var _p = global.ev_props[i];
        if (_p.estado != "CONTRADITA") continue;
        for (var k = 0; k < array_length(_keys); k++) {
            if (_p.a == _keys[k] || _p.b == _keys[k]) { _n++; break; }
        }
    }
    return _n;
}

function dd_provas_da_hipotese(_h) {
    return dd_provas_de_chaves(_h.evidencias);
}

// M7 — monta as hipoteses concorrentes a partir dos suspeitos. A ultima e a
// que o jogo nao entrega (o encapuzado, fora da lista).
function th_monta() {
    if (!variable_global_exists("theory_hipoteses")) global.theory_hipoteses = [];
    if (!variable_global_exists("theory_suspects")) return;
    if (array_length(global.theory_hipoteses) > 0) return;   // ja montado (ou vindo do save)
    var _h = [];
    for (var i = 0; i < array_length(global.theory_suspects); i++) {
        var _s = global.theory_suspects[i];
        array_push(_h, {
            id: _s.id,
            afirma: "O culpado e " + _s.name,
            evidencias: _s.evidence_keys,
            contradiz: [],
            min_provas: _s.min_provas,
            suspeito: _s
        });
    }
    array_push(_h, {
        id: 99,
        afirma: "O culpado esta fora da lista (o encapuzado)",
        evidencias: ["cachecol", "fio"],
        contradiz: [],
        min_provas: 1,
        suspeito: undefined
    });
    global.theory_hipoteses = _h;
}

// M7 — acusar uma hipotese. Sem suspeito na lista, o jogo nao entrega a solucao.
function dd_acusar_hipotese(_h) {
    if (is_undefined(_h.suspeito)) {
        return { ok: false,
                 msg: "Essa hipotese aponta para alguem fora da lista. O jogo nao entrega a solucao.",
                 provas: dd_provas_da_hipotese(_h) };
    }
    return dd_acusar(_h.suspeito);
}

// Acusa um suspeito. Precisa de, no minimo, _s.min_provas proposicoes
// CONFIRMADAS que envolvam as evidencias dele. O culpado de verdade (o
// encapuzado de cachecol vermelho) nao esta na lista -- o jogo nao entrega a
// solucao. Devolve { ok, msg, provas }.
function dd_acusar(_s) {
    var _r = dd_provas_do_suspeito(_s);
    var _msg;
    var _ok = false;

    if (global.chase_done) {
        _msg = "As provas apontam para " + _s.name + " (" + string(_r) + "/" + string(_s.min_provas)
             + "), mas ninguem da lista usa cachecol vermelho. Falta descobrir quem e o encapuzado.";
    } else if (_r >= _s.min_provas) {
        _msg = "ACUSACAO: " + _s.name + "! (" + string(_r) + " de " + string(_s.min_provas) + " provas confirmadas.)";
        _ok = true;
    } else {
        _msg = "PROVA INSUFICIENTE contra " + _s.name + ". Faltam " + string(_s.min_provas - _r) + " provas confirmadas.";
    }
    return { ok: _ok, msg: _msg, provas: _r };
}
