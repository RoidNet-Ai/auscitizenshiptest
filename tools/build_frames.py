#!/usr/bin/env python3
"""Marketing frames from the raw screenshots in /tmp/storeshots
(produced by: flutter test --tags screenshots test/screenshot_test.dart).
Outputs Play 1080x1920, App Store 1290x2796 and the Play feature graphic."""
import os
from PIL import Image, ImageDraw, ImageFont

TEAL, DEEP, GOLD, SAND = (11, 85, 99), (7, 58, 68), (242, 176, 30), (251, 246, 234)
SHOTS = '/tmp/storeshots'
FR = 'assets/fonts/Fraunces.ttf'
AR = '/usr/share/fonts/truetype/noto/NotoSansArabic-ExtraBold.ttf'
ARB = '/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf'

FRAMES = [
    ('home', 'YOUR PATH TO CITIZENSHIP', 'Know exactly where\nyou stand',
     'طريقك إلى الجنسية', 'اعرف مستواك\nبدقة'),
    ('gate', 'VALUES GATE', 'Beat the 5 out of 5\nvalues rule',
     'بوابة القيم', 'اجتز شرط القيم\n5 من 5'),
    ('exam', 'REAL-FORMAT MOCK TEST', '20 questions.\n45 minutes.',
     'اختبار تجريبي', '20 سؤالًا\nخلال 45 دقيقة'),
    ('learn', 'LEARN FIRST', 'Key facts from\nthe book',
     'تعلّم أولًا', 'أهم معلومات\nالكتاب'),
    ('practice', 'PRACTISE YOUR WAY', 'Smart review that\nsticks',
     'تدرّب بطريقتك', 'مراجعة ذكية\nتثبّت المعلومة'),
    ('words', 'PLAIN-ENGLISH WORDS', 'Hard words,\nexplained',
     'مفردات', 'مفردات صعبة\nبشرح بسيط'),
    ('progress', 'TRACK PROGRESS', 'Watch your\nreadiness grow',
     'تابع تقدّمك', 'شاهد جاهزيتك\nتزداد'),
    ('testday', 'TEST DAY', 'Know what happens,\nstep by step',
     'يوم الاختبار', 'اعرف ما سيحدث\nخطوة بخطوة'),
    ('part', 'FOLLOW THE BOOK', 'Four parts,\none clear path',
     'اتبع الكتاب', 'أربعة أجزاء\nومسار واضح'),
    ('settings', 'YOUR WAY', 'English or Arabic,\nlight or dark',
     'على طريقتك', 'عربي أو إنجليزي\nفاتح أو داكن'),
]
PLAY_FRAMES = 8


def rounded(im, r):
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, *im.size], r, fill=255)
    out = im.convert('RGBA')
    out.putalpha(m)
    return out


def text(d, xy, s, font, fill, rtl, anchor, spacing=10):
    kw = dict(direction='rtl', language='ar') if rtl else {}
    d.multiline_text(xy, s, font=font, fill=fill, anchor=anchor, align='center', spacing=spacing, **kw)


def frame(name, eyebrow, head, ar, W, H, dark, suffix):
    rtl = suffix == '_ar'
    bg = DEEP if dark else SAND
    fg = (255, 255, 255) if dark else TEAL
    acc = GOLD if dark else (122, 82, 0)
    im = Image.new('RGB', (W, H), bg)
    d = ImageDraw.Draw(im)
    s = W / 1080
    if rtl:
        e_font, h_font = ImageFont.truetype(ARB, int(46 * s)), ImageFont.truetype(AR, int(88 * s))
        e, h = eyebrow, head
    else:
        e_font = ImageFont.truetype(FR, int(40 * s))
        h_font = ImageFont.truetype(FR, int(96 * s))
        e, h = eyebrow, head
    d.rectangle([0, 0, W, int(14 * s)], fill=GOLD)
    text(d, (W / 2, 120 * s), e, e_font, acc, rtl, 'mm')
    text(d, (W / 2, 300 * s), h, h_font, fg, rtl, 'mm', spacing=int(14 * s))
    shot = Image.open(f'{SHOTS}/{name}{suffix}.png').convert('RGB')
    pw = int(W * 0.80)
    ph = int(pw * shot.height / shot.width)
    shot = shot.resize((pw, ph), Image.LANCZOS)
    bez = int(14 * s)
    phone = Image.new('RGBA', (pw + 2 * bez, ph + 2 * bez), (0, 0, 0, 0))
    pd = ImageDraw.Draw(phone)
    pd.rounded_rectangle([0, 0, *phone.size], int(70 * s), fill=(20, 28, 30) if not dark else (2, 20, 24))
    phone.paste(rounded(shot, int(58 * s)), (bez, bez), rounded(shot, int(58 * s)))
    x = (W - phone.width) // 2
    im.paste(phone, (x, int(470 * s)), phone)
    return im


def feature(suffix):
    W, H = 1024, 500
    rtl = suffix == '_ar'
    im = Image.new('RGB', (W, H), TEAL)
    d = ImageDraw.Draw(im)
    d.rectangle([0, H - 14, W, H], fill=GOLD)
    title = 'اختبار الجنسية الأسترالية' if rtl else 'Australian\nCitizenship Test'
    sub = 'Values Gate  •  Mock test  •  306 questions'
    tf = ImageFont.truetype(AR if rtl else FR, 56 if rtl else 62)
    sf = ImageFont.truetype(ARB if rtl else FR, 24)
    cx = 300 if not rtl else 360
    text(d, (cx, 190), title, tf, (255, 255, 255), rtl, 'mm')
    if rtl:
        segs = ['أسئلة أصلية', 'بوابة القيم', 'اختبار تجريبي']
        kw = dict(direction='rtl', language='ar')
        ws = [d.textlength(t, font=sf, **kw) for t in segs]
        gap = 34
        x = cx + (sum(ws) + gap * 2) / 2  # start at right edge
        for k, (t, w) in enumerate(zip(segs, ws)):
            d.text((x, 350), t, font=sf, fill=GOLD, anchor='rm', **kw)
            x -= w
            if k < 2:
                d.ellipse([x - gap / 2 - 4, 346, x - gap / 2 + 4, 354], fill=GOLD)
                x -= gap
    else:
        text(d, (cx, 350), sub, sf, GOLD, rtl, 'mm')
    shot = Image.open(f'{SHOTS}/home{suffix}.png').convert('RGB')
    pw = 270
    ph = int(pw * shot.height / shot.width)
    shot = shot.resize((pw, ph), Image.LANCZOS)
    px = 690 if not rtl else 60
    if rtl:
        px = 690
    im.paste(rounded(shot, 30), (px, 70), rounded(shot, 30))
    icon = Image.open('assets/icon/icon.png').convert('RGB').resize((84, 84))
    im.paste(rounded(icon, 20), (cx - 42, 50), rounded(icon, 20))
    return im


for suffix, lang in [('', 'en'), ('_ar', 'ar')]:
    for size, sub in [((1080, 1920), 'play'), ((1290, 2796), 'apple')]:
        out = f'store/screenshots/{sub}/{lang}'
        os.makedirs(out, exist_ok=True)
        for i, (n, e, h, ea, ha) in enumerate(FRAMES):
            if sub == 'play' and i >= PLAY_FRAMES:
                continue
            if lang == 'ar':
                im = frame(n, ea, ha, None, *size, i % 2 == 1, suffix)
            else:
                im = frame(n, e, h, None, *size, i % 2 == 1, suffix)
            im.save(f'{out}/{i + 1:02d}_{n}.png', optimize=True)
    os.makedirs('store/feature', exist_ok=True)
    feature(suffix).save(f'store/feature/feature_{lang}.png', optimize=True)
