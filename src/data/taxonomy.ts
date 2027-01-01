import type { PriorityBand as B, Topic } from '../types'

const PACK = 'Revision pack §2 trend table + §9A priority map (directional, qualitative)'
const syl = 'Listed in the official CBT-1 syllabus areas; added for coverage and easy marks (no frequency claim).'

function t(id: string, subjectId: Topic['subjectId'], name: string, priorityBand: B, speed: Topic['speed'], origin: Topic['origin'], priorityReason: string, inclusionNote: string): Topic {
  return { id, subjectId, name, priorityBand, speed, origin, priorityReason, inclusionNote }
}

export const TOPICS: Topic[] = [
  // ---------------- Career Preparation ----------------
  t('c-programming', 'career', 'Programming fundamentals (JavaScript)', 'very-high', 'moderate', 'added', 'Foundation for every later technical track.', 'Variables, types, operators, control flow, functions, arrays, objects, scope, errors and asynchronous basics.'),
  t('c-dsa', 'career', 'Data structures & algorithms', 'very-high', 'slow', 'added', 'Core coding interview skill.', 'Complexity, arrays, strings, hash maps, stacks, queues, linked lists, trees, graphs, searching and sorting.'),
  t('c-sql', 'career', 'SQL & relational databases', 'very-high', 'moderate', 'added', 'Expected in many full-stack interviews.', 'SELECT, filtering, joins, grouping, subqueries, CTEs, constraints, indexes and transactions.'),
  t('c-react', 'career', 'React, JavaScript & TypeScript', 'very-high', 'slow', 'added', 'Directly relevant to frontend/full-stack roles.', 'Components, props, state, hooks, forms, routing, API integration, rendering, performance, TypeScript and testing.'),
  t('c-projects', 'career', 'Portfolio projects & engineering workflow', 'high', 'slow', 'added', 'Demonstrable work converts knowledge into interview evidence.', 'Two deployed projects with tests, README, screenshots, architecture notes, Git history and clear trade-offs.'),
  t('c-interview', 'career', 'Technical interviews & communication', 'high', 'moderate', 'added', 'Turns skills into job-hunting readiness.', 'Problem explanation, debugging, JavaScript/React/SQL questions, project walkthroughs and mock interviews.'),

  // ---------------- Mathematics ----------------
  t('m-percentage', 'maths', 'Percentage', 'very-high', 'quick', 'revision-pack', 'Present in all five sampled papers; underpins profit/loss, interest and DI.', PACK),
  t('m-profit', 'maths', 'Profit, loss & discount', 'very-high', 'moderate', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('m-ratio', 'maths', 'Ratio & proportion', 'very-high', 'quick', 'revision-pack', 'Present in all five sampled papers; used in ages, mixtures, partnership.', PACK),
  t('m-average', 'maths', 'Average', 'very-high', 'quick', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('m-number', 'maths', 'Number system', 'very-high', 'moderate', 'revision-pack', 'Repeated strongly in the sample.', PACK),
  t('m-simplify', 'maths', 'Simplification', 'very-high', 'quick', 'revision-pack', 'Repeated strongly; fast marks once BODMAS is automatic.', PACK),
  t('m-hcflcm', 'maths', 'HCF & LCM', 'very-high', 'moderate', 'revision-pack', 'Repeated strongly in the sample.', PACK),
  t('m-interest', 'maths', 'Simple & compound interest', 'high', 'moderate', 'revision-pack', 'Repeated across cycles; formula-based scoring.', PACK),
  t('m-timework', 'maths', 'Time & work', 'high', 'moderate', 'revision-pack', 'Recurs; counts vary shift to shift.', PACK),
  t('m-speed', 'maths', 'Speed, distance & time', 'high', 'moderate', 'revision-pack', 'Recurs; unit conversion and relative speed are quick marks.', PACK),
  t('m-trains', 'maths', 'Trains', 'high', 'moderate', 'revision-pack', 'Recurring speed-distance variant.', PACK),
  t('m-algebra', 'maths', 'Algebra', 'high', 'moderate', 'revision-pack', 'Identities give quick marks.', PACK),
  t('m-geometry', 'maths', 'Geometry & mensuration', 'high', 'moderate', 'revision-pack', 'Repeated, sometimes in clusters.', PACK),
  t('m-trig', 'maths', 'Basic trigonometry', 'high', 'quick', 'revision-pack', 'Standard-value questions are quick if memorised.', PACK),
  t('m-fractions', 'maths', 'Fractions & decimals', 'medium-high', 'quick', 'added', 'Foundation for simplification and DI; very quick.', 'Named as an easy-score candidate in §9A. ' + syl),
  t('m-ages', 'maths', 'Ages', 'medium-high', 'quick', 'added', 'Short ratio/equation problems.', 'Named as an easy-score candidate in §9A. ' + syl),
  t('m-mixture', 'maths', 'Mixture & alligation', 'medium', 'moderate', 'added', 'Weighted-average shortcut.', 'Named in §9A. ' + syl),
  t('m-partnership', 'maths', 'Partnership', 'medium', 'quick', 'added', 'Pure ratio application.', 'Named in §9A. ' + syl),
  t('m-pipes', 'maths', 'Pipes & cisterns', 'medium', 'moderate', 'added', 'Same method as time & work.', 'Named in §9A. ' + syl),
  t('m-boats', 'maths', 'Boats & streams', 'medium', 'moderate', 'added', 'Two-formula topic.', 'Named in §9A. ' + syl),
  t('m-di', 'maths', 'Data interpretation', 'medium-high', 'moderate', 'added', 'Percentage and ratio on tables/charts.', 'Named in §9A. Text-based tables and pie-chart questions added; picture charts still need authoring and checked.'),
  t('m-stats', 'maths', 'Basic statistics', 'medium-high', 'quick', 'added', 'Mean, median, mode are direct marks.', 'Named in §9A (pack items M21, M22).'),
  t('m-units', 'maths', 'Unit conversions', 'medium-high', 'quick', 'added', 'Direct marks and prevents slips in mensuration.', 'Named in §9A. ' + syl),

  // ---------------- Reasoning ----------------
  t('r-analogy', 'reasoning', 'Analogy', 'very-high', 'quick', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('r-classification', 'reasoning', 'Classification / odd one out', 'very-high', 'quick', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('r-numseries', 'reasoning', 'Number series', 'very-high', 'moderate', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('r-letterseries', 'reasoning', 'Letter series', 'very-high', 'moderate', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('r-seating', 'reasoning', 'Seating arrangement', 'very-high', 'slow', 'revision-pack', 'Present in all five sampled papers; slower, so learn the method.', PACK),
  t('r-floor', 'reasoning', 'Floor-based puzzles', 'very-high', 'slow', 'revision-pack', 'Present in all five sampled papers.', PACK),
  t('r-coding', 'reasoning', 'Coding-decoding', 'high', 'quick', 'revision-pack', 'Repeated across multiple cycles.', PACK),
  t('r-syllogism', 'reasoning', 'Syllogism', 'high', 'moderate', 'revision-pack', 'Repeated across multiple cycles.', PACK),
  t('r-venn', 'reasoning', 'Venn diagrams & sets', 'high', 'quick', 'revision-pack', 'Repeated across multiple cycles.', PACK),
  t('r-direction', 'reasoning', 'Direction sense', 'high', 'quick', 'revision-pack', 'Recurring; very quick with a sketch.', PACK),
  t('r-blood', 'reasoning', 'Blood relations', 'high', 'quick', 'revision-pack', 'Recurring; quick once relations are decoded step by step.', PACK),
  t('r-ranking', 'reasoning', 'Ranking & order', 'high', 'quick', 'revision-pack', 'Recurring; one formula covers most cases.', PACK),
  t('r-mathops', 'reasoning', 'Mathematical operations', 'high', 'quick', 'revision-pack', 'Recurring symbol-substitution questions.', PACK),
  t('r-alphabet', 'reasoning', 'Alphabet tests', 'medium-high', 'quick', 'added', 'Position arithmetic; quick marks.', 'Named in §9A. ' + syl),
  t('r-statement', 'reasoning', 'Statement & conclusion', 'medium-high', 'moderate', 'added', 'Logic cousin of syllogism.', 'Named in §9A. ' + syl),
  t('r-calendar', 'reasoning', 'Calendar', 'medium-high', 'quick', 'added', 'Odd-day method is short.', 'Named in §9A (pack item R20).'),
  t('r-clock', 'reasoning', 'Clock', 'medium-high', 'quick', 'added', 'One angle formula.', 'Named in §9A. ' + syl),
  t('r-nonverbal', 'reasoning', 'Non-verbal (mirror, paper folding, figure series, embedded figures)', 'medium-high', 'moderate', 'added', 'Pattern questions that need diagrams.', 'Named in §9A. Content pending: needs checked diagrams (no AI image generation used).'),

  // ---------------- General Awareness ----------------
  t('ga-science-bio', 'ga', 'General science: biology', 'very-high', 'quick', 'revision-pack', 'General science is a consistent GA component.', PACK),
  t('ga-science-phy', 'ga', 'General science: physics', 'very-high', 'quick', 'revision-pack', 'General science is a consistent GA component.', PACK),
  t('ga-science-chem', 'ga', 'General science: chemistry', 'very-high', 'quick', 'revision-pack', 'General science is a consistent GA component.', PACK),
  t('current-affairs', 'ga', 'Current affairs (date-labelled)', 'very-high', 'moderate', 'revision-pack', 'Substantial, changes every exam; must be refreshed and verified.', PACK + '. Every card carries event and source dates and is marked needs-review.'),
  t('ga-polity', 'ga', 'Indian polity & Constitution', 'high', 'moderate', 'revision-pack', 'Recurrent static GK.', PACK),
  t('ga-history', 'ga', 'Modern history & freedom movement', 'high', 'moderate', 'revision-pack', 'Recurrent static GK.', PACK),
  t('ga-geography', 'ga', 'Indian geography', 'high', 'moderate', 'revision-pack', 'Recurrent static GK.', PACK),
  t('ga-computers', 'ga', 'Computers', 'medium-high', 'quick', 'revision-pack', 'Occasional direct one-liners (OS, Excel).', PACK),
  t('ga-economy', 'ga', 'Basic economics', 'medium-high', 'quick', 'revision-pack', 'Occasional direct one-liners.', PACK),
  t('ga-art', 'ga', 'Art & culture', 'medium-high', 'quick', 'revision-pack', 'Occasional direct one-liners (dance, painting).', PACK),
  t('ga-orgs', 'ga', 'Important organisations', 'medium-high', 'quick', 'revision-pack', 'Headquarters-style one-liners.', PACK),
  t('ga-sports', 'ga', 'Sports', 'medium-high', 'quick', 'added', 'Easy one-liners; also appears in current affairs.', 'Listed in §9A.'),
  t('ga-awards', 'ga', 'Awards & honours', 'medium-high', 'quick', 'added', 'Easy one-liners.', 'Listed in §9A.'),
  t('ga-books', 'ga', 'Books & authors', 'medium', 'quick', 'added', 'Easy one-liners.', 'Listed in §9A.'),
  t('ga-environment', 'ga', 'Environment', 'medium', 'quick', 'added', 'Direct facts and conventions.', 'Listed in §9A.'),
  t('ga-railway', 'ga', 'Railway-related awareness', 'medium', 'quick', 'added', 'Exam is railway recruitment; facts are easy to learn.', 'Listed in §9A.'),
]
