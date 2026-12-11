# ChoreMate screencast script (about 4 minutes)

## Before you record

1. In the codespace terminal, reset the demo data: `rake sample_data`
2. Record in the **codespace** app (Ports tab → port 3000 → globe icon), not the live site:
   the email previews in section 5 only exist there, and the demo roommates' @example.com
   addresses can't receive real email. In another tab, open https://choremate.onrender.com
   a minute early (the free plan takes up to a minute to wake up) for the last 10 seconds.
3. Sign in as **carol@example.com** (every password is `appdev`).
4. Open a second browser window (or a private window) signed in as **alice@example.com**,
   for the household part.
5. Zoom the browser to about 125% so the text is readable in the video.

Who's who in the sample data: Maple St Apartment has Alice (the leader, away this week),
Bob, Carol and Dave. Gina has asked to join. Oak Ave House (Eve, Frank) is a separate
household you never see from Maple St.

---

## 1. The problem (0:00–0:20)

> "This is ChoreMate. In a shared apartment, chores fall on whoever cares most, and
> keeping track turns into nagging. ChoreMate keeps the rotation for you: everyone takes
> turns, it reminds the right person, and anyone can see who's been doing their share."

## 2. The home page (0:20–0:55), signed in as Carol

- Point at the three tiles: **your turn**, **need doing now**, **done this week**.
- Chores are grouped by urgency and color-coded: **Flagged**, **Overdue**, **Due today**,
  **Due soon**, **Coming up**, **When needed**.
- "Take out the trash" is **flagged by Bob**. It's a when-needed chore, and Bob flagged it
  because the bin is full. The ones highlighted in teal are Carol's turn.

## 3. Doing a chore and the rotation (0:55–1:35)

- Click **Clean the bathroom**: status, whose turn, how often, next due, last done.
- Tick a couple of **checklist** steps: the progress bar fills.
- Go back. On **Wash the dishes** (Carol's, due today) click **✓ Done**.
- Read the message: *"Nice! Wash the dishes is done. Next up: Dave."*
  > "The turn moves to the next roommate automatically, and the next due date moves
  > forward by itself. And Alice is away this week, so the rotation skips her."

## 4. Adding a chore (1:35–2:10)

- **+ Add a chore**: "Clean the oven".
- Repeats **Monthly**, pick the first date on the **calendar**, choose **Bob** to go first.
- Add two checklist steps, one per line.
- Point at **Email reminders**: "2 days before", and "every 2 days" if it's overdue.
  Each chore has its own reminder timing.
- Save it and show it on the home page.

## 5. Flagging and email (2:10–2:40)

- Open **Vacuum the living room** (Bob's turn) and click **🚩 Flag it**.
  > "Flagging emails whoever's turn it is right away."
- Open **/rails/mailers** → **flagged** to show the email Bob gets. Show **due_soon** and
  **overdue** too:
  > "Every day the app also sends 'coming up' and 'overdue' reminders, based on each
  > chore's settings. A free GitHub Actions schedule triggers them."

## 6. Away dates (2:40–3:05)

- Click **Away**, set **today to 3 days from now**, save.
- Read the message: Carol's chores due while she's away were handed to the next roommate.
  The 🧳 banner shows at the top.
- Click **I'm back** to clear it.

## 7. Household and its leader (3:05–3:45), switch to Alice's window

- **Household**: the invite code **MAPLE1**, Alice is the 👑 leader.
- **Gina asked to join**: click **Accept**. Only the leader can accept or remove people,
  so a leaked code isn't enough to get in.
- Point at **Make leader** and **Remove**: removing someone passes their chores to the rest.
- (Optional) In Carol's window, show that the Household page has no Remove buttons for her.

## 8. Fairness and wrap-up (3:45–4:10)

- Scroll to **History** on the home page: the bar chart shows who did how much in the
  last 30 days. Click a name to see just their chores.
  > "So when someone says 'I always do the dishes', you can check."
- Switch to the **choremate.onrender.com** tab:
  > "And it's live: anyone can sign up at choremate.onrender.com."
- Close:
  > "It's built with Rails 8, Devise for accounts and Postgres. Emails go through
  > Resend, and a GitHub Actions schedule triggers the reminders. Thanks for watching."

---

## Submission checklist

- [ ] Screencast uploaded as **Unlisted** on YouTube (or Drive/Dropbox, "anyone with the link")
- [ ] GitHub URL: https://github.com/theoslmn-ui/choremate (make sure graders can open it)
- [ ] Render URL (optional): https://choremate.onrender.com
- [ ] Showcase: may they share your screencast with future students? (yes or no, your call)
