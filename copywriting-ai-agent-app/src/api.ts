import type {
  BaseResponse,
  FinalPostResult,
  ImproveProjectPayload,
  LoginPayload,
  RegisterPayload,
  UserRequirement,
  UserVO,
} from './types'

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL ?? '/api'

class ApiError extends Error {
  code?: number

  constructor(message: string, code?: number) {
    super(message)
    this.name = 'ApiError'
    this.code = code
  }
}

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(`${API_BASE_URL}${path}`, {
    credentials: 'include',
    headers: {
      'Content-Type': 'application/json',
      ...(init?.headers ?? {}),
    },
    ...init,
  })

  const json = (await response.json().catch(() => null)) as BaseResponse<T> | null

  if (!response.ok) {
    throw new ApiError(json?.message || 'Request failed', json?.code)
  }

  if (!json) {
    throw new ApiError('Empty response from server')
  }

  if (json.code !== 0) {
    throw new ApiError(json.message || 'Business request failed', json.code)
  }

  return json.data
}

export const api = {
  getLoginUser: () => request<UserVO>('/user/get/login', { method: 'GET' }),
  login: (payload: LoginPayload) =>
    request<UserVO>('/user/login', {
      method: 'POST',
      body: JSON.stringify(payload),
    }),
  register: (payload: RegisterPayload) =>
    request<number>('/user/register', {
      method: 'POST',
      body: JSON.stringify(payload),
    }),
  logout: () =>
    request<number>('/user/logout', {
      method: 'POST',
    }),
  createProject: (payload: UserRequirement) =>
    request<FinalPostResult>('/contentProject/create', {
      method: 'POST',
      body: JSON.stringify(payload),
    }),
  improveProject: (payload: ImproveProjectPayload) =>
    request<FinalPostResult>('/contentProject/improve', {
      method: 'POST',
      body: JSON.stringify(payload),
    }),
  health: async () => {
    const response = await fetch(`${API_BASE_URL}/health/`, {
      credentials: 'include',
    })
    return response.ok
  },
}

export { ApiError }
