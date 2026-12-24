#!/usr/bin/env python3
"""Marketing frames from the 3x captures in test/captures
(produced by: flutter test --tags screenshots test/screenshot_test.dart).
Outputs Play 1080x1920, App Store 1290x2796 and the Play feature graphic for every language."""
import os
from PIL import Image, ImageDraw, ImageFont

TEAL, DEEP, GOLD, SAND = (11, 85, 99), (7, 58, 68), (242, 176, 30), (251, 246, 234)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Everything here is in the repo: the Arabic, Devanagari and CJK faces were
# vendored on 2026-12-24, and test/captures is where this repo's own screenshot
# test writes its 3x captures. Before that the compositor read /tmp/storeshots
# and /usr/share/fonts, so its frames could only be rebuilt on one machine.
SHOTS = os.path.join(ROOT, 'test', 'captures')
NOTO = os.path.join(ROOT, 'assets', 'fonts', 'noto') + os.sep
FR = os.path.join(ROOT, 'assets', 'fonts', 'Fraunces.ttf')
DROID = os.path.join(ROOT, 'assets', 'fonts', 'DroidSansFallbackFull.ttf')
# (heading font, eyebrow font, heading size factor)
FONTS = {
    'en': (FR, FR, 1.0),
    'vi': (FR, FR, 0.9),
    'ar': (NOTO + 'NotoSansArabic-ExtraBold.ttf', NOTO + 'NotoSansArabic-Bold.ttf', 0.92),
    'zh': (DROID, DROID, 1.0),
    'hi': (NOTO + 'NotoSansDevanagari-Bold.ttf', NOTO + 'NotoSansDevanagari-Bold.ttf', 0.9),
}
RTL = {'ar'}
NAMES = ['home', 'gate', 'exam', 'result', 'learn', 'practice', 'words', 'progress', 'testday', 'part', 'settings']
# Per language: (eyebrow, headline) for each frame in NAMES order.
TEXT = {
    'en': [
        ('YOUR PATH TO CITIZENSHIP', 'Know exactly where\nyou stand'),
        ('VALUES GATE', 'Beat the 5 out of 5\nvalues rule'),
        ('REAL-FORMAT MOCK TEST', '20 questions.\n45 minutes.'),
        ('REAL PASS RULES', '15 of 20 and\nall 5 values'),
        ('STUDY GUIDE', 'Short notes for\nevery chapter'),
        ('PRACTISE YOUR WAY', 'Smart review that\nsticks'),
        ('PLAIN-ENGLISH WORDS', 'Hard words,\nexplained'),
        ('TRACK PROGRESS', 'Watch your\nreadiness grow'),
        ('TEST DAY', 'Know what happens,\nstep by step'),
        ('FOLLOW THE BOOK', 'Four parts,\none clear path'),
        ('YOUR WAY', 'English or Arabic,\nlight or dark'),
    ],
    'ar': [
        ('طريقك إلى الجنسية', 'اعرف مستواك\nبدقة'),
        ('بوابة القيم', 'اجتز شرط القيم\n5 من 5'),
        ('اختبار تجريبي', '20 سؤالًا\nخلال 45 دقيقة'),
        ('قواعد النجاح الحقيقية', '15 من 20 و\nالقيم الخمس كلها'),
        ('دليل الدراسة', 'ملخصات قصيرة\nلكل فصل'),
        ('تدرّب بطريقتك', 'مراجعة ذكية\nتثبّت المعلومة'),
        ('مفردات', 'مفردات صعبة\nبشرح بسيط'),
        ('تابع تقدّمك', 'شاهد جاهزيتك\nتزداد'),
        ('يوم الاختبار', 'اعرف ما سيحدث\nخطوة بخطوة'),
        ('اتبع الكتاب', 'أربعة أجزاء\nومسار واضح'),
        ('على طريقتك', 'عربي أو إنجليزي\nفاتح أو داكن'),
    ],
    'zh': [
        ('你的入籍之路', '清楚知道\n自己的水平'),
        ('价值观关卡', '攻克 5 题全对\n的价值观规则'),
        ('真实格式模拟考试', '20 题\n45 分钟'),
        ('真实及格规则', '20 题对 15 题\n且价值观全对'),
        ('学习指南', '每一章\n都有简明笔记'),
        ('按你的方式练习', '智能复习\n记得牢'),
        ('简明词汇', '难词\n轻松看懂'),
        ('跟踪进度', '看着备考程度\n一天天提高'),
        ('考试日', '一步步了解\n考试当天'),
        ('跟着手册学', '四个部分\n一条清晰路线'),
        ('按你的习惯', '五种语言\n浅色或深色'),
    ],
    'vi': [
        ('CON ĐƯỜNG ĐẾN QUỐC TỊCH', 'Biết chính xác\nmình đang ở đâu'),
        ('CỬA GIÁ TRỊ', 'Vượt quy tắc giá trị\n5 trên 5'),
        ('THI THỬ ĐÚNG ĐỊNH DẠNG', '20 câu.\n45 phút.'),
        ('QUY TẮC ĐẬU THẬT', '15 trên 20 và\nđúng cả 5 câu giá trị'),
        ('HƯỚNG DẪN HỌC', 'Ghi chú ngắn\ncho mỗi chương'),
        ('LUYỆN THEO CÁCH CỦA BẠN', 'Ôn tập thông minh\nnhớ lâu'),
        ('TỪ VỰNG DỄ HIỂU', 'Từ khó,\nđược giải thích'),
        ('THEO DÕI TIẾN ĐỘ', 'Xem mức sẵn sàng\ntăng lên'),
        ('NGÀY THI', 'Biết điều gì xảy ra,\ntừng bước'),
        ('ĐI THEO CUỐN SÁCH', 'Bốn phần,\nmột lộ trình rõ ràng'),
        ('THEO Ý BẠN', 'Năm ngôn ngữ,\nsáng hoặc tối'),
    ],
    'hi': [
        ('नागरिकता तक आपका रास्ता', 'जानें आप\nकहाँ खड़े हैं'),
        ('वैल्यूज़ गेट', '5 में से 5 वाला\nमूल्य नियम पार करें'),
        ('असली प्रारूप का मॉक टेस्ट', '20 प्रश्न।\n45 मिनट।'),
        ('पास होने के असली नियम', '20 में से 15 और\nसभी 5 मूल्य सही'),
        ('अध्ययन गाइड', 'हर अध्याय के\nछोटे नोट्स'),
        ('अपने तरीके से अभ्यास', 'स्मार्ट रिव्यू\nजो याद रहे'),
        ('आसान शब्द', 'कठिन शब्द,\nसरल व्याख्या'),
        ('प्रगति देखें', 'अपनी तैयारी को\nबढ़ते देखें'),
        ('टेस्ट का दिन', 'जानें क्या होगा,\nकदम दर कदम'),
        ('पुस्तिका के साथ चलें', 'चार भाग,\nएक साफ़ रास्ता'),
        ('आपके तरीके से', 'पाँच भाषाएँ,\nहल्का या गहरा'),
    ],
}
FEATURE = {
    'en': ('Australian\nCitizenship Test', ['Values Gate', 'Mock test', '634 questions']),
    'ar': ('اختبار الجنسية الأسترالية', ['أسئلة أصلية', 'بوابة القيم', 'اختبار تجريبي']),
    'zh': ('澳洲公民入籍考试', ['价值观关卡', '模拟考试', '634 道题']),
    'vi': ('Thi quốc tịch Úc', ['Cửa Giá trị', 'Thi thử', '634 câu hỏi']),
    'hi': ('ऑस्ट्रेलियाई\nनागरिकता टेस्ट', ['वैल्यूज़ गेट', 'मॉक टेस्ट', '634 प्रश्न']),
}
PLAY_FRAMES = 8


def rounded(im, r):
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, *im.size], r, fill=255)
    out = im.convert('RGBA')
    out.putalpha(m)
    return out


def text(d, xy, s, font, fill, lang, anchor, spacing=10):
    kw = dict(direction='rtl', language='ar') if lang in RTL else {}
    d.multiline_text(xy, s, font=font, fill=fill, anchor=anchor, align='center', spacing=spacing, **kw)


def frame(name, eyebrow, head, lang, W, H, dark):
    sfx = '' if lang == 'en' else f'_{lang}'
    bg = DEEP if dark else SAND
    fg = (255, 255, 255) if dark else TEAL
    acc = GOLD if dark else (122, 82, 0)
    im = Image.new('RGB', (W, H), bg)
    d = ImageDraw.Draw(im)
    s = W / 1080
    hf, ef, k = FONTS[lang]
    e_font = ImageFont.truetype(ef, int((46 if lang == 'ar' else 40) * s))
    h_font = ImageFont.truetype(hf, int(96 * k * s))
    d.rectangle([0, 0, W, int(14 * s)], fill=GOLD)
    text(d, (W / 2, 120 * s), eyebrow, e_font, acc, lang, 'mm')
    text(d, (W / 2, 300 * s), head, h_font, fg, lang, 'mm', spacing=int(14 * s))
    shot = Image.open(f'{SHOTS}/{name}{sfx}.png').convert('RGB')
    pw = int(W * 0.80)
    ph = int(pw * shot.height / shot.width)
    shot = shot.resize((pw, ph), Image.LANCZOS)
    bez = int(14 * s)
    phone = Image.new('RGBA', (pw + 2 * bez, ph + 2 * bez), (0, 0, 0, 0))
    pd = ImageDraw.Draw(phone)
    pd.rounded_rectangle([0, 0, *phone.size], int(70 * s), fill=(20, 28, 30) if not dark else (2, 20, 24))
    phone.paste(rounded(shot, int(58 * s)), (bez, bez), rounded(shot, int(58 * s)))
    im.paste(phone, ((W - phone.width) // 2, int(470 * s)), phone)
    return im


def feature(lang):
    W, H = 1024, 500
    rtl = lang in RTL
    sfx = '' if lang == 'en' else f'_{lang}'
    title, segs = FEATURE[lang]
    im = Image.new('RGB', (W, H), TEAL)
    d = ImageDraw.Draw(im)
    d.rectangle([0, H - 14, W, H], fill=GOLD)
    hf, ef, k = FONTS[lang]
    tf = ImageFont.truetype(hf, int((56 if rtl or lang in ('zh', 'hi') else 62) * (1 if lang != 'vi' else 0.9)))
    sf = ImageFont.truetype(ef, 24)
    cx = 360 if rtl else 300
    text(d, (cx, 190), title, tf, (255, 255, 255), lang, 'mm')
    kw = dict(direction='rtl', language='ar') if rtl else {}
    ws = [d.textlength(t, font=sf, **kw) for t in segs]
    gap = 34
    total = sum(ws) + gap * 2
    x = cx + total / 2 if rtl else cx - total / 2
    for i, (t, w) in enumerate(zip(segs, ws)):
        if rtl:
            d.text((x, 350), t, font=sf, fill=GOLD, anchor='rm', **kw)
            x -= w
            dot = x - gap / 2
            x -= gap
        else:
            d.text((x, 350), t, font=sf, fill=GOLD, anchor='lm')
            x += w
            dot = x + gap / 2
            x += gap
        if i < 2:
            d.ellipse([dot - 4, 346, dot + 4, 354], fill=GOLD)
    shot = Image.open(f'{SHOTS}/home{sfx}.png').convert('RGB')
    pw = 270
    ph = int(pw * shot.height / shot.width)
    shot = shot.resize((pw, ph), Image.LANCZOS)
    im.paste(rounded(shot, 30), (690, 70), rounded(shot, 30))
    icon = Image.open('assets/icon/icon.png').convert('RGB').resize((84, 84))
    im.paste(rounded(icon, 20), (cx - 42, 50), rounded(icon, 20))
    return im


# Listings claim English and Arabic only for now; other languages stay in the app.
LISTED = ('en', 'ar')
for lang, rows in TEXT.items():
    if lang not in LISTED:
        continue
    assert len(rows) == len(NAMES), lang
    for size, sub in [((1080, 1920), 'play'), ((1290, 2796), 'apple')]:
        out = f'store/screenshots/{sub}/{lang}'
        os.makedirs(out, exist_ok=True)
        for i, (n, (e, h)) in enumerate(zip(NAMES, rows)):
            if sub == 'play' and i >= PLAY_FRAMES:
                continue
            frame(n, e, h, lang, *size, i % 2 == 1).save(f'{out}/{i + 1:02d}_{n}.png', optimize=True)
    os.makedirs('store/feature', exist_ok=True)
    feature(lang).save(f'store/feature/feature_{lang}.png', optimize=True)
