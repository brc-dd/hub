import { readFileSync, readdirSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { defineConfig, type DefaultTheme } from 'vitepress'

const repo = 'https://github.com/brc-dd/hub'
const root = fileURLToPath(new URL('../../', import.meta.url))

// The manual in a source file's header, as `hub help` prints it.
function manual(file: string): string[] {
  const lines: string[] = []
  for (const line of readFileSync(root + file, 'utf8').split('\n')) {
    if (line.startsWith('#!') || line.startsWith('# shellcheck ')) continue
    if (!line.startsWith('#')) break
    lines.push(line.replace(/^# ?/, ''))
  }
  return lines
}

// The reference's sidebar: hub's own manual, then the groups its COMMANDS section lists.
function reference(): DefaultTheme.SidebarItem[] {
  const commands = readdirSync(root + 'lib/hub/cmd')
    .filter((file) => file.endsWith('.sh'))
    .map((file) => file.slice(0, -3))
  const groups: DefaultTheme.SidebarItem[] = []
  const listed = new Set<string>()
  const lines = manual('bin/hub')
  let paragraph = ''
  let heading = ''
  for (let i = lines.indexOf('COMMANDS') + 1; i < lines.length && !/^[A-Z]/.test(lines[i]); i++) {
    const line = lines[i]
    if (line === '') {
      // A group's heading is the start of the paragraph before its list of names.
      if (paragraph) heading = paragraph.split(/[.:,]/)[0].trim()
      paragraph = ''
    } else if (/^ {4}\S/.test(line)) paragraph += ` ${line.trim()}`
    if (!/^ {8}\S/.test(line) || !heading) continue
    const names = line.split(',').map((name) => name.trim()).filter(Boolean)
    let group = groups.find((item) => item.text === heading)
    if (!group) groups.push((group = { text: heading, items: [] }))
    for (const name of names) {
      listed.add(name)
      group.items!.push({ text: name, link: `/reference/hub-${name}` })
    }
  }
  const missing = commands.filter((name) => !listed.has(name))
  if (missing.length || listed.size !== commands.length) {
    throw new Error(`bin/hub's COMMANDS section and lib/hub/cmd differ: ${missing.join(', ')}`)
  }
  return [{ text: 'Reference', items: [{ text: 'hub', link: '/reference/hub' }] }, ...groups]
}

export default defineConfig({
  lang: 'en-US',
  title: 'hub',
  description: 'Make git easier with GitHub: the commands of the original hub, on top of the GitHub CLI.',
  base: '/hub/',
  cleanUrls: true,
  // Research notes that are not part of the repository may sit beside the pages.
  srcExclude: ['research/**'],
  sitemap: { hostname: 'https://brc-dd.github.io/hub/' },

  themeConfig: {
    nav: [
      { text: 'Guide', link: '/guide/getting-started', activeMatch: '^/guide/' },
      { text: 'Reference', link: '/reference/hub', activeMatch: '^/reference/' },
      { text: 'Changelog', link: `${repo}/blob/main/CHANGELOG.md` },
    ],

    sidebar: {
      '/guide/': [
        {
          text: 'Guide',
          items: [
            { text: 'Getting started', link: '/guide/getting-started' },
            { text: 'A tour of hub', link: '/guide/tour' },
            { text: 'How hub works', link: '/guide/how-it-works' },
            { text: 'Repositories and remotes', link: '/guide/repositories' },
            { text: 'Configuration', link: '/guide/configuration' },
            { text: 'Troubleshooting', link: '/guide/troubleshooting' },
          ],
        },
        {
          text: 'More',
          items: [
            { text: 'Coming from the original hub', link: '/guide/coming-from-hub' },
            { text: 'Working on hub', link: '/guide/development' },
          ],
        },
      ],
      '/reference/': reference(),
    },

    outline: [2, 3],
    search: { provider: 'local' },
    socialLinks: [{ icon: 'github', link: repo }],
    editLink: {
      // A reference page is rendered from the manual in its command's source file. The function
      // runs in the browser too, so it cannot use this file's variables.
      pattern: ({ filePath, params }) => {
        const base = 'https://github.com/brc-dd/hub/edit/main/'
        if (!params?.page) return `${base}docs/${filePath}`
        const page = String(params.page)
        return base + (page === 'hub' ? 'bin/hub' : `lib/hub/cmd/${page.slice(4)}.sh`)
      },
    },
    footer: {
      message: 'Released under the MIT License.',
      copyright: 'The commands are those of the original hub by Mislav Marohnić and its contributors.',
    },
  },
})
