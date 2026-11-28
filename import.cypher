// import script
// Student: Lee Hui Ying (2413334)
// Class:DAAA\FT\2A\23 
//
// Execution order:
//   Step 1 - Six uniqueness constraints (also create indexes for MERGE)
//   Step 2 - Six node CSV imports
//   Step 3 - Five relationship CSV imports (MATCH endpoints, MERGE relationships)


// STEP 1: Uniqueness constraints


CREATE CONSTRAINT student_id_unique IF NOT EXISTS
FOR (s:Student) REQUIRE s.studentId IS UNIQUE;

CREATE CONSTRAINT module_code_unique IF NOT EXISTS
FOR (m:Module) REQUIRE m.moduleCode IS UNIQUE;

CREATE CONSTRAINT skill_id_unique IF NOT EXISTS
FOR (s:Skill) REQUIRE s.skillId IS UNIQUE;

CREATE CONSTRAINT event_id_unique IF NOT EXISTS
FOR (e:Event) REQUIRE e.eventId IS UNIQUE;

CREATE CONSTRAINT partner_id_unique IF NOT EXISTS
FOR (p:IndustryPartner) REQUIRE p.partnerId IS UNIQUE;

CREATE CONSTRAINT project_id_unique IF NOT EXISTS
FOR (p:Project) REQUIRE p.projectId IS UNIQUE;



// STEP 2: Node imports


// 1. Students
LOAD CSV WITH HEADERS FROM 'file:///students.csv' AS row
MERGE (s:Student {studentId: row.studentId})
SET s.name = row.name,
    s.diploma = row.diploma,
    s.yearOfStudy = toInteger(row.yearOfStudy);

// 2. Modules
LOAD CSV WITH HEADERS FROM 'file:///modules.csv' AS row
MERGE (m:Module {moduleCode: row.moduleCode})
SET m.moduleName = row.moduleName,
    m.creditUnits = toInteger(row.creditUnits);

// 3. Skills
LOAD CSV WITH HEADERS FROM 'file:///skills.csv' AS row
MERGE (s:Skill {skillId: row.skillId})
SET s.skillName = row.skillName,
    s.skillCategory = row.skillCategory;

// 4. Events
LOAD CSV WITH HEADERS FROM 'file:///events.csv' AS row
MERGE (e:Event {eventId: row.eventId})
SET e.eventName = row.eventName;

// 5. Industry partners
LOAD CSV WITH HEADERS FROM 'file:///industry_partners.csv' AS row
MERGE (p:IndustryPartner {partnerId: row.partnerId})
SET p.partnerName = row.partnerName,
    p.industry = row.industry;

// 6. Projects
LOAD CSV WITH HEADERS FROM 'file:///projects.csv' AS row
MERGE (p:Project {projectId: row.projectId})
SET p.projectName = row.projectName,
    p.partnerId = row.partnerId;


// STEP 3: Relationship imports 

// 7. Student enrolments (grade and semester stored on ENROLLED_IN)
LOAD CSV WITH HEADERS FROM 'file:///student_modules.csv' AS row
MATCH (s:Student {studentId: row.studentId})
MATCH (m:Module {moduleCode: row.moduleCode})
MERGE (s)-[r:ENROLLED_IN {semester: row.semester}]->(m)
SET r.grade = row.grade;

// 8. Skills taught by modules
LOAD CSV WITH HEADERS FROM 'file:///module_skills.csv' AS row
MATCH (m:Module {moduleCode: row.moduleCode})
MATCH (s:Skill {skillId: row.skillId})
MERGE (m)-[:TEACHES]->(s);

// 9. Student participation in events (role stored on PARTICIPATED_IN)
LOAD CSV WITH HEADERS FROM 'file:///event_participation.csv' AS row
MATCH (s:Student {studentId: row.studentId})
MATCH (e:Event {eventId: row.eventId})
MERGE (s)-[r:PARTICIPATED_IN]->(e)
SET r.role = row.role;

// 10. Industry partner support for events
LOAD CSV WITH HEADERS FROM 'file:///event_support.csv' AS row
MATCH (p:IndustryPartner {partnerId: row.partnerId})
MATCH (e:Event {eventId: row.eventId})
MERGE (p)-[:SUPPORTS]->(e);

// 11. Skills required by projects
LOAD CSV WITH HEADERS FROM 'file:///project_skills.csv' AS row
MATCH (p:Project {projectId: row.projectId})
MATCH (s:Skill {skillId: row.skillId})
MERGE (p)-[:REQUIRES]->(s);


// Verification (run after each execution that is expected 22 nodes and 33 relationships)
// MATCH (n) RETURN count(n) AS totalNodes;
// MATCH ()-[r]->() RETURN count(r) AS totalRelationships;
