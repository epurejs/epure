# Writes the icon of "Lines to pixels": a stroke, an arrow, and its pixels shaded by what the stroke covers.
import math, re
# a stroke in a box of 20, thin, wide, thin
def pt(t):
    P=[(1.2,18.2),(11,19),(9,1),(18.8,1.8)]
    a=[(1-t)**3,3*t*(1-t)**2,3*t*t*(1-t),t**3]
    return tuple(sum(a[i]*P[i][k] for i in range(4)) for k in (0,1))
def half(t): return .55+2.5*math.sin(math.pi*t)**1.5
N=120
C=[(*pt(i/N),half(i/N)) for i in range(N+1)]
def outline():
    L,R=[],[]
    for i in range(0,N+1,5):
        x,y,h=C[i]; a,b=C[max(0,i-1)],C[min(N,i+1)]
        dx,dy=b[0]-a[0],b[1]-a[1]; d=math.hypot(dx,dy)
        L.append((x-dy/d*h,y+dx/d*h)); R.append((x+dy/d*h,y-dx/d*h))
    f=lambda p:f'{p[0]+2:.1f} {p[1]+2:.1f}'
    return 'M'+'L'.join(map(f,L))+f'A.55 .55 0 0 0 {f(R[-1])}L'+'L'.join(map(f,R[::-1][1:]))+f'A.55 .55 0 0 0 {f(L[0])}Z'
def cells(n):
    s=20/n; o=''; S=8
    for r in range(n):
        for c in range(n):
            k=sum(any((x-px)**2+(y-py)**2<=h*h for px,py,h in C)
              for i in range(S) for j in range(S) for x,y in [((c+(i+.5)/S)*s,(r+(j+.5)/S)*s)])/S/S
            if k>.04: o+=f'<path d="M{42+c*s:.5g} {2+r*s:.5g}h{s:.4g}v{s:.4g}h-{s:.4g}Z" fill-opacity="{k:.2g}"/>'
    return o
def icon(n): return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 24" width="96" height="36" fill="currentColor"><path d="'+outline()+'"/><path d="M27 12H37M33.5 8.5L37 12L33.5 15.5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/><g shape-rendering="crispEdges">'+cells(n)+'</g></svg>'
# one place: the same stroke, its lower half smooth, its upper half in pixels
body=cells(6)
top=''.join(m.group(0) for m in re.finditer(r'<path d="M([\d.]+) ([\d.]+)h.*?/>',body) if float(m.group(2))<11.9)
one=('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="28.8" height="28.8" fill="currentColor"><clipPath id="low"><path d="M0 12H24V24H0Z"/></clipPath><path clip-path="url(#low)" d="'
 +outline()+'"/><g transform="translate(-40 0)" shape-rendering="crispEdges">'+top+'</g></svg>')
import os
here = os.path.dirname(os.path.abspath(__file__))
open(f'{here}/lines-to-pixels-wide.svg', 'w').write(icon(6))
open(f'{here}/lines-to-pixels-one.svg', 'w').write(one)
