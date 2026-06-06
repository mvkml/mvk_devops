# Azure DevOps — Personal Access Token (PAT) Creation Guide
# Project : MCPDevOps
# Version : 20260603_100000_pat_creation_guide
# Date    : 2026-06-03

---

## What is a PAT?

A Personal Access Token is a secure password that lets scripts and tools
talk to Azure DevOps on your behalf.
We need it to automatically create the repository, variable groups, and pipelines.

---

## IMPORTANT — Microsoft Policy Change (Read Before Creating)

> **"Beginning December 1, 2026, Global Personal Access Tokens (PATs)
> scoped to all accessible organizations will no longer be supported."**
> — Microsoft Azure DevOps

### What does this mean?

When creating a PAT, you have two organisation scope options:

| Option | Meaning | Allowed After Dec 1, 2026? |
|--------|---------|---------------------------|
| **All accessible organizations** (Global) | PAT works across every Azure DevOps org you belong to | ❌ NO — will stop working |
| **Specific organization** (e.g. `mvishnukiran05`) | PAT works only for that one org | ✅ YES — fully supported |

### What does this mean for us?

**Nothing to worry about.** When we create our PAT in Step 5, we select
the specific organisation `mvishnukiran05` — not "All organizations".
This is already the correct and future-proof approach.

```
✅  Organisation: mvishnukiran05          ← select this (specific org)
❌  Organisation: All accessible orgs     ← do NOT select this
```

---

## Step 1 — Open Azure DevOps

Open your browser and navigate to:

```
https://dev.azure.com/mvishnukiran05
```

Log in with your Microsoft account if prompted.

---

## Step 2 — Click Your Profile Icon

- Look at the **top-right corner** of the page
- Click the **person icon / your profile avatar**

```
+--------------------------------------------+
|  Azure DevOps            [?]  [bell]  [👤] | ← click this
+--------------------------------------------+
```

---

## Step 3 — Click "Personal Access Tokens"

In the dropdown menu that appears, click:

```
Personal Access Tokens
```

You will be taken to:
```
https://dev.azure.com/mvishnukiran05/_usersSettings/tokens
```

---

## Step 4 — Click "+ New Token"

On the Personal Access Tokens page:

- Click the **+ New Token** button (top right of the list)

```
Personal Access Tokens          [ + New Token ]  ← click this
─────────────────────────────────────────────────
```

A panel slides open on the right side of the screen.

---

## Step 5 — Fill in the Token Details

Fill in the form exactly as below:

```
┌──────────────────────────────────────────────────┐
│  Name         : MCPDevOps-Automation             │
│  Organisation : mvishnukiran05  ← specific org   │
│  Expiration   : 30 days  (custom if needed)      │
│  Scopes       : ● Full access                    │
└──────────────────────────────────────────────────┘
```

### Organisation Field — Critical Check

Make sure the Organisation dropdown shows your specific org:

```
Organisation
┌──────────────────────────────┐
│  mvishnukiran05          ▼  │  ← must be this, NOT "All organizations"
└──────────────────────────────┘
```

If it shows "All accessible organizations", click the dropdown and
select `mvishnukiran05` specifically.

> This follows Microsoft's new policy effective December 1, 2026.
> Using a specific org is the correct and future-safe approach.

### Scopes — How to select Full Access

1. Scroll down in the panel
2. At the bottom you will see two options:
   - `Custom defined`
   - `Full access`
3. Select **Full access**

```
○ Custom defined
● Full access       ← select this
```

---

## Step 6 — Click "Create"

- Scroll to the bottom of the panel
- Click the **Create** button

```
                          [ Create ]  ← click this
```

---

## Step 7 — COPY YOUR TOKEN NOW

A green success box appears showing your token.

```
┌──────────────────────────────────────────────────────┐
│  ✅ Token created successfully                        │
│                                                      │
│  MCPDevOps-Automation                                │
│  ┌────────────────────────────────────────────────┐  │
│  │  p7z3q2xmna4ktvw6ydre5lhcjgfubi9o0swe2pq      │  │  ← COPY THIS
│  └────────────────────────────────────────────────┘  │
│                           [ Copy ]                   │
└──────────────────────────────────────────────────────┘
```

> ⚠️ CRITICAL WARNING
> This token is shown ONLY ONCE.
> Once you close this screen, it is gone forever.
> If you miss it, you must delete it and create a new one.

### How to copy:
- Click the **Copy** button next to the token, OR
- Select the token text and press `Ctrl + C`

---

## Step 8 — Click "Close"

After copying the token, click **Close**.

You will see `MCPDevOps-Automation` listed in your PAT list
confirming it was created successfully.

```
Personal Access Tokens
──────────────────────────────────────────────────────────
Name                      Expires        Scopes
MCPDevOps-Automation      2026-07-03     Full access  ✅
──────────────────────────────────────────────────────────
```

---

## Step 9 — Share the Token

Paste the copied token here in the chat so automation can begin.

The token looks like this (this is just an example — not real):
```
p7z3q2xmna4ktvw6ydre5lhcjgfubi9o0swe2pq3kbt
```

---

## Quick Checklist

- [ ] Opened https://dev.azure.com/mvishnukiran05
- [ ] Clicked profile icon → Personal Access Tokens
- [ ] Clicked + New Token
- [ ] Name: `MCPDevOps-Automation`
- [ ] Organisation: `mvishnukiran05` (specific org — NOT All organizations)
- [ ] Scope: Full access
- [ ] Clicked Create
- [ ] Copied the token (before closing)
- [ ] Token is ready to share

---

## If You Make a Mistake

| Problem | Fix |
|---------|-----|
| Closed screen before copying | PAT list → click token name → Regenerate |
| Token already expired | PAT list → click token → Regenerate → set new expiry |
| Want to delete and start over | PAT list → `...` menu next to token → Revoke → create new |
| Created with wrong org scope | Revoke it → create a new one with `mvishnukiran05` selected |

---

## Why Organisation Scope Matters

| Scenario | Old way (Global PAT) | New way (Specific Org PAT) |
|----------|---------------------|---------------------------|
| Works for mvishnukiran05 | Yes | Yes |
| Works for other orgs | Yes | No (intentional) |
| Supported after Dec 1, 2026 | No | Yes |
| Security risk if leaked | Higher (all orgs exposed) | Lower (one org only) |

Specific org PATs are **more secure** and **future-proof**. Always use them.

---

*Next step after sharing the PAT: Sprint 01 PowerShell automation begins.*
*Reference: TDD-001_azure_devops_pat_and_secrets_setup.md*
