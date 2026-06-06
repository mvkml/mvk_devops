# Technical Design Document — TDD-001
# Azure DevOps PAT & ARM Secret Setup
# Project : MCPDevOps
# Version : 20260603_100000_tdd_001_pat_and_secrets_setup
# Author  : Dev DevOps Agent
# Date    : 2026-06-03
# Status  : Active

---

## Purpose
This document provides step-by-step instructions to:
1. Create a Personal Access Token (PAT) in Azure DevOps
2. Locate the ARM Client Secret for the Service Principal
3. Understand how both are used in the automation scripts

These two values are the only things needed from the user before
full PowerShell automation can begin for Sprint 01.

---

## PART 1 — Create Azure DevOps Personal Access Token (PAT)

A PAT is like a password that allows our PowerShell scripts to talk
to Azure DevOps on your behalf — to create repos, variable groups,
and pipelines automatically.

---

### Step 1 — Log in to Azure DevOps

Open your browser and go to:

```
https://dev.azure.com/mvishnukiran05
```

Log in with your Microsoft account if prompted.

---

### Step 2 — Open Personal Access Tokens

1. Look at the **top-right corner** of the page
2. Click your **profile picture / avatar icon**
3. In the dropdown, click **Personal Access Tokens**

You will land on the page:
```
https://dev.azure.com/mvishnukiran05/_usersSettings/tokens
```

---

### Step 3 — Create a New Token

1. Click the blue button: **+ New Token**
2. A panel slides open on the right side

---

### Step 4 — Fill In the Token Details

Fill in the form exactly as shown below:

| Field | Value |
|-------|-------|
| **Name** | `MCPDevOps-Automation` |
| **Organisation** | `mvishnukiran05` (already selected) |
| **Expiration** | 30 days (or custom — your choice) |
| **Scopes** | Select **Full access** |

> Why Full Access?
> Our scripts will create repos, variable groups, pipelines,
> and service connections. Full access covers all of these.
> You can restrict scopes later for production use.

---

### Step 5 — Click Create

1. Click the **Create** button at the bottom
2. A green banner appears showing your token

---

### Step 6 — COPY THE TOKEN IMMEDIATELY

```
⚠️  CRITICAL — The token is shown ONLY ONCE.
    If you close this screen without copying it,
    you must delete it and create a new one.
```

Copy the token and keep it ready to paste.
It looks like this (example — not real):

```
p7z3q2x8mna4ktvw6ydre5lhcjgfubi9o0swe2pq
```

---

### Step 7 — Verify It Appears in the List

After copying, click **Close**.
You should see `MCPDevOps-Automation` listed in your PAT list.

---

## PART 2 — Locate Your ARM Client Secret

The ARM Client Secret is the password for the Azure Service Principal
that Terraform uses to authenticate with Azure.

We already know:
- Client ID  : `5e06c8aa-def6-447e-a3dd-3505aea30251`
- Tenant ID  : `d4bedd23-f252-4975-8312-b195d1954be3`
- Subscription: `ce658dab-cae6-43c7-aa43-3f8c2ea7f68f`

We only need the **Client Secret**.

---

### Option A — If You Have the Secret Already

If you created this Service Principal yourself and saved the secret,
just have it ready to share. It looks like:

```
abc1Q~xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

---

### Option B — Generate a New Secret (if you lost the old one)

1. Go to Azure Portal:
```
https://portal.azure.com
```

2. Search for **App registrations** in the top search bar

3. Click **App registrations**

4. Find the app with Client ID:
```
5e06c8aa-def6-447e-a3dd-3505aea30251
```
(Search by the Client ID in the search box)

5. Click on it to open

6. In the left menu, click **Certificates & secrets**

7. Click **+ New client secret**

8. Fill in:
   | Field | Value |
   |-------|-------|
   | Description | `MCPDevOps-Pipeline` |
   | Expires | 6 months (or your choice) |

9. Click **Add**

10. **COPY THE VALUE IMMEDIATELY** (shown only once)

```
⚠️  CRITICAL — Copy the VALUE column, not the Secret ID column.
    The Value is your ARM_CLIENT_SECRET.
```

---

## PART 3 — What Happens With These Values

Once you share the PAT and Client Secret, our PowerShell scripts will:

| Script Action | Uses |
|--------------|------|
| Create MCPDevOps repo in Azure DevOps | PAT |
| Create Variable Group (terraform-secret-vars) | PAT |
| Store ARM_CLIENT_ID in Variable Group | PAT |
| Store ARM_CLIENT_SECRET in Variable Group (as Secret) | PAT + Secret value |
| Store ARM_TENANT_ID in Variable Group | PAT |
| Store ARM_SUBSCRIPTION_ID in Variable Group | PAT |
| Create Build Pipeline | PAT |

**The Client Secret is NEVER written to any file.**
It goes directly into the Azure DevOps Variable Group as a Secret
(masked, never shown in logs).

---

## PART 4 — Security Reminders

| Rule | Why |
|------|-----|
| Never paste secrets into git files | Git history is permanent |
| Never share PAT in a screenshot | Treat it like a password |
| PAT expires — set a reminder to renew | Pipeline will fail if PAT expires |
| Regenerate Client Secret if exposed | Old secret becomes invalid immediately |

---

## Summary Checklist

After completing both parts, you should have:

- [ ] Azure DevOps PAT copied (from dev.azure.com → Profile → Personal Access Tokens)
- [ ] ARM Client Secret copied (from portal.azure.com → App registrations → Certificates & secrets)

Share both with me and Sprint 01 automation begins immediately.

---

*Document Reference: TDD-001*
*Next Document: TDD-002 — Sprint 01 PowerShell Automation Scripts*
