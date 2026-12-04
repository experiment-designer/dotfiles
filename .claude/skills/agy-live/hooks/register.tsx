import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Run, View } from '../types'

// ~/.local/bin/gemini-task keeps one <pid>.log per running delegate in
// $XDG_RUNTIME_DIR/agy-task and removes it when the run ends. Its first line is
// `start epoch <tab> model <tab> prompt`; every later line is one step.
const ROWS = 8
const SPIN = ['◐', '◓', '◑', '◒']
const GEMINI = ['#4796E3', '#9177C7', '#D96570']
const CLAUDE = ['#D97757', '#E9A178', '#F5D0A9']
const idle: View = { now: 0, runs: [] }
const view = atom({ plugin: 'agy-live', key: 'view' } as const, idle)

const parse = (text: string): Run[] => {
  const [head = '', ...steps] = text.trimEnd().split('\n')
  const [startedAt, model, prompt = ''] = head.split('\t')

  return model === undefined
    ? []
    : [{ startedAt: Number(startedAt), model, prompt, steps }]
}

const clock = (seconds: number): string =>
  `${Math.floor(seconds / 60)}:${String(Math.floor(seconds % 60)).padStart(2, '0')}`

/** The color `at` (0 to 1) along the stops, as hex. */
const mix = (stops: string[], at: number): string => {
  const spot = Math.min(Math.max(at, 0), 1) * (stops.length - 1)
  const index = Math.min(Math.floor(spot), stops.length - 2)
  const from = stops[index] ?? '#ffffff'
  const to = stops[index + 1] ?? from
  const channel = (hex: string, n: number) => parseInt(hex.slice(1 + 2 * n, 3 + 2 * n), 16)

  return `#${[0, 1, 2]
    .map(n => Math.round(channel(from, n) + (channel(to, n) - channel(from, n)) * (spot - index)))
    .map(value => value.toString(16).padStart(2, '0'))
    .join('')}`
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    const dir = `${(await $.env.get('XDG_RUNTIME_DIR')) ?? '/tmp'}/agy-task`
    let isDrawn = false

    // ponytail: rereads every log whole each second; read by range if they grow past ~1 MB.
    $.clock.every(1000, async () => {
      const files = await $.fs.list(dir).catch(() => [])
      const found = await Promise.all(
        files
          .filter(file => file.name.endsWith('.log'))
          .map(file => $.fs.read(`${dir}/${file.name}`).then(parse, () => [])),
      )
      const runs = found.flat().sort((a, b) => a.startedAt - b.startedAt)

      // Each write redraws the band, so a quiet session writes nothing.
      if (runs.length > 0 || isDrawn) {
        isDrawn = runs.length > 0
        const now = await $.clock.now()
        await update($, view, () => ({ now, runs }))
      }
    })

    return next(e)
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const { now, runs } = await read($, view)

    if (e.props.hasSurvey || runs.length === 0) {
      return next(e)
    }

    const { Box, Text } = $.ui.resolve(e)
    const beat = Math.floor(now / 1000)
    const room = Math.max(1, Math.floor(Math.min(ROWS, e.props.maxRows) / runs.length) - 1)

    return (
      <Box flexDirection="column">
        {runs.flatMap(run => {
          const stops = run.model.startsWith('Claude') ? CLAUDE : GEMINI
          const steps = run.steps.slice(-room)
          const tools = run.steps.filter(step => /^\[[\d:]+\] > /.test(step)).length
          const bar = (row: number) => (
            <Text color={mix(stops, row / Math.max(1, steps.length))}>▎</Text>
          )
          // The title's gradient slides one step a second, there and back.
          const letters = [...`${SPIN[beat % SPIN.length]} ${run.model}`].map((letter, index, all) => {
            const turn = (index / all.length + beat * 0.12) % 1

            return (
              <Text bold color={mix(stops, 1 - Math.abs(2 * turn - 1))}>
                {letter}
              </Text>
            )
          })

          return [
            <Box flexDirection="row">
              <Box flexShrink={0}>
                {bar(0)}
                {letters}
                <Text color="subtle">
                  {`  ${clock(beat - run.startedAt)} · ${tools} tool${tools === 1 ? '' : 's'}  `}
                </Text>
              </Box>
              <Text dimColor italic wrap="truncate-end">
                {run.prompt}
              </Text>
            </Box>,
            ...steps.map((step, index) => {
              const [, stamp = '', tool, rest = step] =
                /^\[([\d:]+)\] (?:> (\S+) ?)?(.*)$/.exec(step) ?? []
              const isLatest = index === steps.length - 1

              return (
                <Box flexDirection="row">
                  <Box flexShrink={0}>
                    {bar(index + 1)}
                    <Text color="subtle">{` ${stamp.padStart(5)}  `}</Text>
                    {tool !== undefined && (
                      <Text color={mix(stops, 0.5)} bold={isLatest}>{`▸ ${tool} `}</Text>
                    )}
                  </Box>
                  <Text dimColor={!isLatest} wrap="truncate-end">
                    {rest}
                  </Text>
                </Box>
              )
            }),
          ]
        })}
      </Box>
    )
  })
}
