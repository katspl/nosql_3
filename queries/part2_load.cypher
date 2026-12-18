// MovieLens 1M -> Neo4j
// Requires users.csv, movies.csv, ratings.csv in ./import (mounted at /var/lib/neo4j/import)
// Run with cypher-shell (see below). In Neo4j Browser, add ":auto" before each LOAD CSV statement.

// ---------- 1. Constraints (also create indexes) ----------
CREATE CONSTRAINT user_id  IF NOT EXISTS FOR (u:User)  REQUIRE u.userId  IS UNIQUE;
CREATE CONSTRAINT movie_id IF NOT EXISTS FOR (m:Movie) REQUIRE m.movieId IS UNIQUE;
CREATE CONSTRAINT genre_nm IF NOT EXISTS FOR (g:Genre) REQUIRE g.name    IS UNIQUE;

// ---------- 2. Users ----------
LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
CALL {
  WITH row
  MERGE (u:User {userId: toInteger(row.userId)})
  SET u.gender     = row.gender,
      u.age        = toInteger(row.age),
      u.occupation = row.occupation,
      u.zip        = row.zip
} IN TRANSACTIONS OF 1000 ROWS;

// ---------- 3. Movies + Genres + HAS_GENRE ----------
LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
CALL {
  WITH row
  MERGE (m:Movie {movieId: toInteger(row.movieId)})
  SET m.title = row.title,
      m.year  = toInteger(row.year)
  WITH m, row
  UNWIND split(row.genres, '|') AS genreName
  MERGE (g:Genre {name: genreName})
  MERGE (m)-[:HAS_GENRE]->(g)
} IN TRANSACTIONS OF 500 ROWS;

// ---------- 4. Ratings via apoc.periodic.iterate (batches of 10000) ----------
// CREATE: (user, movie) pairs are unique; do not run twice on the same database.
// parallel:false avoids lock conflicts, since every relationship touches a User and a Movie.
CALL apoc.periodic.iterate(
  "LOAD CSV WITH HEADERS FROM 'file:///ratings.csv' AS row RETURN row",
  "MATCH (u:User  {userId:  toInteger(row.userId)})
   MATCH (m:Movie {movieId: toInteger(row.movieId)})
   CREATE (u)-[:RATED {rating:    toInteger(row.rating),
                       timestamp: toInteger(row.timestamp)}]->(m)",
  {batchSize: 10000, parallel: false}
)
YIELD batches, total, timeTaken, committedOperations, failedOperations, errorMessages
RETURN batches, total, timeTaken, committedOperations, failedOperations, errorMessages;

// ---------- 5. Optional indexes for later queries ----------
CREATE INDEX movie_title IF NOT EXISTS FOR (m:Movie) ON (m.title);
CREATE INDEX movie_year  IF NOT EXISTS FOR (m:Movie) ON (m.year);

// ---------- 6. Verification ----------
// Expected: users 6040, movies 3883, genres 18, ratings 1000209
MATCH (u:User)  RETURN 'users'   AS entity, count(u) AS n
UNION ALL
MATCH (m:Movie) RETURN 'movies'  AS entity, count(m) AS n
UNION ALL
MATCH (g:Genre) RETURN 'genres'  AS entity, count(g) AS n
UNION ALL
MATCH ()-[r:RATED]->() RETURN 'ratings' AS entity, count(r) AS n;
