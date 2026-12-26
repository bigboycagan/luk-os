# A small game: the computer thinks of a number and you find it.
import random

secret = random.randint(1, 100)
tries = 0

while True:
    answer = input("A number from 1 to 100: ")
    if not answer.isdecimal():
        print("That is not a number, try again.")
        continue

    tries = tries + 1
    guess = int(answer)
    if guess < secret:
        print("Say a bigger number.")
    elif guess > secret:
        print("Say a smaller number.")
    else:
        print(f"Found it! That took {tries} tries.")
        break

# Try this: play with numbers from 1 to 1000.
