# AI Governance PRD Template
### For Agentic AI Products

> **How to use this template:** Sections marked `[REQUIRED]` must be completed before engineering kickoff. Sections marked `[PRE-LAUNCH]` must be completed and signed off before any production release. Delete this callout when you publish your PRD.

---

## 1. Overview `[REQUIRED]`

**Product/Feature Name:**
**PM Owner:**
**Engineering Lead:**
**AI Governance Lead:**
**Target Launch Date:**
**Last Updated:**

### 1.1 Problem Statement
_What problem does this product solve? Who experiences it, and what is the cost of not solving it?_

### 1.2 Proposed Solution
_High-level description of the agentic capability. What does the agent do, what systems does it interact with, and what decisions can it make autonomously?_

### 1.3 Success Metrics
| Metric | Baseline | Target | Measurement Method |
|---|---|---|---|
| | | | |

---

## 2. Agent Behavior Definition `[REQUIRED]`

### 2.1 Agent Scope
Define the explicit boundaries of what this agent CAN and CANNOT do:

**Permitted actions:**
- [ ] Read/query data from: _(list systems)_
- [ ] Write/modify data in: _(list systems)_
- [ ] Trigger downstream actions: _(list actions)_
- [ ] Call external APIs: _(list APIs)_

**Explicitly prohibited actions:**
- [ ] _(e.g., cannot initiate financial transactions above $X without human approval)_
- [ ] _(e.g., cannot modify records in X system)_
- [ ] _(e.g., cannot send external communications without review)_

### 2.2 Decision Authority Matrix
For each decision type the agent makes, define the authority level:

| Decision Type | Agent Authority | Human Review Required | Escalation Threshold |
|---|---|---|---|
| Low-risk routine action | Autonomous | No | N/A |
| Medium-risk action | Autonomous with logging | Post-hoc review | If error rate > X% |
| High-risk action | Recommend only | Pre-approval required | Always |
| Irreversible action | Recommend only | Required before execution | Always |

### 2.3 Input/Output Contract
**Inputs the agent accepts:**
- Data types, formats, sources
- Validation rules for each input

**Outputs the agent produces:**
- Output format and schema
- Confidence/uncertainty signaling: _How does the agent communicate when it's unsure?_
- Output validation: _What checks run before output is acted on?_

---

## 3. Trust & Safety Requirements `[REQUIRED]`

### 3.1 Guardrails
List every guardrail built into the system — not aspirational, but implemented:

| Guardrail | Type | Implementation | Owner |
|---|---|---|---|
| Input validation | Preventive | | |
| Output filtering | Preventive | | |
| Rate limiting | Preventive | | |
| Anomaly detection | Detective | | |
| Human review queue | Corrective | | |

### 3.2 Hallucination & Error Handling
- **How does the system detect when the agent produces incorrect or nonsensical output?**
- **What happens when confidence falls below threshold?** _(fallback behavior)_
- **What is the maximum acceptable error rate before the system auto-escalates or disables?**

### 3.3 Bias & Fairness
- **What populations or use cases could be disproportionately affected by errors?**
- **How will outputs be monitored for systematic bias across user segments?**

### 3.4 Adversarial Inputs
- **Prompt injection:** How is the system protected against malicious inputs designed to override agent behavior?
- **Data poisoning:** If the agent learns from user data, how is training data validated?

---

## 4. Auditability & Explainability `[REQUIRED]`

### 4.1 Logging Requirements
Every agent action must be logged. Minimum log schema:

```
{
  "event_id": "unique identifier",
  "timestamp": "ISO 8601",
  "agent_id": "which agent/model version",
  "session_id": "user/request session",
  "action_type": "query | write | trigger | recommend",
  "input_summary": "sanitized summary of input (no PII)",
  "output_summary": "sanitized summary of output",
  "confidence_score": 0.0–1.0,
  "human_reviewed": true | false,
  "outcome": "success | error | escalated",
  "downstream_effects": ["list of systems/records affected"]
}
```

**Log retention:** _(define per your compliance requirements — typically 90 days minimum for AI audit trails)_
**Log access:** _(who can query logs and for what purpose)_

### 4.2 Explainability
- **Can the system explain why it took a specific action in plain language?**
- **For regulated decisions:** Can you produce a human-readable audit trail that satisfies legal/compliance review?
- **For end users:** What explanation, if any, do users receive when an agent acts on their behalf?

### 4.3 Audit Access
| Audience | Access Level | Use Case |
|---|---|---|
| Internal compliance team | Full log access | Regulatory audit |
| Legal/policy team | Summarized reports | Policy compliance review |
| Engineering (on-call) | Real-time error logs | Incident response |
| End users | Their own action history | Transparency/trust |

---

## 5. Compliance & Regulatory Requirements `[REQUIRED]`

### 5.1 Applicable Regulations
List every regulation, policy, or legal requirement this product must comply with:

| Regulation/Policy | Jurisdiction | Requirement | Owner | Status |
|---|---|---|---|---|
| | | | | |

### 5.2 Data Handling
- **PII/sensitive data:** Does the agent process personal data? If yes, what is the data minimization strategy?
- **Data residency:** Are there geographic restrictions on where data can be processed or stored?
- **Retention & deletion:** What is the data lifecycle, and how does the system handle deletion requests?

### 5.3 Legal Review Sign-off
- [ ] Legal has reviewed agent scope and decision authority matrix
- [ ] Privacy team has reviewed data handling
- [ ] Compliance team has confirmed regulatory requirements are met
- [ ] Sign-off documented in: _(link to approval record)_

---

## 6. Fallback & Resiliency `[PRE-LAUNCH]`

### 6.1 Degradation Modes
Define what happens at each failure mode:

| Failure Scenario | System Behavior | User Experience | Recovery Time |
|---|---|---|---|
| Agent model unavailable | | | |
| Confidence below threshold | | | |
| Upstream data source unavailable | | | |
| Output validation failure | | | |
| Rate limit exceeded | | | |

### 6.2 Human-in-the-Loop Fallback
- **When does the system fall back to human review?** _(specific triggers)_
- **What does the handoff look like?** _(what context does the human reviewer receive?)_
- **What is the SLA for human review?** _(how long can a task wait?)_

### 6.3 Rollback Plan
- **Feature flags:** Is the agentic capability behind a flag that can be disabled instantly?
- **Rollback trigger criteria:** What metrics or events trigger an immediate rollback?
- **Rollback owner:** Who has authority to pull the flag, and what is the on-call process?
- **Estimated rollback time:** _(from decision to fully disabled)_

---

## 7. Launch Readiness `[PRE-LAUNCH]`

### 7.1 Pre-Launch Checklist
- [ ] All `[REQUIRED]` sections of this PRD are complete and reviewed
- [ ] Guardrails implemented and tested (including adversarial test cases)
- [ ] Logging is live and queryable
- [ ] Fallback modes are tested and verified
- [ ] Rollback procedure is documented and tested
- [ ] Legal/compliance sign-off obtained (Section 5.3)
- [ ] On-call runbook exists and is linked here: _(link)_
- [ ] Launch metrics dashboard is live: _(link)_
- [ ] Staged rollout plan defined: _(% of traffic, gates between stages)_

### 7.2 Post-Launch Monitoring
**First 24 hours:** _(who is watching, what dashboards, what thresholds trigger escalation)_
**First 30 days:** _(what metrics are reviewed in weekly review, who owns the review)_
**Ongoing:** _(what is the steady-state monitoring cadence and owner)_

---

## 8. Stakeholder Sign-off

| Role | Name | Sign-off Date | Notes |
|---|---|---|---|
| PM Owner | | | |
| Engineering Lead | | | |
| Legal | | | |
| Compliance/Governance | | | |
| Security | | | |
| VP/Director Sponsor | | | |

---

_Template maintained by [Rav Riar](https://github.com/ravriar29) · Last updated: 2026-06_
