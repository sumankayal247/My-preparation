import { buildContent } from '../engine/content'
import { MATHS } from './maths'
import { REASONING } from './reasoning'
import { GA } from './ga'
import { TOPICS } from './taxonomy'

export const CARDS = [...MATHS, ...REASONING, ...GA]
export const content = buildContent(CARDS, TOPICS)
