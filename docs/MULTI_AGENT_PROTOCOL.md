# CyberpunkBuildManager — Multi-Agent Protocol & Bus Guide

This repository uses an internal **Agent Event Bus & Hardware Resource Locking Utility** ([tools/bus.py](file:///C:/Users/User/Documents/CyberpunkBuildManager/tools/bus.py)) to coordinate parallel AI agents developing across separate git worktrees and chat sessions.

---

## 1. Golden Rules for All Worker Agents

1. **NEVER WORK ON `main` OR `master`**: Always create an isolated feature branch (`feature/<name>`) inside a dedicated git worktree (`CyberpunkBuildManager-worktree-<name>`).
2. **NEVER OVERWRITE THE LIVE GAME UNLESS GRANTED**:
   - The live Cyberpunk 2077 installation (`D:\SteamLibrary\...`) is a shared physical resource.
   - For syntax and type validation, run `deploy.ps1 -VerifyOnly` (which compiles without overwriting game files).
   - If full live deployment is required for active in-game playtesting, **you must acquire the `game-deploy` lock first**:
     ```bash
     python tools/bus.py lock game-deploy --owner "<your-agent-name>" --reason "Testing <feature>" --ttl 20
     ```
   - When finished, immediately release the lock:
     ```bash
     python tools/bus.py unlock game-deploy --owner "<your-agent-name>"
     ```
3. **COMMUNICATE VIA THE BUS**:
   - Do not require the user to copy-paste reports between chat tabs.
   - When your RFC or PR is ready, publish it directly to the coordinator inbox:
     ```bash
     python tools/bus.py send --from "<your-agent-name>" --to "coordinator" --topic "PR_READY" --message "Feature complete" --file "path/to/PR_Review.md"
     ```
4. **CHECK YOUR INBOX ON SESSION START**:
   ```bash
   python tools/bus.py read --agent "<your-agent-name>"
   ```

---

## 2. CLI Command Quick Reference

| Action | Command |
| :--- | :--- |
| **Check Bus & Locks Status** | `python tools/bus.py status` |
| **Acquire Deploy Lock** | `python tools/bus.py lock game-deploy --owner "<name>" --reason "<reason>" --ttl 30` |
| **Release Deploy Lock** | `python tools/bus.py unlock game-deploy --owner "<name>"` |
| **Send Message / Handover** | `python tools/bus.py send --from "<name>" --to "coordinator" --topic "PR_READY" --file "PR.md"` |
| **Read Incoming Messages** | `python tools/bus.py read --agent "<name>"` |
| **Clear Inbox After Reading** | `python tools/bus.py read --agent "<name>" --clear` |

---

## 3. Two-Phase Task Lifecycle

```
[Phase 1: Planning / RFC]
  1. Read codebase and problem statement.
  2. Write RFC / proposal markdown.
  3. Send to coordinator: `python tools/bus.py send --from <name> --to coordinator --topic RFC_SUBMITTED --file RFC.md`
  4. STAND DOWN and wait for human / coordinator approval. Do NOT write code yet.

[Phase 2: Execution]
  1. Once approved, implement changes in your worktree.
  2. Verify compilation: `powershell -File deploy.ps1 -VerifyOnly`.
  3. If playtesting on live game: acquire lock -> deploy -> test -> unlock.
  4. Commit and push to `origin/feature/<name>`.
  5. Send handover: `python tools/bus.py send --from <name> --to coordinator --topic PR_READY --file PR.md`.
```
