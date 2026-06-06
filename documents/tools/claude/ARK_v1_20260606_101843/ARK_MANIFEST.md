# ARK Manifest
- **Version**    : ARK_v1
- **Date**       : 2026-06-06
- **Time**       : 10:18:43
- **Project**    : MCPDevOps (C:\git\102_cicd\vs_devops)
- **Total Files**: 10
- **Total Size** : 17.27 MB

## Files Captured

### Claude Memory + Transcript
| File | Size |
|------|------|
| claude\MEMORY.md | 0.2 KB |
| claude\reference_project_ids.md | 1 KB |
| claude\2d3c9b1d-...jsonl | 17,675 KB (full conversation history) |

### Agile Team Agents
| File | Size |
|------|------|
| agile\claude-vishnu-agent.md | 3.9 KB |
| agile\architect_agent.md | 1.7 KB |
| agile\dev_devops_agent.md | 1.9 KB |
| agile\dev_qa_agent.md | 1.5 KB |
| agile\product_owner_agent.md | 1.3 KB |
| agile\scrum_master_agent.md | 1.4 KB |
| agile\tech_interviewer_agent.md | 1.5 KB |

## Restore Instructions
1. Copy `claude\*` → `C:\Users\mvidh\.claude\projects\<new-folder>\`
2. Copy `claude\MEMORY.md` + `reference_project_ids.md` → `<new-folder>\memory\`
3. Run: `.\documents\tools\claude\restore-claude-memory.ps1 -ProjectPath "<new-path>"`
