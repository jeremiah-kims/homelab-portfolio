# Standards

## Resource naming

Resources are named by function, so they're easy to read, easy to automate, and quick to identify while troubleshooting.

| Prefix | Purpose | Format | Example |
|---|---|---|---|
| `svc-` | Application / service workloads | `svc-<service>` | `svc-minecraft` |
| `infra-` | Core infrastructure | `infra-<service>` | `infra-opnsense` |
| `mon-` | Monitoring / observability | `mon-<tool>` | `mon-grafana` |
| `auth-` | Identity / authentication | `auth-<service>` | `auth-authentik` |
| `dev-` | Development / testing | `dev-<purpose>` | `dev-sandbox` |
| `exp-` | Experimental / high-risk (isolated only) | `exp-<purpose>` | `exp-malware-lab` |

**Rules:** lowercase, hyphen-separated, no personal names or secrets. `exp-` workloads may only live in isolated segments.

**Lab (simulated enterprise) hosts** follow Windows-domain conventions instead: `DC01`, `SRV01`, `WS01`.

**VMIDs:** `999` is reserved for temporary restore and test VMs.

## Documentation

- Markdown, with one `README.md` per folder as its entry point
- Descriptive filenames (`firewall-rules.md`, not `notes2.md`)
- **One source of truth per fact.** Link instead of copying (specs live in [inventory](../inventory/README.md))
- Record trade-offs in [ADRs](../decisions/README.md) and risks in the [register](../architecture/known-limitations.md)
- Never commit secrets, public IPs, domain names of private services, or employer data

## Changelog

- Newest entries first, one `## YYYY-MM-DD` heading per day
- Categories: Security, Network, Configuration, Automation, Testing, Fix, Documentation
- `-` bullets only. Link to the doc that holds the details instead of pasting them

## Commits

- Imperative summary of 72 characters or fewer that says what changed: `Add PBS restore runbook`, not `Update README.md`
- One logical change per commit, and update the changelog in the same commit
