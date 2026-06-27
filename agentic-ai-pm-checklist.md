# Agentic AI PM Pre-Launch Checklist

A structured checklist for product managers shipping agentic AI capabilities into production. Covers the gaps that standard PM checklists miss: trust, safety, auditability, rollback, and governance.

> **How to use:** Work through each section with your engineering lead, AI governance lead, and legal/compliance stakeholders. Every item should have a named owner and a verified status before launch. "We think so" is not a verified status.

---

## Section 1: Agent Scope & Authorization

These questions define what your agent is actually allowed to do. If you can't answer them precisely, engineering shouldn't have started building yet.

- [ ] **Is the agent's action space explicitly bounded?**
  Documented list of permitted reads, writes, triggers, and external calls. No open-ended "anything the model decides."

- [ ] **Is there a decision authority matrix?**
  Each decision type mapped to: autonomous / recommend-only / requires-human-approval.

- [ ] **Are irreversible actions gated?**
  Any action that cannot be undone (deletes, financial transactions, external communications, record modifications) requires explicit human confirmation before execution.

- [ ] **Is the agent's identity disclosed?**
  End users interacting with the agent know they're interacting with an AI system, not a human.

- [ ] **Is scope creep prevented at the system level?**
  The agent cannot grant itself new permissions or access systems outside its defined scope, even if prompted to do so.

---

## Section 2: Trust & Output Integrity

- [ ] **Is there output validation before outputs are acted on?**
  Define what "valid" means for your agent's outputs. Invalid outputs should fail closed (do nothing), not fail open (take a guess).

- [ ] **Is there a confidence threshold below which the agent defers to a human?**
  Threshold is defined, tested, and the fallback behavior is implemented — not just planned.

- [ ] **Are hallucination failure modes documented and tested?**
  You've run adversarial tests specifically designed to produce incorrect outputs and verified the system handles them correctly.

- [ ] **Is there protection against prompt injection?**
  Malicious inputs (e.g., instructions embedded in data the agent reads) cannot override the agent's system prompt or change its behavior.

- [ ] **Is there output sampling and monitoring in place?**
  A defined % of outputs are reviewed by humans post-launch to catch systematic errors that automated checks miss.

---

## Section 3: Auditability

This section is non-negotiable for enterprise products. If you can't answer "what did the agent do, and why?" after the fact, you have a governance problem.

- [ ] **Is every agent action logged?**
  Minimum log schema includes: timestamp, agent version, session ID, action type, input summary (no PII), output summary, confidence score, human-reviewed flag, and downstream effects.

- [ ] **Are logs immutable and tamper-evident?**
  No agent action (including errors) can modify or delete its own log entry.

- [ ] **Can you reconstruct the full context for any agent decision?**
  Given a log entry, you can reproduce the inputs the agent received and explain the output it produced.

- [ ] **Can a non-technical auditor understand the audit trail?**
  Legal, compliance, or a regulator can read the audit log without engineering support.

- [ ] **Is log retention defined and compliant?**
  Retention period is set based on regulatory requirements for your product category (typically 90 days minimum; longer for financial/regulated contexts).

- [ ] **Is log access controlled and monitored?**
  Defined who can query logs, for what purpose, and with what approval. Access itself is logged.

---

## Section 4: Fallback & Resiliency

- [ ] **Is the agentic capability behind a feature flag?**
  Can be disabled in < 5 minutes with a single config change, no deployment required.

- [ ] **Is the fallback path implemented and tested?**
  When the agent is unavailable or outputs fail validation, the system gracefully falls back to a defined alternative (manual process, simplified automation, or error state with clear user messaging).

- [ ] **Are fallback paths tested under load?**
  The fallback doesn't create a new bottleneck. If 100% of traffic suddenly hits the fallback path, it holds.

- [ ] **Is the human-in-the-loop handoff designed?**
  When a task escalates to a human, the reviewer receives enough context to act without having to reconstruct what the agent did.

- [ ] **Are rollback criteria defined in advance?**
  Specific, measurable thresholds (error rate > X%, user complaints > Y, latency > Z ms) that automatically trigger rollback discussion. Not vague ("if things go wrong").

- [ ] **Is there a named rollback owner and on-call process?**
  One person is accountable for the rollback decision at any hour, and they know it.

---

## Section 5: Governance & Compliance

- [ ] **Has legal reviewed the agent's decision authority matrix?**
  Especially for decisions that affect user accounts, finances, legal agreements, or regulated data.

- [ ] **Has the privacy team reviewed data handling?**
  Confirmed: what personal data the agent processes, where it's stored, how it's used, and how deletion requests are handled.

- [ ] **Are there jurisdictional restrictions that affect agent behavior?**
  If the product operates across regions, confirmed that agent behavior complies with local regulations in each jurisdiction (GDPR, CCPA, etc.).

- [ ] **Is there a responsible AI review on record?**
  Completed review covering: bias risk, fairness across user segments, and potential for harm. Review is documented and linked.

- [ ] **Is there a process for handling AI-related user complaints?**
  Users who believe the agent acted incorrectly have a clear path to flag it, and there's an owner who investigates and responds.

- [ ] **Is there a model version control policy?**
  When the underlying model changes (fine-tune, new base model, prompt change), there is a review/testing gate before it reaches production.

---

## Section 6: Launch & Post-Launch Monitoring

- [ ] **Is the launch staged?**
  Traffic ramps (1% → 5% → 25% → 100%) with defined pass criteria and hold gates between stages.

- [ ] **Is a launch metrics dashboard live before launch?**
  Not built after launch. You're watching it from minute one.

- [ ] **Are launch metrics defined, not just logged?**
  Success metrics and failure thresholds are documented. You know in advance what "launch is succeeding" and "launch is failing" look like.

- [ ] **Is there a 24-hour launch watch plan?**
  Named engineers and PM on active watch during the first 24 hours. Explicit escalation path if thresholds are breached.

- [ ] **Is there a 30-day post-launch review scheduled?**
  Date on the calendar before launch day. Reviewing: error rates, user feedback, audit log samples, and whether governance controls are holding.

- [ ] **Are all launch-week owners available?**
  No key engineer, PM, or on-call owner on PTO during the launch window.

---

## Quick Reference: Common Agentic AI Launch Failures

These are the failure modes that kill launches or create post-launch crises. Use this list to pressure-test your answers above.

| Failure Mode | What Goes Wrong | Prevention |
|---|---|---|
| Scope creep at runtime | Agent takes actions outside its defined scope because a user asked it to | Enforce action boundaries at the system layer, not in the prompt |
| Silent degradation | Agent starts producing worse outputs after a model update; no one notices for weeks | Output sampling + monitoring, model version gates |
| Cascade failure | Agent triggers downstream system that triggers another, amplifying a small error | Map all downstream effects; gate irreversible chains |
| Audit trail gaps | Incident occurs, logs are incomplete or unreadable | Test audit trail before launch by running a mock incident |
| Rollback paralysis | Launch goes wrong but rollback is unclear, slow, or requires a deploy | Test the rollback in staging; time it |
| Human fallback overload | Agent fails; all traffic hits human queue; queue collapses | Load-test the fallback path, not just the happy path |
| Compliance surprise | Legal flags an issue post-launch that wasn't reviewed pre-launch | Compliance review is a launch gate, not a post-launch activity |

---

_Checklist maintained by [Rav Riar](https://github.com/ravriar29) · Last updated: 2026-06_
