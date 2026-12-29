# Account App — User Guide

Account App is a personal double-entry accounting application. Every transaction you record moves money between two or more accounts, with debits and credits always balancing — the same discipline professional bookkeeping systems use, made simple enough for every day use.

This guide walks through every screen and workflow currently in the app: getting signed in, setting up your accounts, tagging activity by project, recording transactions, reconciling your bank register, running reports, and working with multiple workspaces.

---

## 1. Getting started

### 1.1 First-time setup

The very first time you open the app on a fresh install, nobody has an account yet. You'll automatically land on a **Setup** page instead of a sign-in form. Enter:

- **Email address**
- **Password** and **Password confirmation**

Submitting this form creates your one administrator account and signs you in immediately. Once that first account exists, the setup page is permanently retired — anyone visiting it afterward is redirected straight to the sign-in page instead, so no one else can create an additional account through the wizard. That first account is an **admin** — it can invite other people as their own separate users (see §8).

### 1.2 Signing in

After setup, every visit starts at the **Sign in** page: enter your email address and password and submit. If you forget your password, use the "forgot password" link on the sign-in page to request a reset email.
TODO: Setup email server in Rails

### 1.3 The navigation bar

Once signed in, a dark navigation bar runs across the top of every page:

| Link | Takes you to |
|---|---|
| **Entries** | The bank/credit-card register and reconciliation |
| **Accounts** | Your chart of accounts |
| **Projects** | Your list of projects, for tagging activity across accounts (see §3) |
| **Journal Trans** | The Journal Transactions page: a flat list of every transaction, with its own entry form |
| **Templates** | Saved, repeatable journal entries you can start a new transaction from (see §4.5) |
| **Budgets** ▾ | A dropdown: **Budget entry** (one budget per year of planned monthly amounts) and **Budget accounts** (which accounts a budget can hold) — see §6.2 |
| **Reports** | Balance sheet, income statement, cash flow, project reports, and more — opens as a dropdown menu so you can jump straight to a specific report |
| **Workspaces** | Switching between, and managing, separate sets of books |
| **Users** | Admins only — inviting other people and setting their workspace limits (see §8) |

On the far right of the bar is the **active workspace switcher** (see §7) — it always shows which set of books you're currently working in — and, beside it, your **user menu**: Change password, **Claude access** (see §6.3), and Sign out.

---

## 2. Accounts

Your **chart of accounts** is the backbone of the system. Every transaction posts to two or more accounts, so before entering transactions you need accounts set up for everything you plan to track: your bank accounts, credit cards, income sources, expense categories, and your equity.

### 2.1 The five account types

Every account belongs to exactly one type:

- **Asset** — things you own (checking account, cash, receivables)
- **Liability** — things you owe (credit cards, loans payable)
- **Income** — money coming in (salary, sales, interest earned)
- **Expense** — money going out (groceries, rent, utilities)
- **Equity** — your net worth / owner's stake in the books

### 2.2 Viewing accounts

The **Accounts** page lists every account, grouped under its type and indented by parent/child hierarchy. At the top you'll find:

- A **type filter** — checkboxes for each of the five types, so you can show or hide entire categories. An **All/None** toggle next to the checkboxes flips every box on or off in one click. Your filter choices are remembered the next time you visit the page.
- A **search box** — type any part of an account's name (typos are tolerated) to jump straight to matching accounts, regardless of where they sit in the hierarchy. Click **Clear** to return to the normal tree view.

Press **n** anywhere on this page as a shortcut to jump straight to the "new account" form.

### 2.3 Creating and editing an account

Click **New account** (or press **n**) to open the account form. Fill in:

- **Name** — must be unique within the workspace (the cursor starts here automatically)
- **Account type** — one of the five types above
- **Description** — optional free text
- **Cash flow category** — *required*. For an **Asset** account, choose **Cash** if the account *is* cash itself (checking, savings, petty cash) — otherwise choose **Operating**, **Investing**, or **Financing** for a non-cash asset (an investment like an ETF, a receivable, equipment), so its own effect shows up correctly on the Cash Flow Statement and Cash Flow Diagram instead of being treated as just another cash account that cancels out. Every other account type always picks Operating, Investing, or Financing. Hover the "?" next to the label for examples of what belongs in each category (e.g. receivables and payables are Operating; equipment and investments are Investing; loans and stock are Financing).
- **Parent account** — optional. Use this to build a hierarchy, e.g. a "Utilities" parent with "Electric" and "Water" children. A parent must be the same account type as its children, and **only "leaf" accounts (ones with no children) can actually hold transactions** — once an account has a child, it's automatically dropped from every account-picker dropdown used for posting transactions (the register and the journal-entry form), since transactions can only post to the leaf accounts underneath it. An account that already has transactions posted to it can't be flagged as a parent — move or delete its entries first if you need to turn it into one.
- **Active** — checked by default. Uncheck it to retire an account you no longer use (e.g. a closed bank account or a card you've paid off): it disappears from the register switcher, the journal-entry form's account picker, and the "Parent account" picker, so you won't accidentally post new activity to it. It stays fully visible everywhere else — the Accounts page (shown muted, with an "Inactive" badge), every report, and any transaction already posted to it — and you can re-check it any time to bring it back into the pickers.

Editing an account reuses the same form — click any account row to open it.

### 2.4 The equity account

Every double-entry ledger needs at least one **Equity** account representing your net worth or owner's capital — create one (e.g. "Owner's Equity" or "Opening Balance Equity") the same way as any other account, choosing **Equity** as the type. You'll typically post your opening balances against it when you first set up each asset and liability account (see §10).

### 2.5 Deleting an account

Click the trash icon next to an account to delete it. An account can only be deleted if it has no transactions posted to it and no child accounts — if it can't be deleted, the icon appears lighter/dimmed and hovering it explains why.

---

## 3. Projects

A **project** lets you tag individual journal-entry lines — a home renovation, a freelance client, a trip — so you can later pull up a focused view of just that project's activity, cutting across whatever accounts it touches (cash spent, income earned, even a non-cash asset it created), without needing separate accounts or a separate workspace.

### 3.1 Creating a project

Click **Projects** in the nav bar, then **New project**. Fill in:

- **Name** — required, unique within the workspace
- **Code** — optional short identifier (e.g. a job number). When set, it must also be unique within the workspace, and it shows up alongside the name everywhere a project is picked (e.g. "Riverside Remodel (RR-1)")
- **Status** — **Active** or **Archived**. This is for your own organization only — an archived project still appears in every project dropdown and every report exactly like an active one; nothing is hidden or filtered by status.

### 3.2 Tagging entries with a project

On the **Journal Transaction** form, a **Project** selector sits above the entry grid. Choosing a project there stamps it onto every line below (existing and newly added) — but each line's own **Project** column stays independently editable afterward, so a split transaction can still tag different lines to different projects, or leave some untagged.

### 3.3 Where project tagging shows up

- The **Entries** register and the **Account Ledger** (see §5, §6) each have their own **Project** filter — narrows which rows are listed to just that project's entries on the account you're viewing, without affecting any of the reconciliation balance tiles.
- **Project Profitability** and **Project Ledger** (see §6) are two reports built specifically around project tagging.

---

## 4. Entering transactions

There are two ways to record a transaction: from the **register** (Entries) when you're reconciling a specific bank or credit card account, or from the standalone **Journal Transactions** screen when you just want to log something quickly. Both open the same entry form.

### 4.1 The Journal Transaction form

Whichever way you open it, the form asks for:

- **Date**
- **Payee** — free text, with autocomplete suggestions drawn from payees you've used before (the cursor starts here automatically on a brand-new transaction)
- **Description** — for the transaction as a whole
- **Project** — optional, set from a small control above the entries list; auto-fills every entry line below (see §3.2)
- **Entries** — at least two rows, each with:
  - **Account** — searchable dropdown (type to filter)
  - **Note** — optional, specific to this one line (distinct from the transaction's own Description above)
  - **Project** — optional, defaults to whatever the header Project is set to, but can be changed per line
  - **DB** / **CR** — enter an amount in exactly one of these two columns per row. Whichever column you fill in sets whether that entry is a debit or a credit.
  - **R** — check this box to mark the entry reconciled directly from the form (see §5)

In both the **Account** and **Payee** fields, you can pick a suggestion with the keyboard: type to filter, use the **↑**/**↓** arrow keys to highlight one, then **Enter** to select it (Enter with nothing highlighted picks the top match).

Click **Add line** to add another row (for a transaction touching more than two accounts), or the trash icon on a row to remove it.

**The transaction must balance**: total debits must equal total credits before it can be saved. The running totals at the bottom of the entry grid update live as you type, labeled **Balanced** or **Out of balance** so it's unambiguous at a glance, and the **Submit Journal Entry** button stays disabled until they match.

**Submit Journal Entry** and **Cancel** sit together at the bottom right of the form; **Cancel** (or pressing **Escape**) discards the form and returns you to wherever you opened it from — if an Account or Payee dropdown is open, Escape closes that first, and a second press cancels the form. **Delete transaction**, when editing an existing one, sits apart on the bottom left since it removes the whole record.

### 4.2 Starting from the register

On the **Entries** page, once you've selected an account, click **New transaction** (or press **n**) to open the form with that account's row already filled in and locked — you only need to fill in the other side(s) of the transaction.

### 4.3 Starting from Journal Transactions

The **Journal Transactions** page lists every transaction across all accounts, most recent first, with a search box (matches the transaction's payee or description, any of its entries' own description, or an entry's amount; text fields are typo-tolerant) and the same date **View Filter** described in §5.2. Click **New transaction** here when a transaction isn't tied to any one register account you're actively reconciling — for example, recording depreciation, or an equity opening balance.

Click any row to edit that transaction, or **Delete transaction** on the edit form to remove it entirely.

### 4.4 Editing a reconciled transaction

If a transaction includes an entry that's already been **reconciled** (finalized against a bank statement — see §5), the form shows a warning banner. Saving a change or deleting the transaction will prompt you to confirm, since it affects a balance you've already locked in through reconciliation.

### 4.5 Templates for repeatable entries

A **template** saves the accounts, sides (DB/CR), notes, projects, payee and description of an entry you make again and again (rent, payroll, a subscription), so you only fill in the date and any amounts that change.

- **Creating one:** open **Templates** in the navigation bar and click **New template**, or open an existing transaction and click **Save as template** (it copies that transaction's lines, amounts included — name it and adjust before saving). A template needs a name and at least two lines.
- **Amounts are optional per line.** Fill one in for a fixed amount (rent) or leave it blank for a variable one (utilities). If every line has an amount, they must balance.
- **Using one:** on **New Journal Entry**, pick it from the **Use template** menu. The form is prefilled with today's date; review it, fill in any blank amounts, and submit as usual. When you start from a register account (§4.2), that account's row stays locked and its amount is computed for you.
- **Scope:** templates belong to the workspace they were created in (§7); they don't appear in your other workspaces or to other users. An account or project that a template uses can't be deleted until the template is changed or removed.

---

## 5. The register and reconciliation

The **Entries** page is your check-register / bank-statement view: a running ledger for one asset or liability account at a time, with the tools to reconcile it against a real bank or credit-card statement.

### 5.1 Choosing an account

The account name next to the **Register** title is itself the account switcher — click it to search and pick which register you're viewing. Only postable asset and liability accounts appear here. The app remembers the last account you were viewing, so navigating away to another screen and back to **Entries** returns you to the same account instead of resetting to the first one.

### 5.2 Filtering what you see

- **Status checkboxes** — Unreconciled, Cleared, Reconciled. Uncheck any status to hide those entries from the list.
- **View Filter** — This month, Last month, Last 3 months, This year, Last year, or All dates.
- **Project** — optional; narrows the list to just one project's entries on this account (see §3.3).
- **Search box** — matches the row's transaction: its payee or description, or either side's entry description or amount (text fields are typo-tolerant); click **Search** or press Enter to apply it, **Clear** to remove it.

Status, View Filter, Project, and the search box only change which rows are *listed* — the balance tiles below (and the actual reconciliation math) always reflect the real, full account, so filtering never throws off reconciling against your real statement.

### 5.3 Reading the entry table

Each row's **Description** column combines the transaction's own Description with the *other* account's own note on that same transaction (matching what the **Account** column already shows), separated by "·" — not a note on the account you're currently viewing. If a transaction splits across more than one other account, the Account column shows a muted "Split - Multiple Accounts" label instead of listing each one — click into the transaction (see §4.3) to see the full breakdown. With only one other account, just its name is shown (no amount — the row's own DB/CR already carries that total). Long text is truncated with "…" — hover it to see the full text.

### 5.4 The balance tiles

Above the entry table, five figures update live:

| Tile | Meaning |
|---|---|
| **Reconciled** | Total of entries already finalized against a past statement |
| **Ticked** | Total of entries you've matched to the *current* statement but not yet finalized |
| **Computed** | Reconciled + Ticked — what your statement balance *should* equal once you're done |
| **Statement** | An editable field — type in the ending balance from your actual bank/card statement. It starts empty (showing "0.00" only as a placeholder, not a real value) |
| **Difference** | Statement − Computed, labeled **Balanced** or **Out of balance**. Shown in neutral gray until you've actually typed a Statement balance, then green once it hits **$0.00** (required before you can reconcile) or red otherwise |
| **Working Balance** | The true running balance of every entry in the account, reconciled or not |

### 5.5 Ticking off entries

Each entry row ends in a small checkbox-style button in the **Status** column:

- Click it once to mark an entry **Cleared** (ticked off against your statement) — a filled dot appears.
- Click again to return it to **Unreconciled**.
- A **Reconciled** entry shows a locked checkmark and can't be toggled from the register directly — reconciled entries can only be un-reconciled by editing the transaction itself (see §4.4).

Work through your paper or online statement, ticking off every matching entry, until **Difference** reads **$0.00**.

### 5.6 Reconciling

Once the Difference is exactly zero, the **Reconcile** button becomes active. Click it (you'll be asked to confirm) to finalize every currently-ticked entry in view as **Reconciled**. This locks them in — reconciled entries are protected against accidental edits or deletion going forward.

---

## 6. Reports

The **Reports** page (and the matching nav bar dropdown) is a directory of every report, grouped by category:

**Financial Position**
- **Balance Sheet** — Assets, Liabilities, and Equity as of a chosen date. Supports showing 1–3 comparison periods side by side (each a prior month-end), toggling child-account detail on/off, and hiding zero-balance rows. Includes a computed "Current Earnings" equity line — your accumulated income minus expense to date — so Assets always equal Liabilities + Equity without a manual period-close step.
- **Custom Balance Report** — the same as-of/comparison-period layout as the Balance Sheet, but over whatever accounts you pick yourself (any account type, including Income/Expense) instead of the fixed Assets/Liabilities/Equity trio. Check a parent account and its whole subtree comes along automatically — you don't need to check each child individually. Each account type you picked from gets its own section and subtotal, same look as the Balance Sheet, including hiding zero-balance rows; there's no overall balance check, since an arbitrary subset of accounts has no reason to balance to zero.

**Income & Spending**
- **Income Statement** — Income and Expense totals and Net Income, using the shared date-range picker described below, with child-account toggle and zero-balance hiding.
- **Expense Treemap** — a visual map of leaf expense accounts, sized by total activity in your chosen date range, for spotting at a glance where money is concentrated. A **Through** date lets you step back to any month instead of only "this month" or "last month" relative to today. Under the chart, every expense with activity is listed with a **Show** checkbox: untick one to leave it off the chart (handy for a big item like rent that dwarfs everything else). The percentages and the **Total shown** line recalculate for what's left, unticked rows stay listed in grey so you can bring them back, and **Show all** clears the exclusions. Your choices stay when you change the date or filter.
- **Income/Expense Comparison** — a bar chart of one income or expense account type's totals over time, bucketed by year, quarter, month, week, or day, for spotting trends. Also has a **Through** date, so the View Filter's options (This month, Last 3 months, etc.) anchor to that date instead of always today.

**Cash Flow**
- **Cash Flow Statement** — your net change in cash, using the shared date-range picker, broken into Operating, Investing, and Financing activity based on each account's **Cash flow category** (set when you created the account — see §2.3). "Cash" here means your Asset accounts categorized **Cash**; a non-cash asset (an investment, say) shows its own effect under its own category instead. Also supports hiding zero-balance rows. A **Status** row at the bottom flags "Off by" an amount if Beginning Cash + Net Change doesn't add up to Ending Cash — usually a sign that an entry is posted to an account that isn't a postable leaf account.
- **Cash Flow Diagram** — the Cash Flow Statement's own numbers for a single month, as a Sankey diagram instead of a table: each account flows into or out of its Operating/Investing/Financing category, a category with a surplus flows into whichever category ran a deficit that month (or into Ending Cash once every deficit is covered), and your existing cash balance covers a deficit first whenever there's enough of it. The total reaching "Ending Cash" always matches the statement's own ending balance exactly.
- **Funds Flow Diagram** — a Sankey diagram for your chosen date range showing where money came from and where it went: each income account flows into a central "Income" node, which fans out to every expense account it funded. Whatever's left over flows to a green "Net Savings" band; if expenses outran income instead, a red "Shortfall" band flows in to make up the difference. Hover any band for its exact amount.

**Ledgers & Detail**
- **Account Ledger** — pick any account and see every entry ever posted to it, with a running balance, using the shared date-range picker — useful for drilling into any line from the other reports. An optional **Project** filter narrows the list to just one project's activity on that account.

**Projects**
- **Project Profitability** — a single project's Income and Expense accounts, laid out like the Income Statement (Income section, Expense section, Net Profit), using the shared date-range picker.
- **Project Ledger** — every account a project's entries touch, across *every* account type (not just Income/Expense) — so a project's open receivables, payables, or capitalized costs surface alongside its income and expenses. Grouped the same way the chart of accounts itself is grouped, with each account shown as its own mini-ledger; click a row to open that transaction, exactly like the Account Ledger.

**Budgets**
- **Budget vs. Actual**, **Budget Progress**, and **Budget Forecast** — planned amounts compared with what actually happened; see §6.2.

All reports respect your currently active workspace (§7) — they never mix data across workspaces.

The tabular reports — Balance Sheet, Custom Balance Report, Income Statement, Cash Flow Statement and the three Budget reports — have an **Export to Excel** button at the top right (§6.4).

### 6.1 The shared date-range picker

The Income Statement, Cash Flow Statement, Account Ledger, Project Profitability, and Project Ledger all share one date-range control: a label showing the current range (e.g. "Sep 2026 – Nov 2026") flanked by **‹** / **›** arrows that slide the whole window back or forward one month. Click the label to open a dropdown of presets:

- **This month**
- **Last 3 / 6 / 12 Months**
- **Year to Date** — January through whichever month you're viewing
- **Last Year** — the full prior calendar year
- **All Dates** — your entire transaction history. If that spans more than 18 months, a notice appears above the table rather than silently rendering a very wide report
- **Custom** — pick a Start and End month/year directly, with Cancel/Apply buttons

On the three reports that show one column per month (Income Statement, Cash Flow Statement, Project Profitability), every selection — even a single month — includes a **Total** column summing across whatever's shown. Only the column for the actual current calendar month is ever shown "to date" (partial); any other month, whether reached by a preset or the arrows, is always a complete month.

### 6.2 Budgets

The **Budgets** link in the nav bar lists one budget per calendar year. **New budget** asks for a year; if the previous year has a budget, a checkbox starts the new one from its monthly amounts (carry them over, then edit).

**Choosing budget accounts.** Under **Budgets ▾ → Budget accounts**, tick the accounts you want in your budget — income, expense, liability and asset accounts, all in one list grouped by type (parents are headings, children are tickable). Only ticked accounts appear on the grid. New income and expense accounts start ticked; new asset and liability accounts start unticked. Equity accounts can't be budgeted. Unticking an account hides it from the grid for new entries but keeps any amounts already budgeted. The reports still show any income or expense account that has activity, with a $0 budget, whether or not it's ticked.

**The grid.** Each row is an account, each column a month. Type a planned amount (blank = unbudgeted) and press **Save budget**. **Fill** copies January's amount across all twelve months. Only leaf accounts appear; parent accounts roll up their children in the reports. Inactive accounts appear only if they already have a budget.
- **Income** and **Expense** accounts: the planned total for the month.
- **Savings & transfers** — any ticked asset account (savings, or any other asset): planned **deposits**. Only deposits (debits) count as actual; withdrawals never reduce it.
- **Liability** accounts (credit cards, loans): planned **payments** — how much you intend to pay toward the balance each month. Actual payments are the debits posted to the account; new charges or borrowing don't offset them. Put loan interest on its own expense account and budget it there.

At the top of the grid, summary rows total income, expenses, debt payments, and savings per month and for the year, and **Available to allocate** shows income minus all of those outflows (green when zero or above, red when negative). That row and the month header stay pinned as you scroll.

**Budget vs. Actual** uses the shared date-range picker (§6.1, defaulting to Year to Date) and shows Budget, Actual, Variance (actual − budget), and % of budget per account. An account with activity but no budget still appears, with a $0 budget. Variance is green when favorable (more income, or less spent or paid out than planned) and red otherwise — liability payments count as money out, like expenses, so paying more than planned is red; the sign is shown too. The current month's actuals are to date but compared with that month's full budget. Net is Income − Expense; liability payments and savings are shown in their own sections and subtracted on a final **Left after debt payments and savings** line.

**Budget Progress** shows, for a chosen year, actual so far as a share of the full-year budget, with a bar (red once an expense or liability payment passes 100%).

**Budget Forecast** projects each account's year-end total: completed months at actual, the current and later months at the larger of actual and budget. A future year projects to its budget; a past year to its actuals.

### 6.3 Asking Claude about your books (Claude access)

The app has a built-in **MCP server** that lets Claude (Claude Desktop, claude.ai, or Claude Code) read one of your workspaces and answer questions about it — "what did I spend on groceries last quarter?", "am I on track with the budget?", "find every payment over $1,000 to a contractor."

1. Open the user menu (your email, top right) → **Claude access**.
2. Give the token a name, pick the **workspace** it may read, and click **Create token**.
3. **Copy the token right away** — it is shown only once. The page also shows the server URL (`…/mcp`) and a ready-made `claude mcp add` command for Claude Code. **Claude Code:** run that command. **Claude Desktop:** the setup that works is the `mcp-remote` bridge (needs Node.js), which sends the header for it. Open Settings → Desktop app → Extensions → Manage → Local MCP Servers → **Edit config** and add:

   ```json
   {
     "mcpServers": {
       "my-finances": {
         "command": "npx",
         "args": [ "-y", "mcp-remote", "http://localhost:3000/mcp", "--header", "Authorization:${AUTH_HEADER}" ],
         "env": { "AUTH_HEADER": "Bearer YOUR_TOKEN" }
       }
     }
   }
   ```

   Replace `YOUR_TOKEN` with the token, then restart Claude Desktop. The header is passed through `env` (with no space after `Authorization:`) because spaces inside `args` are mangled on some systems.
4. Revoke a token on the same page any time; anything using it loses access immediately.

What to know:
- **Read-only.** Claude can look at accounts, balances, reports, transactions, budgets and projects. It cannot create, change, or delete anything.
- **One workspace per token.** A token can only ever read the workspace you chose, and only while that workspace is still yours.
- **Your data goes to Anthropic.** Whatever Claude reads to answer a question is sent to Anthropic as part of the conversation. Consider using a token on your Simulation/test workspace first.
- **Reachability.** The server runs wherever the app runs. Claude Desktop and Claude Code can reach it on your own machine (`http://localhost:3000/mcp`); claude.ai needs the app deployed at a public HTTPS address.

The tools Claude can use: workspace summary, chart of accounts with balances, balance sheet, income statement, cash flow, account ledger, transaction search, budget vs. actual with a year-end projection, and projects with their profit and loss. Figures come from the same rules as the Reports in §6.

### 6.4 Exporting a report to Excel

Click **Export to Excel** at the top right of the Balance Sheet, Custom Balance Report, Income Statement, Cash Flow Statement, Budget vs. Actual, Budget Progress or Budget Forecast. You get an `.xlsx` file of exactly what's on screen — it uses the date range, *Show child accounts*, *Hide zero-balance accounts* and the other filters you currently have set, so change those first. Nothing is saved on the server; it's a plain download named after the report, the range and the workspace (e.g. `income-statement_2026-01_to_2026-12_personal.xlsx`).

In the spreadsheet:
- **Numbers are real numbers**, formatted with thousands separators and red negatives, so you can sort, filter and chart them.
- **Totals are live formulas.** A parent account is the sum of its child rows, a *Total* row sums its section, the Total column sums the months, and Net Income, variances, percentages and the Balanced/Reconciled status are all calculated — edit a figure and everything that depends on it updates.
- Child accounts are indented, parents and totals are bold, and the header row and account column stay frozen as you scroll.
- If you hide child accounts, a parent is a plain number (there are no child rows to add up).
- The treemap and flow diagrams, the Income/Expense Comparison chart and the ledger reports aren't exported yet.

---

## 7. Workspaces

A **workspace** is a complete, separate set of books — its own chart of accounts and its own transactions, entirely isolated from any other workspace. Use separate workspaces for genuinely separate sets of finances (e.g. personal vs. a side business) that should never mix.

### 7.1 Switching workspaces

The workspace name in the top-right of the navigation bar is always the **active** workspace. Click it to open a dropdown listing every workspace; click any name to switch — every page (accounts, entries, reports) immediately reflects the newly active workspace.

You can also switch from the **Workspaces** page itself via the **Switch to** link on any non-active row.

### 7.2 Managing workspaces

The **Workspaces** page lists every workspace with its account and transaction counts:

- **New workspace** — just needs a unique name.
- **Edit** — rename a workspace.
- **Delete** — opens a confirmation page listing exactly what will be destroyed (every account, every transaction, every project, in that workspace). You must type the workspace's name exactly to enable the delete button — this is permanent and cannot be undone. The very last remaining workspace can never be deleted; at least one must always exist.

### 7.3 Each user has their own workspaces

Workspaces belong to one user — you never see or share workspaces with anyone else. If an admin has set a limit on how many you can create (see §8), the **New workspace** button on this page shows how many you've used and disables itself once you hit it.

---

## 8. Managing users (admin only)

If your account is an **admin**, an extra **Users** link appears in the navigation bar (see §1.3). Everyone else never sees this link, and can't reach the page directly.

### 8.1 Inviting a new user

From the **Users** page, click **New user** and enter:

- **Email address**
- **Workspace limit** — the most workspaces this person can create for themselves (defaults to 1; leave it blank for unlimited).

Submitting the form creates the account — with a default "Personal" workspace already set up for them — and takes you to its **invite link** page.

### 8.2 Sharing the invite link

The invite link page shows a one-time URL the new user can open to set their own password; nobody, including the admin, ever sets or sees it for them. The link expires 15 minutes after the page loads — reload the page to generate a fresh one if it's gone stale before you send it. Share it however you'd normally reach that person (text, chat, etc.) — the app itself doesn't send anything on your behalf.

### 8.3 Changing a user's workspace limit

From the **Users** page, click **Edit** next to a person to raise or lower their workspace limit. Lowering it below how many workspaces they already have doesn't delete anything — it just blocks them from creating another until they're back under the new limit.

---

## 9. Keyboard shortcuts

A couple of screens support a single-key shortcut for speed (not Ctrl/Cmd+N, since browsers reserve that combination for opening a new window):

- **Accounts index** — press **n** to jump to the new-account form.
- **Entries (register)** — press **n** to jump to a new transaction, pre-filled with the account you're currently viewing.
- **Journal Transaction form** — press **Escape** to cancel (same as clicking **Cancel**); if an Account or Payee suggestion dropdown is open, the first Escape just closes that, and a second press cancels the form. Within those same dropdowns, **↑**/**↓** highlights a suggestion and **Enter** selects it (see §4.1).

---

## 10. Quick-start checklist

For a brand-new set of books:

1. Complete the one-time **Setup** wizard to create your login (§1.1).
2. Create an **Equity** account (§2.4) — you'll use it to post opening balances.
3. Create your **Asset** accounts (checking, savings, cash) and **Liability** accounts (credit cards, loans), each with a **Cash flow category**.
4. Create the **Income** and **Expense** categories you expect to use regularly.
5. Post an opening-balance transaction for each account against your Equity account, so your books start with accurate balances.
6. From then on, record transactions as they happen — either from the **Entries** register (best when reconciling against a statement) or from **Journal Transactions** (best for anything not tied to a bank/card statement). If an activity belongs to a specific project, tag it as you go (§3.2).
7. Reconcile each asset/liability account against its statement periodically (§5).
8. Check **Reports** any time for a snapshot of where you stand.
