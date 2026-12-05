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
