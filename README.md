# TrailBase: Hiking Database

A relational database for a hiking platform. Hikers log the parks and trails they visit, the hikes they take, and the wildlife they spot along the way. Built in MySQL as a group project (team "Tres y Medio Hombres": Salvador, Sebastian, Brendan, Giovanni).

## What it includes

- **11 core tables** covering hikers, parks, trails, hikes, species, sightings, permits, and trail conditions, with primary keys, foreign keys, composite keys, and `CHECK` constraints
- **Junction tables** for the many-to-many relationships: `park_permits`, `trail_conditions`, and `hike_trails` (which also stores the order trails were hiked in)
- **Triggers** on `hikes` that update each hiker's hike count and total miles on insert, update, and delete, log changes to an `audit_log` table, and copy deleted hikes into `hikes_archive`
- **A stored procedure**, `sp_hiker_recap(hiker_id, year)`, that returns a hiker's yearly totals, hardest trail, most-visited park, and wildlife sightings
- **A view**, `vw_hiker_profiles`, with per-hiker stats that leaves out the password column
- **8 analytical queries** using JOINs, aggregates, subqueries, `HAVING`, and sorting
- **Sample data:** 32 hikers, 63 parks, 294 trails, 107 hikes, 72 species, and 137 sightings. All data is synthetic, and passwords are placeholders.

## Schema

The design is in Third Normal Form. Lookup data (conditions, permits, species) lives in its own tables, and many-to-many relationships go through junction tables.

**Relational schema**

![Relational schema](docs/relational_schema.png)

**Entity-relationship diagram**

![ERD](docs/erd.png)

## How to run

Requires MySQL 8.0.16 or later (earlier versions ignore `CHECK` constraints). Run the scripts in `sql/` in this order, for example in MySQL Workbench with File > Open SQL Script, then the lightning-bolt Run button:

1. `1_trailbase_setup.sql` creates the `trailbase` database and all tables. **It drops any existing database named `trailbase`.**
2. `2_data_population.sql` loads the sample data.
3. `3_triggers.sql` creates the triggers, stored procedure, and view, then runs a demo. The trigger demo runs inside a transaction and is rolled back, so it leaves your data unchanged.
4. `4_database_queries.sql` runs the analytical queries.

## Example queries

`4_database_queries.sql` answers questions such as:

- How many hikes has each hiker completed, how many miles have they covered, and what are their average ratings?
- Which parks have the highest average ratings, based on the hikes recorded in them?
- Which trails have the biggest elevation gain, and where are they?
- Which trails have been hiked the most?
- Which parks have no recorded hikes yet, and what do they offer?
- Which hikers spotted the most animals, and how many were dangerous?

## Design notes

- A hike can cover several trails, and each trail has a position within the hike (`hike_trails.trail_order`). The same trail can appear more than once in a hike.
- Foreign keys enforce integrity: deleting a hike also deletes its trail links (`ON DELETE CASCADE`), while a hiker who has logged hikes cannot be deleted (`ON DELETE RESTRICT`). Deleted hikes are copied to `hikes_archive` first, a table with no foreign keys, so the history survives.
- `hike_count` and `total_distance_walked` on `hikers` are maintained by triggers when hikes are added, changed, or deleted.

## Project structure

```
sql/    database scripts, run in numeric order
docs/   ERD and relational schema diagrams
```
