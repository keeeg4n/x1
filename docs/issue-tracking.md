# x1 Processor Engineering

Use the [issue tracker](https://github.com/keeeg4n/x1/issues), [milestones](https://github.com/keeeg4n/x1/milestones) and [issue forms](https://github.com/keeeg4n/x1/issues/new/choose). The links below work with repository permissions alone. No GitHub Projects board is required.

## Subsystem trackers

Each parent contains a linked task list. Follow the child issue for scope, prerequisites, sources, acceptance criteria and tests. The parent tracks reviewed outcomes across milestones. A research result can justify rejecting an approach.

| Tracker | Primary planning horizon |
| --- | --- |
| [Timing and physical implementation](https://github.com/keeeg4n/x1/issues/1) | v0.6.0 |
| [Pipeline and execution](https://github.com/keeeg4n/x1/issues/2) | v0.7.0 and v1.2.0 |
| [Branch prediction](https://github.com/keeeg4n/x1/issues/3) | v0.7.0 and v1.2.0 |
| [Cache, memory and coherence](https://github.com/keeeg4n/x1/issues/4) | v0.8.0 |
| [Power and thermal management](https://github.com/keeeg4n/x1/issues/5) | v0.9.0 |
| [Verification and reliability](https://github.com/keeeg4n/x1/issues/6) | Continuous |
| [Benchmarks and server workloads](https://github.com/keeeg4n/x1/issues/7) | Continuous |
| [FPGA implementation](https://github.com/keeeg4n/x1/issues/8) | v1.0.0 |
| [Networking and peripherals](https://github.com/keeeg4n/x1/issues/9) | v1.1.0 |
| [Cluster architecture](https://github.com/keeeg4n/x1/issues/10) | v2.0.0 |
| [Publication reviews](https://github.com/keeeg4n/x1/issues/11) | Continuous |

## Workflow views

These are live GitHub searches. Use one active status label at a time. Research is a discovery view that also includes queued studies. Ready work has a milestone, agreed acceptance criteria, no open blockers and no active status label. Keep the issue open until evidence is reviewed.

| View | How to move work here |
| --- | --- |
| [Backlog](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+label%3Abacklog) | Add `backlog` while scoping or waiting for triage. |
| [Research](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+label%3Aresearch%2Cexperiment) | Classify a literature review or exploratory test as `research` or `experiment`. |
| [Ready](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+-no%3Amilestone+-label%3Abacklog+-label%3Ain-progress+-label%3Aneeds-testing+-label%3Aneeds-review+-label%3Ablocked) | Confirm dependencies and remove the queue label. |
| [In Progress](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+label%3Ain-progress) | Add `in-progress` and identify the person doing the work. |
| [Testing](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+label%3Aneeds-testing) | Use `needs-testing` and link the candidate revision and test issue. |
| [Review](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+label%3Aneeds-review) | Use `needs-review` and attach the evidence and decision request. |
| [Blocked](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aopen+label%3Ablocked) | Use `blocked` and link the dependency or describe the missing resource. |
| [Completed](https://github.com/keeeg4n/x1/issues?q=is%3Aissue+is%3Aclosed+reason%3Acompleted) | Remove the active status and close as completed after review. Distinguish duplicates and work declined without evaluation. |

## Triage and delivery

1. Search all states with `gh issue list -R keeeg4n/x1 --state all --search 'keywords'`. Check the parent checklist and synonyms. Reuse an existing issue before opening another.
2. Pick one priority, a milestone, a type and the relevant subsystem labels. P0 covers correctness or closure blockers, P1 enables the next engineering gate, P2 is planned evaluation or follow-up work, and P3 is longer-range exploration. Milestones express scope without promising a date or frequency.
3. Separate exploratory hypotheses from implementation. Cite primary publications and report differences in process, workload and measurement boundaries. The [release report](../reports/v5/README.md) distinguishes observed RTL cycles from modeled clocks, power and projections.
4. Create or reuse an independent verification task for every proposed hardware change. Link in both directions, add the work to the appropriate parent, and reference the issue in commit messages and pull requests. Use a closing keyword only after acceptance is met.
5. Report defects with minimal reproducible inputs and preserve the failing test. For each outcome record revision, toolchain, commands, seed, configuration, raw counters, acceptance checks and unresolved failures. Retain existing regressions and document any unrun tests. Review the [pull request checklist](../.github/pull_request_template.md).
6. Before publishing, remove credentials, private paths, proprietary design data and confidential material. Keep full traces, dependencies and vendor files local. For bulk updates keep a local creation manifest outside version control. Check GitHub again after interrupted writes, pace batches and respect rate-limit headers before retrying.
