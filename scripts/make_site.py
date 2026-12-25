#!/usr/bin/env python3
"""Writes the public pages (home, privacy, support) in Korean and English to docs/site/."""
import pathlib
OUT = pathlib.Path(__file__).resolve().parent.parent / "docs" / "site"
BASE = "https://m1zz.github.io/MoveMark/docs/site"
ASK = "https://github.com/M1zz/MoveMark/issues"
CSS = """body{font:17px/1.65 -apple-system,"Apple SD Gothic Neo",sans-serif;max-width:680px;margin:0 auto;padding:32px 20px;color:#1c1c1e;background:#fff;word-break:keep-all}
h1{font-size:32px;line-height:1.25}h2{font-size:21px;margin-top:32px}a{color:#0066cc}nav{display:flex;gap:18px;flex-wrap:wrap}
@media(prefers-color-scheme:dark){body{background:#131416;color:#f2f2f4}a{color:#6cb2ff}}"""
P = {
 "ko": {"other": ("en", "English"), "nav": ("옮겨줘", "개인정보 처리방침", "지원"),
  "index": ("옮겨줘", """<p>물건에서 놓을 자리까지 사진 위에 한 번 그으면 '이걸 여기로' 지시가 완성됩니다.</p>
<h2>할 수 있는 일</h2><ul><li>화살표와 도착 자리, 설명을 한 번에 그리기</li><li>순서 번호와 할 일 목록을 붙여 공유하기</li><li>모자이크로 가리고, 볼 곳을 강조하기</li><li>사진 확대, 자르기, 회전</li></ul>"""),
  "privacy": ("개인정보 처리방침", """<p>시행일: 2026년 12월 25일</p><p>옮겨줘는 개인정보를 수집하지 않습니다. 계정이 없고, 개발자가 운영하는 서버도 없으며, 광고나 분석 도구를 쓰지 않습니다.</p>
<h2>카메라와 사진</h2><p>사진을 찍거나 고를 때, 이미지를 붙여 넣거나 다른 앱에서 공유할 때만 그 이미지를 사용합니다. 편집은 기기 안에서 이루어지며 이미지를 개발자에게 보내지 않습니다.</p>
<h2>저장과 공유</h2><p>다른 앱에서 공유한 이미지는 편집 화면으로 넘기는 동안만 기기에 잠시 놓이고, 열리면 지워집니다. 완성한 이미지는 사용자가 고른 앱이나 사람에게만 전달됩니다.</p>
<h2>문의</h2><p><a href="{m}">문의 남기기</a></p>"""),
  "support": ("지원", """<h2>작은 물건에 표시하기 어려워요</h2><p>두 손가락을 벌려 사진을 확대한 뒤 그어 주세요. 화면에 맞추기를 누르면 원래 크기로 돌아옵니다.</p>
<h2>표시한 것을 고치고 싶어요</h2><p>선택 도구로 표시를 누르면 옮기거나 글을 고치거나 지울 수 있습니다.</p>
<h2>할 일 목록을 함께 보내고 싶어요</h2><p>공유 버튼에서 지시 목록 포함해서 공유를 고르세요. 옮기기나 번호 표시가 하나 이상 있어야 합니다.</p>
<h2>편집하던 사진을 다시 열 수 있나요</h2><p>지금은 편집 중인 내용을 저장하지 않습니다. 닫기 전에 공유에서 이미지로 저장해 주세요.</p>
<h2>문의</h2><p><a href="{m}">문의 남기기</a> 누구나 볼 수 있는 곳이니 개인정보는 적지 말아 주세요.</p>""")},
 "en": {"other": ("ko", "한국어"), "nav": ("MoveMark", "Privacy Policy", "Support"),
  "index": ("MoveMark", """<p>Draw one line on a photo, from an item to its new spot, and your instructions are ready to send.</p>
<h2>What it does</h2><ul><li>Draws the arrow, drop spot and label in one stroke</li><li>Shares a numbered to-do list with the photo</li><li>Blurs private details and spotlights what matters</li><li>Zooms, crops and rotates photos</li></ul>"""),
  "privacy": ("Privacy Policy", """<p>Effective December 25, 2026</p><p>MoveMark does not collect personal data. There is no account, no server run by the developer, and no advertising or analytics.</p>
<h2>Camera and photos</h2><p>MoveMark uses an image only when you take it, choose it, paste it or share it from another app. Editing happens on your device and images are never sent to the developer.</p>
<h2>Storage and sharing</h2><p>An image shared from another app is kept on your device only until it opens in the editor, then removed. Finished images go only to the apps or people you choose.</p>
<h2>Contact</h2><p><a href="{m}">Send a question</a></p>"""),
  "support": ("Support", """<h2>Small items are hard to mark</h2><p>Pinch out with two fingers to zoom in, then draw. Tap Fit to Screen to go back.</p>
<h2>Changing a mark</h2><p>Choose the Select tool and tap a mark to move it, edit its text or delete it.</p>
<h2>Sending the to-do list</h2><p>Tap Share, then Share with Instruction List. You need at least one Move or Number mark.</p>
<h2>Can I reopen a photo I was editing?</h2><p>Work in progress is not saved yet. Before closing, save the finished image from the Share menu.</p>
<h2>Contact</h2><p><a href="{m}">Send a question</a>. This page is public, so please leave out personal details.</p>""")},
}
def page(lang, name, root=False):
    d = P[lang]; title, body = d[name]; o, oname = d["other"]
    pre, up = (f"{lang}/", "") if root else ("", "../")
    links = "".join(f'<a href="{pre}{f}.html">{t}</a>' for f, t in zip(("index", "privacy", "support"), d["nav"]))
    return f"""<!doctype html><html lang="{lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title><link rel="canonical" href="{BASE}/{lang}/{name}.html">
<link rel="alternate" hreflang="ko" href="{BASE}/ko/{name}.html"><link rel="alternate" hreflang="en" href="{BASE}/en/{name}.html">
<style>{CSS}</style></head><body><nav>{links}<a href="{up}{o}/{name}.html" lang="{o}">{oname}</a></nav><h1>{title}</h1>
{body.replace("{m}", ASK)}</body></html>
"""
for lang in P:
    (OUT / lang).mkdir(parents=True, exist_ok=True)
    for name in ("index", "privacy", "support"):
        (OUT / lang / f"{name}.html").write_text(page(lang, name), encoding="utf-8")
(OUT / "index.html").write_text(page("en", "index", root=True), encoding="utf-8")
