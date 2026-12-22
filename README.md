# Saison Thiruvananthaselvan

Personal site.

## Run locally

Node.js 22.12+ and pnpm.

```bash
pnpm install
pnpm dev
```

Open [http://localhost:4321](http://localhost:4321).

```bash
pnpm build
pnpm preview
```

## Content

| File | What it controls |
| --- | --- |
| `src/data/resume.tsx` | Name, bio, work, education, projects, skills, social links |
| `src/data/config.ts` | Site URL, SEO, theme |
| `src/content/blog/*.mdx` | Blog posts |
| `public/me.png` | Profile photo |
| `public/` | Resume PDFs and other static files |

## Hot Lot (Roblox)

Playable steal-and-stash MVP in [`hotlot/`](hotlot/). Hunt hidden rarity loot in Hot Lot Mall, slap carriers, stash at your house, and sell to other players.

```bash
cd hotlot
rojo serve
```

Then connect the Rojo plugin in Studio and press Play. Full steps: [`hotlot/README.md`](hotlot/README.md).

## Deploy

Hosted on Vercel. Push to `main` to publish.
