import { execFileSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { defineRoutes } from 'vitepress'

const root = fileURLToPath(new URL('../../', import.meta.url))

// One page per manual: hub's own, and one for every command. script/man renders each from the
// header of its source file, the text that `hub help` prints.
export default defineRoutes({
  // In `vitepress dev`, a page is rendered again when its manual or the renderer changes.
  watch: ['../../bin/hub', '../../lib/hub/cmd/*.sh', '../../script/man'],

  paths(files) {
    const commands = files
      .map((file) => /lib\/hub\/cmd\/([a-z][a-z0-9-]*)\.sh$/.exec(file)?.[1])
      .filter((name) => name !== undefined)
      .sort()
    return ['hub', ...commands.map((name) => `hub-${name}`)].map((page) => {
      const content = execFileSync(root + 'script/man', ['--markdown', page], { encoding: 'utf8' })
      // The line after the title is the manual's summary.
      const summary = content.split('\n')[2]?.replace(/[\\`]/g, '').replace(/\.$/, '') ?? ''
      return { params: { page, summary }, content }
    })
  },

  transformPageData(pageData) {
    pageData.description = String(pageData.params?.summary ?? '')
  },
})
