# Riverbend Pet Clinic: Business Queries in SQL Server

Twelve SQL queries answering operational and financial questions for a two-location veterinary clinic. Written for a 3-person team database project in MSBA 230 Database Management Systems at University of the Pacific (Fall 2026). This repository presents my part of the work, with enough background to show how it fits into the whole project.

## Background

Riverbend Pet Clinic runs two locations in Stockton and Lodi, CA, with eight veterinarians. The clinic needed one database to manage:

- **Clients and pets**: a pet can have more than one owner, with one primary contact; animal shelters can also be owners
- **Appointments**: 30-minute slots, a vet can never be double-booked, and each visit is Scheduled, Completed, Cancelled or No-Show
- **Services and prescriptions**: a visit can include several services; prices change every January, but past bills must keep the old price
- **Billing**: every completed visit gets one invoice, which can be paid in several partial payments

The team project had four parts:

| Part | Content | Owner |
|---|---|---|
| 1 | Business rules, ERD and table design | Teammate |
| 2 | Table creation and sample data | Teammate, revised by me |
| **3** | **12 business queries** | **Me** |
| 4 | Monthly report, stored procedures and functions | Teammate |

## The database

The team designed 14 tables. The diagram below shows the main tables and relationships my queries work with (simplified, redrawn for this repository).

![Database diagram](erd.png)

Two design points that matter for the queries:
- `AppointmentService.PriceCharged` stores the price at the time of the visit, separate from `Service.CurrentPrice`, so a price change does not rewrite past bills (used in Q3 and Q11).
- An invoice's balance is not stored; it is calculated as the invoice total minus all payments (used in Q7).

## What I did

**Wrote the business queries (Part 3)**
- Wrote all 12 queries in SQL Server, each with a comment explaining the logic
- Added a hand-check query after each one to confirm the results record by record
- Delivered all queries on schedule; they ran without errors on a clean rebuild of the database and matched the hand-checked results

**Reviewed and improved the team's database**
- Reviewed the design and scripts against the client's requirements before starting the queries
- Found business rules that were not enforced and revised the constraints so the database blocks invalid data, such as double-booked vets or pets
- Expanded the sample data with the cases the queries needed (pets never vaccinated, unpaid and partly paid invoices, old cancelled visits), so every query could be tested

**Kept the team's work consistent**
- Checked calculations against individual records and investigated results that did not match
- Shared every change with the team so the design document and ERD could be updated
- Recommended keeping the existing singular table names instead of renaming all 14 tables close to the deadline, since renaming would have meant changing every script and the ERD

**Used AI as a reviewer, not a code writer**
- Wrote every query myself first, then used AI only to point out problems and explain concepts
- Made the final design decisions myself, such as keeping person and shelter names in separate columns, and verified every result in SQL Server

## Business value

Each query answers a question a clinic manager or finance team would act on:

| Business need | Query | Decision it supports |
|---|---|---|
| **Cash flow** | Q7 Invoices with a balance due, largest first | Which clients to follow up with first to collect unpaid bills |
| **Lost revenue** | Q9 Cancellation and no-show rate by clinic | Whether a clinic needs reminder calls or a no-show policy |
| **Repeat visits** | Q6 Dogs and cats overdue for vaccines | Who to send vaccine reminders to |
| **Client reactivation** | Q2 Pets with no completed visit | Which registered clients have never come in |
| **Revenue mix and pricing** | Q3 Monthly revenue by service category | Which services drive revenue and how it changes month to month |
| **Staffing** | Q4 Vet workload in the last 30 days | Whether work is balanced across vets |
| **Billing accuracy** | Q11 Price update that leaves past invoices unchanged | Raising prices without creating billing disputes |

**Illustrative estimate (hypothetical assumptions, not results from this project).** Suppose the two clinics book 80 appointments a day, 10% end as cancellations or no-shows, and an average visit is worth $120. That is about 8 empty slots and $960 of lost revenue a day. If Q9 and Q1 are used to target reminder calls and recover just 2 of those slots a day, that is about $60,000 a year over 250 working days. On the time side, Q3 and Q7 turn a monthly revenue summary and a weekly unpaid-invoice list, which could each take a few hours to build by hand in a spreadsheet, into queries that run in seconds.

**Why the numbers can be trusted:** every query has a hand-check query that lists the underlying records, so a manager can see exactly where each total comes from before acting on it.

## Business questions (03_Queries.sql)

| # | Question | Key SQL techniques |
|---|---|---|
| Q1 | Scheduled appointments for the next 7 days, with primary contact and vet | Multi-table JOIN, date filters |
| Q2 | Pets that have never had a completed appointment | NOT IN subquery |
| Q3 | Monthly revenue by service category, from completed visits at actual prices charged | GROUP BY, SUM(Quantity × PriceCharged) |
| Q4 | Vets with the most completed appointments in the last 30 days | GROUP BY / HAVING |
| Q5 | Owners with more than one pet and their total billed amount | Separate aggregates to avoid double counting, LEFT JOIN, ISNULL |
| Q6 | Dogs and cats with no vaccination in the last 12 months | MAX in subquery, LEFT JOIN to keep never-vaccinated pets |
| Q7 | Invoices with a balance due, largest first | Payments summed per invoice, ISNULL for unpaid invoices |
| Q8 | Pets and completed appointments by species | Filter in ON clause to keep pets with no visits |
| Q9 | Cancellation and no-show rate by clinic | Conditional SUM(CASE), ROUND |
| Q10 | Pets with more than one owner and their main contact | IN subquery |
| Q11 | Raise vaccine prices by 5% without changing past invoices | UPDATE, historical price design |
| Q12 | Delete old cancelled appointments with nothing attached | Preview SELECT, then DELETE with NOT IN |

## Examples of problems I solved

- **Q5 double counting**: joining owners, pets and invoices in one step counted bills more than once. I split it into two separate aggregates (pets per owner, bills per owner) and joined the results.
- **Q8 missing pets**: putting the "Completed" filter in WHERE removed pets with no visits. Moving it to the ON clause kept them in the count.

Tools: SQL Server (T-SQL)
