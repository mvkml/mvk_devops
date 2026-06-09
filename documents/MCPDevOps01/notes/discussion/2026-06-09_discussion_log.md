# Discussion Log — 2026-06-09
**Project:** MCPDevOps01  
**Topic:** Terraform Pipeline End-to-End — Build, Apply, Destroy  
**Format:** Enterprise Architect Interview Q&A

---

## Build Pipeline

**Q: What is the purpose of the build pipeline in a terraform CI/CD workflow?**  
A: The build pipeline is responsible for the plan phase only. It reads the terraform code (.tf files) and the current state file, runs `terraform init`, `terraform validate`, and `terraform plan`. It produces a plan artifact (`tfplan`) that represents the exact changes to be applied. It does NOT create or modify any Azure resources.

---

**Q: What does the build pipeline produce and why is it important?**  
A: It produces a `terraform-plan` artifact containing the `tfplan` binary file along with .tf files, provider plugins (.terraform/), and the lock file (.terraform.lock.hcl). The `tfplan` is critical because it locks down exactly what will change — the release pipeline applies this exact plan, ensuring no drift between what was reviewed/approved and what gets deployed.

---

**Q: Why is the tfplan file stored as a binary and not human-readable?**  
A: Terraform stores the plan as a binary to prevent tampering. A human-readable plan could be modified. The binary format ensures the apply stage executes exactly what was planned. Use `terraform show tfplan` to inspect it.

---

**Q: In an enterprise setup, how would you name the tfplan file?**  
A: Follow a naming convention that includes project and environment: `<project>_<environment>_tfplan` — for example `mcpdevops01_prod_tfplan`. This avoids confusion when multiple projects share the same agent and artifact store.

---

**Q: Is the state file included in the build artifact? Why or why not?**  
A: No. The state file lives at a permanent backend path on the agent (`C:\terraform-state\mcpdevops01\terraform.tfstate`). Since `backend "local"` uses an absolute path outside the working directory, `PublishBuildArtifacts` does not include it. Terraform reads the state directly from the backend path — no manual copy is needed.

---

## Release Pipeline (Apply)

**Q: What is the role of the release pipeline in a terraform workflow?**  
A: The release pipeline is the CD phase. It downloads the `tfplan` artifact produced by the build pipeline, runs `terraform init` to configure the backend, waits for manual approval, then runs `terraform apply tfplan` to create or update Azure resources. After apply, terraform writes the updated state file to the backend path.

---

**Q: What is a "Saved plan is stale" error and how do you prevent it?**  
A: This error occurs when the state serial at apply time does not match the serial embedded in the tfplan. It happens when another apply runs between the build and the current release — the state serial increments and the old tfplan becomes invalid. Prevention: always run a fresh build after any state change before creating a new release.

---

**Q: Why should you have an approval gate in the release pipeline?**  
A: An approval gate provides a human checkpoint before infrastructure changes are applied to Azure. It allows the team to review the plan output, confirm the changes are expected, and prevent accidental or unauthorized deployments. This is a critical governance control in enterprise environments.

---

**Q: What is the purpose of the "Save Terraform State" task in the release pipeline? Is it needed?**  
A: It is redundant when using `backend "local"` with an absolute path. The `terraform apply` command writes state directly to the backend path automatically. A manual copy task is unnecessary and causes errors if it looks for the state file in the wrong location. It should be disabled or removed.

---

## State Management

**Q: How does terraform state management work with a local backend on a self-hosted agent?**  
A: The `backend "local"` block in `main.tf` defines a permanent path on the agent: `C:\terraform-state\mcpdevops01\terraform.tfstate`. Terraform reads this path during plan and writes to it during apply and destroy. Since the path is outside the agent workspace (which is wiped per run), the state persists across all pipeline runs.

---

**Q: Which pipeline stages read state and which write state?**  
A: Build pipeline (plan) reads state. Release pipeline (apply) writes state. Destroy pipeline reads state then writes empty state after deleting resources. `terraform init` configures the backend in all three pipelines.

---

**Q: What is a state serial and why does it matter?**  
A: Every time terraform writes state (apply or destroy), it increments a serial number. The serial is embedded in the tfplan at plan time. If the serial in state and tfplan do not match at apply time, terraform rejects the plan as stale. This is a safety mechanism to prevent applying outdated plans.

---

**Q: What are the risks of using a local backend in production?**  
A: Single point of failure — if the agent is lost, state is lost. Not shareable across multiple agents or team members. No state locking — concurrent runs can corrupt state. Recommendation: migrate to remote backend (Azure Storage) for production — state is stored in Azure, shared, and supports locking.

---

## Destroy Pipeline

**Q: Does the destroy pipeline need a tfplan artifact from the build pipeline?**  
A: No. `terraform destroy` reads the state file directly to determine what resources exist and deletes them. It does not need a pre-generated tfplan. However, it does need the .tf files and provider configuration, so it still downloads the build artifact for the working directory setup.

---

**Q: Why should the destroy pipeline never have a CD trigger enabled?**  
A: Enabling CD trigger on destroy would automatically delete infrastructure whenever a new build is published. This is catastrophic in production. Destroy must always be manually triggered and manually approved — two separate human checkpoints.

---

**Q: How does terraform destroy update the state file?**  
A: After deleting all Azure resources, terraform writes an empty (or updated) state file to the backend path with an incremented serial number. This keeps state and Azure in sync — both are now empty.

---

**Q: What is the end-to-end terraform pipeline flow in this setup?**  
A: 
1. **Build pipeline** — reads .tf files + state → generates tfplan → publishes artifact  
2. **Release pipeline** — downloads artifact → approval → apply → creates resources → writes state  
3. **Destroy pipeline** — downloads artifact → approval → destroy → deletes resources → writes empty state  

Full lifecycle: **Plan → Apply → Destroy** — all state managed automatically via `backend "local"` on VIDHYA agent.

---

## Notes Created Today
- NOTE-033 — State Flow Clarification  
- NOTE-034 — Release 12 & 13 Run History  
- NOTE-035 — Build Pipeline Folder Structure  
- NOTE-036 — tfplan Naming Convention  
- NOTE-037 — Build Pipeline Summary  
- NOTE-038 — Release Pipeline Summary  
- NOTE-039 — State Archive on VIDHYA  
- NOTE-040 — Destroy Pipeline Creation Steps  
