#!/usr/bin/env python3
"""App Store images from raw captures (HTML -> headless Chrome): iPhone 1242x2688, iPad 2064x2752,
product page header 3840x1646 and search result 3840x2560. Usage: make_store_images.py [ko en]"""
import pathlib, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
ROOT = pathlib.Path(__file__).resolve().parent.parent
SHOTS = ROOT / "docs/screenshots"; RAW = SHOTS / "raw"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
STORE = {"ko": "ko", "en": "en-US"}
# raw file, headline, sub. The headline only says what the capture shows.
SLIDES = {
 "ko": [("01-move", "한 번 그으면<br>이걸 여기로", "화살표, 놓을 자리, 설명까지 한 번에"),
        ("02-list", "할 일 목록까지<br>한 장으로", "번호대로 따라 하면 끝나요"),
        ("03-marks", "볼 곳은 짚고<br>숨길 곳은 가리고", "화살표, 사각형, 글, 모자이크"),
        ("04-crop", "사진도 바로<br>다듬어요", "자르고 돌려도 표시는 제자리에")],
 "en": [("01-move", "One line shows<br>where it goes", "Arrow, drop spot and label in one stroke"),
        ("02-list", "Send a to-do list<br>in one picture", "Numbered, so it is easy to follow"),
        ("03-marks", "Point it out<br>or blur it out", "Arrows, boxes, text and blur"),
        ("04-crop", "Tidy up<br>the photo too", "Crop or rotate and marks stay in place")],
}
SEARCH = {"ko": ("사진으로 작업 지시", "한 번 그으면<br>이걸 여기로", "화살표와 설명까지 한 번에", "01-move"),
          "en": ("Photo instructions", "One line shows<br>where it goes", "Arrow and label in one stroke", "01-move")}
HEADER = {"ko": ("사진으로 작업 지시", "말로 하기 어려운 자리<br>그어서 보여 주세요", "01-move", "02-list"),
          "en": ("Photo instructions", "Hard to explain?<br>Just draw it", "01-move", "02-list")}
SPEC = {"header": (3840, 1646, (1097, 493, 2743, 1154)), "search": (3840, 2560, (836, 765, 3004, 1795))}
CSS = """*{margin:0;padding:0;box-sizing:border-box}html,body{width:%dpx;height:%dpx;overflow:hidden}
body{background:linear-gradient(180deg,#fff6ea,#ffdcc2);position:relative;font-family:-apple-system,"SF Pro Display","Apple SD Gothic Neo",sans-serif}
.h{font-weight:800;color:#2a1a12;letter-spacing:-.03em;line-height:1.16}.s{font-weight:500;color:#7d5d4b;letter-spacing:-.01em;line-height:1.35}
.e{font-weight:700;color:#d9392f}:lang(ko){word-break:keep-all}
.p{position:absolute;background:#17171a;box-shadow:0 .05em 1.6em rgba(120,30,40,.28)}.p img{width:100%%;display:block}.t{position:absolute}"""
FIT = """<script>document.fonts.ready.then(()=>{const b=document.querySelector('.t'),h=document.querySelector('.h');
const L=()=>Math.round(h.getBoundingClientRect().height/parseFloat(getComputedStyle(h).lineHeight)),w=h.querySelectorAll('br').length+1;
let z=+h.dataset.max;const bad=()=>b.scrollHeight>b.clientHeight+1||b.scrollWidth>b.clientWidth+1||L()>w;h.style.fontSize=z+'px';
while(bad()&&z>h.dataset.min){z-=4;h.style.fontSize=z+'px'}document.body.dataset.fit=bad()?'overflow':'ok'})</script>"""
def device(img, x, y, w, rot=0, pad=.024, rad=.125, cut=0):
    if not img.exists(): sys.exit(f"MISSING RAW CAPTURE {img}")
    p, r = w * pad, w * rad
    return (f'<div class="p" style="left:{x}px;top:{y}px;width:{w}px;padding:{p}px;border-radius:{r}px;font-size:60px;transform:rotate({rot}deg)">'
            f'<div style="overflow:hidden;border-radius:{r-p}px"><img src="{img.as_uri()}" style="margin-top:{-cut*100}%"></div></div>')
def text(x, y, w, h, head, sub="", eyebrow="", big=130, small=60, align="center"):
    e = f'<div class="e" style="font-size:{small*1.05}px;margin-bottom:{small*.4}px">{eyebrow}</div>' if eyebrow else ""
    s = f'<div class="s" style="font-size:{small}px;margin-top:{small*.6}px">{sub}</div>' if sub else ""
    return (f'<div class="t" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;text-align:{align};display:flex;flex-direction:column;justify-content:center">'
            f'{e}<div class="h" data-max="{big}" data-min="{int(big*.55)}">{head}</div>{s}</div>')
def chrome(*a): return subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--force-device-scale-factor=1", "--hide-scrollbars",
        "--allow-file-access-from-files", "--virtual-time-budget=3000", *a], capture_output=True, text=True, timeout=60)
def render(job):
    out, lang, W, H, body = job
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = pathlib.Path(tempfile.mkdtemp(prefix="movemark-shot-")); page = tmp / "p.html"
    page.write_text(f'<!doctype html><html lang="{lang}"><head><meta charset="utf-8"><style>{CSS % (W, H)}</style></head><body>{body}{FIT}</body></html>', encoding="utf-8")
    try:
        size, prof = f"--window-size={W},{H}", f"--user-data-dir={tmp/'c'}"
        if 'data-fit="ok"' not in chrome(prof, size, "--dump-dom", page.as_uri()).stdout: return f"TEXT DOES NOT FIT {out}"
        out.unlink(missing_ok=True)
        for _ in range(3):
            chrome(prof, size, f"--screenshot={out}", page.as_uri())
            if out.exists(): return None
        return f"NOT DRAWN {out}"
    finally: shutil.rmtree(tmp, ignore_errors=True)
def jobs(lang):
    loc = STORE[lang]
    for i, (raw, head, sub) in enumerate(SLIDES[lang], 1):
        name = f"{i:02d}-{raw[3:]}.png"
        W, H = 1242, 2688; w = 1000 if i % 2 else 930
        yield SHOTS/"marketing"/loc/name, lang, W, H, text(70, 130, W-140, 560, head, sub, big=128, small=56) + device(RAW/"iphone"/lang/f"{raw}.png", (W-w)//2, 760, w)
        W, H, w = 2064, 2752, 1560
        yield SHOTS/"marketing"/loc/f"ipad-{name}", lang, W, H, text(100, 110, W-200, 480, head.replace("<br>", " "), sub, big=128, small=62) + device(RAW/"ipad"/lang/f"{raw}.png", (W-w)//2, 660, w, pad=.018, rad=.045, cut=.024)
    W, H, (l, t, r, b) = SPEC["search"]; e, head, sub, raw = SEARCH[lang]; col = int((r-l)*.58)
    yield SHOTS/"creative"/loc/"search.png", lang, W, H, device(RAW/"iphone"/lang/f"{raw}.png", l+col+60, t-360, 1000) + text(l, t, col, b-t, head, sub, e, big=230, small=84, align="left")
    W, H, (l, t, r, b) = SPEC["header"]; e, head, a, c = HEADER[lang]
    yield SHOTS/"creative"/loc/"header.png", lang, W, H, device(RAW/"iphone"/lang/f"{a}.png", 300, 330, 640, -8) + device(RAW/"iphone"/lang/f"{c}.png", 2900, 330, 640, 8) + text(l, t, r-l, b-t, head, "", e, big=200, small=76)
if __name__ == "__main__":
    todo = [j for l in (sys.argv[1:] or list(SLIDES)) for j in jobs(l)]
    with ThreadPoolExecutor(3) as ex: errors = [e for e in ex.map(render, todo) if e]   # 3 at a time: keep the Mac usable
    print(f"{len(todo)-len(errors)}/{len(todo)} rendered"); print("\n".join(errors)); sys.exit(bool(errors))
