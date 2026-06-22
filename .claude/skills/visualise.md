---
name: visualise
description: Generate an interactive HTML codebase map. Use when asked to visualise the codebase, show the file structure, get an architecture overview, or explore what files exist in the project.
allowed-tools: Bash, Read, Glob, Write
---

# /visualise — ElevateX Email Archive Codebase Map

File count: !`find . -name "*.ts" -o -name "*.tsx" -o -name "*.py" -o -name "*.json" -o -name "*.sql" | grep -v node_modules | grep -v .next | grep -v .git | wc -l`
Last commit: !`git log --oneline -1`

Generate a self-contained HTML file at `./codebase-map.html` that shows:

- Collapsible directory tree (click to expand/collapse)
- File size next to each file (in KB)
- Colour coding by file type:
  - Blue: TypeScript (.ts, .tsx)
  - Green: Python (.py)
  - Orange: JSON workflow files (n8n-workflows/*.json)
  - Purple: SQL migration files (.sql)
  - Gray: Config and other files
- Summary stats at the top: total files, total lines, breakdown by type

The HTML must be completely self-contained — no external CSS or JS dependencies. Must open offline.

Exclude from the tree: `node_modules/`, `.next/`, `.git/`, `dist/`

After generating the file, output:
"Codebase map saved to ./codebase-map.html — open in your browser to view the interactive tree."
