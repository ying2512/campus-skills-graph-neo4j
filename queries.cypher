// Analysis and validation queries: Campus Learning & Career Graph
// Run import.cypher first.

// 1. DATA VALIDATION: find missing or invalid grades before import (valid: A, B, C, D, F)
LOAD CSV WITH HEADERS FROM 'file:///student_modules.csv' AS row
WITH row
WHERE NOT (coalesce(row.grade, '') IN ['A', 'B', 'C', 'D', 'F'])
RETURN row.studentId AS studentId,
       row.moduleCode AS moduleCode,
       row.grade AS invalidGrade;

// 2. DATA QUALITY: check every skillId in project_skills.csv refers to an existing Skill node.
//    Set temporaryTest to true to simulate a typo (K404) without changing the source data.
LOAD CSV WITH HEADERS FROM 'file:///project_skills.csv' AS row
WITH row, false AS temporaryTest
WITH row, temporaryTest,
     CASE
         WHEN temporaryTest AND row.projectId = 'P2' AND row.skillId = 'K4'
         THEN 'K404'
         ELSE row.skillId
     END AS checkedSkillId
OPTIONAL MATCH (skill:Skill {skillId: checkedSkillId})
RETURN temporaryTest,
       count(*) AS rowsChecked,
       count(*) - count(skill) AS missingReferences,
       collect(
           CASE WHEN skill IS NULL
                THEN {projectId: row.projectId, skillId: checkedSkillId}
           END
       ) AS affectedRows;

// 3. VISUALISATION: Student -> Module -> Skill paths for student S1004
MATCH path = (student:Student {studentId: 'S1004'})
             -[:ENROLLED_IN]->(module:Module)
             -[:TEACHES]->(skill:Skill)
RETURN path;

// 4. STUDENT LEARNING PROFILE: modules, grades and skills demonstrated (grade A or B)
WITH 'S1004' AS selectedStudentId
OPTIONAL MATCH (s:Student {studentId: selectedStudentId})
OPTIONAL MATCH (s)-[enrolment:ENROLLED_IN]->(m:Module)
WITH selectedStudentId, s, enrolment, m
ORDER BY m.moduleCode, enrolment.semester
WITH selectedStudentId, s,
     collect(m { .moduleCode, grade: enrolment.grade }) AS enrolledModules
OPTIONAL MATCH (s)-[qualifying:ENROLLED_IN]->(:Module)-[:TEACHES]->(skill:Skill)
WHERE qualifying.grade IN ['A', 'B']
RETURN selectedStudentId AS studentId,
       s.name AS studentName,
       enrolledModules,
       collect(DISTINCT skill.skillName) AS demonstratedSkills,
       CASE WHEN s IS NULL THEN 'No student record found'
            ELSE 'Student found'
       END AS status;

// 5. INTERNSHIP MATCHING: students matching at least 70% of each project's required skills
MATCH (s:Student)
OPTIONAL MATCH (s)-[e:ENROLLED_IN]->(:Module)-[:TEACHES]->(known:Skill)
WHERE e.grade IN ['A', 'B']
WITH s, collect(DISTINCT known) AS demonstratedSkills
MATCH (p:Project)-[:REQUIRES]->(required:Skill)
WITH s, p,
     count(DISTINCT required) AS requiredCount,
     count(DISTINCT CASE
         WHEN required IN demonstratedSkills THEN required
     END) AS matchedCount,
     collect(DISTINCT CASE
         WHEN NOT (required IN demonstratedSkills) THEN required.skillName
     END) AS missingSkills
WITH s, p, requiredCount, matchedCount, missingSkills,
     100.0 * matchedCount / requiredCount AS percentage
WHERE percentage >= 70.0
RETURN p.projectName AS projectName,
       s.studentId AS studentId,
       s.name AS studentName,
       matchedCount,
       requiredCount,
       round(percentage, 1) AS matchPercentage,
       missingSkills
ORDER BY projectName ASC, matchPercentage DESC, studentId ASC;

// 6. UPSKILLING RECOMMENDATION: best module to close a student's skill gap for a project
WITH 'S1004' AS studentId, 'P1' AS projectId
OPTIONAL MATCH (s:Student {studentId: studentId})
OPTIONAL MATCH (p:Project {projectId: projectId})
// Find distinct project requirements with no qualifying A/B skill path.
WITH studentId, projectId, s, p,
     COLLECT {
         MATCH (p)-[:REQUIRES]->(required:Skill)
         WHERE NOT EXISTS {
             MATCH (s)-[e:ENROLLED_IN]->(:Module)-[:TEACHES]->(required)
             WHERE e.grade IN ['A', 'B']
         }
         RETURN DISTINCT required
     } AS missing
// Find eligible modules teaching at least one missing skill.
OPTIONAL MATCH (candidate:Module)-[:TEACHES]->(gap:Skill)
WHERE s IS NOT NULL
  AND p IS NOT NULL
  AND gap IN missing
  AND NOT EXISTS {
      MATCH (s)-[passed:ENROLLED_IN]->(candidate)
      WHERE passed.grade IN ['A', 'B']
  }
WITH studentId, projectId, s, p, missing, candidate,
     count(DISTINCT gap) AS covered
WITH studentId, projectId, s, p, missing, candidate, covered,
     EXISTS {
         MATCH (s)-[:ENROLLED_IN]->(candidate)
     } AS previouslyAttempted
ORDER BY covered DESC, previouslyAttempted ASC, candidate.moduleCode ASC
LIMIT 1
RETURN studentId,
       projectId,
       CASE
           WHEN s IS NULL OR p IS NULL THEN 'Identifier not found'
           WHEN size(missing) = 0 THEN 'No intervention required'
           WHEN candidate IS NULL THEN 'No suitable module'
           ELSE 'Module recommended'
       END AS status,
       CASE WHEN s IS NULL THEN ['studentId=' + studentId] ELSE [] END
       + CASE WHEN p IS NULL THEN ['projectId=' + projectId] ELSE [] END
         AS missingIdentifiers,
       CASE WHEN s IS NOT NULL AND p IS NOT NULL
            THEN [skill IN missing | skill.skillName]
       END AS missingSkills,
       candidate.moduleCode AS recommendedModuleCode,
       candidate.moduleName AS recommendedModuleName,
       covered AS missingSkillsCovered;
