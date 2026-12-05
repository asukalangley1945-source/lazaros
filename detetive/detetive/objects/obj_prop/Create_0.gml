// ===== obj_prop: EVENTO CREATE =====
// "kind" chega do obj_background ao criar a instância.
var _d = global.prop_defs[$ kind];
sx = _d.sx; sy = _d.sy; sw = _d.w; sh = _d.h;
depth = -y;     // y = borda de baixo do objeto: quem está mais abaixo aparece na frente
