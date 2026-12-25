#!/usr/bin/env python3
"""Draws the example rooms used in App Store screenshots (SVG -> headless Chrome), so no one else's photo is needed."""
import pathlib, subprocess, tempfile
OUT = pathlib.Path(__file__).resolve().parent.parent / "docs/screenshots/raw/scenes"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1500, 2000
DEFS = """<defs>
<linearGradient id="wall" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f3ebdf"/><stop offset="1" stop-color="#dfd1bf"/></linearGradient>
<linearGradient id="wall2" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#dfe8e6"/><stop offset="1" stop-color="#c3d3d0"/></linearGradient>
<linearGradient id="floor" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b98a5e"/><stop offset="1" stop-color="#d3a679"/></linearGradient>
<linearGradient id="wood" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a87449"/><stop offset="1" stop-color="#8a5a34"/></linearGradient>
<linearGradient id="box" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d9ac74"/><stop offset="1" stop-color="#bf8d55"/></linearGradient>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a9d3ee"/><stop offset="1" stop-color="#e8f5fb"/></linearGradient>
<filter id="s" x="-30%" y="-30%" width="160%" height="170%"><feDropShadow dx="10" dy="18" stdDeviation="16" flood-color="#4a2f18" flood-opacity=".28"/></filter></defs>"""
def floor(y):
    lines = "".join(f'<path d="M{x} {y}L{750+(x-750)*2.1} {H}" stroke="#a3754b" stroke-width="4" opacity=".6"/>' for x in range(-300, 1900, 170))
    return f'<rect y="{y}" width="{W}" height="{H-y}" fill="url(#floor)"/>{lines}<rect y="{y-34}" width="{W}" height="34" fill="#fbf7f0"/>'
def mug(x, y, c="#e8654f"):
    return f'<g filter="url(#s)"><path d="M{x+100} {y+30}q62 0 62 42t-62 42" fill="none" stroke="{c}" stroke-width="20"/><rect x="{x}" y="{y}" width="112" height="136" rx="18" fill="{c}"/><rect x="{x+14}" y="{y+14}" width="16" height="96" rx="8" fill="#fff" opacity=".35"/></g>'
def books(x, y, cols):
    out = ""
    for i, (c, w, h) in enumerate(cols):
        out += f'<rect x="{x}" y="{y-h}" width="{w}" height="{h}" rx="5" fill="{c}"/><rect x="{x}" y="{y-h+24}" width="{w}" height="12" fill="#fff" opacity=".5"/>'; x += w + 3
    return f'<g filter="url(#s)">{out}</g>'
def plant(x, y, k=1.0):
    leaves = "".join(f'<path d="M0 0C{-70} {-90} {-60} {-230} 0 {-300}C60 -230 70 -90 0 0Z" fill="{c}" transform="rotate({a})"/>' for a, c in ((-62,"#4f8a5b"),(62,"#4f8a5b"),(-34,"#5f9f6b"),(34,"#5f9f6b"),(0,"#74b37f")))
    return f'<g transform="translate({x} {y}) scale({k})" filter="url(#s)"><g transform="translate(0 -170)">{leaves}</g><path d="M-95 -190H95L72 0H-72Z" fill="#f4f1ec"/><rect x="-105" y="-205" width="210" height="36" rx="10" fill="#e4ded4"/></g>'
def box(x, y, w, h, mark=""):
    return f'<g filter="url(#s)"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="url(#box)"/><rect x="{x+w*.42}" y="{y}" width="{w*.16}" height="{h*.42}" fill="#efd2a3"/><path d="M{x} {y+6}H{x+w}" stroke="#a87843" stroke-width="8"/>{mark}</g>'
def lamp(x, y):
    return f'<g filter="url(#s)"><path d="M{x-90} {y}h180" stroke="#39424e" stroke-width="26" stroke-linecap="round"/><path d="M{x} {y}V{y-300}" stroke="#39424e" stroke-width="16"/><path d="M{x-120} {y-270}L{x-66} {y-430}H{x+66}L{x+120} {y-270}Z" fill="#f6c65b"/></g>'
STUDY = f"""<rect width="{W}" height="{H}" fill="url(#wall)"/>{floor(1560)}
<g filter="url(#s)"><rect x="110" y="190" width="440" height="560" rx="10" fill="#fff"/><rect x="146" y="226" width="368" height="488" fill="#f1d9c6"/><circle cx="330" cy="400" r="92" fill="#e8795c"/><path d="M146 714V600q92-110 184-30t184-50V714Z" fill="#4c7a80"/></g>
<g filter="url(#s)"><rect x="700" y="560" width="690" height="38" rx="6" fill="url(#wood)"/><rect x="700" y="940" width="690" height="38" rx="6" fill="url(#wood)"/></g>
{books(725, 560, [("#35566b",52,250),("#c8553d",44,220),("#e9b44c",58,262),("#6a8d73",48,232)])}
{plant(1290, 562, .62)}
{books(1120, 940, [("#7a5c7e",50,240),("#2f6f73",60,214),("#d98f4e",44,250),("#4c5a75",56,226)])}
<g filter="url(#s)"><rect x="90" y="1290" width="1320" height="54" rx="10" fill="url(#wood)"/><rect x="140" y="1344" width="52" height="470" fill="#7d5130"/><rect x="1308" y="1344" width="52" height="470" fill="#7d5130"/></g>
<g filter="url(#s)"><rect x="560" y="1010" width="430" height="256" rx="18" fill="#2f3640"/><rect x="580" y="1030" width="390" height="216" rx="6" fill="#9fc3d6"/><path d="M520 1270h510l20 20H500Z" fill="#c9ced4"/></g>
{mug(285, 1154)}{lamp(1220, 1290)}{box(560, 1560, 400, 290)}"""
MOVE_IN = f"""<rect width="{W}" height="{H}" fill="url(#wall2)"/>{floor(1330)}
<g filter="url(#s)"><rect x="130" y="180" width="560" height="620" rx="8" fill="#fff"/><rect x="164" y="214" width="236" height="552" fill="url(#sky)"/><rect x="420" y="214" width="236" height="552" fill="url(#sky)"/></g>
<g filter="url(#s)"><rect x="900" y="330" width="480" height="980" rx="12" fill="#f7f3ec"/><path d="M1140 330V1310" stroke="#d9d1c4" stroke-width="8"/><circle cx="1108" cy="830" r="15" fill="#a98a5a"/><circle cx="1172" cy="830" r="15" fill="#a98a5a"/></g>
<g filter="url(#s)"><rect x="90" y="1000" width="700" height="280" rx="60" fill="#3f6f86"/><rect x="60" y="1140" width="140" height="240" rx="50" fill="#355f74"/><rect x="680" y="1140" width="140" height="240" rx="50" fill="#355f74"/><rect x="190" y="1180" width="500" height="150" rx="36" fill="#4d8099"/><rect x="110" y="1374" width="30" height="46" fill="#5b3d25"/><rect x="740" y="1374" width="30" height="46" fill="#5b3d25"/></g>
{plant(1240, 1890, 1.05)}{box(330, 1540, 420, 320)}{box(400, 1350, 280, 194)}"""
def draw(name, body):
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        page = pathlib.Path(t, "p.html")
        page.write_text(f'<meta charset="utf-8"><style>*{{margin:0}}svg{{display:block}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}">{DEFS}{body}</svg>', encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--force-device-scale-factor=1", "--hide-scrollbars", f"--user-data-dir={t}/c",
                        f"--window-size={W},{H}", f"--screenshot={OUT/name}", page.as_uri()], capture_output=True, timeout=50, check=True)
draw("study.png", STUDY); draw("move-in.png", MOVE_IN)
