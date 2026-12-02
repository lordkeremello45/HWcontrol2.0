# HWcontrol2.0 Community Events Bot

> **Status: PLANNED — design only.** This document describes the intended implementation. It does not claim that a bot, credentials, scheduled jobs, or live Discord/Reddit publishing are already implemented.

## 1. Goal and fixed configuration

Build a small, independently deployable Go service that keeps the HWcontrol2.0 Discord and Reddit communities informed about widely recognized global observances and cultural, social, science, technology, and religious events.

| Setting | Decision |
|---|---|
| Automation | Automatic publishing |
| Publication time | 24 hours before the event |
| Language | English |
| Destinations | Discord `#announcements` and `r/HWcontrol2_0Community` |
| Scheduler timezone | UTC |
| Persistence | SQLite |
| Runtime | Go; separate from the desktop hardware-control bridge |
| Initial event scope | Curated, globally recognizable events; not an exhaustive list of every tradition |

The bot must not be coupled to the desktop application's hardware-control process. It is a community service with its own credentials, deployment lifecycle, logs, and failure domain.

## 2. User-visible behavior

1. Load upcoming events from a version-controlled event catalogue.
2. Calculate each event's local date and the UTC publication instant.
3. Validate that the event has a source, a supported date rule, an English display name, and an approved content template.
4. At T-24 hours, render one concise English announcement.
5. Publish to Discord and Reddit independently.
6. Record each platform result separately so a failure on one platform does not duplicate a successful post on the other.
7. Retry transient failures with bounded exponential backoff; do not retry permanent authorization, permission, or policy errors indefinitely.
8. Log a daily summary and expose health/last-run status for operators.

No announcement should claim that all members celebrate an event. Use neutral language such as “To everyone celebrating...” and avoid proselytizing, stereotypes, political persuasion, or assumptions about members' beliefs.

## 3. Event catalogue and date correctness

Use a curated YAML or JSON catalogue in the repository as the initial source of truth. Do not scrape arbitrary calendar websites at runtime and do not let generated text invent dates.

Each event record should contain:

- Stable event ID (for example, `world-environment-day`).
- English title and short, neutral description.
- Category and optional tradition/community labels.
- Date rule: fixed Gregorian date, explicit year-specific date, or a reviewed computus/lunar-calendar date.
- IANA timezone or an explicit all-day date policy.
- At least one authoritative reference URL and a last-reviewed date.
- Content-sensitivity flag and publication eligibility.
- Optional start/end dates for multi-day observances.

For moving lunar, lunisolar, and tradition-dependent observances, store reviewed year-specific dates and references. If the date is uncertain, conflicting, or not yet reviewed, skip the event and log the reason. Never guess a date. Keep the catalogue intentionally selective; “global” means broadly recognizable and respectful, not exhaustive.

A separate yearly review should update dates before each calendar year. Event records must be tested for duplicate IDs, invalid dates, missing references, overlapping publication instants, and malformed URLs.

## 4. Publishing schedule

- Scheduler checks the catalogue at startup and at least every 15 minutes.
- Publication instant is 24 hours before the event's start date, at 09:00 UTC by default. For all-day events, use the event's declared timezone and publish at 09:00 in that timezone, converted to UTC.
- The one-day lead time is the fixed user setting; 09:00 is an operational default and should be configurable.
- On startup or downtime recovery, publish an overdue item only if it is still before the event start and within a configurable recovery window (default: 6 hours after its scheduled publication instant).
- If the event has already started or the recovery window has expired, mark it missed; do not publish stale greetings.
- Add deterministic jitter of up to 5 minutes to reduce simultaneous bursts, without changing the intended one-day lead time materially.

## 5. Architecture

```text
Version-controlled event catalogue
              |
       Catalogue loader
              |
      Date-rule validator
              |
       UTC scheduler
              |
     Announcement renderer
              |
       Publication queue
          /         \\
   Discord client  Reddit client
          \\         /
       Delivery records
              |
           SQLite
              |
       Logs / health status
```

Suggested Go package layout:

```text
community-events-bot/
  cmd/events-bot/
  internal/
    catalogue/       # load, validate and version event data
    calendar/        # date rules and timezone calculations
    scheduler/       # due-event discovery and recovery
    content/         # deterministic English templates
    publisher/
      discord/       # Discord API adapter
      reddit/        # Reddit API adapter
    store/           # SQLite migrations and delivery state
    observability/   # structured logs and health status
  events/
    2027.yaml
  migrations/
  deploy/
  go.mod
```

Keep platform clients behind small interfaces so unit tests can use fakes. Do not import desktop bridge packages or share its authentication key.

## 6. Platform integrations

### Discord

- Register a dedicated Discord application and bot user.
- Invite it only to the HWcontrol2.0 community server.
- Grant the minimum permissions required to view the target channel, send messages, and embed links.
- Configure the target announcements channel by immutable channel ID, not by channel name.
- Use a concise embed with event title, date, neutral message, category, and source link.
- No privileged Gateway intents are required for a send-only bot.
- Handle HTTP 429 using Discord's retry information; respect permission and authorization errors as permanent until configuration is fixed.

### Reddit

- Register an OAuth application and use Reddit's supported OAuth API.
- Configure the target subreddit explicitly as `HWcontrol2_0Community`.
- Use a descriptive User-Agent identifying the application and version.
- Publish a text post with a clear title, short body, and source link.
- The Reddit account must have permission to submit posts in the subreddit; subreddit rules and platform API terms must be respected.
- Handle rate limits and API errors; do not repeatedly retry rejected submissions.
- Store the resulting Reddit submission ID and URL.

Both integrations are independently enabled. A missing or revoked credential must not prevent the other platform from publishing.

## 7. Idempotency and delivery state

Use a unique database key on `(event_id, event_date, platform)`. Suggested delivery states:

- `pending`
- `publishing`
- `published`
- `retryable_error`
- `permanent_error`
- `missed`

Before sending, atomically claim the delivery record. After a successful response, persist the remote message/submission ID and permalink. If the process crashes after the remote platform accepted a post but before the local write completed, perform a bounded reconciliation before retrying; never blindly resend.

Discord and Reddit delivery records must be separate. A Discord success followed by a Reddit failure must not cause a second Discord post.

## 8. Security and privacy

- Store tokens only in deployment secrets/environment variables; never commit them, place them in the event catalogue, or print them in logs.
- Use separate Discord and Reddit credentials with minimum permissions.
- Do not collect member data, read private messages, track users, or request privileged intents.
- Restrict database and log file permissions; back up the small SQLite database.
- Use HTTPS through the official APIs and bounded HTTP timeouts.
- Redact authorization headers, OAuth tokens, and response bodies that may contain secrets.
- Pin and update dependencies; run `govulncheck`, `go vet`, and static analysis in CI.
- Provide a kill switch (`PUBLISHING_ENABLED=false`) and per-platform switches.
- Keep a dry-run mode that renders announcements without sending them.

## 9. Configuration

Example environment configuration (values are placeholders, never real secrets):

```dotenv
EVENTS_BOT_TIMEZONE=UTC
EVENTS_BOT_PUBLISH_HOUR=9
EVENTS_BOT_LEAD_HOURS=24
EVENTS_BOT_RECOVERY_WINDOW_HOURS=6
EVENTS_BOT_DATABASE_PATH=./data/events.db
EVENTS_BOT_PUBLISHING_ENABLED=false
DISCORD_ENABLED=false
DISCORD_BOT_TOKEN=
DISCORD_CHANNEL_ID=
REDDIT_ENABLED=false
REDDIT_CLIENT_ID=
REDDIT_CLIENT_SECRET=
REDDIT_USERNAME=
REDDIT_PASSWORD=
REDDIT_SUBREDDIT=HWcontrol2_0Community
REDDIT_USER_AGENT=HWcontrol2.0-CommunityEventsBot/0.1
```

Publishing must remain disabled until the catalogue has been reviewed, both destinations are configured, and dry-run output has been checked. Prefer a supported Reddit OAuth flow and current API requirements; do not assume credentials or permissions.

## 10. Testing and release gates

Required automated tests:

- Fixed-date and year-specific event calculations.
- Timezone and daylight-saving boundaries.
- Leap years and multi-day events.
- Invalid, missing, and conflicting dates are skipped.
- T-24-hour scheduling and recovery-window behavior.
- Duplicate-run and crash/restart idempotency.
- Partial platform failure does not duplicate the successful platform.
- Discord 429, 5xx, timeout, and permanent 4xx behavior.
- Reddit rate limits, rejected submissions, and OAuth failures.
- Secret redaction and dry-run behavior.

Required commands:

```sh
gofmt -w .
go test ./...
go vet ./...
go build ./cmd/events-bot
```

Before enabling production publishing:

1. Build and test in CI.
2. Validate the complete event catalogue and source references.
3. Run dry-run for at least one full scheduling cycle.
4. Verify Discord channel permissions and Reddit submission permissions.
5. Enable one platform at a time and inspect the first real delivery.
6. Confirm restart recovery and duplicate prevention.
7. Document credential rotation and emergency shutdown.

## 11. Implementation phases

1. **Foundation:** Go module, config validation, catalogue schema, SQLite migrations, date-rule tests, dry-run CLI.
2. **Scheduling:** UTC scheduler, one-day lead time, missed-event handling, idempotent delivery queue.
3. **Discord:** send-only bot integration and tests.
4. **Reddit:** OAuth submission integration and tests.
5. **Operations:** deployment workflow, structured logs, health checks, secret setup guide, and controlled production enablement.

## 12. Current status and blockers

- **PLANNED:** architecture, configuration, catalogue format, and acceptance criteria in this document.
- **NOT IMPLEMENTED:** Go service, event data files, SQLite store, scheduler, Discord integration, Reddit integration, CI workflow, and deployment.
- **BLOCKED for live publishing:** Discord bot token/channel ID and Reddit OAuth application credentials/account permissions must be configured by the repository owner as secrets. Do not share credentials in chat or commit them.

The bot is not active and has not posted anything. Production status may only be changed after implementation, automated tests, and real platform smoke tests have passed.
