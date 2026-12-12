# Incident Response Cases

Write-ups of adversary-emulation exercises from [Roadmap Phase 4](../docs/roadmap/README.md#phase-4--attack--detect--investigate). Each case follows the same loop:

```txt
Snapshot clean state → Run attack → Detect (SIEM) → Triage (Velociraptor)
→ Forensics (memory / disk) → Write report → Tune detection → Revert
```

Every case uses [TEMPLATE.md](TEMPLATE.md) and is mapped to MITRE ATT&CK.

| Case | Scenario | ATT&CK | Status |
|---|---|---|---|
| IR-001 | RDP brute force → local admin | T1110 | Planned |
| IR-002 | Malicious-macro style PowerShell download cradle | T1566, T1059.001 | Planned |
| IR-003 | Kerberoasting | T1558.003 | Planned |
| IR-004 | Persistence: scheduled task / Run key / service | T1053.005, T1547.001, T1543.003 | Planned |
| IR-005 | Lateral movement via PsExec / WMI | T1021.002, T1047 | Planned |
| IR-006 | LSASS credential dump + memory forensics | T1003.001 | Planned |
| IR-007 | DNS exfiltration | T1048 | Planned |
| IR-008 | Ransomware simulation on a file share + snapshot recovery | T1486 | Planned |

All attacks are simulations (Atomic Red Team / benign tooling) run in isolated lab segments. No live malware is used until isolation has been verified.
