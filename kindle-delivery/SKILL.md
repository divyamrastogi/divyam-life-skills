---
name: kindle-delivery
description: Send EPUB (and PDF/DOC/TXT) books straight to Deeksha's Kindle via Amazon Send-to-Kindle email using the gog Gmail CLI. Use when Deeksha shares a book list or says "send to my Kindle" — no manual middleman needed.
user-invokable: true
args:
  - name: paths
    description: EPUB/PDF files or a folder of books to send (default: the kindle-inbox folder)
    required: false
---

# Kindle Delivery — direct Send-to-Kindle

Sends book files to Deeksha's Kindle by emailing them to the Kindle's
`@kindle.com` address from the approved Gmail account via `gog`. Replaces the
manual "ask Divyam to download and forward" loop.

## One-time setup (already done unless noted)

1. **Sending account:** `gog` is OAuth'd as `divyamsuperb@gmail.com` (default).
2. **Approved sender:** that Gmail address must be on Deeksha's Amazon UK
   account → *Manage Your Content and Devices → Preferences → Personal
   Document Settings → Approved Personal Document E-mail List*. Amazon
   silently rejects sends from unapproved addresses.
3. **Kindle email:** `config.json` → `kindle_email` (found in the same
   Personal Document Settings screen, e.g. `deeksha_xyz@kindle.co.uk`).

## Workflow

### 1. Collect the files
Books arrive as EPUB paths/folders (however they were sourced — purchases,
library loans, or files the household already has). Default drop-folder:
`~/kindle-inbox/`. Amazon accepts EPUB (preferred), PDF, DOC/DOCX, TXT, RTF,
HTML, JPEG/PNG. Max 50 MB per file; batch sends one email per file.

### 2. Send
```bash
bash scripts/send_to_kindle.sh <file-or-folder> [more...]
```
- Reads `config.json` for `kindle_email` + `sender_account`.
- Validates each file (extension, size ≤ 50 MB, exists).
- Emails each file separately: `gog gmail send --to <kindle> --attach <file>
  --subject "Kindle delivery: <name>" --body-file -` (Amazon ignores subject/body).
- Files arrive on the Kindle within ~5 minutes while it's connected to wifi.

### 3. Report
List what was sent and what was skipped (unsupported type, too big, missing).
Failed sends usually mean the sender isn't approved (step 2 of setup) —
check the rejection email in the sender's Gmail inbox for the reason.

## Guardrails
- Never put the Kindle address or Gmail address in chat logs — they live in config.json.
- Source books legitimately (purchase/library/public domain); this skill only
  DELIVERS files that already exist on disk.
- Identical filename sent twice = duplicate on Kindle. Check the Kindle
  library / the sender's Gmail "Kindle delivery" thread before re-sending.
- If `gog auth` fails, follow the gog skill's setup flow — never ask for
  passwords or tokens in chat.
