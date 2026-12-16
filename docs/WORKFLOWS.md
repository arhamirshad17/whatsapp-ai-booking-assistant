# Workflow walkthrough

How the n8n workflows behind the WhatsApp AI Booking Assistant fit together.
Prefer a PDF? [Download the walkthrough](workflow-walkthrough.pdf).

| # | Workflow | What it does | Started by | Nodes |
|---|---|---|---|---|
| 01 | Inbound Router | Receives every message: security checks, routing, the AI agent and the reply | WhatsApp webhook | 32 |
| 03 | Booking Tools | Calendar logic behind the agent's tools: availability, book, list, reschedule, cancel | Called by the AI agent | 43 |
| 04 | Reminders | Sends reminders 24 hours ahead and handles the Confirm / Reschedule / Cancel taps | Every 15 min + button taps | 19 |
| 05 | Handoff | Pauses the bot, summarises the chat with AI and alerts staff in Slack | Called by the AI agent | 9 |
| 05 | Release Handoff | Signed one-click link that switches the bot back on for a customer | Link in the Slack alert | 6 |
| 99 | Error Alerts | Posts any failed run to Slack with the workflow, node and error | Any workflow failure | 3 |

---

## 01 · Inbound Router: every WhatsApp message starts here

![Inbound Router workflow in n8n](images/01-inbound-router.png)

- **Meta verification (top left):** the GET webhook checks Meta's verify token and returns the challenge. Anything else gets a 403.
- **Security gate:** each incoming message passes *Verify Signature* (HMAC SHA-256 with the app secret) and *Skip Duplicates* before anything runs.
- **Routing:** *Upsert Contact* saves the customer. Reminder button taps go to Reminders; chats in handoff are forwarded to staff and the bot stays silent.
- **AI reply:** *Build Prompt* loads hours, services and FAQ from Google Sheets. The AI Agent (Gemini + Supabase memory) uses 7 tools; *Format Reply* turns options into tap buttons; *Send Reply* retries; *Write Log* records the exchange.

## 02 · A real message, traced node by node

![A successful execution of the Inbound Router](images/01-inbound-router-execution.png)

- **The green path:** the highlighted nodes are the ones that ran for this message: signature check, duplicate check, contact, prompt, AI agent with its tools, reply and log.
- **Speed:** a full AI reply, including calendar and database calls, typically takes about 10 seconds. Handoff and duplicate runs finish in 1 to 2 seconds.
- **Execution history:** every message is saved as its own run with inputs and outputs, so any conversation can be checked step by step.

## 03 · Booking Tools: the calendar logic behind the AI agent

![Booking Tools workflow in n8n](images/03-booking-tools.png)

- **Route:** one switch sends each request to its path: availability, book, list, reschedule, cancel, or an error for unknown actions.
- **Availability:** reads the day's busy times from Google Calendar and offers up to 5 free slots, respecting opening hours, buffer time and minimum notice.
- **Booking:** checks the rules again, inserts the appointment (a Postgres exclusion constraint blocks any overlap), creates the Calendar event and logs it to Sheets.
- **Reschedule and cancel:** apply the 24-hour policy, update the database, patch or delete the Calendar event and log the change. Every failure returns a clear message the AI explains to the customer.

## 04 · Reminders: 24 hours before every appointment

![Reminders workflow in n8n](images/04-reminders.png)

- **Claim Due:** finds appointments starting in the next 24 hours and marks them as reminded in the same query, so no one is reminded twice.
- **Send Reminder:** sends an approved WhatsApp template with Confirm, Reschedule and Cancel. If sending fails, staff get a Slack alert to phone the customer.
- **Reminder Reply:** Confirm updates the booking and logs it. Reschedule or Cancel inside 24 hours goes to a person through the Handoff workflow.
- **Save To Memory:** the tap and the reply are added to the chat memory, so the AI knows about them if the customer keeps chatting.

*This screenshot shows the PROD copy, where every workflow stays switched off until go-live.*

## 05 · Handoff: tricky chats go to a person, with context

![Handoff workflow in n8n](images/05-handoff.png)

- **Set Handoff:** marks the customer as handed off, so the bot stops replying. The flag expires on its own after 24 hours.
- **Summarize:** takes the last 8 real messages and asks Gemini for a short summary, so staff understand the situation in seconds.
- **Sign Release Link:** creates an HMAC-signed link. Only a valid link can switch the bot back on.
- **Slack Alert:** posts the reason, the summary and the release link to the team's channel, marked urgent for emergencies.

---

## Production standards

- **Error alerts:** a dedicated error workflow posts any failed run to Slack.
- **Webhook security:** Meta's HMAC SHA-256 signature is checked on every request.
- **No double replies:** message IDs are stored for 7 days, so duplicate deliveries are ignored.
- **Retries** on every external API call (WhatsApp, Slack, Google).
- **No double bookings:** enforced by the database itself.
- **TEST and PROD:** separate environments, a promote script and a [go-live checklist](GO-LIVE.md).
- **Version control:** every workflow exported to GitHub; Docker Compose runs n8n and the tunnel together.
