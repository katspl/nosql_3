// Частина 4 — Виявлення супервузлів (MovieLens 1M)
// Запуск:
//   docker cp queries\part4_supernodes.cypher neo4j_movielens:/tmp/part4_supernodes.cypher
//   docker exec neo4j_movielens cypher-shell -u neo4j -p password123 -f /tmp/part4_supernodes.cypher

// ---------- Крок 1. Вузли з найбільшою кількістю ребер ----------
MATCH (n)
WITH n, labels(n)[0] AS label, COUNT { (n)--() } AS degree
ORDER BY degree DESC
LIMIT 20
RETURN label,
       coalesce(n.title, n.name, 'userId ' + toString(n.userId)) AS node,
       degree;

// ---------- Крок 1б. Розподіл ступенів за лейблами (щоб побачити «аномалію») ----------
MATCH (n)
WITH labels(n)[0] AS label, COUNT { (n)--() } AS degree
RETURN label,
       count(*) AS nodes,
       min(degree) AS minDegree,
       percentileCont(degree, 0.5) AS medianDegree,
       round(avg(degree), 1) AS avgDegree,
       max(degree) AS maxDegree
ORDER BY maxDegree DESC;

// ---------- Крок 1в. Жанрові вузли: скільки фільмів у кожного ----------
MATCH (g:Genre)<-[:HAS_GENRE]-(m:Movie)
RETURN g.name AS genre, count(m) AS movies
ORDER BY movies DESC;

// ---------- Крок 2. Вартість запиту через супервузол (PROFILE) ----------
// 2а. Два кроки від найпопулярнішого фільму (movieId 2858; перевірте id за результатом кроку 1)
PROFILE
MATCH (m:Movie {movieId: 2858})<-[:RATED]-(u:User)-[:RATED]->(other:Movie)
RETURN count(other) AS reached;

// 2б. Той самий шаблон для «звичайного» фільму.
// Спочатку знайдіть фільм із ~10 оцінками:
MATCH (m:Movie)
WITH m, COUNT { (m)<-[:RATED]-() } AS degree
WHERE degree = 10
RETURN m.movieId AS movieId, m.title AS title, degree
LIMIT 3;

// Потім підставте його movieId замість 1234 і порівняйте db hits у PROFILE:
// PROFILE
// MATCH (m:Movie {movieId: 1234})<-[:RATED]-(u:User)-[:RATED]->(other:Movie)
// RETURN count(other) AS reached;

// ---------- Крок 3 (необов'язково). Пом'якшення: денормалізація агрегатів ----------
// Зберігаємо кількість оцінок і середній рейтинг у вузлі фільму, щоб не обходити тисячі ребер.
// MATCH (:User)-[r:RATED]->(m:Movie)
// WITH m, count(r) AS c, avg(r.rating) AS a
// SET m.ratingCount = c, m.avgRating = round(a, 3);
