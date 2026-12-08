// Funções do mundo (usadas por vários objetos)

// Número "aleatório" fixo para cada tile (assim o chão não muda a cada frame)
function world_hash(_tx, _ty) {
    return abs((_tx * 73856093) ^ (_ty * 19349663)) mod 1000;
}

// true se o ponto (em pixels) está num tile bloqueado ou fora do mapa
function world_solid(_x, _y) {
    if (_x < 0 || _y < 0) return true;
    var _tx = _x div 16;
    var _ty = _y div 16;
    if (_tx >= global.map_w || _ty >= global.map_h) return true;
    return global.solid[_ty][_tx];
}

// true se os pés do jogador (caixa de 10x6 px) cabem em (_cx, _cy)
function world_feet_free(_cx, _cy) {
    return !(world_solid(_cx - 5, _cy) || world_solid(_cx + 5, _cy)
          || world_solid(_cx - 5, _cy - 5) || world_solid(_cx + 5, _cy - 5));
}

// ---------- M14: mapa de movimentos ----------
// Posicao de cada morador por loop (tiles). Tres lugares que ciclam: o mapa
// mostra onde cada um estava em cada ciclo, para cruzar com o que disse.
function npc_pos_loop(_npc, _loop) {
    var _vars = {
        joao:    [[20, 15], [20, 10], [17, 13]],
        vizinha: [[17, 12], [17, 7],  [14, 10]],
        maria:   [[36, 12], [36, 7],  [33, 10]],
        pedro:   [[18, 22], [18, 17], [15, 20]],
        seuze:   [[52, 13], [52, 8],  [49, 11]],
        nina:    [[44, 27], [44, 22], [41, 25]],
        cosme:   [[30, 39], [30, 34], [27, 37]],
        ritinha: [[58, 13], [58, 8],  [61, 11]]
    };
    if (!variable_struct_exists(_vars, _npc)) return [-1, -1];
    var _v = _vars[$ _npc];
    var _i = (_loop <= 0) ? 0 : ((_loop - 1) mod array_length(_v));
    return _v[_i];
}

// Registra as posicoes do loop em global.npc_pos_loop (MUNDO)
function npc_registra_pos(_loop = -1) {
    if (_loop < 0) _loop = global.loop;
    if (!variable_global_exists("npc_pos_loop")) global.npc_pos_loop = {};
    var _ids = ["joao", "vizinha", "maria", "pedro", "seuze", "nina", "cosme", "ritinha"];
    var _r = [];
    for (var i = 0; i < array_length(_ids); i++) {
        var _p = npc_pos_loop(_ids[i], _loop);
        array_push(_r, { npc: _ids[i], x: _p[0], y: _p[1] });
    }
    global.npc_pos_loop[$ string(_loop)] = _r;
}

// ---------- áudio ----------
// Toca um som pelo NOME do recurso. Os sons estão em `sounds/` (snd_passo_chao,
// snd_clique, snd_porta_abre...). Se a pasta ainda não foi importada no GameMaker,
// `asset_get_index` devolve -1 e não toca nada -- assim o jogo não quebra
// enquanto os recursos não existem. Quem quiser o som direto, use
// `audio_play_sound(asset_get_index("snd_..."), 0, false)`.
function som_toca(_nome, _prioridade = 0, _loop = false, _ganho = 1) {
    var _s = asset_get_index(_nome);
    if (_s == -1) return -1;
    return audio_play_sound(_s, _prioridade, _loop, _ganho);
}

// Toca um de vários recursos (variações do mesmo som), para não repetir sempre
// o mesmo. As que ainda não foram importadas são ignoradas.
function som_toca_varios(_nomes, _prioridade = 0, _ganho = 1) {
    var _boot = [];
    for (var i = 0; i < array_length(_nomes); i++) {
        if (asset_get_index(_nomes[i]) != -1) array_push(_boot, _nomes[i]);
    }
    if (array_length(_boot) == 0) return -1;
    return som_toca(_boot[irandom(array_length(_boot) - 1)], _prioridade, false, _ganho);
}

// Passo do Lazaros: o som muda com o chão que ele está pisando.
// `ground[ty]` é uma STRING (uma letra por tile): ',' grama, 'r' rua de
// pedra, '#' pedra da praça, '.' terra. Por isso o acesso é string_char_at.
// O `ground` é variável do obj_background (não é global), então lemos dele.
// Retorna o nome do recurso do som.
function som_passo_nome() {
    var _tx = x div 16;
    var _ty = y div 16;
    if (_tx < 0 || _ty < 0 || _tx >= global.map_w || _ty >= global.map_h) return "snd_passo_chao";
    var _bg = instance_find(obj_background, 0);
    if (_bg == noone) return "snd_passo_chao";
    var _g = string_char_at(_bg.ground[_ty], _tx + 1);
    if (_g == ",") return "snd_passo_grama";
    if (_g == "r") return "snd_passo_pedra";
    if (_g == ".") return "snd_passo_concreto";
    return "snd_passo_chao";
}
