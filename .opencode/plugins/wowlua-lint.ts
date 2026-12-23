// OpenCode 2 runs no language servers, so report wowlua_ls findings as part of
// the result of any edit that touches a Lua or TOC file. Shell edits are not seen.
import { execFile } from "node:child_process"
import { existsSync } from "node:fs"
import { homedir } from "node:os"
import { join } from "node:path"
import { fileURLToPath } from "node:url"

const root = fileURLToPath(new URL("../..", import.meta.url))
const installed = join(homedir(), ".local", "bin", "wowlua_ls.exe")
const command = existsSync(installed) ? installed : "wowlua_ls"
const editors = new Set(["edit", "write", "patch"])

// The edited files: the path of edit and write, or the file headers of a patch.
function paths(input: any): string[] {
  if (typeof input?.path === "string") return [input.path]
  const headers = String(input?.patchText ?? "").matchAll(/^\*\*\* (?:(?:Add|Update) File|Move to): (.+?)\s*$/gm)
  return [...headers].map((match) => match[1])
}

// Resolves to "" when the checkout is clean or the linter is not installed.
function lint(): Promise<string> {
  return new Promise((resolve) => {
    execFile(command, ["check", "."], { cwd: root, timeout: 30_000 }, (error, stdout) => {
      if (!error || (error as NodeJS.ErrnoException).code === "ENOENT") return resolve("")
      const findings = stdout.split(/\r?\n/).filter((line) => /: (warning|error)\[/.test(line))
      if (!findings.length) return resolve(`wowlua_ls did not finish: ${error.message}`)
      const shown = findings.slice(0, 20)
      if (findings.length > shown.length) shown.push(`... ${findings.length - shown.length} more`)
      resolve(["wowlua_ls findings:", ...shown].join("\n"))
    })
  })
}

export default {
  id: "deckcentered.wowlua-lint",
  async setup(ctx: any) {
    await ctx.tool.hook("execute.after", async (event: any) => {
      if (event.status !== "completed" || !editors.has(event.tool)) return
      if (!paths(event.input).some((path) => /\.(lua|toc)$/i.test(path))) return
      const report = await lint()
      if (!report) return
      const { content, output } = event.result
      const previous = content ?? (typeof output === "string" ? output : JSON.stringify(output ?? ""))
      event.result = {
        ...event.result,
        content: typeof previous === "string"
          ? `${previous}\n\n${report}`
          : [...previous, { type: "text", text: report }],
      }
    })
  },
}
