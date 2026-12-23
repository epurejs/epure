import { existsSync, mkdirSync, readdirSync, readFileSync, unlinkSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const casesDir = join(import.meta.dirname, 'cases')
const known = /^case-\d+$/
const number = (name) => Number(name.match(/\d+/)[0])
const fileOf = (name) => join(casesDir, `${name}.json`)
const read = (name) => ({ name, ...JSON.parse(readFileSync(fileOf(name), 'utf8')) })

const names = () =>
  readdirSync(casesDir)
    .filter((file) => file.endsWith('.json'))
    .map((file) => file.slice(0, -5))
    .filter((name) => known.test(name))
    .sort((a, b) => number(a) - number(b))

/** What the list of the phone shows of a case, without its events. */
const summary = ({ name, title, screen, events }) => ({
  name,
  title,
  screen,
  ms: events.at(-1)?.t ?? 0,
  pointers: [...new Set(events.filter((event) => event.kind === 'down').map((event) => event.pointer))],
})

const bodyOf = (request) =>
  new Promise((done, fails) => {
    let body = ''
    request.on('data', (chunk) => (body += chunk))
    request.on('end', () => done(body))
    request.on('error', fails)
  })

/** The recorded cases, the test data of the ink and the brushes, kept in git:
 * - GET gives them all, `?list` their summaries, `?name=case-3` one;
 * - POST writes a new one as cases/case-<n>.json;
 * - PUT `?name=` sets its title, and DELETE `?name=` deletes it. */
export const cases = {
  name: 'pen-cases',
  configureServer(server) {
    server.middlewares.use('/__cases', async (request, response) => {
      const answers = (value, status = 200) => {
        response.statusCode = status
        response.setHeader('content-type', 'application/json')
        response.end(JSON.stringify(value))
      }
      try {
        mkdirSync(casesDir, { recursive: true })
        const query = new URL(request.url, 'http://localhost').searchParams
        const name = query.get('name')
        if (name !== null && !(known.test(name) && existsSync(fileOf(name)))) return answers({ error: 'no such case' }, 404)
        switch (request.method) {
          case 'GET':
            if (name) return answers(read(name))
            return answers(query.has('list') ? names().map(read).map(summary) : names().map(read))
          case 'POST': {
            const given = JSON.parse(await bodyOf(request))
            if (!Array.isArray(given?.events)) return answers({ error: 'a case needs events' }, 400)
            const next = names().reduce((most, one) => Math.max(most, number(one)), 0) + 1
            writeFileSync(fileOf(`case-${next}`), JSON.stringify(given))
            return answers({ name: `case-${next}` })
          }
          case 'PUT': {
            if (!name) return answers({ error: 'which case?' }, 400)
            const title = String(JSON.parse(await bodyOf(request)).title ?? '').trim().slice(0, 80)
            const { name: _, title: __, ...rest } = read(name)
            writeFileSync(fileOf(name), JSON.stringify({ ...(title ? { title } : {}), ...rest }))
            return answers({ name })
          }
          case 'DELETE':
            if (!name) return answers({ error: 'which case?' }, 400)
            unlinkSync(fileOf(name))
            return answers({ name })
          default:
            return answers({ error: 'unknown method' }, 405)
        }
      } catch (error) {
        answers({ error: error.message }, 400)
      }
    })
  },
}
