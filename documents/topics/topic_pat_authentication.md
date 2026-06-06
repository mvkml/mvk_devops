# Topic: PAT Authentication — Personal Access Token
**Category:** Azure DevOps Security  
**Encountered in:** Step 1 onward (every REST API call)

---

## What is a PAT?

A **Personal Access Token (PAT)** is a password substitute used to authenticate with Azure DevOps REST APIs. Instead of using your actual Microsoft account password, you generate a scoped, time-limited token.

---

## Why PAT Instead of Password?

| Reason | Explanation |
|--------|-------------|
| Scoped | You choose exactly what the token can do (read repos, manage pipelines, etc.) |
| Time-limited | Expires automatically — reduced risk if leaked |
| Revocable | Instantly disable from Azure DevOps without changing your account password |
| Automation-friendly | Works in scripts without interactive login prompts |

---

## How Basic Auth Works with PAT

Azure DevOps REST API uses **HTTP Basic Authentication**. The format is:

```
Authorization: Basic {Base64(username:password)}
```

For Azure DevOps, the username is **empty** and the password is the PAT:

```
Base64( : + PAT )
     ↑
     empty username
```

**PowerShell pattern:**
```powershell
$encodedPAT = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(":$PAT"))
$headers = @{ Authorization = "Basic $encodedPAT" }
```

The colon (`:`) before the PAT represents the empty username. Without it, the API rejects the request.

---

## What Base64 Encoding Is

Base64 converts binary/text data into a string using only 64 safe characters (A-Z, a-z, 0-9, +, /). It is **encoding, not encryption** — anyone can decode it. Its purpose is safe transport over HTTP headers, not security.

Example:
```
Input  : ":mytoken123"
Output : "Om15dG9rZW4xMjM="
```

---

## PAT Security Rules (This Project)

- PAT is **never stored in any file** — pasted at runtime only
- PAT goes in the `Authorization` header only — never in a URL or file content
- If a PAT is compromised: revoke it in Azure DevOps → Organization Settings → Personal Access Tokens

---

## Where to Create a PAT

Azure DevOps → Top-right user icon → **Personal Access Tokens** → New Token  
Select: Organization, Expiry, Scopes needed (Full access for automation)

---

## PAT vs Service Connection

| PAT | Service Connection |
|-----|--------------------|
| Human identity (your account) | Service Principal identity (app registration) |
| Used for REST API calls in scripts | Used by pipeline tasks (TerraformInstaller, etc.) |
| Temporary — expires | Long-lived — managed in Project Settings |
| Created in Azure DevOps UI | Created via REST API or UI, backed by Azure AD app |
