"""Archive only public website resources. Never publish a working directory."""
import gzip
import hashlib
import io
from pathlib import Path
import tarfile

root = Path(__file__).resolve().parent
files = [
    'index.html', 'styles.css', 'about/index.html', 'support/index.html', 'privacy/index.html',
    'assets/home.png', 'assets/daily.png', 'assets/widget-preview.png', 'assets/season.webp',
    'assets/home.webp', 'assets/daily.webp', 'assets/widget-preview.webp', 'try/index.html',
    'try/reveal.css', 'try/reveal.js', 'try/sunrise.jpg', 'favicon.ico', 'apple-touch-icon.png',
    'manifest.webmanifest', 'assets/xiaomao-192.png', 'assets/xiaomao-512.png', 'assets/DayInk.woff2',
    'assets/DayNote.woff2', 'assets/Notices.txt', 'phone.js', 'phone.css', 'cards.js', 'atmosphere.js',
    'daily.css', 'daily.js', 'assets/xiaomao.mp4',
]
buffer = io.BytesIO()
checksums = []
with tarfile.open(fileobj=buffer, mode='w', format=tarfile.USTAR_FORMAT) as tar:
    for name in files:
        path = root / name
        if path.resolve() != path or not path.is_file():
            raise ValueError(f'Expected regular public file: {name}')
        data = path.read_bytes()
        checksums.append(hashlib.sha256(data).hexdigest() + '  ' + name + '\n')
        entry = tarfile.TarInfo(name)
        entry.size, entry.mode = len(data), 0o644
        tar.addfile(entry, io.BytesIO(data))

package = gzip.compress(buffer.getvalue(), compresslevel=6, mtime=0)
digest = hashlib.sha256(package).hexdigest()
base = root.parent / 'output' / ('framedate-site-' + digest[:12])
base.parent.mkdir(exist_ok=True)
base.with_suffix('.tar.gz').write_bytes(package)
base.with_suffix('.sha256').write_bytes(''.join(checksums).encode())
print(digest, len(package), len(files))
