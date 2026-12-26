# Bilgisayarın hakkında bilgi veren bir program. Sistem işlerinde bunun
# gibi küçük programlar çok işe yarar.
import platform
import shutil
from pathlib import Path


def gigabayt(bayt):
    return bayt / 1000**3


disk = shutil.disk_usage(Path.home())
print("Bilgisayarın adı:", platform.node())
print("Çekirdek:", platform.release())
print(f"Boş alan: {gigabayt(disk.free):.0f} GB / {gigabayt(disk.total):.0f} GB")

if disk.free < disk.total / 10:
    print("Dikkat: diskin onda birinden azı boş.")

# Dene: Path.home() yerine Path("/boot") yaz ve başka bir bölüme bak.
