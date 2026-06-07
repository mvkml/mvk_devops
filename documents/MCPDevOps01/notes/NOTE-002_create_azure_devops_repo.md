# NOTE-002 — Creating a Repository in Azure DevOps
**Date:** 2026-06-07  
**Learned from:** MCPDevOps01 repo creation

---

## Steps

1. Go to `https://dev.azure.com/<org>`
2. Select the project (e.g. `Master Control Program`)
3. Left nav → **Repos**
4. Top dropdown (repo name) → **New repository**
5. Set name (e.g. `MCPDevOps01`), keep defaults (Git, add README)
6. Click **Create**

---

## After Creation — Note the Repo URL

```
https://dev.azure.com/<org>/<project>/_git/<repo-name>
```

Example:
```
https://dev.azure.com/mvishnukiran05/Master Control Program/_git/MCPDevOps01
```

Use this URL to `git clone` or set as remote when pushing files.

---

## Push Files to New Repo

```powershell
git clone https://dev.azure.com/mvishnukiran05/Master%20Control%20Program/_git/MCPDevOps01
cd MCPDevOps01
# copy files in, then:
git add .
git commit -m "initial commit"
git push
```

---

## Tips

- Azure DevOps repo names are case-sensitive in URLs but not in the UI
- Default branch is `main` (not `master`) for new repos
- README is auto-created if you check the box — safe to overwrite
