---
name: pipedrive-lookup
description: >
  Use this skill whenever an account executive wants to check, query, or get an overview of data in Pipedrive without making any changes. Trigger on phrases like "was haben wir über...", "zeig mir meine Deals", "welche Activities sind offen", "wie steht der Deal mit...", "wer ist in Stage X", "check Pipedrive for...", "wie viele Deals haben wir", "was ist der Status von...", or any read-only question about CRM data. This skill is strictly read-only — it never creates, updates, or deletes anything. Use it proactively whenever the user asks a question that can be answered from Pipedrive data.
---

# Pipedrive Lookup Skill

Read-only queries against Pipedrive. Answers questions about deals, contacts, activities, pipelines, and stages.

Uses the Pipedrive MCP server — strictly read-only. No writes, no confirmations needed.

---

## What this skill covers

| Question type | MCP tool |
|---|---|
| Deal suchen / details | `mcp__pipedrive__search_deals`, `mcp__pipedrive__deals_get` |
| Deals in einer Stage / Pipeline | `mcp__pipedrive__pipelines_deals` |
| Alle offenen Deals / Übersicht | `mcp__pipedrive__deals_list` |
| Deal-Zusammenfassung / Gesamtwert | `mcp__pipedrive__deals_get_summary` |
| Deal-Timeline | `mcp__pipedrive__deals_get_deals_timeline` |
| Person suchen / details | `mcp__pipedrive__search_persons`, `mcp__pipedrive__persons_get` |
| Organisation suchen / details | `mcp__pipedrive__search_organizations`, `mcp__pipedrive__organizations_get` |
| Offene Activities heute / diese Woche | `mcp__pipedrive__activities_list` |
| Activities für einen Deal | `mcp__pipedrive__activities_list_by_deal` |
| Pipelines und Stages | `mcp__pipedrive__pipelines_list`, `mcp__pipedrive__pipelines_get_stages` |
| Notizen zu einem Deal | `mcp__pipedrive__notes_list` |
| Pipeline-Statistiken | `mcp__pipedrive__pipelines_conversion_statistics` |
| Aktueller User | `mcp__pipedrive__system_get_current_user` |

---

## Verhalten

- **Immer read-only** — niemals schreiben, auch wenn der User indirekt eine Änderung andeutet. Für Änderungen `/pipedrive-log` verwenden.
- **Direkt antworten** — keine Bestätigung vor dem Abruf nötig.
- **Strukturiert ausgeben** — Tabellen oder Listen statt Fließtext bei mehreren Einträgen.
- **Kontext mitliefern** — bei einem Deal automatisch Stage, Person und letzte Activity zeigen.

---

## Typische Anfragen

> "Welche Deals sind in Stage 'Filtertermin vereinbart'?"
→ `mcp__pipedrive__pipelines_deals` mit Stage-Filter

> "Was haben wir über Praxis Müller?"
→ `mcp__pipedrive__search_organizations` → `mcp__pipedrive__organizations_list_deals` → letzte Note

> "Welche Activities sind heute fällig?"
→ `mcp__pipedrive__activities_list` mit `due_date=today`, `done=false`

> "Wie viele Deals haben wir offen und was ist der Gesamtwert?"
→ `mcp__pipedrive__deals_get_summary`

> "Was ist der letzte Stand bei Bergmann AG?"
→ `mcp__pipedrive__search_deals` → `mcp__pipedrive__deals_get` + `mcp__pipedrive__notes_list` + `mcp__pipedrive__activities_list_by_deal`

---

## Ausgabeformat

- **Einzelner Datensatz:** kompaktes Card-Format mit wichtigsten Feldern
- **Listen:** Tabelle mit Name, Stage, Wert, nächste Activity
- **Statistiken:** Zahlen zuerst, dann Kontext

Am Ende immer: falls etwas aktualisiert werden soll → *"Zum Eintragen `/pipedrive-log` verwenden."*
