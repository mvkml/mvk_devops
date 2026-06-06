# Topic: Base64 File Push — REST API File Upload Pattern
**Category:** Azure DevOps REST API  
**Encountered in:** Steps 2, 3, 4, B0-2, B0-3, B0-4 — pushing files to repositories

---

## The Problem

When pushing files to a Git repository via REST API, file content must be embedded inside a JSON body. JSON does not handle binary data, special characters, or multi-line text safely. Terraform `.tf` files and YAML files contain characters that would break JSON parsing.

---

## The Solution: Base64 Encoding

Base64 converts any text or binary content into a safe string of 64 characters (A-Z, a-z, 0-9, +, /). The result can be safely embedded in a JSON string.

**PowerShell pattern:**
```powershell
$fileContent = Get-Content "main.tf" -Raw
$encoded     = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($fileContent))
```

Then in the JSON body:
```json
{
  "newContent": {
    "content": "<base64-encoded-string>",
    "contentType": "base64encoded"
  }
}
```

The `contentType: "base64encoded"` tells Azure DevOps to decode the content before writing the file to Git.

---

## Two Content Types

| contentType | When to Use | Example |
|-------------|-------------|---------|
| `"rawtext"` | Empty files, simple text with no special chars | `.gitkeep` (empty placeholder) |
| `"base64encoded"` | Any real file content — HCL, YAML, scripts | `main.tf`, `azure-pipelines.yml` |

For `.gitkeep` (empty file):
```json
{ "content": "", "contentType": "rawtext" }
```

For `main.tf`:
```json
{ "content": "dGVycmFmb3Jt...", "contentType": "base64encoded" }
```

---

## The Full Push API Pattern

```
POST https://dev.azure.com/{org}/_apis/git/repositories/{repoId}/pushes?api-version=7.0
```

Body structure:
```json
{
  "refUpdates": [
    { "name": "refs/heads/main", "oldObjectId": "<current-commit-id>" }
  ],
  "commits": [
    {
      "comment": "Commit message here",
      "changes": [
        {
          "changeType": "add",
          "item": { "path": "/terraform/main.tf" },
          "newContent": { "content": "<base64>", "contentType": "base64encoded" }
        }
      ]
    }
  ]
}
```

---

## The oldObjectId Safety Check

`oldObjectId` is the current HEAD commit of the branch. Azure DevOps verifies this before accepting the push — like a concurrency lock. If someone else pushed between your read and your push, the IDs won't match and the push is rejected (prevents accidental overwrites).

**Special case — empty repository (no commits yet):**
```powershell
$oldObjectId = "0000000000000000000000000000000000000000"   # 40 zeros
```

This tells the API: "I know there are no commits — this is the very first push."

---

## Why Not Use git clone?

| REST API Push | git clone |
|--------------|-----------|
| PAT in Authorization header only | PAT embedded in clone URL: `https://user:PAT@dev.azure.com/...` |
| PAT never touches disk | PAT stored in `.git/config` on disk |
| No local git state needed | Requires git installed, local repo state |
| **Secure — used in this project** | Security risk — PAT in plaintext on disk |
