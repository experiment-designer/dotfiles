/** One running delegate, as gemini-task logs it. */
export type Run = {
  /** Seconds since the epoch. */
  startedAt: number
  model: string
  prompt: string
  /** `[m:ss] text` or `[m:ss] > tool arguments`, oldest first. */
  steps: string[]
}

export type View = { now: number; runs: Run[] }

declare module 'claude-code' {
  interface PluginState {
    'agy-live': { view: View }
  }
}
