import type { Card } from '../types'
import { order, q, teach } from './build'

const P = (n: string) => ({ pack: n })

export const REASONING: Card[] = [
  // ============ Analogy ============
  teach('ana-explain', 'r-analogy', 'explain', 'ana.relation', 'Analogy: name the relation first', 'Eye : Sight :: Ear : ?',
    'Say the relationship as a sentence before looking at options: “An eye is the organ used for sight.” Then apply the SAME sentence to the second pair. Common relations: organ–function, tool–user, part–whole, category–member, number–square/cube.',
    ['ana-q1', 'ana-q2', 'ana-q3'], 'Identify the relation and carry it to the second pair.',
    { example: 'Eye : Sight → organ : function. Ear : Hearing.', mistake: 'Picking an option that is merely related to “ear” instead of matching the relation.' }),
  q('ana-q1', 'r-analogy', 'ana.relation', 'Eye : Sight :: Ear : ?', 'Hearing', ['Sound', 'Nose', 'Music'], 'Relation: organ to its function. The ear’s function is hearing.', P('R16')),
  q('ana-q2', 'r-analogy', 'ana.relation', '5 : 125 :: 6 : ?', '216', ['36', '180', '256'], 'Relation: number to its cube (5³ = 125). So 6³ = 216.', P('R5'), ),
  q('ana-q3', 'r-analogy', 'ana.relation', 'Doctor : Hospital :: Teacher : ?', 'School', ['Student', 'Exam', 'Medicine'], 'Relation: a professional and the place where they work. A teacher works in a school.', { type: 'lightning', time: 12 }),

  // ============ Classification ============
  teach('cls-explain', 'r-classification', 'explain', 'cls.odd', 'Odd one out: find the rule three share', 'Triangle, square, pentagon, sphere. Which does not belong?',
    'Look for the property three items share and one lacks: category, shape (2D/3D), parity, square/prime, letter pattern. Eliminate by testing one rule at a time.',
    ['cls-q1', 'cls-q2', 'cls-q3'], 'Find the shared property and spot the exception.', { example: 'Three are flat polygons; the sphere is a solid.' }),
  q('cls-q1', 'r-classification', 'cls.odd', 'Which is the odd one out: Triangle, Square, Pentagon, Sphere?', 'Sphere', ['Triangle', 'Square', 'Pentagon'], 'The first three are 2D polygons; a sphere is a 3D solid.', P('R11')),
  q('cls-q2', 'r-classification', 'cls.odd', 'Which number is different: 49, 64, 81, 100, 120?', '120', ['49', '81', '100'], 'The others are perfect squares (7², 8², 9², 10²). 120 is not.', P('R21')),
  q('cls-q3', 'r-classification', 'cls.odd', 'Which is different: Mercury, Venus, Moon, Mars?', 'Moon', ['Mercury', 'Venus', 'Mars'], 'Mercury, Venus and Mars are planets. The Moon is a natural satellite.', { type: 'lightning', time: 12 }),

  // ============ Number series ============
  teach('ns-explain', 'r-numseries', 'explain', ['ns.diff', 'ns.rule'], 'Number series: test differences, then ratios', '2, 6, 12, 20, 30, ?',
    'Step 1: write the differences. If they are constant, it is arithmetic. If the differences themselves change by a fixed step, extend that pattern. Step 2: test multiplication (× k ± c). Step 3: squares, cubes, n(n+1).',
    ['ns-q1', 'ns-q2', 'ns-q3'], 'Choose and apply the right series rule.', { example: 'Differences 4, 6, 8, 10 → next difference 12 → 42.', mistake: 'Guessing “+4” from the first gap only.' }),
  q('ns-q1', 'r-numseries', 'ns.diff', 'Find the next number: 2, 6, 12, 20, 30, ?', '42', ['40', '44', '36'], 'Differences are 4, 6, 8, 10, so the next is 12. 30 + 12 = 42.', P('R1')),
  q('ns-q2', 'r-numseries', 'ns.rule', 'Find the next number: 5, 9, 17, 33, 65, ?', '129', ['97', '130', '131'], 'Each term = previous × 2 − 1. 65 × 2 − 1 = 129.', { pack: 'R3', diff: 2 }),
  q('ns-q3', 'r-numseries', 'ns.rule', 'Find the next number: 3, 6, 12, 24, ?', '48', ['36', '42', '30'], 'Each term doubles. 24 × 2 = 48.', { type: 'lightning', time: 12 }),

  // ============ Letter series ============
  teach('ls-explain', 'r-letterseries', 'explain', 'ls.jump', 'Letter series: convert letters to numbers', 'A, C, F, J, O, ?',
    'Write positions (A = 1 … Z = 26). Then treat it as a number series: the gaps are 2, 3, 4, 5 → next gap 6.',
    ['ls-q1', 'ls-q2'], 'Convert to positions and extend the gap pattern.', { example: 'A1, C3, F6, J10, O15 → +6 = 21 = U.', mnemonic: 'EJOTY = 5, 10, 15, 20, 25.' }),
  q('ls-q1', 'r-letterseries', 'ls.jump', 'Find the next letter: A, C, F, J, O, ?', 'U', ['T', 'V', 'S'], 'Jumps are +2, +3, +4, +5, then +6. O is 15; 15 + 6 = 21 = U.', P('R2')),
  q('ls-q2', 'r-letterseries', 'ls.jump', 'Find the next letter: B, D, G, K, ?', 'P', ['O', 'Q', 'N'], 'Positions 2, 4, 7, 11: gaps 2, 3, 4, so next gap 5. 11 + 5 = 16 = P.', { type: 'lightning', time: 20 }),

  // ============ Coding-decoding ============
  teach('cd-explain', 'r-coding', 'explain', 'cd.shift', 'Coding: find the shift, then apply it', 'If CAT → DBU, what does DOG become?',
    'Compare the word and its code letter by letter. A constant shift (+1, −2…) applies to every letter. Reversal and number-position codes are the next patterns to test.',
    ['cd-q1', 'cd-q2', 'cd-q3'], 'Detect a letter-shift code and apply it.', { example: 'C→D, A→B, T→U is +1. So D→E, O→P, G→H = EPH.' }),
  q('cd-q1', 'r-coding', 'cd.shift', 'If CAT is coded as DBU by moving each letter one step forward, how is DOG coded?', 'EPH', ['DNF', 'EOH', 'FPI'], 'Each letter moves one step forward: D→E, O→P, G→H.', P('R4')),
  q('cd-q2', 'r-coding', 'cd.shift', 'If every letter is replaced by the next letter in the alphabet, how is TREE coded?', 'USFF', ['SQDD', 'UTFF', 'USEF'], 'T→U, R→S, E→F, E→F.', P('R18'), ),
  q('cd-q3', 'r-coding', 'cd.shift', 'In a certain code, FAN is written as GBO. How is SUN written in that code?', 'TVO', ['RTM', 'TUO', 'SVO'], 'Each letter moves +1: F→G, A→B, N→O. So S→T, U→V, N→O.', { type: 'lightning', time: 20 }),

  // ============ Syllogism ============
  teach('syl-explain', 'r-syllogism', 'explain', 'syl.logic', 'Syllogism: a conclusion must be forced', 'All pens are stationery. Some stationery is costly. Are some pens costly?',
    '“Follows” means it is true in EVERY possible picture. Draw circles. If the costly stationery could lie entirely outside the pens, then “some pens are costly” does not follow. A “Some” statement never lets you jump into a sub-group.',
    ['syl-q1', 'syl-q2', 'syl-q3'], 'Decide which conclusions are forced by the statements.', { mistake: 'Treating a possible conclusion as a definite one.' }),
  q('syl-q1', 'r-syllogism', 'syl.logic', 'Statements: All pens are stationery. Some stationery items are costly.\nConclusions: (I) All pens are stationery. (II) Some pens are costly.', 'Only conclusion I follows', ['Only conclusion II follows', 'Both follow', 'Neither follows'], 'I restates a given statement. For II, the costly stationery items need not be pens.', { pack: 'R9', variant: 'statements', statements: ['All pens are stationery.', 'Some stationery items are costly.'] }),
  q('syl-q2', 'r-syllogism', 'syl.logic', 'Statements: All apples are fruits. All fruits are edible.\nConclusion: All apples are edible.', 'Follows', ['Does not follow', 'Cannot be determined', 'Only partly follows'], 'If A is inside B and B is inside C, then A is inside C.', { pack: 'R10', variant: 'statements', statements: ['All apples are fruits.', 'All fruits are edible.'] }),
  q('syl-q3', 'r-syllogism', 'syl.logic', 'Statements: No cats are dogs. All pugs are dogs.\nConclusion: No pugs are cats.', 'Follows', ['Does not follow', 'Some pugs are cats', 'Cannot be determined'], 'Pugs lie inside dogs, and cats do not overlap with dogs, so pugs cannot be cats.', { pack: 'R17', variant: 'statements', statements: ['No cats are dogs.', 'All pugs are dogs.'], diff: 2 }),

  // ============ Venn / sets ============
  teach('venn-formula', 'r-venn', 'formula', 'venn.union', 'Two-set counting', 'n(A ∪ B) = n(A) + n(B) − n(A ∩ B)',
    'Adding the two sets counts the overlap twice, so subtract it once. Then “neither” = total − n(A ∪ B).',
    ['venn-q1', 'venn-q2'], 'Count members using the union formula.',
    { formula: 'n(A∪B) = n(A) + n(B) − n(A∩B)', example: '22 + 18 − 8 = 32 take at least one subject.' }),
  q('venn-q1', 'r-venn', 'venn.union', 'In a class of 40 students, 22 study Mathematics, 18 study Science and 8 study both. How many study neither?', '8', ['10', '18', '32'], 'At least one = 22 + 18 − 8 = 32. Neither = 40 − 32 = 8.', P('R12')),
  q('venn-q2', 'r-venn', 'venn.union', 'In a group of 50, 30 like tea and 25 like coffee. Everyone likes at least one. How many like both?', '5', ['20', '15', '25'], '30 + 25 − both = 50, so both = 5.', { type: 'lightning', time: 20, diff: 2 }),

  // ============ Direction ============
  teach('dir-explain', 'r-direction', 'explain', ['dir.pyth', 'dir.turns'], 'Directions: sketch it', 'Walk 4 km north then 3 km east. Where are you?',
    'Draw axes and plot each leg. Perpendicular legs make a right triangle, so the straight-line distance is √(a² + b²) (3-4-5 gives 5). For turns: a right turn goes clockwise (N→E→S→W), a left turn anti-clockwise.',
    ['dir-q1', 'dir-q2', 'dir-q3'], 'Compute distance and facing after turns.', { example: '3-4-5 triangle: 5 km north-east.' }),
  q('dir-q1', 'r-direction', 'dir.pyth', 'A person walks 4 km north and then 3 km east. How far and in which direction is the person from the starting point?', '5 km, north-east', ['7 km, north-east', '5 km, south-west', '1 km, north'], 'The legs form a 3-4-5 right triangle. The person is 5 km away, towards the north-east.', P('R6'), ),
  q('dir-q2', 'r-direction', 'dir.turns', 'A person faces east, turns left, turns left again, and then turns right. Which direction is the person facing?', 'North', ['South', 'East', 'West'], 'East → left → North → left → West → right → North.', P('R19')),
  q('dir-q3', 'r-direction', 'dir.pyth', 'Ravi walks 8 km south and then 6 km west. How far is he from the starting point?', '10 km', ['14 km', '2 km', '48 km'], '√(8² + 6²) = √100 = 10 km.', { type: 'lightning', time: 20 }),

  // ============ Blood relations ============
  teach('br-explain', 'r-blood', 'explain', 'br.decode', 'Blood relations: decode one link at a time', 'A is the mother of B. B is the brother of C. A is C’s…?',
    'Convert each statement to a simple link, then chain them. Siblings share parents; your mother’s only son is you (if you are male) or your brother.',
    ['br-q1', 'br-q2', 'br-q3'], 'Chain relationship statements correctly.', { example: 'B and C are siblings, so A (mother of B) is also C’s mother.' }),
  q('br-q1', 'r-blood', 'br.decode', 'A is the mother of B. B is the brother of C. How is A related to C?', 'Mother', ['Aunt', 'Sister', 'Grandmother'], 'B and C are siblings, so A is the mother of both.', P('R7')),
  q('br-q2', 'r-blood', 'br.decode', 'A man says, “The woman in the photograph is the daughter of my mother’s only son.” If the man has no brother, who is the woman?', 'His daughter', ['His sister', 'His niece', 'His mother'], 'His mother’s only son is the man himself, so she is his daughter.', { pack: 'R15', diff: 2 }),
  q('br-q3', 'r-blood', 'br.decode', 'Pointing to a man, a woman says, “He is the son of my mother’s only brother.” How is the man related to the woman?', 'Cousin', ['Brother', 'Uncle', 'Nephew'], 'Her mother’s brother is her maternal uncle; his son is her cousin.', { diff: 2 }),

  // ============ Ranking ============
  teach('rank-formula', 'r-ranking', 'formula', 'rank.total', 'Ranking: one formula', 'Total = Rank from top + Rank from bottom − 1',
    'The person is counted in both ranks, so subtract 1. Same formula works for left/right positions in a row.',
    ['rank-q1', 'rank-q2', 'rank-q3'], 'Find total or the other-side position.', { formula: 'Total = (rank from one end) + (rank from other end) − 1', example: '18th from top in 40 → 40 − 18 + 1 = 23rd from bottom.' }),
  q('rank-q1', 'r-ranking', 'rank.total', 'A candidate is 18th from the top in a group of 40. What is the candidate’s rank from the bottom?', '23rd', ['22nd', '21st', '24th'], '40 − 18 + 1 = 23.', P('R8')),
  q('rank-q2', 'r-ranking', 'rank.total', 'Rahul is 12th from the top and 20th from the bottom in a class. How many students are there?', '31', ['32', '30', '33'], '12 + 20 − 1 = 31.', { type: 'lightning', time: 15 }),
  q('rank-q3', 'r-ranking', 'rank.total', 'In a row, A is 7th from the left and 12th from the right. How many people are in the row?', '18', ['19', '20', '17'], '7 + 12 − 1 = 18.'),

  // ============ Mathematical operations ============
  teach('mo-explain', 'r-mathops', 'explain', 'mo.swap', 'Symbol swaps: substitute first, then BODMAS', 'If + means × and × means +, evaluate 8 + 3 × 2.',
    'Rewrite the expression with the true operators before calculating. Then apply BODMAS to the rewritten expression, not the printed one.',
    ['mo-q1', 'mo-q2'], 'Substitute the new meanings, then evaluate.', { example: '8 + 3 × 2 → 8 × 3 + 2 = 24 + 2 = 26.' }),
  q('mo-q1', 'r-mathops', 'mo.swap', 'If + means × and × means +, evaluate 8 + 3 × 2.', '26', ['22', '30', '14'], 'Replace the symbols: 8 × 3 + 2 = 24 + 2 = 26.', P('R22')),
  q('mo-q2', 'r-mathops', 'mo.swap', 'If + means −, − means ×, × means ÷ and ÷ means +, find 12 × 4 + 6 − 2.', '−9', ['9', '15', '−15'], 'Rewrite: 12 ÷ 4 − 6 × 2 = 3 − 12 = −9.', { diff: 3 }),

  // ============ Alphabet tests ============
  teach('alpha-fact', 'r-alphabet', 'fact', 'alpha.position', 'Alphabet positions', 'A=1 … M=13, N=14 … Z=26. Position from the right = 27 − position from the left.',
    'Letters at 5, 10, 15, 20, 25 are E, J, O, T, Y. Mirror pairs (A–Z, B–Y, … M–N) always add to 27.',
    ['alpha-q1', 'alpha-q2', 'alpha-q3'], 'Convert between positions and letters.', { mnemonic: 'EJOTY = 5, 10, 15, 20, 25.', example: 'P is 16th from the left, so 27 − 16 = 11th from the right.' }),
  q('alpha-q1', 'r-alphabet', 'alpha.position', 'What is the position of M in the English alphabet?', '13', ['12', '14', '15'], 'A = 1, B = 2, …, M = 13.', P('R14')),
  q('alpha-q2', 'r-alphabet', 'alpha.position', 'Which letter is the 5th to the right of F in the alphabet?', 'K', ['J', 'L', 'I'], 'F = 6; 6 + 5 = 11 = K.', { type: 'lightning', time: 12 }),
  q('alpha-q3', 'r-alphabet', 'alpha.position', 'What is the position of P from the right end of the alphabet?', '11th', ['10th', '12th', '16th'], 'P is 16th from the left. 27 − 16 = 11th from the right.', { notes: [undefined, undefined, '16th is the position from the LEFT.'] }),

  // ============ Statement & conclusion ============
  teach('sc-explain', 'r-statement', 'explain', 'sc.follows', 'Statement and conclusion: use only what is given', 'Does a conclusion need outside knowledge? Then it does not follow.',
    'Accept a conclusion only if the statements force it. “Some are X” does not mean “some are not X”. Ignore what you personally know.',
    ['sc-q1', 'sc-q2'], 'Judge whether a conclusion follows from the statement alone.', { mistake: 'Importing real-world knowledge.' }),
  q('sc-q1', 'r-statement', 'sc.follows', 'Statement: Some trains are late.\nConclusions: (I) All trains are late. (II) Some trains are not late.', 'Neither follows', ['Only I follows', 'Only II follows', 'Both follow'], '“Some are late” does not say all are late, and it does not say any are on time either.', { variant: 'statements', statements: ['Some trains are late.'] }),
  q('sc-q2', 'r-statement', 'sc.follows', 'Statements: All doctors are graduates. Meena is a doctor.\nConclusion: Meena is a graduate.', 'Follows', ['Does not follow', 'Cannot be determined', 'Only possible'], 'Meena belongs to the group “doctors”, which lies inside “graduates”.', { variant: 'statements', statements: ['All doctors are graduates.', 'Meena is a doctor.'] }),

  // ============ Calendar & clock ============
  teach('cal-explain', 'r-calendar', 'explain', 'cal.odd', 'Calendar: count odd days', 'Odd days = extra days beyond whole weeks (days ÷ 7, take the remainder).',
    'Days in the month ÷ 7 leaves the odd days: 31 → 3, 30 → 2, February → 1 (29 days, leap) or 0 (28). A year divisible by 4 is a leap year, but century years must be divisible by 400.',
    ['cal-q1', 'cal-q2', 'cal-q3'], 'Move across dates using odd days.', { example: '1 Jan 2024 Monday: +3 (Jan) +1 (Feb 2024) → Friday on 1 Mar.', mnemonic: '2000, 2024 leap • 1900, 2100 not leap.' }),
  q('cal-q1', 'r-calendar', 'cal.odd', 'If 1 January 2024 was Monday, what day was 1 March 2024?', 'Friday', ['Thursday', 'Saturday', 'Wednesday'], 'January has 31 days (+3 odd days) and February 2024 has 29 days (+1): Monday + 4 = Friday.', P('R20'), ),
  q('cal-q2', 'r-calendar', 'cal.odd', 'If today is Wednesday, what day will it be after 10 days?', 'Saturday', ['Friday', 'Sunday', 'Thursday'], '10 ÷ 7 leaves 3 odd days. Wednesday + 3 = Saturday.', { type: 'lightning', time: 15 }),
  q('cal-q3', 'r-calendar', 'cal.odd', 'Which of these years is a leap year?', '2024', ['1900', '2100', '2022'], '2024 is divisible by 4. 1900 and 2100 are century years not divisible by 400.', { type: 'recall' }),
  teach('clock-formula', 'r-clock', 'formula', 'clock.angle', 'Angle between clock hands', 'Angle = |30 × H − 5.5 × M|',
    'The hour hand moves 0.5° per minute and the minute hand 6° per minute, so they separate by 5.5° per minute. If the answer exceeds 180°, subtract it from 360°.',
    ['clock-q1', 'clock-q2'], 'Compute the angle between the hands.', { formula: 'θ = |30H − (11/2)M|', example: '4:30 → |120 − 165| = 45°.' }),
  q('clock-q1', 'r-clock', 'clock.angle', 'What is the angle between the hands of a clock at 3:00?', '90°', ['60°', '120°', '75°'], '|30 × 3 − 0| = 90°.', { type: 'lightning', time: 12 }),
  q('clock-q2', 'r-clock', 'clock.angle', 'What is the angle between the hands of a clock at 4:30?', '45°', ['30°', '60°', '75°'], '|30 × 4 − 5.5 × 30| = |120 − 165| = 45°.', { diff: 2 }),

  // ============ Seating & floors ============
  teach('seat-explain', 'r-seating', 'explain', 'seat.linear', 'Seating puzzles: draw slots, fill the sure facts first', 'Place the definite clues (ends, “immediately left”) before the relative ones.',
    'Draw numbered slots. Fix absolute positions first (extreme right, second from left). Then lock pairs (“immediately to the left of” makes a block). Use “between” last.',
    ['seat-q1', 'seat-q2'], 'Solve a short linear arrangement.', { example: 'A second from left, C at the right end, D just left of C → _ A _ _ D C.' }),
  q('seat-q1', 'r-seating', 'seat.linear', 'Six people A, B, C, D, E and F sit in a row. A is second from the left. C is at the extreme right. D sits immediately to the left of C. E sits between B and D. Find the order from left to right.', 'F, A, B, E, D, C', ['F, A, E, B, D, C', 'B, A, F, E, D, C', 'A, F, B, E, D, C'], 'Slots: _ A _ _ D C. E is between B and D, so B, E, D take slots 3, 4, 5, and F takes slot 1.', { pack: 'R13', diff: 2 }),
  q('seat-q2', 'r-seating', 'seat.linear', 'Five friends P, Q, R, S and T sit in a row facing north. P is at the left end and T at the right end. Q sits next to P. S sits to the right of R. Who is in the middle?', 'R', ['Q', 'S', 'T'], 'P Q _ _ T, with R and S in the middle slots. S is to the right of R, so P Q R S T. The middle (3rd) is R.', { diff: 2 }),
  teach('floor-explain', 'r-floor', 'explain', 'floor.puzzle', 'Floor puzzles are a vertical row', 'Treat floors like a column: top, bottom and “immediately above” work like left/right.',
    'Draw floors 1–5 from the bottom. Place the sure floors, then use “above/below” clues. Check that nobody shares a floor.',
    ['floor-q1'], 'Solve a floor-allocation puzzle.', { example: 'B on 3rd, D immediately above → D on 4th.' }),
  q('floor-q1', 'r-floor', 'floor.puzzle', 'Five people live on five floors numbered 1 (lowest) to 5. B lives on the 3rd floor. D lives immediately above B. A lives below B but not on the 1st floor. C lives on the 1st floor. On which floor does E live?', '5th', ['2nd', '4th', '3rd'], 'D = 4th. A is below B and not 1st, so A = 2nd. C = 1st. The only floor left is the 5th for E.', { diff: 2 }),
  order('cal-order', 'r-calendar', 'cal.odd', 'Put the steps to find the weekday of 1 March 2024 (given 1 Jan 2024 = Monday) in order.', ['Count days in January: 31', 'Convert to odd days: 31 ÷ 7 leaves 3', 'Add February 2024 (leap): 29 days → 1 odd day', 'Add 4 odd days to Monday → Friday'], 'Convert days to odd days month by month, add them, then count forward from the known weekday.'),
]
