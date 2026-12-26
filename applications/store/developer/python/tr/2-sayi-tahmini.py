# Küçük bir oyun: bilgisayar bir sayı tutar, sen bulursun.
import random

tutulan = random.randint(1, 100)
deneme = 0

while True:
    cevap = input("1 ile 100 arasında bir sayı: ")
    if not cevap.isdecimal():
        print("Bu bir sayı değil, tekrar dene.")
        continue

    deneme = deneme + 1
    tahmin = int(cevap)
    if tahmin < tutulan:
        print("Daha büyük bir sayı söyle.")
    elif tahmin > tutulan:
        print("Daha küçük bir sayı söyle.")
    else:
        print(f"Bildin! {deneme} denemede buldun.")
        break

# Dene: oyunu 1 ile 1000 arasında oynat.
