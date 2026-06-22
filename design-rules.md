# Design Rules — ElevateX Email Archive
## Ai Dynamic Advisory | UI and Brand Standards

---

## Brand Tokens

This is an internal tool. Minimal brand — ElevateX name only. No custom logo required for MVP.

```css
/* Colours — Tailwind CSS utility classes preferred */
--color-bg:           #FFFFFF   /* white */
--color-surface:      #F9FAFB   /* gray-50 — sidebar, panels */
--color-border:       #E5E7EB   /* gray-200 */
--color-text-primary: #111827   /* gray-900 */
--color-text-muted:   #6B7280   /* gray-500 */
--color-accent:       #2563EB   /* blue-600 — links, focus, primary actions */

/* Department badge colours */
--dept-hr:      #3B82F6   /* blue-500 */
--dept-sales:   #22C55E   /* green-500 */
--dept-ops:     #F97316   /* orange-500 */
--dept-finance: #A855F7   /* purple-500 */
--dept-null:    #9CA3AF   /* gray-400 — unclassified */
```

**Font:** System font stack — no custom fonts for an internal tool.
```css
font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
```

---

## Layout Principles

**Desktop-first.** Minimum supported width: 1024px. ElevateX staff use this on desktop browsers. Do not add mobile breakpoints unless explicitly requested.

**Max content width:** 1280px, centred. Email body content max: 680px (optimal reading width for prose).

**Classic email client layout:**
- Left column (320px): search results list, scrollable
- Right column (flex): email viewer or search interface
- No complex navigation — two states only: search view and email view

---

## Component Standards

### SearchBar
- Full-width text input with placeholder: "Search emails..."
- Department filter dropdown inline on the right: "All Departments | HR | Sales | Ops | Finance"
- Single submit button: "Search"
- Loading state: disable input and button, show spinner in button
- On Enter key: submit the search

### ResultsList
- Show result count above list: "23 results for 'quarterly budget'"
- Show AI answer from Claude above the result cards (if present)
- Each result card:
  - Subject line (bold, truncated to 1 line)
  - Sender name + date (muted, on one line)
  - Department badge (colour-coded pill — see badge colours above)
  - Body preview (2 lines max, truncated with ellipsis)
  - Entire card is clickable
- Empty state: "No results for this query. Try different search terms or remove the department filter."

### DeptBadge
- Pill shape: `rounded-full px-2 py-0.5 text-xs font-medium`
- Always include text label — colour is never the only indicator (accessibility)
- Colour mapping: HR=blue, Sales=green, Ops=orange, Finance=purple, null/unknown=gray

### EmailViewer
- Header section: Subject (h1, 24px), From, To, Date, DeptBadge
- Divider line
- Body: `font-mono` for plain text emails, prose width (max 680px)
- "View Thread" button if `thread_id` present
- "← Back to results" link at top

### ThreadView
- All emails in chronological order (oldest first)
- Most recent email expanded by default, others collapsed
- Each collapsed email shows: sender, subject, date, first line of body
- Click to expand/collapse individual emails

---

## Accessibility

- All interactive elements must have `focus-visible` ring styles (Tailwind: `focus-visible:ring-2 focus-visible:ring-blue-500`)
- Colour is never the only indicator — department badges always include text label
- All images (if any) must have `alt` attributes
- Form inputs must have associated `<label>` elements
- WCAG 2.1 AA minimum compliance

---

## Tailwind Configuration

Use Tailwind CSS utility classes. Do not write custom CSS unless a utility class genuinely cannot achieve the result.

Do not use `@apply` in CSS files — compose utility classes directly in JSX.

Prefer semantic HTML elements over `<div>` soup: `<nav>`, `<main>`, `<article>`, `<section>`, `<header>`, `<aside>`.
