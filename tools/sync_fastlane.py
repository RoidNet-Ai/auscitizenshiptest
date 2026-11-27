"""Copy store/ text and images into fastlane/metadata (metadata-only uploads)."""
import shutil
from pathlib import Path

S = Path('store')
F = Path('fastlane/metadata')
PLAY = {'en-US': 'en', 'en-AU': 'en', 'ar': 'ar', 'zh-CN': 'zh', 'vi': 'vi', 'hi-IN': 'hi'}
IOS = {'en-US': 'en', 'en-AU': 'en', 'ar-SA': 'ar', 'zh-Hans': 'zh', 'vi': 'vi', 'hi': 'hi'}


def cp(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)


def sync_dir(src, dst):
    shutil.rmtree(dst, ignore_errors=True)
    dst.mkdir(parents=True)
    for p in sorted(src.glob('*.png')):
        cp(p, dst / p.name)


for loc, lang in PLAY.items():
    d = F / 'android' / loc
    cp(S / 'play' / lang / 'full.txt', d / 'full_description.txt')
    cp(S / 'play' / lang / 'short.txt', d / 'short_description.txt')
    cp(S / 'play' / lang / 'title.txt', d / 'title.txt')
    cp(S / 'feature' / f'feature_{lang}.png', d / 'images' / 'featureGraphic.png')
    sync_dir(S / 'screenshots' / 'play' / lang, d / 'images' / 'phoneScreenshots')

for loc, lang in IOS.items():
    d = F / 'ios' / loc
    for a, b in [('description', 'description'), ('keywords', 'keywords'), ('promo', 'promotional_text'),
                 ('subtitle', 'subtitle'), ('whats_new', 'release_notes')]:
        cp(S / 'appstore' / lang / f'{a}.txt', d / f'{b}.txt')
    sync_dir(S / 'screenshots' / 'apple' / lang, d / 'screenshots')
