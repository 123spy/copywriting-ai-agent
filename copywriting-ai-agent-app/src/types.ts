export type BaseResponse<T> = {
  code: number
  data: T
  message: string
}

export type UserVO = {
  id: number
  userName?: string
  userAccount: string
  userPhone?: string
  avatar?: string
  userProfile?: string
  userRole?: string
  status?: number
  createTime?: string
  updateTime?: string
}

export type UserRequirement = {
  platform: string
  topic: string
  audience: string
  tone: string
  productInfo: string
  requirement: string
}

export type ImproveProjectPayload = {
  projectId: number
  resultId?: number
  sessionId?: string
  target?: 'title' | 'body' | 'cta' | 'visual' | 'all'
  instruction: string
}

export type RequirementParseResult = {
  platform?: string
  topic?: string
  targetAudience?: string
  tone?: string
  sellingPoints?: string[]
  contentGoal?: string
  constraints?: string
}

export type ContentPlanResult = {
  contentAngle?: string
  hookStrategy?: string
  corePoints?: string[]
  structureAdvice?: string
  ctaStrategy?: string
  visualStyle?: string
}

export type CopywritingResult = {
  title?: string
  openingHook?: string
  body?: string
  cta?: string
}

export type VisualPromptResult = {
  style?: string
  scene?: string
  composition?: string
  imagePrompt?: string
}

export type ReviewResult = {
  pass?: boolean
  titleScore?: number
  bodyScore?: number
  imagePromptScore?: number
  overallScore?: number
  feedback?: string
  rewriteTitle?: boolean
  rewriteCta?: boolean
  rewriteImagePrompt?: boolean
  titleFeedback?: string
  ctaFeedback?: string
  imagePromptFeedback?: string
}

export type FinalPostResult = {
  requirementParseResult?: RequirementParseResult
  contentPlanResult?: ContentPlanResult
  copywritingResult?: CopywritingResult
  visualPromptResult?: VisualPromptResult
  imageUrl?: string
  reviewResult?: ReviewResult
}

export type LoginPayload = {
  userAccount: string
  userPassword: string
}

export type RegisterPayload = {
  userName?: string
  userAccount: string
  userPassword: string
}
