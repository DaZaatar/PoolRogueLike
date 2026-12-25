"""Carves the characters (three expressions each) and the six endings as SVG "linocuts" and prints them to PNG with Chromium.
   python3 tools/make_woodcuts.py [out_dir [name ...]]     (needs node + playwright)
Everything is drawn by hand in code: black shapes, paper-coloured gouge marks, one red, one green."""
import math, os, random, subprocess, sys, tempfile
import regulars
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'assets', 'figures')
ONLY = sys.argv[2:]
P, K, R, G = '#ead9b8', '#1c1916', '#c4341f', '#2e6b52'
W, H = 600, 1000
F = ''            # expression being cut: '' | blink | talk. Only faces may depend on it.

def path(d, fill=K, extra=''): return f'<path d="{d}" fill="{fill}" {extra}/>'
def line(d, c=P, w=6, extra=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" {extra}/>'
def circ(x, y, r, c): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'

def gouges(x0, y0, x1, y1, n, length, ang, w=6, c=P):
    """A row of tapered cuts between two points, each leaning at `ang` radians."""
    o = ''
    for i in range(n):
        t = i / max(1, n - 1)
        x, y = x0 + (x1 - x0) * t + random.uniform(-3, 3), y0 + (y1 - y0) * t + random.uniform(-3, 3)
        a, l = ang + random.uniform(-.08, .08), length * random.uniform(.65, 1.1)
        dx, dy = math.cos(a) * l, math.sin(a) * l
        nx, ny = -math.sin(a) * w / 2, math.cos(a) * w / 2
        mx, my = x + dx * .4, y + dy * .4
        o += path(f'M{x:.0f} {y:.0f}Q{mx+nx:.0f} {my+ny:.0f} {x+dx:.0f} {y+dy:.0f}Q{mx-nx:.0f} {my-ny:.0f} {x:.0f} {y:.0f}Z', c)
    return o

def stripes(x0, x1, y0, lean, n=7, c=P):
    o = ''
    for i in range(n):
        x = x0 + (x1 - x0) * i / (n - 1); y = y0 - abs(i) * 5 * (1 if x1 > x0 else 1)
        o += line(f'M{x:.0f} {y:.0f}L{x+lean:.0f} 1140', c, 3, f'stroke-dasharray="{random.randint(38,66)} 5 {random.randint(24,60)} 6"')
    return o

def suit(cx, neck, top, half, tie=R, pin=True, lapel=P, body=K, shirt=P):
    """Jacket, shirt, lapels. top: y of the shoulders' high point; half: half width."""
    l, r = cx - half, cx + half
    o = path(f'M{cx-neck} {top}C{cx-neck-70} {top+28} {l+30} {top+50} {l} {top+120}L{l-26} 1140H{r+26}L{r} {top+120}C{r-30} {top+50} {cx+neck+70} {top+28} {cx+neck} {top}L{cx} {top+120}Z', body)
    o += path(f'M{cx-neck+16} {top-6}L{cx} {top+90}L{cx+neck-16} {top-6}L{cx+neck} {top+36}L{cx+14} {top+300}H{cx-14}L{cx-neck} {top+36}Z', shirt)
    if tie: o += path(f'M{cx-14} {top+90}H{cx+14}L{cx+28} {top+140}L{cx+15} {top+308}L{cx} {top+334}L{cx-15} {top+308}L{cx-28} {top+140}Z', tie)
    for s in (-1, 1):
        o += line(f'M{cx+s*(neck-2)} {top+18}L{cx+s*(neck+48)} {top+78}L{cx+s*(neck+8)} {top+118}L{cx+s*(neck+26)} {top+146}L{cx+s*14} {top+318}', lapel, 7)
    if pin:
        o += stripes(l + 12, cx - neck - 44, top + 122, -12) + stripes(r - 12, cx + neck + 44, top + 122, 12)
    return o

def cue(x0, y0, x1, y1):
    return line(f'M{x0} {y0}L{x1} {y1}', R, 20) + line(f'M{x0} {y0}L{x0+(x1-x0)*.02:.0f} {y0+(y1-y0)*.02:.0f}', P, 20)

def fist(x, y, s=1):
    return f'<g transform="translate({x},{y}) scale({s})">' + path('M-44 -36C-36 -62 34 -70 64 -52C76 -40 70 -22 56 -20C72 -14 70 8 54 8C68 16 62 36 46 34C54 48 38 60 20 56L-32 48Z', P, f'stroke="{K}" stroke-width="7"') + line('M4 -20h50M0 8h52M0 34h44', K, 5) + '</g>'

def scratch():
    o = path('M216 262C170 215 112 190 80 120C64 84 72 40 108 14C102 62 128 100 172 126C216 150 246 178 260 226Z') + path('M350 262C396 215 454 190 486 120C502 84 494 40 458 14C464 62 438 100 394 126C350 150 320 178 306 226Z')
    for i in range(9):
        t = i / 9
        o += line(f'M{102+t*112:.0f} {66+t*132:.0f}q22 -2 30 -24', P, 5) + line(f'M{464-t*112:.0f} {66+t*132:.0f}q-22 -2 -30 -24', P, 5)
    o += path('M210 300C160 282 98 288 54 330C96 352 160 356 212 338Z') + path('M356 300C406 282 468 288 512 330C470 352 406 356 354 338Z')
    o += path('M86 328q60 -22 116 -8q-54 18 -116 8Z', R) + path('M480 328q-60 -22 -116 -8q54 18 116 8Z', R)
    s = suit(283, 70, 520, 270)
    o += path('M206 244C220 208 346 208 360 244C376 300 366 356 350 404C342 440 338 470 324 490C306 512 260 512 242 490C228 470 224 440 216 404C200 356 190 300 206 244Z')
    o += path('M270 236C260 300 258 380 252 436C266 446 272 440 276 430C274 360 278 300 282 238Z', P)
    for a in (-1, 1):
        x = 283 + a * 38
        if F == 'blink': o += line(f'M{283+a*59} 304Q{283+a*38} 326 {283+a*17} 318', R, 7)
        else: o += path(f'M{283+a*59} 300C{283+a*41} 290 {283+a*23} 298 {283+a*17} 318C{283+a*35} 328 {283+a*51} 322 {283+a*59} 300Z', R) + f'<rect x="{x-11}" y="305" width="22" height="7" fill="{K}"/>'
        o += line(f'M{283+a*69} 286q{-a*30} -16 {-a*56} 14', P, 7) + path(f'M{283+a*37} 454q{-a*16} -10 {-a*26} 6q{a*14} 8 {a*26} -6Z', P)
    o += line('M283 462v18', P, 6) + (path('M246 484Q283 470 320 484Q310 524 283 526Q256 524 246 484Z', R, f'stroke="{P}" stroke-width="6"') if F == 'talk' else line('M244 486q18 12 39 -4q21 16 39 4', P, 6))
    o += gouges(226, 340, 236, 424, 9, 26, .5) + gouges(342, 340, 332, 424, 9, 26, 2.64) + gouges(232, 232, 336, 232, 11, 34, 1.5, 7)
    beard = path('M252 502C258 560 270 600 290 640C298 600 312 560 316 502Z') + gouges(260, 528, 308, 528, 7, 78, 1.52)
    return s + (beard + o if F == 'talk' else o + beard) + cue(458, 322, 474, 1010) + fist(460, 762)

def widow():
    o = f'<rect x="34" y="16" width="532" height="1000" fill="{G}"/>'
    # a web in the corner of the print
    for i in range(6):
        a = math.radians(4 + i * 17); o += line(f'M34 16L{34+math.cos(a)*250:.0f} {16+math.sin(a)*250:.0f}', P, 3)
    for r in (60, 110, 165, 225):
        d = ''
        for i in range(6):
            a = math.radians(4 + i * 17); x, y = 34 + math.cos(a) * r, 16 + math.sin(a) * r
            d += f'M{x:.0f} {y:.0f}' if i == 0 else f'Q{34+math.cos(a-.15)*r*.86:.0f} {16+math.sin(a-.15)*r*.86:.0f} {x:.0f} {y:.0f}'
        o += line(d, P, 3)
    g = path('M60 250C130 190 210 180 270 186C350 190 440 214 500 270C420 262 380 268 340 276L200 272C150 262 100 252 60 250Z') + path('M190 196C196 120 330 116 342 200Z') + line('M190 200Q266 224 342 204', R, 16)
    g += path('M336 180C390 110 470 90 520 20C510 110 450 170 356 206Z') + gouges(360, 170, 480, 66, 12, 34, 1.9, 5)
    g += path('M200 270C190 340 206 400 240 440C256 458 280 458 296 440C330 400 344 340 338 270Z', P) + path('M268 270C300 300 300 380 268 452C290 454 332 400 338 270Z')
    g += (line('M218 330q20 10 40 0', K, 5) + line('M282 330q20 10 40 0', P, 5) if F == 'blink' else path(f'M{218} 326q22 -14 40 2q-20 12 -40 -2Z') + path(f'M{282} 326q22 -14 40 2q-20 12 -40 -2Z', P))
    g += path('M250 402q9 -10 18 -2q9 -8 18 2q-4 34 -18 34q-14 0 -18 -34Z', R) + path('M258 408h20q-4 18 -10 18q-6 0 -10 -18Z', K) if F == 'talk' else path('M250 404q9 -10 18 -2q9 -8 18 2q-18 20 -36 0Z', R)
    for i in range(9): g += line(f'M{196+i*18} 268Q{188+i*19} 330 {206+i*15} 384', K if i < 4 else P, 2)
    for i in range(6): g += line(f'M198 {286+i*19}Q268 {300+i*19} 340 {286+i*19}', K, 2)
    g += path('M246 440L238 560L300 560L292 440Z', P) + path('M272 446L300 560L292 440Z')
    g += path('M238 540C190 562 120 580 116 660C116 740 170 780 166 850L120 1010H430L380 850C376 780 428 740 426 660C420 580 350 562 300 540L268 640Z')
    g += line('M238 552Q268 580 300 552', R, 9, 'stroke-dasharray="2 13" stroke-linecap="round"')
    g += gouges(134, 640, 180, 820, 9, 50, .3) + gouges(408, 640, 362, 820, 9, 50, 2.84) + gouges(170, 870, 370, 870, 9, 110, 1.57)
    # hourglass, and an arm with a cigarette holder
    g += path('M246 700H294L276 740L294 780H246L264 740Z', R)
    g += path('M420 660C470 640 500 560 486 480C484 450 500 440 508 470C520 560 520 660 440 740Z') + line('M484 478L440 350', K, 8) + line('M440 350L428 316', R, 8) + line('M426 300C400 270 440 240 416 200', K, 4)
    return o + f'<g transform="translate(14,4)">{g}</g>'

def shark():
    o = suit(300, 92, 560, 262, tie=None)
    # bow tie
    o += path('M300 640L222 604V682Z', R) + path('M300 640L378 604V682Z', R) + circ(300, 642, 17, R) + line('M240 626l36 14M360 626l-36 14', K, 5)
    # dorsal fin through the back of the jacket, then the head: one long point
    o = path('M418 640C440 560 500 470 566 440C552 520 560 600 584 690Z') + gouges(470, 560, 548, 480, 6, 60, 1.5) + o
    o += path('M292 40C326 120 392 210 424 330C456 450 420 592 300 592C180 592 144 450 176 330C208 210 258 120 292 40Z')
    # pale underside runs right up the snout
    o += path('M294 168C312 236 392 330 404 412C412 500 376 570 300 570C224 570 188 500 196 412C208 330 276 236 294 168Z', P)
    o += line('M262 262q14 6 20 20M326 262q-14 6 -20 20', K, 7)
    # mouth: a wide unhappy crescent, two rows of teeth
    j = 20 if F == 'talk' else 0
    o += path(f'M202 470C222 408 378 408 398 470C392 {520+j} 352 {536+j} 300 {536+j}C248 {536+j} 208 {520+j} 202 470Z', K)
    t = ''
    for i in range(9):
        x = 216 + i * 19; y = 456 - 28 * math.sin(math.pi * (i + .5) / 9)
        t += path(f'M{x} {y:.0f}h19l-9 {30+4*(i%2)}Z', P)
    for i in range(8):
        x = 228 + i * 18; y = 512 + j + 14 * math.sin(math.pi * (i + .5) / 8)
        t += path(f'M{x} {y:.0f}h18l-9 -24Z', P)
    o += t + path('M330 446l14 34l12 -30Z', R)                               # one gold tooth, in red
    for a in (-1, 1):
        o += (line(f'M{300+a*120} 326q{-a*19} 12 {-a*38} 0', P, 7) if F == 'blink' else circ(300 + a * 101, 326, 19, P) + circ(300 + a * 99, 328, 12, K)) + line(f'M{300+a*126} 298L{300+a*78} 304', P, 7)
        for i in range(4): o += line(f'M{300+a*(134-i*4)} {420+i*28}q{-a*22} 12 {-a*18} 34', P, 6)
    o += line('M356 214L376 268M350 236l26 -8M358 256l26 -8', P, 5)           # scar
    o += gouges(236, 208, 206, 290, 6, 34, 1.9) + gouges(270, 130, 250, 190, 5, 30, 1.9)
    # straw boater, worn on the snout
    o += f'<g transform="translate(24,-6) rotate(-13 290 96) scale(.92)">' + path('M178 98C230 116 350 116 402 98L396 82H184Z', P, f'stroke="{K}" stroke-width="7"') + path('M224 84V30H356V84Z', P, f'stroke="{K}" stroke-width="7"') + f'<rect x="224" y="58" width="132" height="24" fill="{R}"/>' + line('M240 34v20M262 34v20M284 34v20M306 34v20M328 34v20', K, 3) + '</g>'
    # right sleeve ends in a hook; the other holds the cue
    o += path('M66 730L150 752L132 818L52 796Z', P) + line('M92 812V850C92 900 24 900 28 850', K, 34) + line('M92 812V850C92 892 34 892 34 852', P, 16)
    return o + cue(500, 420, 512, 1010) + fist(504, 800)

def drunk():
    o = f'<g transform="rotate(7 300 1000)">' + suit(300, 100, 560, 268, tie=None, pin=False)
    o += path('M272 640L300 676L262 830L236 800Z', R) + path('M300 676L332 654L322 612L284 622Z', R)   # tie, given up on
    for i in range(6): o += gouges(66 + i * 20, 730 + i * 6, 58 + i * 20, 960, 6, 26, .8 if i % 2 else 2.3, 5) + gouges(538 - i * 20, 730 + i * 6, 546 - i * 20, 960, 6, 26, .8 if i % 2 else 2.3, 5)
    # head: a boulder
    o += path('M300 170C410 170 452 250 456 340C462 450 440 590 300 596C160 590 138 450 144 340C148 250 190 170 300 170Z')
    o += gouges(178, 300, 164, 460, 9, 30, .4) + gouges(422, 300, 436, 460, 9, 30, 2.74)
    # muzzle
    o += path('M300 384C340 346 432 362 438 424C442 486 372 510 300 482C228 510 158 486 162 424C168 362 260 346 300 384Z', P)
    if F == 'talk': o += path('M262 480Q300 498 338 480Q334 548 300 552Q266 548 262 480Z', R, f'stroke="{P}" stroke-width="6"')
    for a in (-1, 1):
        for i in range(12):
            x = 300 + a * (40 + (i % 4) * 27); y = 408 + (i // 4) * 24; o += circ(x, y, 4.5, K)
        for i in range(6): o += line(f'M{300+a*(98+i*6)} {404+i*15}q{a*56} {-6+i*9} {a*84} {24+i*12}', K if i % 2 else P, 4)
        # tusks
        o += path(f'M{300+a*34} 484C{300+a*32} 560 {300+a*44} 640 {300+a*74} 690C{300+a*82} 620 {300+a*84} 550 {300+a*80} 480Z', P, f'stroke="{K}" stroke-width="7"') + line(f'M{300+a*52} 520q{a*4} 60 {a*14} 100', K, 3)
        # heavy eyes, one lower than the other
        y = 304 + (8 if a > 0 else 0)
        if F == 'blink': o += line(f'M{300+a*110} {y}q{-a*34} 20 {-a*68} 0', P, 7)
        else: o += path(f'M{300+a*110} {y}C{300+a*96} {y-26} {300+a*56} {y-26} {300+a*42} {y}C{300+a*60} {y+22} {300+a*96} {y+22} {300+a*110} {y}Z', P) + path(f'M{300+a*116} {y-6}C{300+a*98} {y-34} {300+a*54} {y-34} {300+a*36} {y-2}L{300+a*42} {y+2}H{300+a*110}Z', K) + circ(300 + a * 70, y + 8, 8, K)
        o += line(f'M{300+a*112} {y+30}q{-a*34} 16 {-a*66} -2', P, 5) + line(f'M{300+a*124} {y-26}q{-a*46} -30 {-a*92} -4', P, 6)
    o += path('M262 378C262 340 338 340 338 378C330 408 270 408 262 378Z', R) + path('M276 368q12 -8 14 6Z M324 368q-12 -8 -14 6Z', K)
    # bowler, sliding off
    o += '<g transform="rotate(-17 300 190)">' + path('M150 206C220 236 390 236 460 206C454 184 156 184 150 206Z') + path('M200 194C196 70 414 70 410 194Z') + line('M202 184Q305 212 408 184', R, 18) + gouges(236, 118, 370, 118, 9, 40, 1.55) + '</g>'
    # bottle
    o += path('M470 590H508V650C540 676 548 700 548 730V900H430V730C430 700 438 676 470 650Z', G, f'stroke="{K}" stroke-width="8"') + f'<rect x="466" y="568" width="46" height="26" fill="{P}" stroke="{K}" stroke-width="6"/><rect x="442" y="752" width="94" height="84" fill="{P}"/>' + line('M456 768l66 52M522 768l-66 52', K, 9)
    return o + fist(470, 890, 1.05) + '</g>'

def banker():
    o = f'<rect x="34" y="16" width="532" height="1000" fill="{R}"/>' 
    for i in range(9): o += line(f'M{300} 330L{300+900*math.cos(math.radians(i*22.5+190)):.0f} {330+900*math.sin(math.radians(i*22.5+190)):.0f}', P, 5)
    o = o.replace('<rect', '<clipPath id="bk"><rect x="34" y="16" width="532" height="1000"/></clipPath><rect', 1)
    o = f'<g clip-path="url(#bk)">{o}</g>'
    o += suit(290, 62, 640, 200, tie=None, lapel=P)
    # wing collar and stock
    o += path('M216 560L290 650L364 560L372 640L290 690L208 640Z', P, f'stroke="{K}" stroke-width="7"') + path('M262 676L290 662L318 676L308 742H272Z', K) + circ(290, 700, 8, P)
    # neck, long and curved, black with cut feathers
    o += path('M228 600C222 520 250 470 236 400C224 340 226 300 262 274L352 300C338 350 340 380 350 430C362 500 352 560 354 600Z')
    o += gouges(248, 390, 256, 580, 10, 38, .7) + gouges(338, 380, 340, 580, 10, 34, 2.4)
    # head and beak in profile
    o += path('M236 300C226 236 268 206 316 210C362 214 384 244 384 278C380 316 340 336 300 336C262 336 240 326 236 300Z')
    if F == 'talk': o += path('M366 306C430 330 480 360 536 392C470 386 400 366 352 330Z', P, f'stroke="{K}" stroke-width="7"')
    o += path('M374 250C440 262 520 292 580 330C520 326 440 322 372 306Z', P, f'stroke="{K}" stroke-width="7"') + line('M378 284Q470 300 566 328', K, 5)
    o += path('M270 214C300 204 350 208 372 236C340 246 300 244 266 238Z', P)
    o += (line('M304 270q26 16 52 0', P, 7) if F == 'blink' else circ(330, 270, 27, P) + circ(334, 272, 11, K)) + f'<circle cx="330" cy="270" r="33" fill="none" stroke="{P}" stroke-width="5"/>' + line('M330 304C334 400 300 470 306 560', P, 4) + line('M294 250L364 236', K, 9)
    # top hat
    o += '<g transform="rotate(-5 300 210)">' + path('M178 214C240 236 370 236 430 214V194H178Z', K, f'stroke="{P}" stroke-width="5"') + path('M218 200L206 34H402L390 200Z', K, f'stroke="{P}" stroke-width="5"') + f'<rect x="216" y="160" width="176" height="34" fill="{P}"/>' + gouges(232, 60, 232, 140, 5, 26, 0) + gouges(300, 52, 386, 52, 6, 90, 1.57) + '</g>'
    # ledger under the arm, and a chain
    o += '<g transform="rotate(-8 420 860)">' + f'<rect x="352" y="776" width="176" height="220" fill="{G}" stroke="{K}" stroke-width="9"/><rect x="376" y="806" width="128" height="58" fill="{P}"/>' + '<text x="440" y="850" font-size="46" text-anchor="middle" font-family="Goth" fill="%s">DEBTS</text>' % K + line('M364 788V990', P, 5) + '</g>' + fist(372, 900, .95)
    return o + line('M214 800Q260 850 306 796', P, 7, 'stroke-dasharray="3 9" stroke-linecap="round"') 

def butcher():
    o = suit(300, 110, 560, 282, tie=None, pin=False, lapel=K, shirt=P)
    # apron
    o += path('M196 640C240 668 360 668 404 640L424 760L470 1010H130L176 760Z', P, f'stroke="{K}" stroke-width="7"') + line('M196 640L214 566M404 640L386 566', P, 16)
    o += path('M250 770C262 742 300 748 306 772C330 764 346 790 328 806C338 836 306 842 298 822C280 846 246 836 254 808C236 800 236 776 250 770Z', R) + circ(352, 846, 10, R) + circ(230, 858, 13, R) + circ(372, 800, 6, R) + path('M292 836l8 70l10 -66Z', R)
    o += line('M176 930H424', K, 5, 'stroke-dasharray="16 8"')
    # ears, then head
    for a in (-1, 1):
        o += path(f'M{300+a*96} 232C{300+a*120} 170 {300+a*190} 132 {300+a*250} 148C{300+a*236} 190 {300+a*262} 250 {300+a*240} 318C{300+a*206} 296 {300+a*176} 300 {300+a*146} 330Z')
        o += path(f'M{300+a*158} 214C{300+a*186} 182 {300+a*212} 172 {300+a*230} 170C{300+a*222} 206 {300+a*238} 246 {300+a*228} 282C{300+a*204} 266 {300+a*182} 268 {300+a*168} 274Z', R)
    o += path('M300 172C420 172 470 270 466 380C462 510 400 584 300 584C200 584 138 510 134 380C130 270 180 172 300 172Z')
    # cheeks and jaw cuts
    o += gouges(164, 380, 200, 520, 10, 36, .5) + gouges(436, 380, 400, 520, 10, 36, 2.64) + gouges(240, 548, 360, 548, 9, 24, 1.57)
    # snout
    o += path('M300 366C366 366 400 394 400 432C400 474 360 496 300 496C240 496 200 474 200 432C200 394 234 366 300 366Z', P) + path('M262 404C280 404 284 424 280 446C266 460 246 446 246 428C246 414 252 404 262 404Z M338 404C320 404 316 424 320 446C334 460 354 446 354 428C354 414 348 404 338 404Z', K) + line('M222 400q10 -14 26 -20M378 400q-10 -14 -26 -20', K, 5)
    if F == 'talk': o += path('M228 516Q300 540 372 516Q354 572 300 574Q246 572 228 516Z', R, f'stroke="{P}" stroke-width="8"')
    else: o += line('M226 520Q300 546 374 520', P, 8)
    o += path('M236 522l8 -34l18 40Z M364 522l-8 -34l-18 40Z', P)
    for a in (-1, 1):
        o += (line(f'M{300+a*118} 320q{-a*34} 22 {-a*70} 10', P, 7) if F == 'blink' else path(f'M{300+a*118} 316C{300+a*96} 296 {300+a*62} 304 {300+a*48} 330C{300+a*70} 346 {300+a*104} 340 {300+a*118} 316Z', P) + circ(300 + a * 78, 324, 10, K)) + line(f'M{300+a*130} 280L{300+a*40} 312', P, 13)
    # kerchief, knotted on top
    o += path('M148 268C170 176 240 146 300 146C360 146 430 176 452 268C400 226 350 214 300 214C250 214 200 226 148 268Z', R, f'stroke="{K}" stroke-width="7"') + path('M300 160C268 120 236 96 222 112C214 134 262 160 296 168C340 158 392 130 380 108C364 94 330 122 300 160Z', R, f'stroke="{K}" stroke-width="7"')
    for x, y in [(200, 216), (246, 184), (304, 184), (358, 186), (404, 218)]: o += circ(x, y, 8, P)
    # cleaver
    o += line('M520 1000L500 640', K, 30) + line('M520 1000L503 690', R, 17) + path('M446 396L574 384L590 634L470 650Z', P, f'stroke="{K}" stroke-width="9"') + circ(556, 412, 10, K) + line('M464 420L486 630', K, 4) + path('M452 480q26 30 14 74q22 30 6 76l-6 0Z', R)
    return o + fist(500, 800, 1.05)

def barkeep():
    # shirt sleeves and waistcoat
    o = path('M210 590C130 612 60 640 44 730L30 1010H570L556 730C540 640 470 612 390 590Z', P, f'stroke="{K}" stroke-width="9"')
    o += path('M212 594L300 720L388 594C430 640 440 760 436 1010H164C160 760 170 640 212 594Z') + path('M250 596L300 700L350 596Z', P)
    o += line('M212 600L300 760L388 600', P, 6)
    for y in (806, 866, 926): o += circ(300, y, 9, P)
    o += gouges(188, 760, 188, 980, 9, 40, .15) + gouges(412, 760, 412, 980, 9, 40, 2.99)
    for a in (-1, 1): o += path(f'M{300+a*236} 742L{300+a*160} 766L{300+a*164} 800L{300+a*242} 778Z', R) + gouges(300 + a * 214, 650, 300 + a * 180, 720, 5, 30, 1.2, 5, K) + gouges(300 + a * 222, 830, 300 + a * 196, 960, 6, 34, 1.4, 5, K)
    # bow tie
    o += path('M300 634L228 600V674Z', R) + path('M300 634L372 600V674Z', R) + circ(300, 636, 16, R)
    # head: an owl, tufts like eyebrows
    o += path('M136 196C120 150 122 110 138 78C172 126 226 150 300 150C374 150 428 126 462 78C478 110 480 150 464 196C492 260 486 420 440 500C410 566 360 600 300 600C240 600 190 566 160 500C114 420 108 260 136 196Z')
    for a in (-1, 1):
        o += circ(300 + a * 82, 312, 80, P)
        for i in range(18):
            t = math.radians(i * 20); x, y = 300 + a * 82 + math.cos(t) * 74, 312 + math.sin(t) * 74
            o += line(f'M{x:.0f} {y:.0f}L{300+a*82+math.cos(t)*50:.0f} {312+math.sin(t)*50:.0f}', K, 4)
        o += circ(300 + a * 78, 312, 42, K) + (line(f'M{300+a*78-30} 312q30 22 60 0', P, 7) if F == 'blink' else circ(300 + a * 78, 312, 34, P) + circ(300 + a * 74, 316, 20, K) + circ(300 + a * 74 + 7, 308, 6, P))
        o += path(f'M{300+a*128} 282C{300+a*104} 262 {300+a*60} 264 {300+a*30} 290L{300+a*36} 300H{300+a*122}Z', K)
        o += line(f'M{300+a*158} 120Q{300+a*120} 200 {300+a*18} 262', P, 9)
    if F == 'talk': o += path('M262 392L338 392L300 480Z', K) + path('M276 408L300 430L324 408L300 470Z', R) + path('M300 320L336 366L300 420L264 366Z', R) + line('M300 334V404', K, 4)
    else: o += path('M300 326L334 368L300 446L266 368Z', R) + line('M300 340V430', K, 4)
    # breast feathers: rows of little cuts
    for r in range(5):
        n = 9 - r
        for i in range(n):
            x = 300 + (i - (n - 1) / 2) * 30; y = 452 + r * 26
            if abs(x - 300) < 26 and r == 0: continue
            o += line(f'M{x-9} {y}q9 16 18 0', P, 5)
    o += gouges(152, 420, 200, 540, 8, 30, .7) + gouges(448, 420, 400, 540, 8, 30, 2.44) + gouges(220, 170, 380, 170, 11, 30, 1.57)
    # polishing a glass
    o += path('M60 800L84 936H176L200 800Z', P, f'stroke="{K}" stroke-width="8"') + line('M84 822l12 90', K, 4) + path('M96 850C120 830 150 870 190 846L214 1010H70Z', P, f'stroke="{K}" stroke-width="7"') + line('M112 880l14 110M150 884l10 110', R, 7)
    return o + fist(178, 900, 1.0)

# --- The five endings: full-bleed prints, 660 x 1020 --------------------------------------------

def poly(pts, c, extra=''): return path('M' + 'L'.join(f'{x:.0f} {y:.0f}' for x, y in pts) + 'Z', c, extra)

def end_house():
    """The way out: rain, a street lamp, and your soul in a paper bag."""
    o = f'<rect width="660" height="1020" fill="{K}"/>'
    o += gouges(30, 60, 190, 60, 7, 700, 1.57, 5, G) + gouges(480, 60, 640, 60, 7, 700, 1.57, 5, G)
    o += poly([(222, 760), (446, 760), (640, 1020), (20, 1020)], P)
    o += f'<rect x="206" y="150" width="256" height="614" fill="{R}"/><rect x="222" y="166" width="224" height="598" fill="{P}"/>'
    # outside
    o += poly([(222, 764), (222, 640), (262, 640), (262, 560), (310, 560), (310, 610), (346, 610), (346, 500), (398, 500), (398, 590), (446, 590), (446, 764)], G)
    for x, y in [(276, 580), (290, 580), (358, 524), (378, 524), (358, 552), (416, 612)]: o += f'<rect x="{x}" y="{y}" width="9" height="14" fill="{P}"/>'
    o += line('M330 764V330Q330 296 366 296', K, 11) + path('M344 296h48l-10 34h-28Z', K)
    for i in range(46):
        x, y = random.uniform(230, 440), random.uniform(176, 720); o += line(f'M{x:.0f} {y:.0f}l-9 34', K, 3)
    o += path('M376 764C372 700 374 668 392 652C380 640 384 616 402 616C420 616 424 640 412 652C430 668 434 700 432 764Z', K) + path('M384 752L392 676L402 690L412 676L422 752Z', R) + line('M402 694V750', K, 4)
    # the door itself, swung in, with a sign that reads the wrong way round from here
    o += poly([(206, 150), (96, 90), (96, 880), (206, 764)], G, f'stroke="{P}" stroke-width="6"') + poly([(186, 200), (120, 170), (120, 420), (186, 420)], K) + poly([(186, 470), (120, 480), (120, 790), (186, 720)], K) + circ(188, 446, 9, R)
    o += '<g transform="translate(334,110)">' + f'<rect x="-74" y="-46" width="148" height="66" fill="{P}"/>' + f'<text x="0" y="8" font-size="60" text-anchor="middle" font-family="Goth" fill="{R}">EXIT</text></g>'
    # the bag
    o += poly([(250, 990), (236, 846), (262, 858), (284, 842), (310, 858), (336, 842), (362, 858), (388, 844), (404, 990)], P, f'stroke="{K}" stroke-width="9"')
    o += line('M262 880L270 976M382 876L380 976', K, 4) + path('M322 900C304 876 278 896 290 922C298 940 316 950 324 962C334 948 352 940 358 920C366 894 338 878 322 900Z', R)
    for i in range(9):
        a = math.radians(190 + i * 20); o += line(f'M{322+math.cos(a)*104:.0f} {880+math.sin(a)*70:.0f}L{322+math.cos(a)*138:.0f} {880+math.sin(a)*98:.0f}', R, 7)
    return o

def end_long():
    """A church at evening. Third row, left side, the pew is back."""
    o = f'<rect width="660" height="1020" fill="{G}"/>'
    o += poly([(170, 600), (490, 600), (660, 760), (0, 760)], K)
    o += path('M150 560V300C150 160 250 70 330 30C410 70 510 160 510 300V560Z', K) + '<clipPath id="w"><path d="M170 542V304C170 176 262 92 330 54C398 92 490 176 490 304V542Z"/></clipPath><g clip-path="url(#w)">'
    o += f'<rect x="160" y="40" width="340" height="520" fill="{P}"/>'
    for i in range(16):
        a, b = math.radians(i * 22.5), math.radians(i * 22.5 + 22.5)
        o += poly([(330, 250), (330 + 460 * math.cos(a), 250 + 460 * math.sin(a)), (330 + 460 * math.cos(b), 250 + 460 * math.sin(b))], [R, P, G, P][i % 4], f'stroke="{K}" stroke-width="8"')
    o += circ(330, 250, 92, K) + circ(330, 250, 80, P) + circ(330, 250, 46, R) + line('M330 160V340M240 250H420', K, 7) + '</g>'
    o += poly([(230, 600), (430, 600), (610, 1020), (50, 1020)], P) + poly([(302, 600), (358, 600), (420, 1020), (240, 1020)], R)
    # pews, near ones last
    for i, (y, h, x) in enumerate([(610, 60, 214), (672, 84, 168), (752, 112, 112), (862, 158, 40)]):
        for side in (-1, 1):
            hot = side < 0 and i == 2
            x0, x1 = (-20, x) if side < 0 else (660 - x, 680)
            c = R if hot else K
            o += f'<rect x="{x0}" y="{y}" width="{x1-x0}" height="{h}" fill="{c}" stroke="{P}" stroke-width="5"/>'
            e = x if side < 0 else 660 - x
            o += path(f'M{e-side*4} {y-16}q{-side*26} -8 {-side*34} 20V{y+h+14}H{e-side*4}Z', c, f'stroke="{P}" stroke-width="5"')
            o += gouges(x0 + 26 if side < 0 else x1 - 26, y + h * .3, e + side * 46 if False else (e - 46 if side < 0 else e + 46), y + h * .3, 5 + i, h * .5, 1.57, 5)
    # you, sitting down
    o += path('M46 760C46 700 66 688 84 684C62 668 66 626 96 626C126 626 130 668 108 684C128 688 148 700 148 760Z', K, f'stroke="{P}" stroke-width="5"')
    return o

def end_viper():
    """The cue remembers what it is and leaves under the door."""
    o = f'<rect width="660" height="1020" fill="{R}"/>'
    for i in range(12):                                      # the stairs, going up
        y = 1020 - i * 62; o += f'<rect x="{i*16}" y="{y-62}" width="{660-i*32}" height="8" fill="{K}"/>'
    o += f'<rect x="150" y="-10" width="360" height="300" fill="{K}"/><rect x="168" y="-10" width="324" height="268" fill="{G}"/><rect x="194" y="16" width="120" height="206" fill="{K}"/><rect x="346" y="16" width="120" height="206" fill="{K}"/>' + circ(478, 140, 11, P) + f'<rect x="150" y="258" width="360" height="26" fill="{P}"/>'
    body = 'M330 262C330 330 520 330 540 420C560 520 380 500 270 540C130 590 90 700 200 760C310 815 470 730 540 800C590 852 540 920 450 916'
    o += line(body, K, 92, 'stroke-linecap="round"') + line(body, G, 72, 'stroke-linecap="round"') + line(body, K, 34, 'stroke-dasharray="26 30"') + line(body, P, 14, 'stroke-dasharray="10 46" stroke-dashoffset="-8"')
    # head, looking back at you
    o += path('M470 862C420 836 330 846 270 890C240 912 240 940 268 954C330 984 424 992 474 962Z', G, f'stroke="{K}" stroke-width="11"') + circ(330, 896, 19, P) + f'<rect x="326" y="880" width="8" height="32" fill="{K}"/>' + line('M262 934Q330 950 402 938', K, 6) + gouges(400, 880, 452, 950, 6, 26, .3)
    o += line('M250 928C210 930 190 950 150 942M196 938C176 920 160 914 140 916', P, 8)
    # what's left of you: a skin on the bottom step
    o += path('M40 1010C50 940 30 900 60 860C52 830 80 806 104 820C130 834 120 866 104 874C140 900 120 960 150 1010Z', P, f'stroke="{K}" stroke-width="7"') + line('M76 838h10M96 840h10M80 856q10 8 20 0M70 900q14 30 4 90M100 906q-6 40 14 90', K, 5)
    return o

def end_sledge():
    """Nine floors with a hole through all of them."""
    o = f'<rect width="660" height="1020" fill="{K}"/>'
    cx, cy = 330, 400
    for i in range(9):
        r = 560 - i * 54; pts = []
        n = 22
        for k in range(n):
            a = math.tau * k / n; q = r * (1 + random.uniform(-.09, .09)) * (1 if k % 2 else .9)
            pts.append((cx + math.cos(a) * q * .86, cy + i * -8 + math.sin(a) * q))
        o += poly(pts, [R, K, G, K][i % 4], f'stroke="{P}" stroke-width="{7 - i * .4:.1f}"')
    o += poly([(cx + math.cos(math.tau*k/14) * (92 if k % 2 else 74), 330 + math.sin(math.tau*k/14) * (98 if k % 2 else 80)) for k in range(14)], P)
    for i in range(14):
        a = math.tau * i / 14 + .1; o += line(f'M{330+math.cos(a)*118:.0f} {330+math.sin(a)*122:.0f}L{330+math.cos(a)*(170+30*(i%2)):.0f} {330+math.sin(a)*(176+30*(i%2)):.0f}', P, 7)
    # a rope of people going up into the light
    o += line('M330 340C300 520 380 640 340 1020', P, 9)
    for y, x, k in [(420, 318, .5), (520, 334, .72), (650, 358, 1.0), (820, 352, 1.35)]:
        o += f'<g transform="translate({x},{y}) scale({k})">' + path('M-26 60C-34 20 -30 -6 -10 -14C-34 -30 -28 -66 0 -66C28 -66 34 -30 10 -14L22 -60L36 -56L28 6C30 30 24 50 30 84L10 90L2 58L-12 96L-32 90Z', K, f'stroke="{P}" stroke-width="7"') + '</g>'
    # what the table looks like now
    o += '<g transform="rotate(-13 160 930)">' + f'<rect x="-40" y="872" width="250" height="96" fill="{R}" stroke="{P}" stroke-width="7"/><rect x="-20" y="892" width="210" height="60" fill="{G}"/>' + poly([(210, 860), (180, 900), (206, 930), (176, 980), (240, 980), (240, 860)], K) + '</g>'
    o += '<g transform="rotate(11 520 940)">' + f'<rect x="470" y="892" width="250" height="96" fill="{R}" stroke="{P}" stroke-width="7"/><rect x="490" y="912" width="210" height="60" fill="{G}"/>' + '</g>'
    for x, y, c in [(250, 960, R), (300, 984, P), (430, 966, R), (236, 890, P)]: o += circ(x, y, 19, K) + circ(x, y, 16, c) + circ(x, y, 7, P if c == R else K)
    return o

def end_bone():
    """The chair's empty. The horns are on the hook."""
    o = f'<rect width="660" height="1020" fill="{P}"/>'
    for i in range(12): o += f'<rect x="{i*60}" y="0" width="30" height="760" fill="{R}"/>'
    o += f'<rect y="742" width="660" height="24" fill="{K}"/><rect y="766" width="660" height="260" fill="{K}"/>' + gouges(20, 800, 640, 800, 15, 200, 1.9, 5, G)
    # horns, hung up
    o += path('M330 60l24 40l-24 40l-24 -40Z', K) + circ(330, 98, 9, P)
    h = path('M216 262C170 215 112 190 80 120C64 84 72 40 108 14C102 62 128 100 172 126C216 150 246 178 260 226Z') + path('M350 262C396 215 454 190 486 120C502 84 494 40 458 14C464 62 438 100 394 126C350 150 320 178 306 226Z')
    for i in range(9):
        t = i / 9; h += line(f'M{102+t*112:.0f} {66+t*132:.0f}q22 -2 30 -24', P, 5) + line(f'M{464-t*112:.0f} {66+t*132:.0f}q-22 -2 -30 -24', P, 5)
    o += f'<g transform="translate(47,86)" stroke="{P}" stroke-width="0">' + h + '</g>' + line('M262 330Q330 372 398 330', K, 13) + line('M330 130L270 330M330 130L392 330', K, 6)
    # the chair
    o += path('M190 960V520C190 430 260 392 330 380C400 392 470 430 470 520V960H424V820H236V960Z', K, f'stroke="{P}" stroke-width="7"') + path('M222 700V530C222 460 274 430 330 420C386 430 438 460 438 530V700Z', G)
    for x, y in [(276, 500), (330, 480), (384, 500), (276, 570), (330, 550), (384, 570), (276, 640), (330, 620), (384, 640)]: o += circ(x, y, 9, P)
    o += path('M166 720H494L520 790H140Z', G, f'stroke="{P}" stroke-width="7"') + path('M150 640H216V700H190V770H150Z', K, f'stroke="{P}" stroke-width="6"') + path('M510 640H444V700H470V770H510Z', K, f'stroke="{P}" stroke-width="6"')
    # a red tie over the arm, a cue leaning, waiting for someone your size
    o += path('M462 636L496 640L506 700L488 830L470 860L458 826L470 700Z', R, f'stroke="{P}" stroke-width="5"') + line('M560 330L610 1000', P, 26) + line('M560 330L610 1000', R, 18)
    # hoofprints leaving
    for x, y, a in [(250, 900, -30), (190, 940, -36), (120, 960, -50), (50, 990, -60)]: o += f'<g transform="translate({x},{y}) rotate({a})">' + path('M-4 -20C-20 -16 -22 10 -14 18L-3 12Z M4 -20C20 -16 22 10 14 18L3 12Z', P) + '</g>'
    return o

def end_you():
    """Straight in. Two of you on the stairs, and only one of you at the top."""
    o = f'<rect width="660" height="1020" fill="{K}"/>'
    for i in range(18): o += poly([(330, 150), (330 + 900 * math.cos(math.radians(i * 20 - 4)), 150 + 900 * math.sin(math.radians(i * 20 - 4))), (330 + 900 * math.cos(math.radians(i * 20 + 4)), 150 + 900 * math.sin(math.radians(i * 20 + 4)))], G)
    # stairs, wider towards you, and the lit door at the top of them
    n = 11
    for i in range(n):
        t, u = i / n, (i + 1) / n; y0, y1 = 236 + 480 * t ** 1.35, 236 + 480 * u ** 1.35; w0, w1 = 92 + 190 * t, 92 + 190 * u
        o += poly([(330 - w0, y0), (330 + w0, y0), (330 + w1, y1), (330 - w1, y1)], P if i % 2 == 0 else R, f'stroke="{K}" stroke-width="5"')
    o += f'<rect x="246" y="40" width="168" height="200" fill="{K}" stroke="{P}" stroke-width="7"/><rect x="262" y="56" width="136" height="184" fill="{P}"/>' + path('M330 120C304 92 270 118 284 152C294 176 318 188 330 206C342 188 366 176 376 152C390 118 356 92 330 120Z', R)
    # the same back twice, one in ink and one in paper
    def back(x, y, c, d): return f'<g transform="translate({x},{y})">' + path('M-40 210L-46 60C-46 14 -30 -4 -12 -10C-34 -26 -32 -72 0 -72C32 -72 34 -26 12 -10C30 -4 46 14 46 60L40 210L36 330H8L0 220L-8 330H-36Z', c, f'stroke="{d}" stroke-width="6"') + line('M-16 -4L-22 200M16 -4L22 200', R, 7) + path('M-30 -34C-36 -76 -14 -84 0 -84C14 -84 36 -76 30 -34C18 -22 -18 -22 -30 -34Z', d if c == P else c, f'stroke="{d}" stroke-width="4"') + '</g>'
    o += back(272, 372, K, P) + back(384, 372, P, K)
    # the table you both left: one corner, and the 8 going down
    o += poly([(0, 770), (660, 706), (660, 1020), (0, 1020)], R, f'stroke="{P}" stroke-width="8"') + poly([(0, 838), (660, 774), (660, 1020), (0, 1020)], G, f'stroke="{K}" stroke-width="9"')
    o += f'<ellipse cx="500" cy="828" rx="136" ry="66" fill="{K}" stroke="{P}" stroke-width="7"/>' + circ(478, 822, 62, P) + circ(478, 822, 56, K) + circ(470, 806, 27, P) + f'<text x="470" y="824" font-size="50" text-anchor="middle" font-family="Goth" fill="{K}">8</text>'
    o += path('M372 850C400 902 470 912 536 900C600 890 640 860 640 822L660 822V1020H300Z', G) + line('M364 832C392 902 470 912 536 900C600 890 636 860 636 822', P, 7)
    o += line('M60 990L392 868', P, 7, 'stroke-dasharray="26 16"') + circ(96, 962, 44, K) + circ(96, 962, 39, P) + circ(88, 950, 8, R)
    return o

FIGS = dict(scratch=scratch, widow=widow, shark=shark, drunk=drunk, banker=banker, butcher=butcher, barkeep=barkeep)
NEW = ('undertaker', 'tailor', 'auctioneer', 'twins', 'hustler', 'clockmaker', 'lamplighter', 'pickpocket', 'you')
FIGS.update({n: (lambda n=n: regulars.cut(n, F)) for n in NEW})
ENDS = dict(house=end_house, long=end_long, viper=end_viper, sledge=end_sledge, bone=end_bone, you=end_you)
FILT = '<filter id="r" x="-3%" y="-3%" width="106%" height="106%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="3" seed="3"/><feDisplacementMap in="SourceGraphic" scale="5"/></filter>'
JS = """const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d},deviceScaleFactor:%s});
for(const [i,o] of %s){await p.goto('file://'+i);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:o,omitBackground:true})}await b.close()})()"""

def main():
    global F
    import json
    font = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'assets', 'fonts', 'league.woff2'))
    tmp = tempfile.mkdtemp()
    ends = os.path.join(OUT, '..', 'endings')
    os.makedirs(OUT, exist_ok=True); os.makedirs(ends, exist_ok=True)
    figs = [(n + (f'_{x}' if x else ''), n, f, x) for n, f in FIGS.items() if not ONLY or n in ONLY for x in ('', 'blink', 'talk')]
    for (w, h), out, items in [((W, H), OUT, figs), ((660, 1020), ends, [(n, n, f, '') for n, f in ENDS.items() if not ONLY or n in ONLY])]:
        jobs = []
        for name, seed, f, F in items:
            random.seed(seed)
            t = f"<style>@font-face{{font-family:Goth;src:url('file://{font}')}}body{{margin:0}}svg{{display:block}}</style><svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg'><defs>{FILT}</defs><g filter='url(#r)'>{f()}</g></svg>"
            i = os.path.join(tmp, name + '_' + str(h) + '.html'); open(i, 'w').write(t); jobs.append([i, os.path.abspath(os.path.join(out, name + '.png'))])
        js = os.path.join(tmp, f'p{h}.js'); open(js, 'w').write(JS % (w, h, '1.5', json.dumps(jobs)))
        subprocess.run(['node', js], check=True)

if __name__ == '__main__': main()
