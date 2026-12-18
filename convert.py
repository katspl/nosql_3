import csv
import os
import re

os.makedirs("import", exist_ok=True)

OCCUPATIONS = {
    0: "other",
    1: "academic/educator",
    2: "artist",
    3: "clerical/admin",
    4: "college/grad student",
    5: "customer service",
    6: "doctor/health care",
    7: "executive/managerial",
    8: "farmer",
    9: "homemaker",
    10: "K-12 student",
    11: "lawyer",
    12: "programmer",
    13: "retired",
    14: "sales/marketing",
    15: "scientist",
    16: "self-employed",
    17: "technician/engineer",
    18: "tradesman/craftsman",
    19: "unemployed",
    20: "writer",
}


def read_dat(path, n_fields):
    with open(path, encoding="latin-1") as f:
        for line in f:
            line = line.strip()
            if line:
                parts = line.split("::")
                assert len(parts) == n_fields, f"Bad line in {path}: {line}"
                yield parts


# movies.dat: MovieID::Title (Year)::Genres
with open("import/movies.csv", "w", newline="", encoding="utf-8") as out:
    w = csv.writer(out)
    w.writerow(["movieId", "title", "year", "genres"])
    for movie_id, title, genres in read_dat("movies.dat", 3):
        m = re.search(r"\((\d{4})\)\s*$", title)
        year = m.group(1) if m else ""
        title = title[: m.start()].strip() if m else title
        w.writerow([movie_id, title, year, genres])  # genres stay "A|B|C"

# ratings.dat: UserID::MovieID::Rating::Timestamp
with open("import/ratings.csv", "w", newline="", encoding="utf-8") as out:
    w = csv.writer(out)
    w.writerow(["userId", "movieId", "rating", "timestamp"])
    w.writerows(read_dat("ratings.dat", 4))

# users.dat: UserID::Gender::Age::Occupation::Zip
with open("import/users.csv", "w", newline="", encoding="utf-8") as out:
    w = csv.writer(out)
    w.writerow(["userId", "gender", "age", "occupation", "zip"])
    for user_id, gender, age, occ, zip_code in read_dat("users.dat", 5):
        w.writerow([user_id, gender, age, OCCUPATIONS[int(occ)], zip_code])
