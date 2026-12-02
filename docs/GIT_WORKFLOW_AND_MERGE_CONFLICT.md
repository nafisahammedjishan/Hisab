# Git Workflow, Pull Requests and Merge Conflict

**Course:** CSE 3206 – Software Engineering Sessional (22 Series)
**Student:** Nafis Ahmed Jishan (Roll 2203171, Section C, RUET)
**Repository:** https://github.com/nafisahammedjishan/Hisab

This is a solo project. At my request, the Lab 6 branches, pull requests, review
comments and merges below were carried out on my GitHub account by Claude (an AI
assistant) from my PC: Git commands ran in PowerShell on my machine and the PR pages
were used in the browser. GitHub does not let an author approve their own PR, so each
review is a PR comment that records the decision.

## 1. Branch naming

| Prefix | Use | Example |
|---|---|---|
| `main` | Always working, protected by CI | `main` |
| `feature/<name>` | New behaviour | `feature/safe-to-spend-advisor` |
| `fix/<name>` | Bug fix | `fix/monthly-summary-keys` |
| `ci/<name>` | Workflow changes | `ci/selenium-e2e` |
| `docs/<name>` | Documentation | `docs/lab6-git-log` |

Commit messages follow Conventional Commits: `feat(scope): …`, `fix(scope): …`,
`test(scope): …`, `ci: …`, `docs: …`, `merge: …`.

## 2. Pull requests

| PR | Branch | Decision | Why |
|---|---|---|---|
| #1 | `feature/safe-to-spend-advisor` | Accepted | `SurvivalModeStrategy` added test-first: `c09e362` fails with `ImportError` (red), `211eb11` passes (green). `BudgetAdvisorContext` did not change (OCP). Merged although CI was red: the unit job already crashed on `main` while collecting `Tests/test_selenium_e2e.py` (Selenium not installed in CI). That was fixed next, in #2. |
| #2 | `ci/selenium-e2e` | Revised twice, then accepted | `7742ce1` only added an e2e job. CI: unit job still crashed on `import selenium`, and all 4 e2e tests failed with `net::ERR_CONNECTION_REFUSED` (no server). Review asked for changes. `6bacedd`: `pytest.importorskip` + `e2e` marker (`-m "not e2e"`), start `server.py`, `needs: test-and-coverage`. Unit job green, e2e 3/4. `b0adafe`: Selenium's `.text` is empty for `<option>`s in the hidden Deposit modal, so read `textContent`. All 4 e2e tests passed; merged. |
| #3 | `feature/experimental-crypto-payments` | Rejected (closed) | Out of scope (not in the SRS; users pay with cash, bKash, Nagad), no tests for the adapter, and handling wallet keys brings security and legal risk (Bangladesh Bank has warned that virtual currencies are not legal tender). Branch kept for later. |
| #4 | `fix/monthly-summary-keys` | Accepted | The Monthly Summary page read `expenses`, `net_savings`, `savings_rate`, `amount`, but `/api` returns `expense`, `netSavings`, `savingsRate`, `total`, so the card showed wrong values. |
| #5 | `feature/negative-savings-colour` | Accepted after resolving a conflict | See section 3. |
| #6 | `docs/lab6-git-log` | Accepted | This file and the README update. |

The separate *iOS Build & Test* workflow (macOS runner) is cancelled on every run and
is not part of these changes; the two *Hishab CI* jobs are the checks that matter.

## 3. Merge conflict

`feature/negative-savings-colour` was branched from `main` before PR #4 was merged.
Both branches changed the same line in `web-preview/index.html`:

```text
<<<<<<< HEAD            (feature/negative-savings-colour)
      document.getElementById('sumMonthExpense').innerText = formatBDT(res.expenses || 0);
      const savEl = document.getElementById('sumMonthSavings');
      savEl.innerText = formatBDT(res.net_savings || 0);
      savEl.style.color = (res.net_savings || 0) < 0 ? 'var(--danger-red)' : '';
      document.getElementById('sumMonthRate').innerText = (res.savings_rate !== undefined ? ...
=======
      document.getElementById('sumMonthExpense').innerText = formatBDT(res.expense || 0);
      document.getElementById('sumMonthSavings').innerText = formatBDT(res.netSavings || 0);
      document.getElementById('sumMonthRate').innerText = (res.savingsRate !== undefined ? ...
>>>>>>> main            (fix/monthly-summary-keys, merged in PR #4)
```

**Resolution:** keep both intentions — the red colour from the feature branch and
the correct API key `netSavings` from the fix. Neither side alone was right: taking
"ours" loses the feature, taking "theirs" brings the bug back.

```bash
git checkout feature/negative-savings-colour
git merge main            # CONFLICT (content): Merge conflict in web-preview/index.html
# edit the file, keep the combined version
git add web-preview/index.html
git commit -m "merge: resolve monthly summary conflict (keep netSavings key and red colour)"
git push              # PR #5 became mergeable, checks passed, merged
```
