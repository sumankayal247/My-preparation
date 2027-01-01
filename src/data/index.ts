import { buildContent } from '../engine/content'
import { MATHS } from './maths'
import { REASONING } from './reasoning'
import { GA } from './ga'
import { MATHS2 } from './maths2'
import { REASONING2 } from './reasoning2'
import { GA2 } from './ga2'
import { CAREER } from './career'
import { CAREER_VARIATIONS } from './career-variations'
import { TOPICS } from './taxonomy'

export const CARDS = [...MATHS, ...REASONING, ...GA, ...MATHS2, ...REASONING2, ...GA2, ...CAREER, ...CAREER_VARIATIONS]
export const content = buildContent(CARDS, TOPICS)
