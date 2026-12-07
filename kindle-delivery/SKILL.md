---
name: kindle-delivery
description: Send EPUB (and PDF/DOC/TXT) books to every household Kindle via Amazon Send-to-Kindle email using the gog Gmail CLI. Use when Deeksha says "send to kindle" — DEFAULT IS ALL DEVICES (her rule), or --only to target specific ones.
user-invokable: true
args:
  - name: paths
    description: EPUB/PDF files or a folder of books to send (default: the kindle-inbox folder)
    required: false
---

# Kindle Delivery — Send-to-Kindle, all devices

Emails book files to every registered Kindle address via `gog` Gmail. Deeksha's
standing rule (5 Dec 2026): **"send to kindle" means send to ALL devices** —
every address in `config.json → kindle_emails` (Divyam's Kindles, Android
devices, iPhone, and Deeksha's Kindle). No manual middleman.

## Setup facts

- **Sending account:** `gog` OAuth'd as `divyamsuperb@gmail.com` (default).
- **Approval:** that address must be on the Amazon account's *Approved
  Personal Document E-mail List* (Manage Your Content & Devices → Preferences
  → Personal Document Settings). The 7 device addresses also live on that
  screen. Unapproved senders get silently rejected; the rejection email lands
  in the Gmail inbox.
- **All 7 addresses share one Amazon account**, so one approval covers every device.

## Workflow

### 1. Collect the files
Books arrive as EPUB paths/folders (sourcing stays with humans — purchases,
library, or files the household already has). Default drop-folder:
`~/kindle-inbox/`. Amazon accepts EPUB (preferred), PDF, DOC/DOCX, TXT, RTF,
HTML, JPEG/PNG. Max 50 MB per file.

### 2. Send — ALL devices by default
```bash
bash scripts/send_to_kindle.sh <file-or-folder> [more...]
bash scripts/send_to_kindle.sh --only deekshas-kindle ~/kindle-inbox/book.epub
```
- No files given → sends everything in the inbox folder.
- One email per file **per device**; validation filters unsupported/too-big files.
- Documents arrive on each device within ~5 min (wifi on).

### 3. Verify
Amazon emails a delivery receipt (or rejection) per device to the sender
inbox — check with `gog gmail search 'from:amazon newer_than:1d'`. A failing
send almost always means the sender isn't approved.

## Guardrails
- Never paste the Kindle/Gmail addresses into chat logs — they live in config.json.
- Source books legitimately (purchase/library/public domain); this skill only
  DELIVERS files that already exist on disk.
- Same filename to the same device twice = duplicate in its library. Check
  before re-sending (receipts in Gmail show history).
- If `gog auth` fails, follow the gog skill's setup flow — never ask for
  passwords or tokens in chat.

## Delivery transport (rewired 2026-12-07)
Sends go through the gmail-direct SMTP app password (`mail.py send`) — **no `gog` OAuth**, so no weekly Google re-auth. Amazon must have divyamsuperb@gmail.com on each Kindle's approved-sender list (unchanged).
