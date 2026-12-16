# Projekt-Anleitung (`ANLEITUNG.md`)

> [English Guide: USAGE.md](./USAGE.md) | [Template-Übersicht: README.md](./README.md)

Diese Anleitung beschreibt Schritt für Schritt, wie du aus diesem Template ein echtes Softwareprojekt aufsetzt und im Alltag sauber mit **Google Antigravity IDE**, **WSL2 Ubuntu**, **Windows PowerShell 7+**, **GitHub** und **Codeberg / Forgejo** arbeitest.

Jede Regel, jedes Skript und jeder Workflow in diesem Repository folgt derselben strikten Prioritätenfolge:

**`Security > Performance > Usability`**

---

## 1. Neues Projekt aus diesem Template starten

### 1.1 Repository erstellen und lokal klonen

1. Erstelle auf **GitHub** (über **Use this template**) oder **Codeberg** (Fork/Mirror oder neues Ziel-Repository) dein neues Projekt-Repository.
2. Klone es lokal und wechsle in das Projektverzeichnis:

```sh
git clone git@github.com:<owner>/<your-project>.git
cd <your-project>
```

### 1.2 Optional: Dual-Forge-Push (Codeberg + GitHub) einrichten

Wenn du dein Projekt parallel auf Codeberg und GitHub spiegelst, kannst du `origin` so konfigurieren, dass ein `git push` beide Remotes gleichzeitig bedient:

```sh
git remote add codeberg git@codeberg.org:<owner>/<your-project>.git
git remote add github git@github.com:<owner>/<your-project>.git
git remote set-url --add --push origin git@codeberg.org:<owner>/<your-project>.git
git remote set-url --add --push origin git@github.com:<owner>/<your-project>.git
git push origin main
```

Wenn du nur eine Plattform nutzt, entferne beim Initialisieren einfach den nicht benötigten Workflow-Ordner (`.forgejo/workflows/` oder `.github/workflows/`).

### 1.3 Lokale Git-Hygiene aktivieren

Aktiviere die Conventional-Commits-Vorlage und optional die lokalen Pre-Commit-Hooks:

```sh
git config commit.template .gitmessage
# Optional (falls pre-commit installiert ist):
pre-commit install
```

Prüfe die Ausgangsbasis direkt vor den ersten eigenen Änderungen:

- **Windows PowerShell 7+:** `pwsh -NoProfile -File ./scripts/verify.ps1` und `pwsh -NoProfile -File ./tests/test_scripts.ps1`
- **Linux / WSL2 (`bash`):** `./scripts/verify.sh` und `./tests/test_scripts.sh`

---

## 2. Erstmaliges Projekt-Bootstrap (Automatisiert vs. Manuell)

### 2.1 Empfohlen: Mit Antigravity initialisieren (`bootstrap-project`)

Öffne das geklonte Projekt in **Google Antigravity** (mit **Gemini 4 Neon** oder **Orchestrator (Gemini 4 Neon)**) und nutze diesen Starter-Prompt:

```text
Führe .agents/skills/bootstrap-project/SKILL.md aus, um dieses Template für mein neues Projekt zu initialisieren.
Stelle mir zuerst die gebündelten Setup-Fragen und aktualisiere danach docs/, Dotfiles und scripts/verify.* sauber in einem isolierten Worktree.
```

Der Agent führt dich durch genau eine gebündelte Fragerunde (Projektziel, Non-Goals, Sprach-/Framework-Stack, Lizenz-Bestätigung, Ziel-Forges/OS) und übernimmt danach:

1. Das Ausfüllen von [docs/context.md](./docs/context.md) und [docs/specs.md](./docs/specs.md) (`SEC-*`, `FR-*`, `NFR-*`).
2. Das Erstellen des ersten Stack-ADRs unter [docs/adr/](./docs/adr/).
3. Das Zurücksetzen von [docs/task_on_hand.md](./docs/task_on_hand.md) sowie einen sauberen `## Project Initialization`-Trenner am Ende von [docs/development_log.md](./docs/development_log.md), ohne die Template-Historie zu verändern.
4. Das Einhängen deiner Projekt-Linter, -Tests und Security-/Lizenz-Scanner in `scripts/verify.sh`, `scripts/verify.ps1` und CI.

### 2.2 Manuelle Bootstrap-Checkliste

Wenn du das Repository lieber selbst einrichtest, arbeite diese Punkte ab:

1. **Kerndokumentation ausfüllen:**
   - Platzhalter in [docs/context.md](./docs/context.md) ersetzen (Mission, Non-Goals, Stack, Threat-Boundaries).
   - Erste `FR-*`-, `NFR-*`- und `SEC-*`-Anforderungen in [docs/specs.md](./docs/specs.md) eintragen.
   - `docs/adr/0005-<stack>.md` anlegen (Vorlage: [docs/adr/0000-template.md](./docs/adr/0000-template.md)) und Stack-Wahl inkl. `>= 2` verworfener Alternativen dokumentieren.
2. **Sicherheitskontakt aktualisieren:**
   - Platzhalter-Kontakt in [SECURITY.md](./SECURITY.md) ersetzen.
3. **Stack-Dotfiles aktivieren:**
   - Passende Sprachblöcke in [.gitignore](./.gitignore) (z. B. `node_modules/`, `.venv/`, `target/`), [.editorconfig](./.editorconfig) (z. B. 4 Spaces für Python/Rust/C#) und [.env.example](./.env.example) einkommentieren.
   - Bei Bedarf [.env.example](./.env.example) lokal nach `.env` kopieren (`.env` ist gitignored und für den Agenten gesperrt — niemals committen).
4. **Projekt-Checks in `scripts/verify.*` einhängen:**
   - `run_project_linters`, `run_project_tests` und `run_project_security_checks` in [scripts/verify.sh](./scripts/verify.sh) sowie die PowerShell-Gegenstücke (`Invoke-ProjectLinters`, `Invoke-ProjectTests`, `Invoke-ProjectSecurityChecks`) in [scripts/verify.ps1](./scripts/verify.ps1) ausfüllen.
   - Typische Beispiele: `ruff check .` / `pytest`, `eslint .` / `npm test`, `go test ./...`, `cargo test` sowie `reuse lint`, `osv-scanner .`, `trivy fs .` oder `cargo deny check licenses`.
5. **Laufzeit-Setup in CI spiegeln:**
   - SHA-gepinnte Setup-Actions in [.github/workflows/ci.yaml](./.github/workflows/ci.yaml) und [.forgejo/workflows/ci.yaml](./.forgejo/workflows/ci.yaml) ergänzen (niemals `:latest`, `-latest` oder bewegliche `@main`-Refs nutzen).
   - Die Renovate-App bzw. den Bot aktivieren, damit [renovate.json](./renovate.json) automatische PRs für SHAs, OCI-Digests und Pre-Commit-Hooks erstellt.

### 2.3 Standard-Lizenz (`GPL-3.0-or-later`) bei Bedarf ändern

Dieses Template steht unter **`GPL-3.0-or-later`** ([LICENSE](./LICENSE)) und prüft dies automatisch. Wenn dein abgeleitetes Projekt eine andere Lizenz nutzt (z. B. `MIT` oder `Apache-2.0`):

1. Dokumentiere den Lizenzwechsel in einem neuen ADR unter [docs/adr/](./docs/adr/).
2. Ersetze [LICENSE](./LICENSE) durch den neuen Lizenztext.
3. Aktualisiere den erwarteten SHA-256-Hash für `LICENSE` sowie die 3-Zeilen-SPDX-Prüfung (`# SPDX-License-Identifier: ...`) in [scripts/verify.sh](./scripts/verify.sh) und [scripts/verify.ps1](./scripts/verify.ps1).
4. Passe `SEC-003` in [docs/specs.md](./docs/specs.md), Regel Nr. 4/5 in [.agents/rules/security-and-secrets.md](./.agents/rules/security-and-secrets.md), [CONTRIBUTING.md](./CONTRIBUTING.md) und [.agents/agents/auditor/agent.md](./.agents/agents/auditor/agent.md) an.

---

## 3. Täglicher Entwicklungs-Workflow (Risiko-Tiers & 6-Phasen-Loop)

### 3.1 Jede Aufgabe zuerst nach Risiko-Tier einstufen

Damit winzige Korrekturen nicht im Prozess ersticken, riskante Änderungen aber maximal abgesichert bleiben, definiert [AGENTS.md](./AGENTS.md) drei Stufen:

| Tier | Typische Änderungen | Erforderlicher Ablauf |
| :--- | :--- | :--- |
| **Tier 0** | Trivialer Typo, Kommentar oder kleine Doku-Politur ohne Verhaltens- oder Security-Auswirkung | Nur L1 `scripts/verify.*` (Exit `0`). Kein PRP und kein L2-`auditor` nötig. |
| **Tier 1** | Normales Feature, lokaler Umbau oder nicht-sicherheitskritischer Bugfix | Kompakter Plan + Freigabe -> isoliertes Worktree -> atomare Commits -> L1 + L2 `auditor` + L3-Freigabe. |
| **Tier 2** | Security, Auth, Input-Validierung, Architektur, neue Abhängigkeiten, CI/Infra oder große Multi-Modul-Umbauten | Voller 6-Phasen-Loop (Discovery, Spec/PRP, ADR, Worktree, Plan-Freigabe, L1 + L2 + L3, Handoff) + `.agents/skills/antigravity-orchestration/SKILL.md`. |

### 3.2 Der 6-Phasen-Loop (Tier 1 & Tier 2)

1. **Discover:** [docs/context.md](./docs/context.md), [docs/specs.md](./docs/specs.md) und [docs/task_on_hand.md](./docs/task_on_hand.md) lesen. Offene Fragen zu Scope, Threat-Model und Akzeptanzkriterien in genau einem gebündelten Fragensatz klären (`.agents/skills/discover-and-spec/SKILL.md`).
2. **Spec / ADR:** Anforderungen mit `FR-*`/`NFR-*`/`SEC-*`-IDs in [docs/specs.md](./docs/specs.md) festhalten, bei mittleren/großen Aufgaben [docs/prp/0000-template.md](./docs/prp/0000-template.md) instanziieren und bleibende Architekturentscheidungen in [docs/adr/](./docs/adr/) protokollieren (`.agents/skills/write-adr/SKILL.md`).
3. **Isolate:** Tier-1/2-Änderungen niemals direkt auf `main` entwickeln. Isoliertes Worktree unter `.worktrees/<task>` anlegen:
   - **PowerShell 7+:** `pwsh -NoProfile -File ./scripts/worktree.ps1 create <task> <type>/<task> main`
   - **Linux / WSL2:** `./scripts/worktree.sh create <task> <type>/<task> main`
4. **Implement:** Konkreten Schritt-für-Schritt-Plan (Dateien + Prüfkriterien) vorstellen und vor Code-Edits explizite Freigabe abwarten. Strukturelle Refactors, Tests und Verhaltensänderungen in getrennte, atomare Conventional Commits (`.gitmessage`) aufteilen; Checkboxes in [docs/task_on_hand.md](./docs/task_on_hand.md) erst nach realer Verifikation abhaken.
5. **Verify (3-Layer Gate):**
   - **Layer 1:** `./scripts/verify.sh` bzw. `pwsh -NoProfile -File ./scripts/verify.ps1` plus Projekttests ausführen (und `./tests/test_scripts.*`, wenn Skripte/Hooks geändert wurden). Exit ungleich `0` = **Blocker**.
   - **Layer 2:** Den schreibgeschützten Subagenten [.agents/agents/auditor/agent.md](./.agents/agents/auditor/agent.md) mit frischem Kontext gegen `docs/specs.md`, `docs/adr/`, Security-Regeln und `GPL-3.0-or-later`-Kompatibilität prüfen lassen. Alle **Blocker** beheben und L1 + L2 erneut ausführen.
   - **Layer 3:** Nachweis-Zusammenfassung prüfen und Merge nach `main` explizit freigeben (danach das Worktree über `worktree.ps1 remove <task>` oder `worktree.sh remove <task>` entfernen).
6. **Log / Handoff:** Vor Session-Ende, Task-Wechsel oder `/compact` den Skill `.agents/skills/session-handoff/SKILL.md` ausführen. Er räumt [docs/task_on_hand.md](./docs/task_on_hand.md) auf und hängt maximal 3 Zeilen an [docs/development_log.md](./docs/development_log.md) an.

### 3.3 Praxistipps für Worktrees

- Gitignorierte Dateien wie eine lokale `.env` oder `node_modules/` werden nicht automatisch nach `.worktrees/<task>` kopiert. Halte `.env` außerhalb des Agenten-Zugriffs und nutze bei Bedarf gemeinsame Paket-Caches oder installiere Abhängigkeiten sauber im Worktree.
- [.vscode/settings.json](./.vscode/settings.json) lässt `.worktrees/` im VS-Code-/Antigravity-Explorer **sichtbar**, schließt den Ordner aber aus der globalen Suche (`search.exclude`) und den File-Watchern (`files.watcherExclude`) aus.

---

## 4. Modellwahl in Antigravity & Multi-Agent-Orchestrierung

### 4.1 Orchestrator vs. Standalone-Modelle richtig wählen

| Aufgabentyp | Empfohlene Einstellung | Begründung |
| :--- | :--- | :--- |
| Normale Features, Multi-File-Refactors, Standard-Bugfixes (**~70–80 % des Alltags**) | **Orchestrator (Gemini 4 Neon)** | **Gemini 4 Neon** plant und prüft Edge Cases; **Gemini 4 Hydrogen** erledigt Datei-Edits, Worktrees und Doku-Updates schnell und quota-schonend. |
| Security-kritischer Code (Auth, Parser, Berechtigungen, CI, Hooks, Skripte) | **Standalone Gemini 4 Neon** (`High` / `Extra`) | Setzt `Security > Performance > Usability` bei jedem einzelnen Edit ohne leichteres Executor-Modell durch. |
| Discovery, Specs (`discover-and-spec`), ADRs (`write-adr`), schweres Debugging | **Standalone Gemini 4 Neon** (`High` / `Extra`) | Reine Analyse- und Design-Arbeit mit minimalen mechanischen Edits. |
| Kritische Layer-2-Security-/Logik-Audits | **Standalone Gemini 4 Neon** (oder **Claude in `/swarm`**) | Tiefes Reasoning oder echte Cross-Model-Vielfalt findet subtile Injektions- und Grenzfall-Fehler deutlich zuverlässiger. |
| Winzige Tier-0-Edits (Typos, Kommentare, Formatierung) | **Gemini 4 Hydrogen** | Kein unnötiger Planungs-Overhead. |

### 4.2 Große Projekte mit der kompletten Antigravity-Maschinerie skalieren (Tier 2)

Für komplexe oder modulübergreifende Tier-2-Aufgaben ordnet [.agents/skills/antigravity-orchestration/SKILL.md](./.agents/skills/antigravity-orchestration/SKILL.md) jede Aufgabe dem passenden Antigravity-Modus zu:

| Situation | Empfohlener Modus / Mechanismus |
| :--- | :--- |
| Breite, sauber aufteilbare Multi-Modul-Umsetzung oder unabhängiges Cross-Model-Audit | **`/swarm`** (+ Claude-Protokoll) |
| Einzelnes, besonders hartes Problem (Race Conditions, Kryptografie, tiefer Performance-Bug) | **`/boost`** |
| Langanhaltende autonome Umsetzung über mehrere Phasen oder über Nacht | **`/teamwork`** oder **`/goal`** |
| Unklare, folgenreiche Architektur- oder Sicherheitsanforderungen | **`/grill-me`** + `discover-and-spec` |
| Deterministischer Code-gesteuerter Fan-out über N Dateien oder Review-Perspektiven | **`run_workflow`** (`parallel` / `pipeline`) |

### 4.3 Limitierte Claude-Modelle gezielt in `/swarm` nutzen

Der Standard-**Orchestrator (Gemini 4 Neon)**, `invoke_subagent` und `run_workflow` laufen ausschließlich auf Gemini-Tiers. **Explizites Pinnen auf Claude-Modelle steht dir in `/swarm` zur Verfügung.**

So holst du aus einem begrenzten Claude-Kontingent den maximalen Nutzen (gemäß [claude-swarm-protocol.md](./.agents/skills/antigravity-orchestration/references/claude-swarm-protocol.md)):

1. Starte große Tier-2-Features oder sicherheitskritische Meilensteine mit `/swarm`.
2. Der Koordinator fragt verfügbare Account-Modelle zuerst live per `swarm(action="models", all=true)` ab, statt veraltete Modell-IDs hart zu hinterlegen.
3. **Claude wird strikt für Rollen mit höchstem Hebel reserviert:**
   - **Cross-Model Layer-2 Security- & Logik-Auditor** (`workspace: "inherit"`): Ein unabhängiges Claude-Modell prüft Gemini-Code gegen `docs/specs.md`, `docs/adr/` und `GPL-3.0-or-later`.
   - **Architektur- / ADR-Challenger** (`workspace: "inherit"`): Stellt Threat-Boundaries und Design-Abwägungen vor der Implementierung auf den Prüfstand.
   - **Maximal ein kritischer Kern-Autor** (`workspace: "share"`): Nur für ein einzelnes Modul mit extremer Sicherheits- oder Algorithmus-Komplexität.
4. Parallele Routine-Slices, Tests und Dokumentation laufen auf Gemini (`workspace: "share"` für Autoren, `"inherit"` für L1-Verifier).
5. Läuft ein Claude-Worker in ein Quota- oder Kapazitätslimit, schaltet der Koordinator ihn **im laufenden Gespräch** per `swarm(action="model", ...)` auf Gemini um, ohne Konversationskontext zu verlieren.

**Beispiel-Starter-Prompt für `/swarm`:**

```text
/swarm Setze <Tier-2-Feature> gemäß docs/specs.md (#FR-NNN, #SEC-NNN) um.
Befolge .agents/skills/antigravity-orchestration/SKILL.md und references/claude-swarm-protocol.md:
- Prüfe verfügbare Modelle zuerst via swarm(action="models", all=true).
- Nutze Gemini-Worker (workspace: "share") für parallele Implementierungs-Slices und Tests.
- Pinne einen Claude-Worker (workspace: "inherit") gezielt als unseren Cross-Model Layer-2 Security- & Logik-Auditor.
- Integriere Änderungen erst, nachdem L1 verify.* und L2 (0 Blocker) bestanden sind.
```

---

## 5. Skills, Playbooks & deterministische Sicherheits-Guardrails

### 5.1 Deterministische `PreToolUse`-Hooks (`.agents/hooks.json`)

Reine Prompt-Regeln können bei großem Kontext oder Prompt-Injection versagen. Deshalb ruft [.agents/hooks.json](./.agents/hooks.json) das Python-Skript [scripts/agent-guard.py](./scripts/agent-guard.py) (reine Python-3-Stdlib, keine externen Abhängigkeiten) **vor** jedem Tool-Aufruf auf:

- **Hartes `deny` für destruktive oder schreibende Befehle:** `rm -rf` / `rm -Rf` / `rm -r -f`, PowerShell `Remove-Item -Recurse -Force`, `git reset --hard`, `git clean -f`, `git push -f`/`--force`/`--force-with-lease`, `git checkout -f`/`--`, `git restore`, `gh auth token` sowie schreibende `gh`-Befehle (`repo`, `pr`, `issue`, `release`, `secret`, `variable`, nicht-`GET` `gh api`).
- **Hartes `deny` für Secret-Dateizugriffe:** blockt `read_file`, `view_file`, `write_file`, `edit_file` (sowie die Antigravity-Aliase `write_to_file`, `replace_file_content`, `multi_replace_file_content`) und direkte Shell-Reads (`cat`, `Get-Content` usw.) auf `.env`, `.env.*` (außer `.env.example`), `*.pem`, `*.key`, `*.p12`, `*.pfx`, `*.jks`, `*.keystore`, `id_rsa` und `id_ed25519` (case-insensitiv zum Schutz unter Windows NTFS).
- **Pflicht-Rückfrage (`force_ask`) auf geschützten Branches:** Ein direktes `git commit` auf `main` oder `master` (oder wenn das Ziel-Repo nicht verifizierbar ist) verlangt eine explizite Bestätigung.
- **Fail-Closed:** Ungültige Hook-Payloads führen automatisch zu `force_ask`.

### 5.2 Kurzübersicht aller Skills & Playbooks

| Skill / Playbook | Wann einsetzen | Beispiel-Prompt |
| :--- | :--- | :--- |
| `bootstrap-project` | Einmal direkt nach Fork/Klon | `Führe bootstrap-project aus, um dieses Repo für ein Python-CLI einzurichten.` |
| `discover-and-spec` | Neue Features oder unklare Anforderungen | `Starte discover-and-spec für die Benutzer-Authentifizierung.` |
| `write-adr` | Stack-, Architektur-, Sicherheits- oder Lizenzentscheidungen | `Schreibe ein ADR zum Vergleich SQLite vs. Postgres für lokalen State.` |
| `worktree-task` | Isolierung jeder Tier-1/2-Änderung | `Erstelle ein Worktree für feat/rate-limiter und trage es in task_on_hand.md ein.` |
| `engineering-playbooks` (`debugging`) | Reproduzierbare Bugs | `Nutze das debugging-Playbook, um den Parser-Crash bei leerer Eingabe zu analysieren.` |
| `engineering-playbooks` (`refactoring`) | Strukturverbesserung ohne Verhaltensänderung | `Nutze das refactoring-Playbook, um Config-Laden und Validierung zu trennen.` |
| `engineering-playbooks` (`performance-investigation`) | Latenz-, Speicher- oder CPU-Engpässe | `Nutze das performance-investigation-Playbook zur Analyse der Startzeit.` |
| `engineering-playbooks` (`legacy-modernization`) | Dependency-/Runtime-Upgrades oder Strangler-Migration | `Nutze das legacy-modernization-Playbook für die Migration von API v1 auf v2.` |
| `audit-and-verify` | Vor Commit, Merge oder Übergabe | `Führe das 3-Layer-Gate (audit-and-verify) auf diesem Branch aus.` |
| `session-handoff` | Vor Session-Ende, Task-Wechsel oder `/compact` | `Führe session-handoff aus, damit wir sauber /compact nutzen können.` |
| `antigravity-orchestration` | Große Multi-Modul- oder sicherheitskritische Tier-2-Projekte | `Plane dieses Tier-2-Vorhaben mit antigravity-orchestration.` |

### 5.3 Verifikations- und Selbsttest-Befehle (Dual-OS)

```powershell
# Windows PowerShell 7+
pwsh -NoProfile -File ./scripts/verify.ps1
pwsh -NoProfile -File ./scripts/verify.ps1 -Strict -GitleaksExternal
pwsh -NoProfile -File ./tests/test_scripts.ps1
```

```sh
# Linux / WSL2 bash
./scripts/verify.sh
./scripts/verify.sh --strict --gitleaks-external
./tests/test_scripts.sh
```

`scripts/verify.*` prüfen die Token-Budgets (`NFR-001`) automatisch (`AGENTS.md <= 70` Zeilen ohne Frontmatter, `always_on <= 6,000` Bytes, Frontmatter-Metadaten `<= 4,500` Bytes, jede `SKILL.md <= 100` Zeilen) sowie strikte SHA-256- und Struktur-Parität zwischen `USAGE.md` und `ANLEITUNG.md`. Wiederkehrende Projektregeln speicherst du über `/learn` in `.agents/rules/` oder `.agents/skills/`, statt `AGENTS.md` aufzublähen.

### 5.4 Schreibgeschützter GitHub-Actions-Inspektor (`scripts/check-ci.py`)

Um GitHub-Actions-Runs, Job-Steps und Fehler-Logs zu prüfen, ohne einen PAT im Agenten-Kontext offenzulegen, nutzt du [scripts/check-ci.py](./scripts/check-ci.py) (reine Python-3-Stdlib, ausschließlich HTTPS-`GET`-Anfragen, automatische Token-Schwärzung):

```sh
python ./scripts/check-ci.py --limit 3 --logs
python ./scripts/check-ci.py --branch main --wait --logs
```

Auth-Priorität (wird niemals auf stdout/stderr ausgegeben):

1. **`gh`-CLI-Keyring (empfohlen):** `gh auth login` mit einem Fine-Grained Read-Only PAT (`Actions: Read-only`, `Metadata: Read-only`) im OS-Credential-Manager.
2. **Umgebungsvariable / lokale `.env` als Fallback:** `GITHUB_CI_READ_TOKEN` in der Prozess-Umgebung oder in gitignorierter `.env`.
3. **Unauthentifizierter Fallback:** liest den öffentlichen Workflow-/Job-Status, falls kein Token hinterlegt ist.

---

## 6. Troubleshooting & typische Stolperfallen

- **WSL2 `git` meldet `Git unavailable` innerhalb eines unter Windows angelegten `.worktrees/<task>`:** Git for Windows schreibt einen `C:/...`-Pfad in die `.git`-Worktree-Pointer-Datei, den Linux-`/usr/bin/git` unter WSL2 nicht auflösen kann. `scripts/verify.sh` weicht dort sauber auf `find` aus (unter Ausschluss von `node_modules/`, `.venv/`, `target/` usw.), während `./tests/test_scripts.sh` volles Git + `worktree.sh` isoliert in `/tmp` testet. In CI oder nativen WSL2-Klonen arbeitet `git` direkt.
- **`[WARN] gitleaks / shellcheck / PyYAML not installed` lokal vs. Abbruch mit `--strict`:** Lokale Standardläufe warnen lediglich, wenn optionale Tools fehlen; mit `--strict` / `-Strict` schlägt die Prüfung (wie in `.github/workflows/ci.yaml`) hart fehl. Installiere `gitleaks`, `shellcheck` und `PyYAML`, falls du `--strict` lokal erzwingen willst, oder übergib `--gitleaks-external` / `-GitleaksExternal`, wenn Gitleaks als eigener CI-Job läuft.
- **Agent meldet blockierten Zugriff auf `.env`:** Das ist ein gewollter Schutz durch [scripts/agent-guard.py](./scripts/agent-guard.py). Bearbeite `.env` selbst und pflege nur Variablennamen und `CHANGE_ME_*`-Platzhalter in `.env.example`.
- **Bestätigungsabfrage bei `git commit` (`force_ask`):** Du committest direkt auf `main` oder `master`. Lege über `scripts/worktree.*` ein isoliertes Worktree an, sofern du nicht bewusst eine Tier-0-Ausnahme bestätigst.

[//]: # (usage-sha256: 7c658318f5ff76196c02ade7e8cd231defd560cf3904a1e40033ff579ee0501a)
