"""The later regulars, cut on a half-size block (300 x 500). make_woodcuts.py prints them.
Each face has its blink and its open mouth laid over the drawing; the one who missed never does either."""
P,K,R,G='#ead9b8','#1c1916','#c4341f','#2e6b52'
def el(d,f=K,s=None,w=0,x=''): return f'<path d="{d}" fill="{f}"'+(f' stroke="{s}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"' if s else '')+f' {x}/>'
def ln(d,s=P,w=3): return el(d,'none',s,w)
def o(x,y,rx,ry=None,f=K,s=None,w=0,r=0): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry or rx}" fill="{f}"'+(f' stroke="{s}" stroke-width="{w}"' if s else '')+(f' transform="rotate({r} {x} {y})"' if r else '')+'/>'
def flip(a): return f'<g transform="translate(300 0) scale(-1 1)">{a}</g>'
def both(a): return a+flip(a)
def ground(c): return el('M14 8 L284 12 L288 500 L10 500Z',c)
def suit(tie='',body=K,shirt=P,stripes=True):
    a=el('M6 500 L20 338 Q36 296 98 276 L202 276 Q264 296 280 338 L294 500Z',body)+el('M108 272 L150 446 L192 272Z',shirt)
    a+=both(ln('M106 270 L74 322 L98 336 L84 352 L147 446',P,4))
    if stripes: a+=''.join(ln(f'M{x} {352+(60-x)*.5} L{x-4} 500',P,2) for x in (28,42,56,70,84))+''.join(ln(f'M{x} {352-(240-x)*.5} L{x+4} 500',P,2) for x in (216,230,244,258))
    return a+tie
def tie(c=R): return el('M138 286 L162 286 L157 306 L170 392 L150 416 L130 392 L143 306Z',c,K,3)
def bow(c=R): return el('M150 296 L112 274 L114 320Z M150 296 L188 274 L186 320Z',c,K,3)+o(150,296,9,f=c,s=K,w=3)
def fist(x,y): return f'<g transform="translate({x} {y})">'+el('M-28 -20 Q-30 -30 -14 -30 L16 -32 Q30 -30 28 -18 L30 18 Q26 34 4 32 L-20 28 Q-34 20 -28 -20Z',P,K,5)+ln('M-6 -14 L28 -14 M-8 2 L30 2 M-6 17 L28 17',K,4)+'</g>'
def hatch(x,y,n,dx,dy,l=16): return ''.join(ln(f'M{x+i*dx} {y+i*dy} l{l} {l*.35:.0f}',P,2.5) for i in range(n))

def lids(x, y, rx, ry, skin, c, r=0):
    """Both eyes shut, mirrored about the middle of the sheet."""
    return both(o(x, y, rx, ry, skin, r=r) + ln(f'M{x-rx+3} {y+2} Q{x} {y+11} {x+rx-3} {y+2}', c, 5))
def mouth(x, y, rx, ry, c=P): return o(x, y, rx, ry, R, c, 4) + o(x, y - ry * .45, rx * .55, ry * .3, K)

FACES = {
    'undertaker': (lambda: lids(116, 172, 19, 19, P, K), lambda: mouth(150, 258, 22, 12, K)),
    'tailor': (lambda: lids(112, 170, 25, 34, K, P, 14), lambda: mouth(150, 224, 15, 11)),
    'auctioneer': (lambda: o(142, 146, 15, f=P) + ln('M129 147 Q142 156 155 147', K, 5),
                   lambda: el('M168 166 L262 158 L236 196 L168 190Z') + el('M176 178 Q206 168 232 182 L176 190Z', R) + el('M170 184 L240 204 Q202 222 166 206Z', P, K, 4)),
    'hustler': (lambda: both(el('M96 152 Q116 132 136 158 Q114 166 96 152Z', R, K, 4) + ln('M94 153 Q116 170 138 159', K, 6)), lambda: el('M126 234 Q154 246 180 224 Q178 258 152 260 Q132 256 126 234Z', K, P, 3) + el('M138 250 Q154 242 168 246 Q158 258 148 257Z', R)),
    'clockmaker': (lambda: o(120, 172, 14, 11, P) + ln('M107 172 Q120 181 133 172', K, 5) + o(182, 174, 14, f=P) + ln('M170 174 Q182 183 194 174', K, 5), lambda: o(150, 226, 24, 13, R, K, 5)),
    'lamplighter': (lambda: lids(120, 172, 20, 24, K, P), lambda: mouth(150, 248, 22, 13) + el('M134 240 l5 14 l6 -13Z M166 240 l-5 14 l-6 -13Z', P)),
    'pickpocket': (lambda: lids(115, 180, 13, 13, K, P), lambda: mouth(152, 256, 19, 11, K)),
}

def cut(name, F=''):
    A = {}
    # mole
    A['undertaker']=suit(tie(K))+el('M76 200 Q72 108 150 104 Q228 108 224 200 Q220 282 150 284 Q80 282 76 200Z')+both(hatch(84,190,6,2,13)+hatch(100,140,3,-4,14,12))\
     +el('M98 232 Q150 200 202 232 Q196 276 150 278 Q104 276 98 232Z',P)+''.join(el(f'M150 214 l-7 -26 l14 0Z',R,x=f'transform="rotate({i*36} 150 214)"') for i in range(10))+o(150,214,13,f=R)+o(144,214,3)+o(156,214,3)\
     +o(116,172,22,f=P,s=K,w=3)+o(184,172,22,f=P,s=K,w=3)+ln('M138 170 L162 170',P,5)+o(118,174,5)+o(182,174,5)+ln('M126 254 Q150 262 174 254',K,4)\
     +el('M98 112 L104 18 L198 14 L204 112Z',K,P,4)+el('M100 92 L202 92 L204 112 L98 112Z',G)+el('M66 106 L236 106 L240 124 L62 124Z',K,P,4)+el('M196 100 Q236 130 224 190 L212 160 L200 176 Q206 130 190 112Z',K,P,3)\
     +el('M246 210 L256 210 L262 500 L250 500Z',R,K,4)+el('M222 128 L282 124 L278 200 Q252 236 226 202Z',P,K,5)+ln('M236 146 L234 190 M250 144 L250 200 M265 144 L266 188',K,3)+fist(254,372)
    # moth
    wing=el('M112 270 Q30 130 4 180 Q-6 300 30 380 Q80 400 118 330Z',G,K,5)+o(46,250,24,30,P,K,4)+o(46,252,11,14,R)+ln('M96 290 L60 330 M90 270 L20 210',P,3)
    A['tailor']=both(wing)+suit('',stripes=False)+''.join(ln(f'M{x} {380+i%2*18} l10 10 m0 -10 l-10 10',P,2.5) for i,x in enumerate((36,58,80,214,238,258)))\
     +both(ln('M130 116 Q104 60 52 40',K,8)+''.join(ln(f'M{126-i*11} {104-i*10} l{-16+i} {8} M{126-i*11} {104-i*10} l{4} {-18+i}',K,4) for i in range(7)))\
     +o(150,176,58,68)+both(o(112,170,27,36,P,K,4,14)+o(116,176,12,16,R,r=14)+o(112,168,4,5,P))+ln('M130 214 Q150 226 170 214',P,4)+ln('M150 220 q-12 18 4 24 q12 0 6 -10',P,4)\
     +''.join(el(f'M{84+i*13} 268 q-6 44 6 {52 if i%2 else 36} q12 -18 8 -{40}Z',P,K,3) for i in range(11))+ln('M96 300 Q60 420 112 496 M204 300 Q250 410 200 498',R,9)+ln('M100 330 l10 4 M88 370 l10 1 M88 410 l10 -2 M96 450 l10 -4',K,3)\
     +f'<g transform="translate(238 372) rotate(18)">'+el('M-10 -8 L-34 -158 L10 -20Z',P,K,5)+el('M10 -8 L36 -158 L-10 -20Z',P,K,5)+o(-15,34,15,20,'none',R,9)+o(17,34,15,20,'none',R,9)+o(0,-12,5)+'</g>'+fist(232,412)
    # rooster
    A['auctioneer']=ground(R)+''.join(ln(f'M150 190 L{x} {y}',P,3) for x,y in ((20,40),(80,14),(220,16),(280,70),(284,190),(14,150)))+suit(bow(G))+el('M112 288 Q96 200 104 150 Q112 96 156 96 Q206 100 204 160 Q200 230 192 288Z')\
     +el('M112 124 Q84 96 104 78 Q92 40 124 58 Q132 14 156 50 Q180 18 184 62 Q212 58 200 112 Q160 84 112 124Z',R,K,5)+el('M166 138 Q214 128 274 152 L172 166Z',P,K,4)+el('M170 172 L248 178 Q210 200 168 194Z',P,K,4)\
     +el('M150 190 Q132 226 150 246 Q170 246 170 196Z M172 196 Q166 236 184 240 Q198 226 184 194Z',R,K,4)+o(142,146,18,f=P,s=K,w=3)+o(146,146,7)+ln('M122 122 L160 128',P,5)+''.join(ln(f'M{112+i%3*14} {204+i*11} q8 8 14 0',P,2.5) for i in range(7))\
     +'<g transform="translate(62 330) rotate(-24)">'+el('M-5 -10 L5 -10 L7 110 L-7 110Z',P,K,4)+el('M-44 -52 L44 -52 L44 -8 L-44 -8Z',K,P,4)+ln('M-26 -52 L-26 -8 M26 -52 L26 -8',R,6)+'</g>'+fist(82,398)
    # rabbits
    def rab(c,d): return el('M-34 -58 Q-58 -170 -24 -176 Q2 -168 -8 -62Z',c,K,5)+el('M8 -62 Q8 -170 38 -172 Q64 -150 32 -54Z',c,K,5)+ln('M-26 -84 Q-36 -140 -24 -156 M20 -82 Q24 -136 36 -152',R,7)+o(0,-14,52,58,c,K,5)+o(-20,-22,10,13,d)+o(20,-22,10,13,d)+o(-18,-20,4,5,c)+o(22,-20,4,5,c)+(o(-20,-22,11,14,c)+o(20,-22,11,14,c)+ln('M-30 -20 q10 8 20 0 M10 -20 q10 8 20 0',d,4) if F=='blink' else '')+el('M-8 2 L8 2 L0 12Z',R)+ln('M0 12 L0 20 M-14 18 Q-6 26 0 20 Q6 26 14 18',d,3)+el('M-7 24 L7 24 L6 38 L-6 38Z',P,K,2.5)+(o(0,26,13,12,R,d,3)+el('M-7 16 L7 16 L6 27 L-6 27Z',P,K,2) if F=='talk' else '')+ln('M-24 8 L-64 0 M-24 14 L-62 18 M24 8 L64 0 M24 14 L62 18',d,2.5)
    def small(x,y,c,d,t): return f'<g transform="translate({x} {y})">'+el('M-76 260 L-66 88 Q-48 48 0 46 Q48 48 66 88 L78 260Z',c,K,5)+el('M-22 46 L0 130 L22 46Z',d)+el('M0 62 l-26 -14 l2 30Z M0 62 l26 -14 l-2 30Z',t,K,3)+rab(c,d)+'</g>'
    A['twins']=ground(G)+ln('M40 40 L40 40',P,1)+small(94,262,K,P,R)+small(208,276,P,K,R)+o(150,452,30,f=P,s=K,w=5)+o(150,452,7,f=R)+fist(112,476)+flip(fist(112,476))
    # vixen
    A['hustler']=suit('',stripes=False)+ln('M112 284 Q150 332 188 284',P,3)+''.join(o(x,y,6,f=P,s=K,w=2) for x,y in ((116,290),(126,302),(138,310),(152,312),(166,308),(178,298),(186,287)))\
     +both(el('M92 140 L62 22 L142 96Z',R,K,6)+el('M94 114 L76 50 L118 92Z',K))+el('M62 138 Q100 84 150 86 Q200 84 238 138 Q222 206 150 278 Q78 206 62 138Z',R,K,6)+both(el('M64 142 Q100 156 118 194 Q132 230 148 274 Q84 220 64 142Z',P,K,3)+el('M96 152 Q116 132 136 158 Q114 166 96 152Z',P,K,4)+o(118,152,6)+ln('M90 146 L80 134 M98 138 L90 124',K,4))\
     +el('M138 256 Q150 248 162 256 L156 276 Q150 282 144 276Z')+ln('M124 232 Q152 250 182 222',K,4)+el('M150 88 Q196 60 204 108 Q180 96 150 88Z')+el('M190 62 l10 14 l16 -2 l-8 14 l8 14 l-16 -2 l-10 14 l-2 -17 l-15 -6 l15 -7Z',G,K,3)\
     +el('M50 128 L58 128 L70 500 L52 500Z',P,K,4)+el('M49 116 L59 116 L59 130 L49 130Z',G,K,3)+el('M54 420 L68 420 L71 500 L53 500Z',R,K,4)+fist(62,366)+hatch(200,360,7,6,16,22)
    # tortoise
    A['clockmaker']=ground(G)+o(150,390,146,150)+both(ln('M40 330 L78 306 L88 360 L46 388Z M34 410 L84 390 L96 450 L40 470Z',P,3))+el('M90 330 L210 330 L226 500 L74 500Z',K,P,3)+el('M100 334 L150 398 L200 334Z',P,K,4)+o(150,346,9,f=R,s=K,w=3)\
     +el('M124 340 L128 230 L172 230 L176 340Z',P,K,5)+ln('M130 290 Q150 300 170 290 M130 308 Q150 318 172 308 M132 272 Q150 280 170 272',K,3)+el('M88 178 Q92 110 150 108 Q208 110 212 178 Q206 246 150 250 Q94 246 88 178Z',P,K,6)\
     +both(ln('M92 200 l14 6 M96 214 l14 2',K,3))+o(120,172,12,9,K)+ln('M104 156 Q120 148 136 158 M164 158 Q180 148 198 158',K,5)+o(182,174,24,f='none',s=R,w=6)+o(182,174,8)+ln('M206 180 Q232 240 214 330',R,3)+ln('M112 218 Q150 236 188 214',K,5)+o(142,196,3)+o(158,196,3)\
     +el('M80 140 Q84 60 150 58 Q216 60 220 140 Q150 100 80 140Z',K,P,3)+''.join(el(f'M{80+i*20} {136-abs(3.5-i)**0*20-(12-(3.5-i)**2)*1.2} q10 -16 20 0 q-10 14 -20 0Z',R,K,3) for i in range(7))\
     +'<g transform="translate(74 420)">'+o(0,0,44,f=P,s=K,w=6)+el('M-9 -44 L9 -44 L7 -58 L-7 -58Z',R,K,3)+ln('M0 -36 L0 -28 M0 36 L0 28 M-36 0 L-28 0 M36 0 L28 0',K,4)+ln('M0 0 L0 -26 M0 0 L18 8',K,5)+'</g>'+fist(96,476)
    # bat
    ear=el('M112 140 Q40 90 58 8 Q112 30 146 108Z',K,P,3)+el('M108 122 Q66 86 70 36 Q104 56 126 104Z',R)
    A['lamplighter']=el('M0 500 L6 300 Q30 250 88 276 L212 276 Q270 250 294 300 L300 500Z')+both(ln('M20 320 Q50 330 70 500 M48 296 Q84 330 98 500',P,3))+el('M118 280 L150 380 L182 280Z',P)+el('M128 284 L172 284 L150 340Z',G,K,3)+both(ear)\
     +el('M88 180 Q88 104 150 102 Q212 104 212 180 Q204 270 150 276 Q96 270 88 180Z')+both(o(120,172,20,24,P)+o(124,176,8,11,K)+hatch(98,214,3,4,14,12))+el('M134 200 Q150 184 166 200 Q170 220 150 222 Q130 220 134 200Z',R,K,3)+o(143,210,3)+o(157,210,3)\
     +ln('M118 240 Q150 258 182 240',P,4)+el('M130 243 l5 17 l6 -14Z M170 243 l-5 17 l-6 -14Z',P)+el('M112 112 L126 78 L176 78 L190 112Z',G,K,4)+ln('M100 114 L202 114',K,9)\
     +'<g transform="translate(232 330)">'+''.join(ln(f'M{a} {b} L{c} {d}',R,4) for a,b,c,d in ((-46,-10,-62,-20),(46,-10,62,-20),(-46,24,-62,30),(46,24,60,30)))+ln('M-20 -44 Q0 -84 20 -44',K,6)+el('M-28 -44 L28 -44 L36 40 L-36 40Z',P,K,6)+el('M0 34 Q-24 10 0 -28 Q24 10 0 34Z',R,K,3)+o(0,20,6,9,P)+el('M-34 40 L34 40 L30 54 L-30 54Z',K)+'</g>'+fist(232,260)
    # raccoon
    A['pickpocket']=suit(tie(G))+both(o(84,112,26,30,K)+o(84,114,14,17,R))+el('M66 178 Q72 98 150 96 Q228 98 234 178 Q214 270 150 280 Q86 270 66 178Z',P,K,6)+both(el('M70 176 Q96 134 140 168 Q134 214 98 212 Q74 204 70 176Z')+o(114,180,12,f=P)+o(118,180,6)+ln('M72 214 L104 236 M80 234 L110 248',K,5))\
     +el('M140 104 L160 104 L156 190 L144 190Z')+el('M134 220 Q150 208 166 220 Q164 238 150 240 Q136 238 134 220Z')+ln('M122 250 Q146 268 182 244',K,4)\
     +el('M70 128 Q62 58 150 52 Q226 54 230 116 Q150 88 70 128Z',G,K,5)+el('M150 90 Q236 84 266 126 Q210 122 160 112Z',G,K,5)+ln('M150 54 L146 92 M108 64 L116 100 M192 62 L186 92',K,3)+o(150,52,7,f=R,s=K,w=3)\
     +ln('M222 300 Q200 350 224 396',R,5)+'<g transform="translate(224 424)">'+o(0,0,28,f=P,s=K,w=5)+ln('M0 0 L0 -16 M0 0 L11 5',K,4)+'</g>'+fist(236,288)\
     +'<g transform="translate(66 400) rotate(-14)">'+el('M-26 -38 L26 -38 L26 38 L-26 38Z',R,K,5)+el('M-14 12 L-18 -14 L-7 -3 L0 -20 L7 -3 L18 -14 L14 12Z',P)+'</g>'+fist(66,446)
    # you
    A['you']=el('M10 6 L290 10 L286 500 L14 500Z',K)+el('M66 500 L74 336 Q92 300 126 290 L174 290 Q208 300 226 336 L234 500Z',P)+ln('M150 300 L150 500',K,3)+''.join(o(150,y,4) for y in (330,370,410,450))+ln('M126 292 L150 326 L174 292',K,5)+ln('M112 330 L100 500 M188 330 L200 500',R,7)\
     +el('M134 250 L166 250 L168 300 L150 318 L132 300Z',P,K,3)+el('M100 168 Q104 96 150 94 Q196 96 200 168 Q196 252 150 268 Q104 252 100 168Z',P,K,4)+ln('M112 176 Q124 186 138 176 M162 176 Q176 186 188 176',K,5)+ln('M116 182 l-4 8 M125 184 l0 9 M134 181 l3 8 M166 181 l-3 8 M175 184 l0 9 M184 181 l4 8',K,3)+ln('M138 232 Q150 236 162 232',K,4)\
     +el('M98 160 Q88 84 150 74 Q212 82 202 160 Q186 118 150 116 Q116 118 98 160Z',K,P,3)+ln('M224 90 L250 500',P,9)+ln('M224 90 L225 104',R,10)+fist(238,372)+o(62,446,30,f=K,s=P,w=4)+o(62,440,14,f=P)
    A['you']+=f'<text x="62" y="449" font-size="24" font-family="Goth" text-anchor="middle" fill="{K}">8</text>'
    i = {'blink': 0, 'talk': 1}.get(F)
    face = FACES[name][i]() if i is not None and name in FACES else ''
    return f'<g transform="translate(-6,0) scale(2)">{A[name]}{face}</g>'
