// ===== obj_player (Lazaros): EVENTO CREATE =====
spd = 1.6;     // velocidade máxima (px por passo) -- mapa de 1280x768 pede um passo mais firme
acel = 0.28;   // aceleração: o quão rápido ele chega na velocidade do alvo
freio = 0.70;  // sem botão apertado, a velocidade cai a 70% por passo (parada com peso)
vel_x = 0;     // velocidade atual: sobe e desce aos poucos, para o movimento ficar fluido
vel_y = 0;
facing = "down";

// Sprites 16x32 (origem: Bottom Center). Sem eles, desenha um boneco provisório.
spr_down  = asset_get_index("spr_lazaros_down");
spr_up    = asset_get_index("spr_lazaros_up");
spr_left  = asset_get_index("spr_lazaros_left");
spr_right = asset_get_index("spr_lazaros_right");
has_sprites = (spr_down != -1 && spr_up != -1 && spr_left != -1 && spr_right != -1);
if (has_sprites) {
    sprite_index = spr_down;
    image_speed = 0;
}
depth = -y;
door_hint = 0;   // 1 = perto da porta que abre, 2 = perto da porta trancada
passo_dist = 0;  // distância andada desde o último passo (som) -- só usa sem sprite
passo_quadro = -1;  // último quadro do sprite em que o passo foi tocado (-1 = parado)
sprint_dust = [];   // poeirinha nos pés ao correr com Shift
