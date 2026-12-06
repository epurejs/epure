import { join } from 'node:path'

// maia's themes ask for their fonts at /fonts/, from maia's public folder.
// The pen's pages serve that folder as their own, so Vite copies the fonts
// and rewrites their URLs for the page's base.

export const maiaPublic = join(import.meta.dirname, '../../../../maia/app/public')
