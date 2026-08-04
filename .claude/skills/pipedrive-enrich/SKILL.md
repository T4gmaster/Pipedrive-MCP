---
name: pipedrive-enrich
description: >
  Use this skill whenever an account executive wants to enrich, verify, or check contact data for leads or deals in Pipedrive before calling them. Trigger on phrases like "enrich leads", "check data", "Daten prüfen", "prepare my call list", "verify contact info", "fill in missing data", or any request to look up information about a customer account before outreach. The key contact at each account has a defined role (see the account's contact-role custom field). Always use this skill proactively when the user wants to prepare for cold calls or mentions an account name in the context of data quality.
---

# Pipedrive Enrich Skill

Enriches Pipedrive leads/deals with verified data scraped from the web before outreach.

Uses the Pipedrive MCP server — no API token or Python scripts needed.

**Target data per account:** Telefonnummer, Website, Öffnungszeiten/Erreichbarkeit, Branche/Kategorie, Hauptkontakt Name/Telefon/E-Mail

---

## Step 1 — Identify which deals to enrich

**Option A — AE names a specific account:** Search directly (Step 2).

**Option B — "enrich my leads" / "prepare my call list" (Prio 3):**
`mcp__pipedrive__deals_list` mit `status=open` aufrufen. Die Response enthält bereits alle Custom-Field-Werte direkt im Deal-Objekt — kein `deals_get` pro Deal nötig für den Gap-Check.

Gap-Analyse direkt auf der List-Response:
- Kontakt-Mobilnummer → Key siehe Tabelle in Step 4
- Kontakt-E-Mail → Key siehe Tabelle in Step 4
- Telefon / Website → nur prüfbar via Org → `mcp__pipedrive__organizations_get` **nur für Deals**, bei denen diese Felder fehlen

`deals_get` nur aufrufen wenn ein einzelner Deal tiefere Details braucht (z.B. Notiz-History, Person-Verknüpfung).

Ergebnis zeigen:
```
5 Deals mit unvollständigen Daten:
1. Konto A (Berlin)   – fehlt: Telefon, Website
2. Konto B (Hamburg)  – fehlt: Kontakt-E-Mail
Alle anreichern? Oder bestimmte auswählen?
```

**Option C — AE provides a list:** Search Pipedrive first for each entry. Only if nothing found, offer to create.

---

## Step 2 — Find the record in Pipedrive (Einzelkonto)

Sequenziell vorgehen — so früh wie möglich stoppen:

1. `mcp__pipedrive__search_deals` (term = Kontoname / Ansprechpartner) → Treffer? → `mcp__pipedrive__deals_get` → **Stop**
2. Kein Treffer → `mcp__pipedrive__search_organizations` → Treffer? → `mcp__pipedrive__organizations_get` → **Stop**
3. Nur wenn Kontaktname explizit gesucht → `mcp__pipedrive__search_persons` → `mcp__pipedrive__persons_get`

Gap-Liste erstellen — nur leere Felder recherchieren und befüllen. Manuell gepflegte Daten nie überschreiben.

Nichts gefunden: *"Kein Eintrag für [Name] gefunden. Soll ich einen neuen anlegen?"* — nie auto-anlegen.

---

## Step 3 — Research the account on the web

Search order:
1. `"{Kontoname}" "{Stadt}" Telefon Öffnungszeiten`
2. `"{Kontoname}" "{Stadt}" Kategorie`
3. Branchenspezifische Verzeichnisse / Bewertungsportale, Google Maps

**Kategorie/Branche standardisieren** auf eine feste, kurze Liste passend zum eigenen Vertikal.

---

## Step 4 — Write back to Pipedrive

Only update empty fields. Never overwrite existing data.

**Organization** — `mcp__pipedrive__organizations_update`: `address`, `web`

**Person (Hauptkontakt)** — `mcp__pipedrive__persons_update`:
- `phone`: `[{"value": "<phone>", "primary": true, "label": "work"}]`
- `email`: `[{"value": "<email>", "primary": true, "label": "work"}]`

**Deal custom fields** — `mcp__pipedrive__deals_update`:

> Die Keys werden pro Account einmalig per `fields_list_deal_fields` ermittelt und dann hier hinterlegt, um den Lookup-Call bei jedem Lauf zu sparen. In dieser öffentlichen Repo-Version sind die echten Hash-Keys durch Platzhalter ersetzt.

| Feldname | Key | Typ | Wert-Hinweis |
|---|---|---|---|
| Kontakt-Mobilnummer | `<custom-field-hash-4>` | varchar | |
| Kontakt-E-Mail | `<custom-field-hash-5>` | varchar | |
| Qualification Score | `<custom-field-hash-1>` | double | |

Hinweis: "Branche/Kategorie" existiert nicht als eigenes Deal Custom Field. Branche in der Notiz dokumentieren.
Hauptkontakt-Feld ist Typ `people` — nur beschreiben via `mcp__pipedrive__persons_update`, nicht als Text im Deal setzen.

**Öffnungszeiten/Erreichbarkeit** — `mcp__pipedrive__notes_create`:
```html
<b>Erreichbarkeit (recherchiert)</b><br>
Mo–Fr: 08:00–12:00 | Mo, Di, Do: 15:00–18:00<br>
<i>Quelle: Website des Kontos</i>
```

---

## Step 5 — Report back

```
✅ Konto A (München) — Daten aktualisiert:
📞 Telefon: 089 123 456 78
🌐 Website: www.beispiel-konto.de
🕐 Erreichbarkeit: Mo–Fr 08–12, Mo/Di/Do 15–18
🏷️ Kategorie: [Branche]
👤 Hauptkontakt: [Name] (keine E-Mail gefunden)
⚠️ Nicht gefunden: Durchwahl
```

---

## Edge Cases

- **Keine Daten öffentlich:** Note auf Deal: *"Öffentlich keine Daten auffindbar – bitte beim Erstkontakt erfragen."*
- **Mehrere Konten gleicher Name:** Optionen mit Stadt/Adresse zeigen.
- **Mobilnummer statt Festnetz:** Flaggen.
- **Hauptkontakt nicht öffentlich gelistet:** Normal — entsprechend notieren.
