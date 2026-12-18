// Частина 3 — Запити різної складності (MovieLens 1M)
// Запуск:
//   docker cp queries\part3.cypher neo4j_movielens:/tmp/part3.cypher
//   docker exec neo4j_movielens cypher-shell -u neo4j -p password123 -f /tmp/part3.cypher
// Або виконуйте запити по одному в Neo4j Browser.

// ======================= БАЗОВІ =======================

// Запит 1. Фільми жанру Thriller із середнім рейтингом > 4.0
MATCH (m:Movie)-[:HAS_GENRE]->(:Genre {name: 'Thriller'})
MATCH (:User)-[r:RATED]->(m)
WITH m, avg(r.rating) AS avgRating, count(r) AS ratingsCount
WHERE avgRating > 4.0
RETURN m.title AS title, m.year AS year,
       round(avgRating, 2) AS avgRating, ratingsCount
ORDER BY avgRating DESC, ratingsCount DESC;

// Запит 1 (варіант): лише фільми з достатньою кількістю оцінок (>= 20)
// MATCH (m:Movie)-[:HAS_GENRE]->(:Genre {name: 'Thriller'})
// MATCH (:User)-[r:RATED]->(m)
// WITH m, avg(r.rating) AS avgRating, count(r) AS ratingsCount
// WHERE avgRating > 4.0 AND ratingsCount >= 20
// RETURN m.title, m.year, round(avgRating, 2) AS avgRating, ratingsCount
// ORDER BY avgRating DESC;

// Запит 2. Користувачі, які поставили оцінку 5 більш ніж 50 фільмам
MATCH (u:User)-[r:RATED {rating: 5}]->(:Movie)
WITH u, count(r) AS fiveStars
WHERE fiveStars > 50
RETURN u.userId AS userId, u.gender AS gender, u.age AS age,
       u.occupation AS occupation, fiveStars
ORDER BY fiveStars DESC;

// ======================= СЕРЕДНЬОГО РІВНЯ =======================

// Запит 3. Фільми, які обидва користувачі (1 і 2) оцінили на >= 4
MATCH (u1:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User {userId: 2})
WHERE r1.rating >= 4 AND r2.rating >= 4
RETURN m.title AS title, m.year AS year,
       r1.rating AS user1Rating, r2.rating AS user2Rating
ORDER BY r1.rating + r2.rating DESC, title;

// Запит 4. Жанри: середній рейтинг, кількість оцінок, стабільність
MATCH (g:Genre)<-[:HAS_GENRE]-(:Movie)<-[r:RATED]-(:User)
RETURN g.name AS genre,
       round(avg(r.rating), 2) AS avgRating,
       round(stDev(r.rating), 2) AS stdDev,
       count(r) AS ratingsCount,
       round(100.0 * sum(CASE WHEN r.rating >= 4 THEN 1 ELSE 0 END) / count(r), 1) AS pctHigh
ORDER BY avgRating DESC;

// ======================= СКЛАДНІ =======================

// Запит 5. Рекомендації «користувачі зі схожими смаками також дивилися» для userId = 1
// Крок 1: знаходимо схожих користувачів (оцінили ті самі фільми майже однаково)
MATCH (me:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(peer:User)
WHERE peer <> me AND abs(r1.rating - r2.rating) <= 1
WITH me, peer, count(m) AS commonMovies
WHERE commonMovies >= 10
WITH me, peer, commonMovies
ORDER BY commonMovies DESC
LIMIT 50
// Крок 2: фільми, які ці користувачі оцінили високо, а я ще не бачив
MATCH (peer)-[pr:RATED]->(rec:Movie)
WHERE pr.rating >= 4 AND NOT (me)-[:RATED]->(rec)
RETURN rec.title AS title, rec.year AS year,
       count(peer) AS recommendedBy,
       round(avg(pr.rating), 2) AS avgPeerRating
ORDER BY recommendedBy DESC, avgPeerRating DESC
LIMIT 10;

// Запит 6. Найкоротший ланцюжок між користувачами 1 і 6040 через спільні фільми
MATCH (a:User {userId: 1}), (b:User {userId: 6040})
MATCH p = shortestPath((a)-[:RATED*..10]-(b))
RETURN length(p) AS hops,
       [n IN nodes(p) | CASE WHEN n:User THEN 'User ' + toString(n.userId)
                              ELSE n.title END] AS chain;

// Запит 6 (варіант): до 10 найкоротших шляхів — які саме фільми їх з'єднують
MATCH (a:User {userId: 1}), (b:User {userId: 6040})
MATCH p = allShortestPaths((a)-[:RATED*..10]-(b))
RETURN length(p) AS hops,
       [n IN nodes(p) WHERE n:Movie | n.title] AS viaMovies
LIMIT 10;
