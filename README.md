# Campus Learning & Career Graph (Neo4j)

A Neo4j graph database that connects students, modules, skills, events, industry partners and projects, with a repeat-safe CSV import pipeline, data-quality checks and Cypher queries that match students to internship projects.

> Coursework project: ST1521 Graph Analytics for Data Science (CA1), Diploma in Applied AI & Analytics, Singapore Polytechnic. Individual work.

## Graph model

![Property-graph schema](schema.png)

| Relationship | Meaning | Properties |
|---|---|---|
| `(Student)-[:ENROLLED_IN]->(Module)` | Student took a module | `semester`, `grade` |
| `(Module)-[:TEACHES]->(Skill)` | Module teaches a skill | |
| `(Project)-[:REQUIRES]->(Skill)` | Project needs a skill | |
| `(Student)-[:PARTICIPATED_IN]->(Event)` | Student joined an event | `role` |
| `(IndustryPartner)-[:SUPPORTS]->(Event)` | Partner supported an event | |

**Design choice:** a student "demonstrates" a skill when they scored A or B in a module that teaches it. This is worked out at query time from the grade on `ENROLLED_IN`, instead of being stored as a separate relationship, so the grade stays the single source of truth.

## Import pipeline (`import.cypher`)

1. **Uniqueness constraints** on all 6 node types, so `MERGE` can never create duplicates.
2. **Node imports** from 6 CSV files, converting numeric fields with `toInteger()`.
3. **Relationship imports** from 5 CSV files, using `MATCH` on both endpoints and `MERGE` for the relationship.

**Repeat-safe:** running the full script twice gives the same result, 22 nodes and 33 relationships, with no duplicates.

## Data-quality checks (`queries.cypher`)

- **Grade validation:** checks every enrolment grade is one of A, B, C, D or F before import. All 12 records passed.
- **Reference check:** confirms every `skillId` in `project_skills.csv` points to a real skill. A temporary test with a simulated typo (`K404`) showed the check catches it, then the original data was confirmed unchanged.

![Data-quality check results](data_quality_check.png)

**Why it matters:** if a skill ID were mistyped, that project requirement would be silently skipped, and a student could appear to match a project 100% when they actually match only 50%.

## Analysis queries

- **Student learning profile:** a student's modules, grades and demonstrated skills
- **Internship matching:** students who match at least 70% of a project's required skills, with their missing skills
- **Upskilling recommendation:** the single best module to close a student's skill gap, with handling for edge cases (no gap, no suitable module, unknown IDs)

![Student-Module-Skill graph for S1004](graph_s1004.png)

![Internship matching results](internship_matches.png)

## How to run

1. Install [Neo4j Desktop](https://neo4j.com/download/) and create a local database.
2. Place the CSV files in the database's `import/` folder. The dataset was provided by Singapore Polytechnic and is not included here.
3. Run `import.cypher` in Neo4j Browser.
4. Run the queries in `queries.cypher`.

## Tools

Neo4j, Cypher, graph data modelling
