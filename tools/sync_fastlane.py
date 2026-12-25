"""Copy store/ text and images into fastlane/metadata (metadata-only uploads)."""
import shutil
import sys
from pathlib import Path

S = Path('store')
F = Path('fastlane/metadata')
PLAY = {'en-US': 'en', 'en-AU': 'en', 'ar': 'ar'}
IOS = {'en-US': 'en', 'en-AU': 'en', 'ar-SA': 'ar'}


def cp(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)


def guard_output(path, planned, force, what):
    """Refuse to delete files this run would not write.

    sync_dir empties the destination and copies its own set in. If the folder
    holds anything else - a hand-made frame, an older capture - that file is
    gone and nothing says so. --force is the only way past it.
    """
    if force or not path.is_dir():
        return
    extra = sorted({p.name for p in path.iterdir()} - set(planned))
    if extra:
        sys.exit(
            "refusing to run: %s (%s) holds %d file(s) this run would not "
            "write, and sync_dir deletes before it copies:\n  %s\n"
            "Re-run with --force if deleting them is what you mean."
            % (path, what, len(extra), "\n  ".join(extra)))


def sync_dir(src, dst):
    guard_output(dst, {p.name for p in src.glob('*.png')},
                 '--force' in sys.argv, str(dst.relative_to(F)))
    shutil.rmtree(dst, ignore_errors=True)
    dst.mkdir(parents=True)
    for p in sorted(src.glob('*.png')):
        cp(p, dst / p.name)


for loc, lang in PLAY.items():
    d = F / 'android' / loc
    cp(S / 'play' / lang / 'full.txt', d / 'full_description.txt')
    cp(S / 'play' / lang / 'short.txt', d / 'short_description.txt')
    cp(S / 'play' / lang / 'title.txt', d / 'title.txt')
    cp(S / 'play' / lang / 'whats_new.txt', d / 'changelogs' / '1.txt')
    cp(S / 'feature' / f'feature_{lang}.png', d / 'images' / 'featureGraphic.png')
    sync_dir(S / 'screenshots' / 'play' / lang, d / 'images' / 'phoneScreenshots')

for loc, lang in IOS.items():
    d = F / 'ios' / loc
    for a, b in [('description', 'description'), ('keywords', 'keywords'), ('promo', 'promotional_text'),
                 ('subtitle', 'subtitle'), ('whats_new', 'release_notes')]:
        cp(S / 'appstore' / lang / f'{a}.txt', d / f'{b}.txt')
    sync_dir(S / 'screenshots' / 'apple' / lang, d / 'screenshots')
