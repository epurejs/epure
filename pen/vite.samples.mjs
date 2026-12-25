import { createReadStream, existsSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { Readable } from 'node:stream'

const samplesDir = join(import.meta.dirname, 'samples')
const known = /^sample-(\d+)$/
const types = { 'image.png': 'image/png', 'drawing.gz': 'application/octet-stream' }
const number = (id) => Number(id.match(known)[1])

const ids = () => readdirSync(samplesDir).filter((id) => known.test(id)).sort((a, b) => number(a) - number(b))

const messageOf = (id) => ({
  id,
  name: JSON.parse(readFileSync(join(samplesDir, id, 'sample.json'), 'utf8')).name,
  image: `/__samples/${id}/image.png`,
  bytes: statSync(join(samplesDir, id, 'drawing.gz')).size,
})

const formOf = (request) =>
  new Request('http://localhost', {
    method: 'POST',
    headers: { 'content-type': request.headers['content-type'] ?? '' },
    body: Readable.toWeb(request),
    duplex: 'half',
  }).formData()

/** The drawings of the chat, the test data of the pen file, not kept in git:
 * - GET gives the list, and `/sample-3/image.png` or `/drawing.gz` a file;
 * - POST writes a new one from a form: its name, its image and its drawing. */
export const samples = {
  name: 'pen-samples',
  configureServer(server) {
    server.middlewares.use('/__samples', async (request, response) => {
      const answers = (value, status = 200) => {
        response.statusCode = status
        response.setHeader('content-type', 'application/json')
        response.end(JSON.stringify(value))
      }
      try {
        mkdirSync(samplesDir, { recursive: true })
        const [, id, file] = new URL(request.url, 'http://localhost').pathname.split('/')
        if (request.method === 'GET' && !id) return answers(ids().map(messageOf))
        if (request.method === 'GET') {
          const path = join(samplesDir, id, file ?? '')
          if (!known.test(id) || !Object.hasOwn(types, file ?? '') || !existsSync(path)) return answers({ error: 'no such sample' }, 404)
          response.setHeader('content-type', types[file])
          response.setHeader('content-length', statSync(path).size)
          return createReadStream(path).pipe(response)
        }
        if (request.method !== 'POST') return answers({ error: 'unknown method' }, 405)
        const form = await formOf(request)
        const name = String(form.get('name') ?? '').trim().slice(0, 80)
        const [image, drawing] = [form.get('image'), form.get('drawing')]
        if (!name || !(image instanceof Blob) || !(drawing instanceof Blob)) return answers({ error: 'a sample needs a name, an image and a drawing' }, 400)
        const bytes = [Buffer.from(await image.arrayBuffer()), Buffer.from(await drawing.arrayBuffer())]
        // No wait from here: two sends at once get two numbers. The folder
        // takes its name when it is whole.
        const next = `sample-${ids().reduce((most, one) => Math.max(most, number(one)), 0) + 1}`
        const draft = join(samplesDir, `draft-${next}`)
        rmSync(draft, { recursive: true, force: true })
        mkdirSync(draft)
        writeFileSync(join(draft, 'sample.json'), JSON.stringify({ name, date: new Date().toISOString() }))
        writeFileSync(join(draft, 'image.png'), bytes[0])
        writeFileSync(join(draft, 'drawing.gz'), bytes[1])
        renameSync(draft, join(samplesDir, next))
        answers(messageOf(next))
      } catch (error) {
        answers({ error: error.message }, 400)
      }
    })
  },
}
