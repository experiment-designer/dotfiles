---
name: agy-task
description: Run orchestrator-selected or user-requested Sonnet/Opus subagents through agy in Codex and Claude Code, or launch explicitly requested Gemini/Antigravity work. Use the existing gemini-task wrapper on the account this machine's agy is set to; ordinary model questions do not launch work. This is "the recipe" (the agy, Gemini or subagent recipe); for "is model X working here", run `gemini-task --check '<model>'`.
---

# Agy Task

## Routing

- Codex defaults to native `gpt-6.1-sol` subagents; Claude Code defaults workers to Sonnet 5.5 through agy. Every selected Sonnet or Opus subagent uses agy, never native Claude or a direct API.
- In either host, prefer Sonnet 5.5 for bounded implementation, investigation, tests, and documentation; Opus 5.5 for difficult diagnosis, open-ended judgments, and demanding reviews.
- Codex's Astra at `xhigh` may keep using Sol or choose Sonnet/Opus based on actual quality, failed checks, repeated missed requirements, and progress; Sonnet can provide a fresh approach to bounded work. No further permission or mandatory retry sequence is needed. Explicit user model choices control; briefly explain switches.
- Gemini is explicit opt-in: launch it only when the user requests Gemini or agy/Antigravity delegation. Do not substitute it when Claude is unavailable.
- Sol is inexpensive because it is token-efficient; Sonnet and Opus are inexpensive through the Google Cloud account agy is set to. Preserve that auth path ([Account](#account)). [Anthropic's model comparison](https://www.anthropic.com/claude-sonnet-5-5) supports the task split; actual CLI discovery determines availability.

## Account

- The recipe names no account: the wrapper runs agy on whatever this machine's agy is signed in to. Which account is each machine's own setting.
- On a tenant's Red VM, or any machine holding a client's data, agy runs only as that machine's service account in the client's own project, so prompts stay in its environment: `AGY_ADC_AUTH=1` in the environment (Application Default Credentials), and `gcp.project` naming that project, with `gcp.location`, in `~/.gemini/antigravity-cli/settings.json`. Check both before a session's first launch; if either is off, stop and ask the user. A personal sign-in there is wrong even when it works.
- Elsewhere, use the account agy is already on. With none, or when a launch fails on sign-in, ask the user which account to use and let them sign in.
- Never switch a machine's account on your own.

## Model selection

- Is a model working on this machine? `~/.local/bin/gemini-task --check '<supported-model>'` answers in one line: ok or FAIL, with the account agy is on; it checks the listing and does a one-word run. With no model it checks the wrapper's default.
- `~/.local/bin/agy models` is the only model list. Run it before the session's first launch and copy the exact supported name; do not invent an API-style slug.
- Gemini: take the model and level the user names. Unnamed, real work runs on the wrapper's default, Gemini 4 Neon (XHigh): omit `-m`. A lower level only when the user names it. XHigh can run for a long time; elapsed time alone is not a stall.
- If a model is absent or rejected, report its unavailability. Stop without substitution when the user required it; when the orchestrator selected it, you may reassign to another available authorized worker after explaining why, including native Sol in Codex. No silent downgrade, native Claude/API fallback, or automatic Gemini substitution.
- Beyond that discovery, do not preflight CLI/auth/configuration; inspect after an actual launch failure.

## Launch and resume

Use the canonical wrapper with an explicit resolved model and absolute working directory:

```text
~/.local/bin/gemini-task -m '<supported-model>' -d '<absolute-workdir>' '<prompt>'
~/.local/bin/gemini-task -m '<same-supported-model>' -d '<same-absolute-workdir>' -c '<conversation_id>' '<correction-or-follow-up>'
```

- Use the requested directory, or the current workspace. Shell-quote the task as one argument; never interpolate it unquoted. Ask the delegate to use absolute file paths.
- Give each delegate a concrete deliverable, file ownership, necessary context, and validation criteria. Run independent work concurrently within available capacity without overlapping edits; sequence dependent work.
- Start a long-running command session with a short initial yield, announce the launch, and poll that same session until completion. Continue useful independent work while it runs.
- While it runs the wrapper reports one line per step (what the delegate says, each tool call) on stderr and in a per-run log; in Claude Code the `agy-live` mod draws that log as a band above the prompt, toggled with alt+a. The response and receipt come on stdout at the end.
- Do not impose an arbitrary ten-minute deadline. The wrapper supplies a long timeout; polling yields must not terminate a healthy command. Investigate actual errors or lack of progress before interrupting.
- Resume through the wrapper, retaining explicit `-m`, `-d`, and `-c`; never resume with bare agy. Send focused corrections for remaining work rather than restarting completed work.

## Accepting results

- Inspect the actual diff against requirements and project conventions, run relevant checks, and verify the delegate's claims. Reuse the conversation when corrections are useful; the coordinator may switch workers based on actual results, including failed corrections, with a brief reason. Honor user-required models.
- A successful run ends with the legacy `gemini:` receipt, selected model, and `conversation_id:`. The label remains `gemini:` even for Claude; it does not prove correctness.
- Report the result and receipt; surface launch, model, auth, or task failures plainly. Do not silently complete failed delegation with a different execution route.
- Keep coordination, integration, and final validation with the caller. The wrapper injects the first available workspace `AGENTS.md`, `CLAUDE.md`, or `CODEX.md` and skips permission prompts; keep work within the user's authorized scope.
- While the chosen route is agy, use the wrapper rather than PAL, LiteLLM, `agy-gemini-shim`, or raw agy execution. The coordinator may deliberately reassign orchestrator-selected work with a brief reason.
