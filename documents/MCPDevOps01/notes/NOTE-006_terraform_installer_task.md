# NOTE-006 — TerraformInstaller@1 Task
**Date:** 2026-06-08  
**Context:** MCPDevOps01 pipeline stages

---

## The Task

```yaml
- task: TerraformInstaller@1
  displayName: 'Install Terraform $(TF_VERSION)'
  inputs:
    terraformVersion: '$(TF_VERSION)'   # e.g. 1.7.5
```

---

## What It Does

1. Checks the agent's **tool cache** for the requested version
2. If not cached → downloads that version from `releases.hashicorp.com`
3. Extracts the binary into the tool cache folder on the agent
4. Adds the binary location to `PATH` **for this pipeline run only**

After this task runs, every subsequent step can call `terraform` directly.

---

## Where It Installs

On a self-hosted agent (VIDHYA), the tool cache is at:
```
C:\azagent\A1\_work\_tool\terraform\1.7.5\x64\terraform.exe
```

The exact path follows the pattern:
```
<agent-root>\_work\_tool\terraform\<version>\x64\terraform.exe
```

This folder is **not** added to the system PATH permanently.  
It is only on PATH for the duration of the current pipeline job.

---

## What If Terraform Is Already Installed on the Machine?

| Scenario | Behaviour |
|----------|-----------|
| Terraform installed system-wide (e.g. `C:\Program Files\terraform`) | Task still runs — its version is placed first in PATH, overriding the system version for this run |
| Same version already in tool cache | Skips download, uses cached binary — fast |
| Different version in tool cache | Downloads the requested version separately — both coexist in cache |
| No internet on agent | Download fails if not cached — pre-cache or use offline install |

**The pipeline always uses the version specified in `TF_VERSION`**, regardless of what is installed on the machine. This ensures consistent, reproducible runs.

---

## Why Use This Task Instead of Pre-Installing Terraform?

| Approach | Pro | Con |
|----------|-----|-----|
| `TerraformInstaller@1` | Version pinned in YAML, easy to upgrade, consistent | Needs internet on first run |
| Pre-install on agent | No download needed | Version drift — machine and pipeline can get out of sync |

For MCPDevOps01, `TerraformInstaller@1` is the right choice — the version is controlled in the pipeline YAML (`TF_VERSION: '1.7.5'`) and cached after the first run.

---

## First Run vs Subsequent Runs on VIDHYA

| Run | What happens |
|-----|-------------|
| First run | Downloads `terraform 1.7.5` (~25MB), caches it |
| All later runs | Uses cache — no download, faster |
| Version change (e.g. 1.8.0) | Downloads new version alongside old cache |
