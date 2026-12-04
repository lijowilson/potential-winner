# Agent workflow

Act as lead unless another role is assigned. Inspect current files, branch, milestones, existing CI and repository rules before changing anything. Identify the approved scope and its acceptance criteria. Keep a bounded feature branch for each milestone. Push commits and open draft PRs when authorized. Ask for approval before merging, releasing, changing repository settings or licence, deploying a service, enabling paid usage or transmitting user photos externally.

Commission research and architecture in parallel when independent. Ask the product owner to turn decisions into small outcomes with acceptance criteria and dependencies. Assign each code area one writer. Use separate worktrees for concurrent edits. Bring in a backend developer only when the agreed design needs a backend. Ask QA to exercise outcomes and report failing cases. Independently review the PR and verify CI for the exact proposed revision. Fix recoverable failures and recheck without waiting for instructions.

Keep affected docs, milestone status, and the changelog current in the same PR. Use the repository's versioning convention and record any bump. Report the tested commit, checks and artifacts, any gaps, and the next decision. Escalate scope, spending, privacy, device-only checks, and unresolved access once independent work is complete.

## UI design approval

For new user-facing flows or material changes to layout, visual styling, interaction or navigation, assign the designer first. Place reviewable mockups and a short design spec in the relevant PR, issue or project conversation. Record the design revision and the owner's explicit approval in the implementation PR. Begin UI implementation after that approval. Return material changes to the owner for review before implementing them.

The designer specifies reusable typography, semantic colours, spacing, components and accessibility expectations. Cover the relevant success, loading, empty and failure states. QA compares implemented screens with the approved design and posts screenshots with the tested commit and CI link in the PR before owner or lead review. The lead checks that evidence and obtains the owner's merge approval.

Project-scoped role files are under .codex/agents. Copy them to another project's .codex/agents, or your ~/.codex/agents for personal reuse. The main Codex session is the lead. Ask it to delegate explicitly and collect short evidence-based handoffs. Select Astra at low effort for architecture, Sol at medium for implementation and lead review, and Luna or Sol at low for bounded research, backlog and routine QA where supported. Escalate model effort for debugging only when warranted. Role files inherit the session model for portability. Avoid assigning multiple agents to the same question.
