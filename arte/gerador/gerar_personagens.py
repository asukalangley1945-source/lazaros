import sys,os
from PIL import Image,ImageOps
OUT=(10,11,9,255)
def C(r,g,b): return (r,g,b,255)
def shade(c,k): return (max(0,int(c[0]*k)),max(0,int(c[1]*k)),max(0,int(c[2]*k)),255)

CHARS={
 'vizinha':dict(skin=C(226,178,138),hair=C(200,200,196),hair2=C(150,150,146),top=C(124,84,132),top2=C(96,62,104),trim=C(232,222,190),
    legs=C(124,84,132),shoe=C(60,40,40),skirt=C(86,60,98),hat=None,glasses=True,bun=True,mustache=False,scarf=None,cloak=None,face=True),
 'maria':dict(skin=C(222,170,128),hair=C(58,36,30),hair2=C(36,22,20),top=C(176,52,56),top2=C(132,36,42),trim=C(232,222,190),
    legs=C(40,44,66),shoe=C(30,26,28),skirt=None,hat=None,glasses=False,long=True,mustache=False,scarf=None,cloak=None,face=True),
 'pedro':dict(skin=C(190,136,100),hair=C(42,30,24),hair2=C(26,20,16),top=C(70,106,136),top2=C(50,80,106),trim=C(232,222,190),
    legs=C(104,86,60),shoe=C(42,30,24),skirt=None,hat=C(214,168,52),glasses=False,mustache=True,scarf=None,cloak=None,face=True,vest=C(90,70,48)),
 'encapuzado':dict(skin=None,hair=None,hair2=None,top=C(54,40,78),top2=C(34,24,52),trim=None,
    legs=C(34,28,46),shoe=C(10,8,12),skirt=None,hat=None,glasses=False,mustache=False,scarf=C(160,48,56),cloak=C(54,40,78),face=False),
 # --- moradores novos (lote 1) ---
 'seuze':dict(skin=C(226,178,138),hair=C(198,198,192),hair2=C(152,152,148),top=C(122,88,58),top2=C(92,66,42),trim=C(232,222,190),
    legs=C(58,52,48),shoe=C(40,32,28),skirt=None,hat=None,glasses=False,mustache=True,scarf=None,cloak=None,face=True),
 'nina':dict(skin=C(234,190,150),hair=C(120,78,44),hair2=C(88,56,30),top=C(238,200,90),top2=C(214,172,66),trim=C(196,60,60),
    legs=C(238,238,232),shoe=C(150,60,60),skirt=C(238,200,90),hat=None,glasses=False,long=True,mustache=False,scarf=None,cloak=None,face=True,
    _perna=4,_tronco=6,_cab=11),
 'cosme':dict(skin=C(196,146,108),hair=C(40,32,28),hair2=C(26,20,16),top=C(96,124,168),top2=C(72,96,134),trim=C(232,222,190),
    legs=C(52,58,72),shoe=C(40,32,28),skirt=None,hat=C(58,86,140),glasses=False,mustache=False,scarf=None,cloak=None,face=True),
 'ritinha':dict(skin=C(226,178,138),hair=C(206,206,200),hair2=C(160,160,156),top=C(96,132,84),top2=C(74,104,66),trim=C(232,222,190),
    legs=C(226,178,138),shoe=C(90,70,50),skirt=C(120,150,96),hat=C(222,196,120),glasses=True,bun=True,mustache=False,scarf=None,cloak=None,face=True),
 'joao':dict(skin=C(205,152,112),hair=C(214,210,196),hair2=C(158,154,142),top=C(74,100,68),top2=C(52,72,50),trim=C(210,194,156),
    legs=C(58,54,48),shoe=C(32,28,24),skirt=None,hat=C(112,76,48),glasses=False,bun=False,mustache=True,scarf=None,cloak=None,face=True,
    wear=[(4, 18), (11, 24)]),
 'lazaros':dict(skin=C(202,148,110),hair=C(190,92,44),hair2=C(132,58,30),top=C(48,46,42),top2=C(31,30,28),trim=C(216,194,154),
    legs=C(40,38,36),shoe=C(20,18,17),skirt=None,hat=None,glasses=False,bun=False,mustache=False,scarf=None,cloak=None,face=True,
    vest=C(56,48,40),wear=[(4, 18), (11, 24)]),
}

def build(cfg,d,f):
    im=Image.new('RGBA',(16,32),(0,0,0,0)); P=im.load()
    def px(x,y,c):
        if c and 0<=x<16 and 0<=y<32: P[x,y]=c
    def rc(x0,y0,x1,y1,c):
        for y in range(y0,y1+1):
            for x in range(x0,x1+1): px(x,y,c)
    side=d in('left','right')
    bob=-1 if f in(1,3) else 0
    cloak=cfg['cloak']
    top,top2=cfg['top'],cfg['top2']
    # --- proporcoes do corpo (adulto por padrao) ---
    # _perna/_tronco/_cab deixam o boneco mais baixinho e com a cabeca maior,
    # para os moradores criancas (e.g. a Nina). Os adultos usam o padrao.
    perna_h=cfg.get('_perna',8)
    tronco_h=cfg.get('_tronco',11)
    cab=cfg.get('_cab',11)
    base=30
    perna_topo=base-perna_h+1
    tronco_base=perna_topo-1
    saia_topo=tronco_base
    saia_base=base-3
    # --- pernas / saia / capa ---
    lraise=(f==1); rraise=(f==3)
    if side:
        sp=1 if f==1 else (-1 if f==3 else 0)   # afastamento das pernas
        legs=[(5-sp,9-sp if False else 8-sp),(7+sp,10+sp)]
        for (a,b) in [(5-sp,7-sp),(8+sp,10+sp)]:
            pass
        back=(7+sp*-1+0, ) # unused
        # perna de trás e da frente
        rc(5-sp,perna_topo,7-sp,base-2,shade(cfg['legs'],0.8)); rc(5-sp,base-1,8-sp,base,cfg['shoe'])
        rc(8+sp,perna_topo,10+sp,base-2,cfg['legs']);           rc(8+sp,base-1,11+sp,base,cfg['shoe'])
    else:
        ly=lambda r:(1 if r else 0)
        rc(4,perna_topo,7,base-2-ly(lraise),cfg['legs']); rc(4,base-1-ly(lraise),7,base-ly(lraise),cfg['shoe'])
        rc(8,perna_topo,11,base-2-ly(rraise),shade(cfg['legs'],0.85)); rc(8,base-1-ly(rraise),11,base-ly(rraise),cfg['shoe'])
        px(7,perna_topo,shade(cfg['legs'],0.6)); px(8,perna_topo,shade(cfg['legs'],0.6))
    if cfg['skirt']:
        sk=cfg['skirt']
        x0,x1=(3,12) if not side else (4,11)
        rc(x0,saia_topo,x1,saia_base,sk); rc(x0,saia_base-1,x1,saia_base,shade(sk,0.8))
    if cloak:
        x0,x1=(2,13) if not side else (3,12)
        for y in range(saia_topo,base):
            w=(y-saia_topo)//3
            rc(x0-w//2 if not side else x0-w//3,y,x1+w//2 if not side else x1+w//3,y,cloak if y<base-2 else shade(cloak,0.7))
        rc(x0,saia_topo+1,x1,saia_topo+1,shade(cloak,0.9))
        for y in range(saia_topo+2,base,2): px((x0+x1)//2,y,shade(cloak,0.75))
    # --- tronco ---
    ty=tronco_base-tronco_h+1+bob
    if side: bx0,bx1=4,11
    else: bx0,bx1=2,13
    rc(bx0,ty,bx1,tronco_base,top)
    rc(bx0,ty+5,bx1,tronco_base,top) 
    if d=='down':
        rc(bx0+2,ty,bx1-2,ty,shade(top,1.15))
        if cfg['trim']: rc(7,ty,8,ty+4,cfg['trim'])
        if cfg.get('vest'): rc(bx0+1,ty+1,5,tronco_base,cfg['vest']); rc(10,ty+1,bx1-1,tronco_base,cfg['vest']); rc(6,ty+1,9,tronco_base,cfg['trim'] if cfg['trim'] else top)
        if cfg['scarf']:
            rc(3,ty,12,ty+2,cfg['scarf']); rc(9,ty+3,11,ty+6,cfg['scarf']); rc(9,ty+6,10,ty+8,shade(cfg['scarf'],0.75))
    elif d=='up':
        rc(bx0+3,ty+1,bx1-3,ty+8,shade(top,1.12))
        if cfg['scarf']: rc(3,ty,12,ty+2,cfg['scarf'])
        if cfg.get('vest'): rc(bx0+1,ty+2,bx1-1,tronco_base,shade(cfg['vest'],0.9)); rc(bx0+3,ty+2,bx1-3,ty+6,cfg['vest'])
    else:
        rc(bx0,ty+6,bx1,tronco_base,shade(top,0.9))
        if cfg['scarf']:
            rc(4,ty,11,ty+2,cfg['scarf']); rc(9,ty+3,11,ty+8,cfg['scarf']); rc(10,ty+8,11,ty+9,shade(cfg['scarf'],0.75))
        if cfg.get('vest'): rc(5,ty+1,9,tronco_base,cfg['vest'])
    # braços
    if not side:
        rc(2,ty+1,3,tronco_base-3,top2); rc(12,ty+1,13,tronco_base-3,top2)
        hs=cfg['skin'] or shade(top,0.6)
        rc(2,tronco_base-2,3,tronco_base-1,hs); rc(12,tronco_base-2,13,tronco_base-1,hs)
    else:
        rc(6,ty+1,9,tronco_base-3,top2); rc(6,tronco_base-2,9,tronco_base-1,cfg['skin'] or shade(top,0.6))
    # costuras e desgaste pontual: poucos pixels irregulares, sem padrao repetido
    seam=shade(top,1.24)
    px(bx0+1,ty+3,seam); px(bx1-1,tronco_base-2,shade(top2,0.78))
    if d == 'down' and cfg.get('wear'):
        for wx,wy in cfg['wear']:
            if ty+1 <= wy <= tronco_base-2:
                px(wx,wy,shade(top2,0.72))
    # --- cabeça ---
    hy=ty-(cab-1)
    skin=cfg['skin']
    if not cfg['face']:                   # capuz vazio
        hood=cfg['cloak']
        if side:
            rc(4,hy,11,hy+9,hood); rc(3,hy+2,4,hy+9,hood)
            rc(3,hy+3,7,hy+8,(12,8,18,255)); px(5,hy+5,C(240,236,200))
            rc(8,hy,11,hy+2,shade(hood,1.2))
        elif d=='down':
            rc(2,hy,13,hy+10,hood); rc(3,hy-0,12,hy,shade(hood,1.2))
            rc(4,hy+3,11,hy+9,(12,8,18,255)); px(6,hy+6,C(240,236,200)); px(9,hy+6,C(240,236,200))
        else:
            rc(2,hy,13,hy+10,hood); rc(5,hy+2,10,hy+8,shade(hood,1.15)); rc(7,hy+3,8,hy+9,shade(hood,0.8))
    else:
        hair,hair2=cfg['hair'],cfg['hair2']
        if d=='down':
            rc(3,hy+2,12,hy+10,skin); rc(4,hy+10,11,hy+10,shade(skin,0.88))
            rc(2,hy,13,hy+3,hair); rc(2,hy+3,3,hy+6,hair); rc(12,hy+3,13,hy+6,hair)
            rc(4,hy+2,11,hy+3,hair); rc(5,hy+3,10,hy+3,hair2) if cfg.get('long') or cfg.get('bun') else None
            if cfg.get('long'): rc(2,hy+3,3,hy+11,hair); rc(12,hy+3,13,hy+11,hair)
            px(5,hy+6,C(26,28,25)); px(10,hy+6,C(26,28,25))
            if cfg['glasses']:
                rc(4,hy+6,6,hy+6,C(210,210,200)); rc(9,hy+6,11,hy+6,C(210,210,200)); px(5,hy+6,C(26,28,25)); px(10,hy+6,C(26,28,25))
            if cfg['mustache']: rc(5,hy+8,10,hy+8,hair2)
            else: px(7,hy+8,shade(skin,0.7)); px(8,hy+8,shade(skin,0.7))
            if cfg.get('bun'): rc(6,hy-1,9,hy,hair); 
        elif d=='up':
            rc(2,hy,13,hy+9,hair); rc(3,hy+9,12,hy+10,hair2 if not cfg.get('long') else hair)
            rc(5,hy+3,10,hy+4,hair2)
            if cfg.get('long'): rc(2,hy+9,13,hy+12,hair)
            if cfg.get('bun'): rc(6,hy-1,9,hy,hair)
        else:
            rc(4,hy+2,10,hy+10,skin); rc(5,hy+10,10,hy+10,shade(skin,0.88))
            rc(4,hy,11,hy+3,hair); rc(8,hy+3,11,hy+9,hair); rc(7,hy+3,8,hy+5,hair)
            if cfg.get('long'): rc(8,hy+9,11,hy+12,hair)
            px(5,hy+6,C(26,28,25)); px(3,hy+7,shade(skin,0.9))
            if cfg['glasses']: rc(3,hy+6,5,hy+6,C(210,210,200)); px(5,hy+6,C(26,28,25))
            if cfg['mustache']: rc(4,hy+8,6,hy+8,hair2)
            if cfg.get('bun'): rc(9,hy-1,11,hy,hair)
        if cfg['hat']:
            h=cfg['hat']
            rc(3,hy-1,12,hy+1,h); rc(1 if not side else 2,hy+1,14 if not side else 12,hy+2,shade(h,0.8)) if d!='left' else rc(1,hy+1,12,hy+2,shade(h,0.8))
            if d=='right': rc(3,hy+1,14,hy+2,shade(h,0.8))
    if d=='right': im=ImageOps.mirror(im) if False else im
    return im

def outline(im):
    W,H=im.size; src=im.load(); out=im.copy(); o=out.load()
    for y in range(H):
        for x in range(W):
            if src[x,y][3]==0:
                for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny=x+dx,y+dy
                    if 0<=nx<W and 0<=ny<H and src[nx,ny][3]>0: o[x,y]=OUT;break
    return out

def make(name):
    cfg=CHARS[name]; res={}
    for d in ('down','up','left','right'):
        dd='left' if d=='right' else d
        frs=[build(cfg,dd,f) for f in range(4)]
        if d=='right': frs=[ImageOps.mirror(i) for i in frs]
        res[d]=[outline(i) for i in frs]
    return res

if __name__=='__main__':
    root=sys.argv[1]; sheet=[]
    for n in CHARS:
        r=make(n)
        for d,frs in r.items():
            os.makedirs(f'{root}/spr_{n}_{d}',exist_ok=True)
            for i,fr in enumerate(frs): fr.save(f'{root}/spr_{n}_{d}/spr_{n}_{d}_{i}.png')
            strip=Image.new('RGBA',(64,32)); [strip.paste(fr,(i*16,0)) for i,fr in enumerate(frs)]
            strip.save(f'{root}/spr_{n}_{d}_strip.png')
        sheet.append(r)
    # pré-visualização: uma linha por direção, colunas = personagens x quadros
    P=Image.new('RGBA',(len(CHARS)*4*16*5+20,4*32*5),(48,34,26,255))
    for ci,r in enumerate(sheet):
        for di,d in enumerate(('down','up','left','right')):
            for fi,fr in enumerate(r[d]): P.alpha_composite(fr.resize((80,160),0),((ci*4+fi)*80+ci*5,di*160))
    P.save(f'{root}/previa.png')
