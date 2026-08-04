---
name: pipedrive-log
description: >
  Use this skill whenever an account executive wants to log a customer meeting, update a deal, enter notes, or schedule follow-up activities in Pipedrive CRM. Trigger on any message like "I just had a meeting with...", "log this in the CRM", "update Pipedrive for...", "add a note for...", "we spoke with [customer] and...", "schedule a follow-up with...", or any verbal/written debrief about a customer interaction. Even if the user doesn't explicitly mention Pipedrive, use this skill whenever they describe a sales interaction that should be recorded. Always use this skill proactively when the user mentions a customer, deal outcome, next steps, pricing discussed, or any sales-relevant information that belongs in a CRM.
---

# Pipedrive Log Skill

Logs meeting notes, updates deal fields, and schedules follow-up activities in Pipedrive from a free-form verbal or written debrief.

Uses the Pipedrive MCP server — no API token or Python scripts needed. All calls go through the MCP tools (`mcp__pipedrive__*`).

---

## Step 1 — Extract Intent from Debrief

Parse the AE's free-form input. Do NOT ask clarifying questions upfront — infer and proceed. Confirm ambiguous items only at the end.

Extract:
- **Customer identifier**: person name, company name, or deal name
- **Meeting summary**: what was discussed
- **Deal field updates**: stage, value/MRR/ARR/ACV, probability, close date, loss reason
- **Contact updates**: phone, email, title
- **Next steps / follow-ups**: with dates if mentioned
- **Note content**: full meeting narrative

---

## Step 2 — Find the Record

Sequenziell vorgehen — so früh wie möglich stoppen:

1. `mcp__pipedrive__search_deals` (term = Kundenname) → Treffer? → `mcp__pipedrive__deals_get` → **Stop**
2. Kein Treffer → `mcp__pipedrive__search_organizations` → Treffer? → `mcp__pipedrive__organizations_get` → **Stop**
3. Nur wenn Person explizit genannt (z. B. der genannte persönliche Kontakt) → `mcp__pipedrive__search_persons` → `mcp__pipedrive__persons_get`

Person- und Org-Details nur nachladen wenn für den konkreten Update-Schritt gebraucht (z.B. `person_id` für Aktivität).

Bestes Name-Match automatisch wählen. Bei echter Ambiguität (2+ gleichwertige Treffer): Optionen zeigen, fragen — aber selten.

Nichts gefunden: *"Kein Eintrag für [Name] in Pipedrive gefunden. Soll ich einen neuen anlegen?"* — nie auto-anlegen.

---

## Step 3 — Add a Meeting Note

Use `mcp__pipedrive__notes_create` with:

```json
{
  "content": "<html-formatted meeting summary>",
  "deal_id": <deal_id>,
  "person_id": <person_id>,
  "org_id": <org_id>
}
```

Format note content as clean HTML:

```html
<b>Meeting Summary</b><br>
[summary paragraph]<br><br>
<b>Key Points Discussed</b><br>
<ul><li>...</li></ul>
<b>Next Steps</b><br>
<ul><li>...</li></ul>
```

---

## Step 4 — Update Deal Fields

If deal changes were mentioned, use `mcp__pipedrive__deals_update`.

Only include fields that were explicitly mentioned — never patch fields the AE didn't mention.

**Field mapping:**

| AE mentions | Field / Tool |
|---|---|
| Phase / Stage | `stage_id` — look up via `mcp__pipedrive__pipelines_get_stages` |
| Pipeline | `pipeline_id` — look up via `mcp__pipedrive__pipelines_list` |
| Won | `status: "won"` |
| Lost | `status: "lost"` + `lost_reason` |
| Verlustgrund | `lost_reason` (free text) |
| Erwartetes Abschlussdatum | `expected_close_date` (YYYY-MM-DD) |
| Wahrscheinlichkeit | `probability` (0–100) |
| Wert / Vertragswert | `value` (numeric) |
| Deal-Titel | `title` |
| Deal-Besitzer | `owner_id` — look up via `mcp__pipedrive__users_find` |
| Custom fields (MRR, ARR, etc.) | Keys aus Tabelle unten — direkt verwenden |

**Custom Field Keys:**

> Diese Tabelle wird pro Pipedrive-Account einmalig per `fields_list_deal_fields` befüllt und dann hier hinterlegt — genau damit die Skill zur Laufzeit **keinen** zusätzlichen Lookup-Call braucht. In dieser öffentlichen Repo-Version sind die echten Hash-Keys durch Platzhalter ersetzt, damit die interne Feldstruktur nicht offenliegt; in der produktiven Instanz stehen hier die tatsächlichen Keys.

| Feldname | Key | Typ | Wert-Hinweis |
|---|---|---|---|
| MRR | `mrr` | monetary | natives Feld, kein Hash |
| ARR | `arr` | monetary | natives Feld, kein Hash |
| ACV | `acv` | monetary | natives Feld, kein Hash |
| Qualification Score | `<custom-field-hash-1>` | double | |
| Account-Kennzahl (z. B. Nutzeranzahl) | `<custom-field-hash-2>` | double | |
| Hauptkontakt (People-Feld) | `<custom-field-hash-3>` | people | Person-ID übergeben, kein Freitext |
| Kontakt-Mobilnummer | `<custom-field-hash-4>` | varchar | |
| Kontakt-E-Mail | `<custom-field-hash-5>` | varchar | |
| Opt-in-Flag | `<custom-field-hash-6>` | enum | Ja = `<option-id>` |
| Automatisierungs-Flag A | `<custom-field-hash-7>` | enum | Ja = `<option-id>` |
| Automatisierungs-Flag B | `<custom-field-hash-8>` | enum | Completed = `<option-id>` |

`fields_list_deal_fields` **nie aufrufen**, solange die Tabelle oben mit echten Keys befüllt ist — genau das ist der Zweck des Caches.

---

## Step 5 — Schedule Follow-up Activities

For each next step mentioned, use `mcp__pipedrive__activities_create`:

```json
{
  "subject": "<activity title>",
  "type": "<call|meeting|email|task|deadline>",
  "due_date": "YYYY-MM-DD",
  "due_time": "HH:MM",
  "deal_id": <deal_id>,
  "person_id": <person_id>,
  "note": "<additional context>"
}
```

**Date inference:** "tomorrow" → next day | "next week" → Monday | "in 2 weeks" → +14 days | no date → +3 business days (flag assumption)

**Activity type mapping:** call/reach out → `call` | meeting/demo → `meeting` | send email/proposal → `email` | prepare/review → `task`

---

## Step 5.5 — Bestätigung VOR dem Schreiben (PFLICHT)

Bevor irgendein MCP-Call gemacht wird, Zusammenfassung zeigen und auf Bestätigung warten:

```
📋 Das würde ich in Pipedrive eintragen — alles korrekt?

Deal: [Deal-Titel] ([Deal-ID])

📝 Notiz:
   [2–3 Satz Zusammenfassung]

🔄 Felder:
   Phase    → [Neuer Stage-Name]
   MRR      → €X.XXX

📅 Aktivitäten:
   Call am [Datum] [Uhrzeit] — "[Betreff]"

Soll ich das so eintragen? (ja / korrigiere X / abbrechen)
```

Nur geänderte Felder zeigen. Bei Korrektur: Zusammenfassung aktualisieren und nochmal bestätigen lassen.

---

## Step 6 — Bestätigung nach dem Schreiben

```
✅ Eingetragen in Pipedrive für [Kundenname]:

📝 Notiz hinzugefügt zu Deal "[Deal-Titel]"
🔄 Deal aktualisiert: Phase → [Neue Phase], MRR → €X.XXX
📅 Aktivität angelegt: Call am [Datum] — "[Betreff]"
```

Bei API-Fehler: Fehlermeldung klar zeigen und konkreten nächsten Schritt vorschlagen.

---

## Edge Cases

- **Kein Deal gefunden:** Anbieten einen neuen anzulegen via `mcp__pipedrive__deals_create`.
- **Mehrere Kunden erwähnt:** Jeden separat verarbeiten, jeweils bestätigen lassen.
- **Won/Lost:** Bei Lost immer `lost_reason` erfragen oder ableiten.
- **Stage nicht erkannt:** `mcp__pipedrive__pipelines_get_stages` aufrufen, verfügbare Stages zeigen.
- **Custom field nicht gefunden:** Key-Tabelle in Step 4 prüfen. Falls Key dort nicht gelistet: überspringen und erwähnen.
