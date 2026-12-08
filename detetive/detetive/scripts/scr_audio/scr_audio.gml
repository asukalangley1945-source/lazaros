// ===== scr_audio: sons do jogo =====
// Os sons precisam estar como recursos do projeto (pasta sounds/ + detetive.yyp).
// Arquivos soltos em outras pastas (ex.: "Sons 1", "Sons 2") NÃO tocam: o GameMaker só enxerga o que foi importado.
// Para usar outro som: importe no GameMaker (arrastar o .wav para o painel de recursos) e chame sfx(nome_do_som).

function audio_init() {
    global.snd_vol = 1;          // volume geral dos efeitos (0 a 1)
    global.snd_passo_id = -1;    // som de passos que está tocando agora
}

// Toca um efeito uma vez. Ex.: sfx(snd_pista); sfx(snd_dialogo, 0.5);
function sfx(_snd, _ganho = 1) {
    return audio_play_sound(_snd, 10, false, _ganho * global.snd_vol);
}

// Passos: chame todo frame com true enquanto o personagem anda e com false quando parar.
function sfx_passos(_andando) {
    var _tocando = audio_is_playing(global.snd_passo_id);
    if (_andando && !_tocando) {
        global.snd_passo_id = audio_play_sound(Walk_stone_sound, 5, false, 0.45 * global.snd_vol);
    } else if (!_andando && _tocando) {
        audio_stop_sound(global.snd_passo_id);
    }
}
