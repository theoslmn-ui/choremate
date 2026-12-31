# Roommate Chores — ERD (slim version)

Live diagram: https://ideas.firstdraft.com/ideas/15436

```mermaid
erDiagram
    HOUSEHOLD ||--o{ USER : "has roommates"
    HOUSEHOLD ||--o{ CHORE : "has"
    USER |o--o{ CHORE : "current turn (current_assignee)"
    USER |o--o{ CHORE : "flagged (flagged_by)"
    CHORE ||--o{ CHORE_STEP : "checklist"
    CHORE ||--o{ COMPLETION : "done as"
    USER |o--o{ COMPLETION : "did"
    USER |o--o{ HOUSEHOLD : "leads (leader)"
    HOUSEHOLD |o--o{ USER : "join requests"

    USER ||--o{ PUSH_SUBSCRIPTION : "gets notifications on"

    USER {
        int id PK
        string name
        string email
        string password
        string google_uid "null = Google not connected"
        boolean password_set "false = signed up with Google, no password yet"
        int household_id FK "null = not in a household"
        int requested_household_id FK "asked to join, waiting for the leader"
        date away_from
        date away_until
    }
    HOUSEHOLD {
        int id PK
        string name
        string invite_code "share this so roommates can join"
        int leader_id FK "accepts and removes roommates"
    }
    CHORE {
        int id PK
        int household_id FK
        string name
        text description
        string schedule_type "scheduled | as_needed"
        int repeat_every "every N periods, e.g. 2"
        string period "day | week | month | year"
        date next_due_on "null when as_needed; moves forward when done"
        int current_assignee_id FK "USER whose turn it is"
        datetime flagged_at "null = not flagged"
        int flagged_by_id FK "USER who flagged it"
        int remind_days_before "0 = on the day; blank = never"
        int overdue_remind_every_days "blank = never"
        datetime due_soon_reminded_at "email sent; reset when next_due_on moves"
        datetime overdue_reminded_at "last overdue email; reset when next_due_on moves"
    }
    CHORE_STEP {
        int id PK
        int chore_id FK
        int position "order in the checklist"
        string title "the step's text"
        boolean checked "ticked this time around"
    }
    PUSH_SUBSCRIPTION {
        int id PK
        int user_id FK
        text endpoint "the phone's address at Apple, Google, etc."
        string p256dh_key
        string auth_key
    }
    COMPLETION {
        int id PK
        int chore_id FK
        int user_id FK "who did it"
        datetime completed_at
    }
```

## How each story maps

| # | Story | Where it lives |
|---|-------|----------------|
| 1, 19 | Add / edit / delete a chore | `CHORE` |
| 2 | Description | `CHORE.description` |
| 3 | Checklist of steps | `CHORE_STEP` (ordered by `position`) |
| 4 | Repeat frequency | `CHORE.repeat_every` + `period` ("every 2 weeks"), first `next_due_on` picked on a calendar |
| 5 | As-needed chores | `CHORE.schedule_type = as_needed` |
| 6 | Assign responsible person | `CHORE.current_assignee_id` |
| 7 | Turn moves to next person | On completion, set `current_assignee_id` to the next roommate in the household (ordered by when they joined), skipping anyone whose `away_from`–`away_until` covers today |
| 8 | See whose turn it is | `CHORE.current_assignee_id` |
| 9 | Flag an as-needed chore | Set `CHORE.flagged_at` / `flagged_by_id`, email the current assignee right away and show 🚩 on their home page; cleared on completion |
| 10, 11 | Mark / see time away | `USER.away_from`, `USER.away_until` |
| 12 | Mark chore done | New `COMPLETION` row |
| 13 | Check off steps as I go | `CHORE_STEP.checked`; all reset to false on completion |
| 14 | Last done and by whom | Latest `COMPLETION` per chore |
| 15, 16 | Due-soon / overdue reminders | In-app: the home page highlights chores due soon or overdue (from `next_due_on`). Email: a rake task emails the assignee and stamps `due_soon_reminded_at` / `overdue_reminded_at`. Each chore chooses when: `remind_days_before` and `overdue_remind_every_days` |
| 17 | Invite roommates | `HOUSEHOLD.invite_code`; entering it sets `USER.requested_household_id` until the leader accepts |
| 18 | Remove / add roommates | Leader (`HOUSEHOLD.leader_id`) only: clear or set `USER.household_id` (their completions stay). The creator is leader and can hand it on; if the leader leaves, the earliest-joined roommate takes over |
| 20 | Private households | Everything hangs off `HOUSEHOLD`; users only see their own household's chores |

## What this version gives up

- A person can only be in one household at a time.
- Old completions don't record which checklist steps were ticked.
- Each person can have only one away period at a time.
- Every chore rotates through everyone in the household.

## Link settings

- `users.household_id` is optional; deleting a household clears it instead of deleting users.
- `chores.current_assignee_id` and `flagged_by_id` are optional; deleting a user clears them instead of deleting chores.
- `completions.user_id` is filled with the signed-in user automatically; deleting a user keeps their completions.
