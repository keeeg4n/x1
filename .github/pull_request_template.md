## Linked work

Link the implementation issue, parent tracker and verification issue. Use a closing keyword only when merging will satisfy every acceptance criterion.

## Change and scope

Describe the change, affected configurations, interface or memory-map impact, compatibility, risks and rollback plan.

## Verification evidence

Record the tested commit, commands, tool versions, seeds, pass criteria and sanitized evidence links. For fixes include the failing reproducer and the passing result.

| Check | Configuration | Status | Evidence or reason skipped |
| --- | --- | --- | --- |
| Existing regressions | | | |
| Linked verification | | | |
| Boot or physical checks | | | |

## Benchmark comparison

Use identical workloads and boundaries. State why a comparison does not apply if omitted. Distinguish RTL cycles, timing estimates, projections and hardware measurements.

| Metric and units | Baseline revision and result | Candidate revision and result | Delta and limitations |
| --- | --- | --- | --- |
| | | | |

## Review

- [ ] I linked the relevant issues and recorded the regression status, including failures and skips.
- [ ] I preserved existing tests and documented new coverage and open risks.
- [ ] I checked that the diff and evidence contain no credentials, private data, restricted IP or large generated artifacts.
- [ ] I updated affected documentation and recorded any follow-up tickets.
