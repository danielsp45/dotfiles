---
name: docs
description: Find official web documentation for a programming topic, syntax, API, library, or tool. Use when the user runs /docs <query> or asks for "the docs for X".
argument-hint: <what you want docs for, e.g. "integer data types in rust">
allowed-tools: WebSearch, WebFetch, Agent
---

# /docs: find documentation links

Query: **$ARGUMENTS**

If the query is empty, ask the user what they want docs for and stop.

## Goal

Return direct links to the best documentation pages for the query. Return one link if one page fully covers it. Return several if the topic spans pages or the query is ambiguous. Do not write a tutorial. The links are the deliverable.

## Steps

1. **Read the query.** Identify the language, library, or tool and the specific concept. Example: "integer data types in rust" means language Rust, concept integer scalar types.
2. **Pick the authoritative sources first.** Prefer, in order:
   - Official docs and references. Examples: doc.rust-lang.org (The Book, Reference, std), cppreference.com (C/C++), docs.python.org, developer.mozilla.org (JS/HTML/CSS/Web APIs), go.dev, docs.oracle.com (Java), learn.microsoft.com (C#/.NET), the project's own docs site, docs.rs for Rust crates, pkg.go.dev for Go packages.
   - Language specifications or standards, when the user asks about exact semantics.
   - Well-known secondary references only if official docs are thin: Stack Overflow canonical answers, the project's GitHub README.
   - Avoid SEO tutorial farms (w3schools-style content mills, GeeksforGeeks, etc.) unless nothing better exists.
3. **Search.** Use WebSearch with focused queries. Add `site:` filters for the official domain when you know it, e.g. `integer types site:doc.rust-lang.org`. Run independent searches in parallel.
4. **Verify when unsure.** If a result title doesn't clearly match the concept, fetch the page (WebFetch, or the `web-fetch` agent if WebFetch is unavailable). Confirm it covers the topic, and find the exact section anchor (`#heading-id`) when possible.
5. **Rank and trim.** Keep the 1 to 5 most useful links. Deep-link to the exact section, not the site homepage.

## Output format

```
**<Topic>**

1. <Page title>: <one line: what this page covers / why it's relevant>
https://full.url/path#anchor

2. <Page title>: <one line>
https://full.url/path

<Optional: one-line quick answer, e.g. "Rust ints: i8–i128, u8–u128, isize/usize">
```

Rules:
- Print each URL as plain text on its own line, so the user can copy it from the terminal. Never use markdown link syntax `[text](url)`: the terminal hides the URL.
- Don't wrap URLs in backticks, brackets, quotes or bold, and don't put punctuation right after them.
- Most authoritative and most specific link first.
- Every link must come from a search result or a fetched page this run. Never invent URLs or anchors.
- Keep descriptions to one line each.
- If the query is ambiguous (e.g. "string formatting" without a language), give the best guess and say which other reading you skipped.
