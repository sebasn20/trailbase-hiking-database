USE trailbase;

# 1. How many hikes has each hiker completed, how many miles have they covered, and what are their average ratings?
SELECT hk.username,
	COUNT(h.hike_id) AS hikes_completed,
    SUM(h.miles_covered) AS total_miles,
    ROUND(AVG(h.rating), 2) AS avg_rating
FROM hikers hk
LEFT JOIN hikes h ON h.hiker_id = hk.hiker_id
GROUP BY hk.hiker_id, hk.username
ORDER BY total_miles DESC, avg_rating DESC;

# 2. Which parks have the highest average ratings based on recorded hikes?
SELECT p.name AS park, 
	   p.state,
       COUNT(*) AS hikes_recorded,
       ROUND(AVG(ph.rating), 2) AS avg_rating,
       ROUND(SUM(ph.miles_covered), 1) AS total_miles
FROM (
	SELECT DISTINCT t.park_id, h.hike_id, h.rating, h.miles_covered
    FROM hikes h
    JOIN hike_trails ht ON ht.hike_id = h.hike_id
    JOIN trails t ON t.trail_id = ht.trail_id
    WHERE h.rating IS NOT NULL
) AS ph
JOIN parks p ON p.park_id = ph.park_id
GROUP BY p.park_id, p.name, p.state
ORDER BY avg_rating DESC, hikes_recorded DESC, total_miles DESC;

# 3. Which trails have the biggest elevation gain and where are they?
SELECT CONCAT(t.name, ' - ', p.name, ' (', p.state, ')') AS trail,
	t.elevation AS elevation_gain,
    t.difficulty
FROM trails t
JOIN parks p ON p.park_id = t.park_id
ORDER BY t.elevation DESC, t.name
LIMIT 10;

# 4. In which states can a hiker find hard trails with at least 2,000 feet of elevation gain?
SELECT DISTINCT 
	p.state,
    p.name AS park_name
FROM trails t
JOIN parks p ON p.park_id = t.park_id
WHERE t.difficulty = 'Hard'
	AND t.elevation >= 2000
ORDER BY p.state, p.name;

# 5. Which trails have steep conditions?
SELECT t.name AS trail,
	p.name AS park,
	p.state,
    t.difficulty,
    t.elevation AS elevation_gain,
    t.est_time AS est_hours
FROM trails t
JOIN parks p ON p.park_id = t.park_id
JOIN trail_conditions tc ON tc.trail_id = t.trail_id
JOIN conditions c ON c.condition_id = tc.condition_id
WHERE c.name = 'Steep'
ORDER BY t.elevation DESC, t.name;

# 6. Which trails have been hiked the most?
SELECT t.name AS trail,
	p.name AS park,
    COUNT(DISTINCT ht.hike_id) AS times_hiked,
    ROUND(AVG(h.rating), 2) AS avg_rating,
    ROUND(SUM(h.miles_covered), 1) AS miles_logged
FROM trails t
JOIN hike_trails ht ON ht.trail_id = t.trail_id
JOIN hikes h ON h.hike_id = ht.hike_id
JOIN parks p ON p.park_id = t.park_id
GROUP BY t.trail_id, t.name, p.name
ORDER BY times_hiked DESC, avg_rating DESC, t.name
LIMIT 10;

# 7. Which parks have no recorded hikes yet, and what do they offer?
SELECT p.name AS park,
	p.state,
    COUNT(t.trail_id) AS trails_available,
    ROUND(SUM(t.est_time), 1) AS total_trail_hrs,
    MAX(t.elevation) AS biggest_gain
FROM parks p
JOIN trails t ON t.park_id = p.park_id
WHERE p.park_id NOT IN (
	SELECT DISTINCT t2.park_id
    FROM hike_trails ht
    JOIN trails t2 ON t2.trail_id = ht.trail_id
)
GROUP BY p.park_id, p.name, p.state
ORDER BY trails_available DESC, total_trail_hrs DESC, p.name
LIMIT 10;

# 8. Which hikers spotted the most animals, and how many were dangerous?
SELECT k.username AS hiker,
	COUNT(s.sighting_id) AS animals_spotted,
    COUNT(DISTINCT sp.species_id) AS different_species,
    SUM(sp.dangerous) AS dangerous_animals
FROM hikers k
JOIN hikes h ON h.hiker_id = k.hiker_id
JOIN sightings s ON s.hike_id = h.hike_id
JOIN species sp ON sp.species_id = s.species_id
WHERE sp.category = 'Fauna'
GROUP BY k.hiker_id, k.username
HAVING COUNT(s.sighting_id) >= 2
ORDER BY animals_spotted DESC, dangerous_animals DESC, k.username
LIMIT 10;