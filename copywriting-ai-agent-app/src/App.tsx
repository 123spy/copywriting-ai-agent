import { startTransition, useEffect, useMemo, useState } from 'react'
import './index.css'
import { ApiError, api } from './api'
import type {
  CopywritingResult,
  FinalPostResult,
  LoginPayload,
  RegisterPayload,
  UserRequirement,
  UserVO,
} from './types'

type AuthMode = 'login' | 'register'

const initialRequirement: UserRequirement = {
  platform: '小红书',
  topic: '高性能手机的真实体验种草',
  audience: '18-35 岁，关注效率、审美和数码体验的人群',
  tone: '真实分享，克制但有记忆点',
  productInfo:
    '高性能芯片、长续航、旗舰散热、金属中框、细腻系统动效，适合通勤、拍摄、剪辑和多任务使用。',
  requirement:
    '不要硬广。写成真实体验帖，要有生活切片、材质质感、镜头感和互动感。封面图需要体现科技生活方式。',
}

const platformOptions = ['小红书', '抖音图文', '公众号']

const quickPrompts = [
  '不要参数堆砌，写进真实生活场景',
  '标题要自然，不要焦虑营销',
  '封面图要像真实博主拍摄',
]

function getInitials(user?: UserVO | null) {
  const source = user?.userName || user?.userAccount || 'AI'
  return source.slice(0, 2).toUpperCase()
}

function safeList(list?: string[]) {
  return list && list.length ? list : ['生成后展示']
}

function scoreWidth(score?: number) {
  return `${Math.max(3, Math.min(100, (score ?? 0) * 10))}%`
}

function scoreText(score?: number) {
  return score == null ? '--' : score.toFixed(1)
}

function renderParagraphs(copywritingResult?: CopywritingResult) {
  const body = copywritingResult?.body?.trim()

  if (!body) {
    return <p className="placeholder">生成后，这里会显示完整正文。</p>
  }

  return body
    .split(/\n{2,}/)
    .map((paragraph) => paragraph.trim())
    .filter(Boolean)
    .map((paragraph, index) => (
      <p key={`${paragraph.slice(0, 12)}-${index}`} className="copy-paragraph">
        {paragraph}
      </p>
    ))
}

function App() {
  const [path, setPath] = useState(() => window.location.pathname)
  const [currentUser, setCurrentUser] = useState<UserVO | null>(null)
  const [loginForm, setLoginForm] = useState<LoginPayload>({
    userAccount: '',
    userPassword: '',
  })
  const [registerForm, setRegisterForm] = useState<RegisterPayload>({
    userName: '',
    userAccount: '',
    userPassword: '',
  })
  const [requirementForm, setRequirementForm] = useState<UserRequirement>(initialRequirement)
  const [result, setResult] = useState<FinalPostResult | null>(null)
  const [authPending, setAuthPending] = useState(false)
  const [generatePending, setGeneratePending] = useState(false)
  const [authMessage, setAuthMessage] = useState('')
  const [workspaceMessage, setWorkspaceMessage] = useState('登录后即可生成内容。')

  useEffect(() => {
    const syncPath = () => setPath(window.location.pathname)
    window.addEventListener('popstate', syncPath)
    return () => window.removeEventListener('popstate', syncPath)
  }, [])

  useEffect(() => {
    let mounted = true

    const bootstrap = async () => {
      const user = await api.getLoginUser().catch(() => null)
      if (mounted && user) {
        setCurrentUser(user)
        setWorkspaceMessage('已登录，可以开始生成内容。')
      }
    }

    void bootstrap()

    return () => {
      mounted = false
    }
  }, [])

  const reviewResult = result?.reviewResult
  const requirementParseResult = result?.requirementParseResult
  const contentPlanResult = result?.contentPlanResult
  const copywritingResult = result?.copywritingResult
  const visualPromptResult = result?.visualPromptResult
  const isAuthPage = path === '/login' || path === '/register'

  const scoreCards = useMemo(
    () => [
      { label: '标题', value: reviewResult?.titleScore },
      { label: '正文', value: reviewResult?.bodyScore },
      { label: '视觉', value: reviewResult?.imagePromptScore },
      { label: '整体', value: reviewResult?.overallScore },
    ],
    [reviewResult],
  )

  const navigateTo = (nextPath: string) => {
    window.history.pushState(null, '', nextPath)
    setPath(nextPath)
  }

  const goAuth = (mode: AuthMode) => {
    navigateTo(mode === 'login' ? '/login' : '/register')
  }

  const handleLogin = async () => {
    setAuthPending(true)
    setAuthMessage('')

    try {
      const user = await api.login(loginForm)
      setCurrentUser(user)
      setWorkspaceMessage('已登录，可以开始生成内容。')
      navigateTo('/')
    } catch (error) {
      setAuthMessage(error instanceof ApiError ? error.message : '登录失败，请稍后再试。')
    } finally {
      setAuthPending(false)
    }
  }

  const handleRegister = async () => {
    setAuthPending(true)
    setAuthMessage('')

    try {
      await api.register(registerForm)
      const user = await api.login({
        userAccount: registerForm.userAccount,
        userPassword: registerForm.userPassword,
      })
      setCurrentUser(user)
      setWorkspaceMessage('已登录，可以开始生成内容。')
      navigateTo('/')
    } catch (error) {
      setAuthMessage(error instanceof ApiError ? error.message : '注册失败，请稍后再试。')
    } finally {
      setAuthPending(false)
    }
  }

  const handleGenerate = async () => {
    if (!currentUser) {
      navigateTo('/login')
      return
    }

    setGeneratePending(true)
    setWorkspaceMessage('正在生成内容，请稍候。')

    try {
      const generated = await api.createProject(requirementForm)
      startTransition(() => {
        setResult(generated)
        setWorkspaceMessage('生成完成，结果已更新。')
      })
    } catch (error) {
      setWorkspaceMessage(error instanceof ApiError ? error.message : '生成失败，请检查后端服务状态。')
    } finally {
      setGeneratePending(false)
    }
  }

  const handleLogout = async () => {
    try {
      await api.logout()
    } catch {
      // Clear local state even if the server session is already gone.
    }

    setCurrentUser(null)
    setResult(null)
    setAuthMessage('')
    setWorkspaceMessage('登录后即可生成内容。')
  }

  const applyQuickPrompt = (prompt: string) => {
    setRequirementForm((current) => ({
      ...current,
      requirement: `${current.requirement.trim()}\n${prompt}`.trim(),
    }))
  }

  if (isAuthPage) {
    const mode: AuthMode = path === '/register' ? 'register' : 'login'

    return (
      <main className="auth-page">
        <button className="back-home" onClick={() => navigateTo('/')}>
          返回首页
        </button>

        <section className="auth-shell">
          <div className="auth-copy">
            <a
              className="brand auth-brand"
              href="/"
              onClick={(event) => {
                event.preventDefault()
                navigateTo('/')
              }}
            >
              <span>CA</span>
              Copywriting AI Agent
            </a>
            <h1>{mode === 'login' ? '登录账号' : '注册账号'}</h1>
            <p>登录后可以提交内容生成任务，并查看生成结果。</p>
          </div>

          <section className="auth-panel">
            <div className="section-heading">
              <p className="eyebrow">Account</p>
              <h2>{mode === 'login' ? '登录' : '注册'}</h2>
            </div>

            <div className="tabs">
              <button className={mode === 'login' ? 'active' : ''} onClick={() => goAuth('login')}>
                登录
              </button>
              <button className={mode === 'register' ? 'active' : ''} onClick={() => goAuth('register')}>
                注册
              </button>
            </div>

            <div className="auth-fields">
              {mode === 'register' && (
                <label className="field">
                  <span>昵称</span>
                  <input
                    value={registerForm.userName}
                    onChange={(event) =>
                      setRegisterForm((current) => ({
                        ...current,
                        userName: event.target.value,
                      }))
                    }
                    placeholder="可选"
                  />
                </label>
              )}
              <label className="field">
                <span>账号</span>
                <input
                  value={mode === 'login' ? loginForm.userAccount : registerForm.userAccount}
                  onChange={(event) =>
                    mode === 'login'
                      ? setLoginForm((current) => ({ ...current, userAccount: event.target.value }))
                      : setRegisterForm((current) => ({ ...current, userAccount: event.target.value }))
                  }
                  placeholder="userAccount"
                />
              </label>
              <label className="field">
                <span>密码</span>
                <input
                  type="password"
                  value={mode === 'login' ? loginForm.userPassword : registerForm.userPassword}
                  onChange={(event) =>
                    mode === 'login'
                      ? setLoginForm((current) => ({ ...current, userPassword: event.target.value }))
                      : setRegisterForm((current) => ({ ...current, userPassword: event.target.value }))
                  }
                  placeholder="请输入密码"
                />
              </label>
            </div>

            <button className="button full" onClick={mode === 'login' ? handleLogin : handleRegister} disabled={authPending}>
              {authPending ? '处理中...' : mode === 'login' ? '登录' : '注册并登录'}
            </button>
            {authMessage && <p className="error">{authMessage}</p>}
          </section>
        </section>
      </main>
    )
  }

  return (
    <main className="site">
      <header className="nav">
        <a className="brand" href="#generator">
          <span>CA</span>
          Copywriting AI Agent
        </a>

        <nav className="nav-links">
          <a href="#generator">生成器</a>
          <a href="#result">结果</a>
        </nav>

        <div className="nav-actions">
          {currentUser ? (
            <div className="user-pill">
              <span>{getInitials(currentUser)}</span>
              <strong>{currentUser.userName || currentUser.userAccount}</strong>
              <button onClick={handleLogout}>退出</button>
            </div>
          ) : (
            <button className="nav-cta" onClick={() => goAuth('login')}>
              登录
            </button>
          )}
        </div>
      </header>

      <section className="generator-section" id="generator">
        <div className="generator-card">
          <div className="generator-title">
            <h1>新建内容</h1>
            <p>填写产品和发布需求，生成一篇可编辑的内容草稿。</p>
          </div>

          <div className="platform-tabs">
            {platformOptions.map((platform) => (
              <button
                key={platform}
                className={requirementForm.platform === platform ? 'active' : ''}
                onClick={() => setRequirementForm((current) => ({ ...current, platform }))}
              >
                {platform}
              </button>
            ))}
          </div>

          <div className="form-grid">
            <label className="field">
              <span>主题</span>
              <input
                value={requirementForm.topic}
                onChange={(event) =>
                  setRequirementForm((current) => ({
                    ...current,
                    topic: event.target.value,
                  }))
                }
              />
            </label>
            <label className="field">
              <span>目标人群</span>
              <input
                value={requirementForm.audience}
                onChange={(event) =>
                  setRequirementForm((current) => ({
                    ...current,
                    audience: event.target.value,
                  }))
                }
              />
            </label>
            <label className="field wide">
              <span>语气风格</span>
              <input
                value={requirementForm.tone}
                onChange={(event) =>
                  setRequirementForm((current) => ({
                    ...current,
                    tone: event.target.value,
                  }))
                }
              />
            </label>
            <label className="field wide">
              <span>产品信息</span>
              <textarea
                rows={5}
                value={requirementForm.productInfo}
                onChange={(event) =>
                  setRequirementForm((current) => ({
                    ...current,
                    productInfo: event.target.value,
                  }))
                }
              />
            </label>
            <label className="field wide">
              <span>补充要求</span>
              <textarea
                rows={5}
                value={requirementForm.requirement}
                onChange={(event) =>
                  setRequirementForm((current) => ({
                    ...current,
                    requirement: event.target.value,
                  }))
                }
              />
            </label>
          </div>

          <div className="quick-row">
            {quickPrompts.map((prompt) => (
              <button key={prompt} onClick={() => applyQuickPrompt(prompt)}>
                {prompt}
              </button>
            ))}
          </div>

          <div className="submit-row">
            <p>{workspaceMessage}</p>
            <button className="button" onClick={handleGenerate} disabled={generatePending}>
              {generatePending ? '生成中...' : currentUser ? '生成文案' : '登录后生成'}
            </button>
          </div>
        </div>
      </section>

      <section className="result-section" id="result">
        <div className="result-layout">
          <article className="result-card">
            <div className="result-meta">
              <span>{requirementForm.platform}</span>
              <span>{result ? '已生成' : '预览'}</span>
            </div>
            <h2>{copywritingResult?.title || '生成后的标题会显示在这里'}</h2>
            <p className="hook">{copywritingResult?.openingHook || '开头钩子会在生成后显示。'}</p>
            <div className="copy-body">{renderParagraphs(copywritingResult)}</div>
            <div className="cta-box">
              <span>CTA</span>
              <p>{copywritingResult?.cta || '结尾引导语会显示在这里。'}</p>
            </div>
          </article>

          <aside className="review-card">
            <div className="generated-image-card">
              <div className="generated-image-head">
                <span>生成图片</span>
                {result?.imageUrl && (
                  <a href={result.imageUrl} target="_blank" rel="noreferrer">
                    打开原图
                  </a>
                )}
              </div>
              {result?.imageUrl ? (
                <img src={result.imageUrl} alt={copywritingResult?.title || '生成图片'} />
              ) : (
                <div className="image-placeholder">生成后显示图片</div>
              )}
            </div>

            <div className="section-heading">
              <p className="eyebrow">Review</p>
              <h2>审核评分</h2>
            </div>

            <div className="score-list">
              {scoreCards.map((card) => (
                <div className="score-item" key={card.label}>
                  <div>
                    <span>{card.label}</span>
                    <strong>{scoreText(card.value)}</strong>
                  </div>
                  <div className="score-bar">
                    <span style={{ width: scoreWidth(card.value) }} />
                  </div>
                </div>
              ))}
            </div>

            <p className="review-text">{reviewResult?.feedback || '生成完成后，这里会展示审核反馈。'}</p>
          </aside>
        </div>
      </section>

      <section className="insights">
        <div>
          <h2>策略信息</h2>
          <p>生成后会展示解析出的卖点、内容角度、结构建议和视觉方案。</p>
        </div>
        <div className="insight-grid">
          <article>
            <span>卖点</span>
            <ul>
              {safeList(requirementParseResult?.sellingPoints).map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          </article>
          <article>
            <span>内容角度</span>
            <p>{contentPlanResult?.contentAngle || '生成后展示。'}</p>
          </article>
          <article>
            <span>结构建议</span>
            <p>{contentPlanResult?.structureAdvice || '生成后展示。'}</p>
          </article>
          <article>
            <span>视觉提示词</span>
            <p>{visualPromptResult?.imagePrompt || visualPromptResult?.scene || '生成后展示。'}</p>
            {result?.imageUrl && (
              <a href={result.imageUrl} target="_blank" rel="noreferrer">
                打开生成图片
              </a>
            )}
          </article>
        </div>
      </section>
    </main>
  )
}

export default App
