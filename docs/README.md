# Documentation Index

Documentation is treated as part of the infrastructure: every change is planned, validated, and recorded.

## Map

| Folder | What's in it |
|---|---|
| [`architecture/`](architecture/README.md) | How the environment is designed and why: platforms, storage, backup, remote access, security model |
| [`architecture/known-limitations.md`](architecture/known-limitations.md) | Risk register: technical debt, severity, mitigation, status |
| [`decisions/`](decisions/README.md) | Architecture Decision Records (ADRs): one page per significant choice |
| [`network/`](network/README.md) | Current topology, VLAN plan, IP scheme, migration status |
| [`network/firewall-rules.md`](network/firewall-rules.md) | Per-zone firewall rule design |
| [`inventory/`](inventory/README.md) | Hardware, services, exposure, backup coverage (**single source** for specs) |
| [`incidents/`](incidents/README.md) | Post-incident reviews of real outages |
| [`services/`](services/README.md) | Design + security write-ups for individual services |
| [`runbooks/`](runbooks/README.md) | Step-by-step operational and recovery procedures |
| [`roadmap/`](roadmap/README.md) | DFIR / blue-team and hybrid enterprise lab plan, plus backlog |
| [`standards/`](standards/README.md) | Naming, documentation, commit, and changelog conventions |
| [`../cases/`](../cases/README.md) | Incident response case reports (from Roadmap Phase 4) |

## Change workflow

```txt
Plan → Implement → Validate → Document → Commit
```

Documentation is updated during implementation, not after changes pile up.

## Principles

- Document changes immediately
- Prefer clarity over complexity
- Record known limitations honestly
- Capture architectural decisions and trade-offs (ADRs)
- Build repeatable procedures (runbooks)
- Treat the homelab like a production environment
- Keep each fact in one place and link to it rather than copying it
